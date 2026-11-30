class_name Simulation
extends RefCounted
## The prototype's whole state and rules. Plain GDScript: no nodes, scenes, or UI.
##
## Every player action is a method here and returns a Dictionary: {"ok": true}
## plus any results, or {"ok": false, "error": String} if it was refused.
## All randomness comes from one seeded generator, so the same seed and the
## same actions always give the same campaign.
##
## The screen must read only view() and adventurer_view(), which never hold a
## hidden value. debug_view() holds everything, for the F3 overlay and tests.

const NO_SLOTS := "No time slots left today."
const CAMPAIGN_OVER := "The campaign is over."

## The actions apply_action() will replay.
const ACTIONS: Array[String] = [
	"see_client", "set_form", "post_quest", "reject_quest", "dispatch", "debrief", "rank_test",
	"mark_missing", "mark_dead", "end_day", "talk", "choose", "set_notes",
	"buy_loot", "trade", "send_trader_away", "offer_work", "refuse_request", "send_search",
	"see_applicant", "set_sign_up", "sign_up", "turn_away_applicant",
]

var data: GameData
var tuning: Tuning
var rng := RandomNumberGenerator.new()
var rng_seed: int = 0
var calendar: Calendar
var money: Money
var adventurers: Array[Adventurer] = []
## Quest id -> Quest, for every quest whose slip has arrived.
var quests: Dictionary = {}
## Quest file ids whose slips have not arrived yet this month.
var quest_pool: Array[String] = []
var intake: Array[String] = []
## Ids of adventurers waiting at the front desk to sign up, first to arrive first.
var applicants: Array[String] = []
var board: Array[String] = []
var parties: Array[Party] = []
## One entry per week so far, across the whole campaign.
var weeks: Array[WeekStats] = []
## What happened today, in plain words.
var day_log: Array[String] = []
## Things the screen should show the player once: week, month and campaign
## summaries, and back-from-the-dead notices. Read them with take_notices().
var notices: Array[Dictionary] = []
var campaign_over: bool = false
## Conversation key -> Conversation: "intake:<quest id>" for each client at the
## front desk, "sign_up:<id>" for each applicant, "adventurer:<id>" for chats
## in the hall.
var conversations: Dictionary = {}
## Every action called, in order, for replaying.
var action_log: Array[Dictionary] = []
## The guild's stores: [{"uid": int, "item": String, "lent": party id or 0, "lost": bool}].
## Gear lent out comes back with its party; gear with a party marked dead is
## lost until they walk back in.
var armoury: Array[Dictionary] = []
## Every tradesperson, visiting or not. Their standing lasts all month.
var traders: Array[Market.Trader] = []
## Test hook: rolls queued here are used, in order, before the generator.
var forced_rolls: Array[int] = []

var _next_party_id: int = 1
var _carried_log: Array[String] = []
var _next_uid: int = 1
var _last_trader_id: String = ""


func _init(game_data: GameData, new_seed: int) -> void:
	data = game_data
	tuning = game_data.tuning
	rng_seed = new_seed
	rng.seed = new_seed
	calendar = Calendar.new(tuning)
	money = Money.new(tuning)
	for def: Dictionary in data.adventurers:
		adventurers.append(Adventurer.from_def(def, data))
	_refill_quest_pool()
	_ensure_week()
	for item_id: String in data.starting_armoury:
		_store(item_id)
	for def: Dictionary in data.traders:
		var trader := Market.Trader.new()
		trader.id = str(def["id"])
		trader.name = str(def["name"])
		trader.trade = str(def["trade"])
		trader.standing = clampi(int(def["standing"]), 0, 100)
		traders.append(trader)
	_run_morning()


# --- Player actions -------------------------------------------------------


## Calls a waiting client up to the desk and hears their pitch, which puts
## the basics on the posting form. Free. Seeing them again picks up where
## the conversation left off.
func see_client(quest_id: String) -> Dictionary:
	_record("see_client", [quest_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not intake.has(quest_id):
		return _refuse("That client is not waiting at the desk.")
	var key := intake_key(quest_id)
	var conversation: Conversation = conversations[key]
	conversation.start(_context_for(key))
	return _done({"conversation": conversation_view(key)})


## Writes the clerk's own judgement on the posting form. Free.
## field "rating" takes a rank letter; the client reacts, and arguing a rank
## above their own estimate tries their patience. It is fixed once the fee is
## agreed. field "party_size" takes the recommended number of adventurers.
func set_form(quest_id: String, field: String, value: Variant) -> Dictionary:
	_record("set_form", [quest_id, field, value])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var key := intake_key(quest_id)
	if not intake.has(quest_id) or not (conversations[key] as Conversation).is_open():
		return _refuse("See the client before filling in their form.")
	var quest: Quest = quests[quest_id]
	match field:
		"rating":
			var letter := str(value)
			if not data.ranks.has(letter):
				return _refuse("Rate the quest from %s to %s." % [data.ranks[0], data.ranks[data.ranks.size() - 1]])
			if quest.agreed_reward > 0:
				return _refuse("The fee is agreed, so the rank is settled.")
			if data.rank_value(letter) != quest.player_rating:
				(_context_for(key) as Interview).set_rating(data.rank_value(letter))
				_settle_interview(quest)
		"party_size":
			var count := int(value)
			var min_size := tuning.get_int("party.min_size")
			var max_size := tuning.get_int("party.max_size")
			if count < min_size or count > max_size:
				return _refuse("A party needs %d to %d adventurers." % [min_size, max_size])
			quest.recommended_party_size = count
		_:
			return _refuse("The form has no %s." % field)
	return _done({"conversation": conversation_view(key)})


## Posts a client's quest to the board with the form as it stands. Stamped.
## The form needs a rank, a recommended party size, and a fee shaken on.
func post_quest(quest_id: String) -> Dictionary:
	_record("post_quest", [quest_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not intake.has(quest_id):
		return _refuse("That client is not waiting at the desk.")
	var quest: Quest = quests[quest_id]
	var missing: Array[String] = []
	if quest.player_rating == 0:
		missing.append("a rank")
	if quest.recommended_party_size == 0:
		missing.append("a party size")
	if quest.agreed_reward == 0:
		missing.append("an agreed fee")
	if not missing.is_empty():
		return _refuse("The form still needs %s." % _join_names(missing))
	if not _stamp("post_quest"):
		return _refuse(NO_SLOTS)
	quest.status = Quest.Status.POSTED
	intake.erase(quest_id)
	board.append(quest_id)
	var key := intake_key(quest_id)
	(conversations[key] as Conversation).interject("posted", _context_for(key))
	_log("Posted \"%s\" to the board, rated %s, for a fee of %d copper." % [
		quest.title, data.rank_letter(quest.player_rating), quest.agreed_reward])
	return _done({"conversation": conversation_view(key)})


## Turns a waiting client away without hearing any more. Free. Saying so in
## the conversation does the same.
func reject_quest(quest_id: String) -> Dictionary:
	_record("reject_quest", [quest_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not intake.has(quest_id):
		return _refuse("That client is not waiting at the desk.")
	(conversations[intake_key(quest_id)] as Conversation).finish("turned_away")
	_settle_interview(quests[quest_id])
	return _done()


## Calls an applicant up to the desk and hears their pitch, which puts who
## they say they are on the sign-up form. Free. Seeing them again picks up
## where the conversation left off.
func see_applicant(adventurer_id: String) -> Dictionary:
	_record("see_applicant", [adventurer_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not applicants.has(adventurer_id):
		return _refuse("Nobody by that name is waiting to sign up.")
	var key := sign_up_key(adventurer_id)
	(conversations[key] as Conversation).start(_context_for(key))
	return _done({"conversation": conversation_view(key)})


## Writes the clerk's own judgement on the sign-up form. Free.
## field "class" takes a class name; field "rating" takes a rank letter. The
## applicant reacts to each.
func set_sign_up(adventurer_id: String, field: String, value: Variant) -> Dictionary:
	_record("set_sign_up", [adventurer_id, field, value])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var key := sign_up_key(adventurer_id)
	if not applicants.has(adventurer_id) or not (conversations[key] as Conversation).is_open():
		return _refuse("See the applicant before filling in their form.")
	var applicant := find_adventurer(adventurer_id)
	var ctx := _context_for(key) as SignUp
	match field:
		"class":
			var cls := str(value)
			if not data.classes.has(cls):
				return _refuse("The guild has no class called %s." % cls)
			if cls != applicant.form_class:
				ctx.set_class(cls)
		"rating":
			var letter := str(value)
			if not data.ranks.has(letter):
				return _refuse("Rate them from %s to %s." % [data.ranks[0], data.ranks[data.ranks.size() - 1]])
			if data.rank_value(letter) != applicant.form_rating:
				ctx.set_rating(data.rank_value(letter))
		_:
			return _refuse("The sign-up form has no %s." % field)
	return _done({"conversation": conversation_view(key)})


## Signs an applicant onto the roster with the form as it stands. Stamped.
## The form needs a class and a rank. Their file starts with what is on it.
func sign_up(adventurer_id: String) -> Dictionary:
	_record("sign_up", [adventurer_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not applicants.has(adventurer_id):
		return _refuse("Nobody by that name is waiting to sign up.")
	var applicant := find_adventurer(adventurer_id)
	var key := sign_up_key(adventurer_id)
	if not applicant.form_open:
		return _refuse("See the applicant before signing them.")
	var missing: Array[String] = []
	if applicant.form_class.is_empty():
		missing.append("a class")
	if applicant.form_rating == 0:
		missing.append("a rank")
	if not missing.is_empty():
		return _refuse("The form still needs %s." % _join_names(missing))
	if not _stamp("sign_up"):
		return _refuse(NO_SLOTS)
	applicant.adventurer_class = applicant.form_class
	applicant.rank_on_file = applicant.form_rating
	applicant.signed_day = calendar.day
	applicant.notes = "\n".join(PackedStringArray(applicant.form_notes))
	applicant.place = Adventurer.Place.IN_TOWN
	applicant.on_roster = true
	applicants.erase(adventurer_id)
	_current_week().signed += 1
	_react(applicant, "signed")
	if applicant.form_class != applicant.class_claimed:
		_react(applicant, "filed_other_class")
	if applicant.form_rating < applicant.claimed_rank:
		_react(applicant, "rating_explained" if applicant.rating_explained else "rated_below_claim")
	elif applicant.form_rating > applicant.claimed_rank:
		_react(applicant, "rated_above_claim")
	(conversations[key] as Conversation).interject("signed", _sign_up_context(applicant, key))
	_log("Signed %s onto the roster as %s %s, rank %s." % [
		applicant.name, SignUp._article_for_word(applicant.adventurer_class), applicant.adventurer_class,
		data.rank_letter(applicant.rank_on_file)])
	return _done({"conversation": conversation_view(key)})


## Sends an applicant away without hearing any more. Free.
func turn_away_applicant(adventurer_id: String) -> Dictionary:
	_record("turn_away_applicant", [adventurer_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not applicants.has(adventurer_id):
		return _refuse("Nobody by that name is waiting to sign up.")
	(conversations[sign_up_key(adventurer_id)] as Conversation).finish("turned_away")
	_settle_sign_up(find_adventurer(adventurer_id))
	return _done()


## Sends available adventurers on a posted quest. Stamped. The outcome is
## decided now and stays hidden until the debrief.
##
## kit_uids are armoury items to send with them, at most one per member:
## gear is lent and comes back with the party, consumables are used up.
func dispatch(quest_id: String, member_ids: Array, kit_uids: Array = []) -> Dictionary:
	var ids := _unique_ids(member_ids)
	var uids := _unique_uids(kit_uids)
	_record("dispatch", [quest_id, ids.duplicate(), uids.duplicate()])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not board.has(quest_id):
		return _refuse("That quest is not on the board.")
	var checked := _check_members(ids, tuning.get_int("party.min_size"), tuning.get_int("party.max_size"))
	if checked.has("error"):
		return _refuse(str(checked["error"]))
	var members: Array[Adventurer] = []
	members.assign(checked["members"])
	if uids.size() > members.size():
		return _refuse("Each adventurer can carry one thing from the armoury.")
	var kit_items: Array[String] = []
	for uid: int in uids:
		var entry := find_stored(uid)
		if entry.is_empty() or int(entry["lent"]) != 0 or entry["lost"]:
			return _refuse("That is not in the armoury.")
		kit_items.append(str(entry["item"]))
	if not _stamp("dispatch"):
		return _refuse(NO_SLOTS)

	var quest: Quest = quests[quest_id]
	var party := _resolve_party(quest, members, kit_items)
	parties.append(party)
	_hand_out_kit(party, uids)
	for adventurer: Adventurer in members:
		adventurer.place = Adventurer.Place.AWAY
		adventurer.idle_days = 0
		if party.fates[adventurer.id] == Outcome.FATE_DEAD:
			adventurer.alive = false
		for tag: String in adventurer.dreads:
			if quest.visible_tags.has(tag):
				_react(adventurer, "dispatched_on_dread")
		for other: Adventurer in members:
			if other != adventurer:
				_react(adventurer, "paired_with:" + other.id)
		if not uids.is_empty():
			_react(adventurer, "given_kit")
		if ["slip", "work", "accepted"].has(adventurer.request_kind()):
			_react(adventurer, "given_work")
			adventurer.request = {}
	quest.status = Quest.Status.AWAY
	quest.attempts += 1
	board.erase(quest_id)
	_lapse_requests()
	var carrying := ""
	if not kit_items.is_empty():
		carrying = " They took %s." % _item_list(kit_items)
	_log("Sent %s to \"%s\". Expected back on day %d.%s" % [
		_join_names(_names_of(ids)), quest.title, party.expected_return_day, carrying])
	return _done({"party_id": party.id})


## Hears a returned party's report. Stamped. Reveals the quest's true rank
## and hidden hazards, and settles pay, injuries, and deaths.
func debrief(party_id: int) -> Dictionary:
	_record("debrief", [party_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var party := find_party(party_id)
	if party == null or party.state != Party.State.WAITING_DEBRIEF:
		return _refuse("That party is not waiting for a debrief.")
	if not _stamp("debrief"):
		return _refuse(NO_SLOTS)
	if party.is_search():
		return _debrief_search(party)

	var quest: Quest = quests[party.quest_id]
	var week := _current_week()
	var completed := bool(party.tier["completed"])
	var late := completed and quest.has_deadline() and party.return_day > quest.deadline_day()
	var outcome := {"result": "", "payment": 0, "guild_fee": 0, "commission": 0, "share": 0, "injuries": [], "deaths": []}

	if party.quest_settled:
		outcome["result"] = "written_off"
	elif completed and not late:
		var payment := Money.client_payment(quest.agreed_reward, party.tier)
		var fee := Money.guild_fee(payment, tuning)
		var commission := tuning.get_int("money.commission_per_quest")
		money.earn(fee)
		money.pay_commission(commission)
		week.earnings += fee
		week.completed += 1
		quest.status = Quest.Status.COMPLETED
		outcome["result"] = "completed"
		outcome["payment"] = payment
		outcome["guild_fee"] = fee
		outcome["commission"] = commission
	elif completed:
		quest.status = Quest.Status.EXPIRED
		week.expired += 1
		outcome["result"] = "late"
	else:
		week.failed += 1
		if quest.is_past_deadline(calendar.day):
			quest.status = Quest.Status.FAILED
			outcome["result"] = "failed"
		else:
			quest.status = Quest.Status.POSTED
			board.append(quest.id)
			outcome["result"] = "back_on_board"
	quest.debriefed = true
	quest.debriefed_day = calendar.day

	var survivors: Array[Adventurer] = []
	for member_id: String in party.member_ids:
		var adventurer := find_adventurer(member_id)
		var fate: String = party.fates[member_id]
		if fate == Outcome.FATE_DEAD:
			(outcome["deaths"] as Array).append(adventurer.name)
			if adventurer.on_roster:
				adventurer.on_roster = false
				week.deaths += 1
			continue
		survivors.append(adventurer)
		adventurer.place = Adventurer.Place.IN_TOWN
		var fate_words := "unhurt"
		if fate == Outcome.FATE_HURT or fate == Outcome.FATE_BADLY_HURT:
			fate_words = adventurer.condition_name().to_lower()
			(outcome["injuries"] as Array).append({"name": adventurer.name, "condition": adventurer.condition_name()})
			week.injuries += 1
		adventurer.history.append({
			"day": calendar.day,
			"quest": quest.title,
			"outcome": str(party.tier["name"]),
			"condition": fate_words,
		})
	outcome["rescued"] = _names_of(party.rescued_ids)
	_pay_and_react(party, quest, outcome)
	_spirits_after_quest(party, survivors)

	if not party.quest_settled:
		party.loot = Loot.roll(quest, party.tier, survivors.size(), data, "%d|loot:%d" % [rng_seed, party.id])
	party.loot_price = 0
	for item_id: String in party.loot:
		party.loot_price += Market.asking_price(data.item_def(item_id), tuning)
	party.loot_day = calendar.day

	party.state = Party.State.DEBRIEFED
	party.report = Debrief.build(quest, party, outcome, data, _party_voices(party, completed))
	_log("Debriefed the party back from \"%s\": %s." % [quest.title, str(party.tier["name"]).to_lower()])
	return _done({"report": party.report.duplicate(true)})


## Buys what a debriefed party brought back, for the armoury, at their asking
## price. Free. The offer stands only on the day of the debrief.
func buy_loot(party_id: int) -> Dictionary:
	_record("buy_loot", [party_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var party := find_party(party_id)
	if party == null or party.state != Party.State.DEBRIEFED or party.loot.is_empty():
		return _refuse("That party has nothing to sell.")
	if party.loot_bought:
		return _refuse("You have already bought it.")
	if party.loot_day != calendar.day:
		return _refuse("They sold it elsewhere.")
	if not money.can_afford(party.loot_price):
		return _refuse("The desk budget cannot cover it.")
	money.spend(party.loot_price)
	var week := _current_week()
	week.spending += party.loot_price
	week.purchases += party.loot_price
	party.loot_bought = true
	for item_id: String in party.loot:
		_store(item_id)
	for member_id: String in party.survivor_ids():
		_react(find_adventurer(member_id), "loot_bought")
	_log("Bought %s from the party back from \"%s\" for %d copper." % [
		_item_list(party.loot), _quest_title(party), party.loot_price])
	return _done({"spent": party.loot_price})


## Hears a news run or rescue's report. Its finding goes into the tracking book
## against the party it went after.
func _debrief_search(party: Party) -> Dictionary:
	var target := find_party(party.target_party_id)
	var names := _name_map()
	var known := Search.knowledge(party.finding, names)
	if target != null:
		target.news = str(known["news"])
		target.known_dead_ids.assign(known["known_dead"])
		target.known_return_day = int(known["known_return_day"])
		target.confirmed_lost = target.confirmed_lost or bool(known["lost"])
	var week := _current_week()
	var outcome := {"injuries": [], "deaths": []}
	var task := "News run after" if party.kind == Party.KIND_NEWS else "Rescue for"
	for member_id: String in party.member_ids:
		var adventurer := find_adventurer(member_id)
		var fate: String = party.fates[member_id]
		if fate == Outcome.FATE_DEAD:
			(outcome["deaths"] as Array).append(adventurer.name)
			if adventurer.on_roster:
				adventurer.on_roster = false
				week.deaths += 1
			continue
		adventurer.place = Adventurer.Place.IN_TOWN
		var fate_words := "unhurt"
		if fate == Outcome.FATE_HURT or fate == Outcome.FATE_BADLY_HURT:
			fate_words = adventurer.condition_name().to_lower()
			(outcome["injuries"] as Array).append({"name": adventurer.name, "condition": adventurer.condition_name()})
			week.injuries += 1
		adventurer.history.append({
			"day": calendar.day,
			"quest": "%s \"%s\"" % [task, _quest_title(party)],
			"outcome": str(party.tier["name"]),
			"condition": fate_words,
		})
		match str(party.finding["rescue"]):
			"saved":
				_react(adventurer, "rescue_saved_lives")
			"not_needed":
				_react(adventurer, "rescue_not_needed")
	var saved: Array = party.finding["saved_ids"]
	week.rescued += saved.size()
	party.state = Party.State.DEBRIEFED
	party.report = Debrief.build_search(party, _quest_title(party), party.finding, names, outcome)
	_log("Heard the %s for the party on \"%s\"." % ["news run" if party.kind == Party.KIND_NEWS else "rescue", _quest_title(party)])
	return _done({"report": party.report.duplicate(true)})


## Splits the client's payment, less the guild's fee, between the survivors,
## and lets each of them take in how it went: pay, their own injuries, their
## friends' injuries, and any hidden hazard they dread.
func _pay_and_react(party: Party, quest: Quest, outcome: Dictionary) -> void:
	var survivors := party.survivor_ids()
	if survivors.is_empty() or outcome["result"] == "written_off":
		return
	var share := 0
	if outcome["result"] == "completed":
		share = floori(float(int(outcome["payment"]) - int(outcome["guild_fee"])) / float(survivors.size()))
		outcome["share"] = share
	for member_id: String in survivors:
		var adventurer := find_adventurer(member_id)
		if outcome["result"] == "completed":
			adventurer.earned += share
			var fund := adventurer.fund_def()
			if not fund.is_empty():
				var fund_id := str(fund.get("id", "fund"))
				var sent := floori(float(share) * float(adventurer.sheet.get("sends_home_percent", 100)) / 100.0)
				adventurer.funds[fund_id] = int(adventurer.funds.get(fund_id, 0)) + sent
			_react(adventurer, "first_completed_quest")
			_react(adventurer, "paid")
			if float(party.tier["pay_multiplier"]) < 1.0:
				_react(adventurer, "paid_less_than_slip")
		var own_fate: String = party.fates[member_id]
		if own_fate != Outcome.FATE_NONE:
			_react(adventurer, "hurt")
		var others_hurt := false
		var others_badly_hurt := false
		for other_id: String in party.member_ids:
			if other_id == member_id:
				continue
			var other_fate: String = party.fates[other_id]
			if other_fate != Outcome.FATE_NONE:
				others_hurt = true
			if other_fate == Outcome.FATE_BADLY_HURT or other_fate == Outcome.FATE_DEAD:
				others_badly_hurt = true
		if others_hurt:
			_react(adventurer, "party_member_hurt")
		if others_badly_hurt:
			_react(adventurer, "party_member_badly_hurt")
		for tag: String in adventurer.dreads:
			if quest.hidden_hazards.has(tag):
				_react(adventurer, "found_dread")


## One line from each survivor whose sheet has something to say about how it
## went, picked with a generator of the party's own.
func _party_voices(party: Party, completed: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|debrief:%d" % [rng_seed, party.id]).hash()
	for member_id: String in party.survivor_ids():
		var adventurer := find_adventurer(member_id)
		var lines := adventurer.voice_lines("success" if completed else "failure")
		if lines.is_empty():
			continue
		out.append({"name": adventurer.name, "text": str(lines[picker.randi_range(0, lines.size() - 1)])})
	return out


## Pays for a test that reveals an adventurer's true rank for good. Stamped.
func rank_test(adventurer_id: String) -> Dictionary:
	_record("rank_test", [adventurer_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not (adventurer.is_in_town() or applicants.has(adventurer_id)):
		return _refuse("Only an adventurer in town, or an applicant at the desk, can sit a rank test.")
	if adventurer.tested:
		return _refuse("%s has already been tested." % adventurer.name)
	var cost := tuning.get_int("money.rank_test_cost")
	if not money.can_afford(cost):
		return _refuse("The desk budget cannot cover a rank test.")
	if not _stamp("rank_test"):
		return _refuse(NO_SLOTS)
	money.spend(cost)
	_current_week().spending += cost
	adventurer.tested = true
	var letter := data.rank_letter(adventurer.true_rank)
	_log("%s sat a rank test and tested at rank %s." % [adventurer.name, letter])
	var out := {"rank": letter}
	if applicants.has(adventurer_id):
		var key := sign_up_key(adventurer_id)
		(conversations[key] as Conversation).interject("tested", _sign_up_context(adventurer, key))
		out["conversation"] = conversation_view(key)
	return _done(out)


## Starts a chat with an adventurer in the hall, ending any chat already
## open with them. Free. Returns the conversation's view.
func talk(adventurer_id: String) -> Dictionary:
	_record("talk", [adventurer_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.is_in_town():
		return _refuse("Only someone in the hall can talk.")
	adventurer.chats += 1
	var key := chat_key(adventurer_id)
	var chat := Conversation.new(data.dialogs["adventurer_talk"], key, "%d|%s#%d" % [rng_seed, key, adventurer.chats])
	conversations[key] = chat
	chat.start(_chat_context(adventurer, chat))
	return _done({"conversation": conversation_view(key)})


## Says one of the choices on offer in a conversation. Free.
## key is "adventurer:<id>", "intake:<quest id>" or "sign_up:<id>".
func choose(key: String, choice_id: String) -> Dictionary:
	_record("choose", [key, choice_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var conversation: Conversation = conversations.get(key)
	if conversation == null or not conversation.is_open():
		return _refuse("That conversation is over.")
	var ctx := _context_for(key)
	if ctx == null:
		return _refuse("Nobody is there to talk to.")
	if not conversation.choose(choice_id, ctx):
		return _refuse("That is not something you can say now.")
	if ctx is Interview:
		_settle_interview((ctx as Interview).quest)
	elif ctx is SignUp:
		_settle_sign_up((ctx as SignUp).applicant)
	return _done({"conversation": conversation_view(key)})


## Saves the player's notes in an adventurer's file. Free. Notes last for the session.
func set_notes(adventurer_id: String, text: String) -> Dictionary:
	_record("set_notes", [adventurer_id, text])
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null:
		return _refuse("No such adventurer.")
	adventurer.notes = text
	return _done()


## Signs a bill of sale with a visiting tradesperson: buys the goods in
## buy_uids from their stock and sells them the armoury items in sell_uids.
## Stamped, once per bill. The desk pays and is paid; a bill that sells
## anything earns your commission; any bill raises their standing.
func trade(trader_id: String, buy_uids: Array, sell_uids: Array) -> Dictionary:
	var buys := _unique_uids(buy_uids)
	var sells := _unique_uids(sell_uids)
	_record("trade", [trader_id, buys.duplicate(), sells.duplicate()])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var trader := find_trader(trader_id)
	if trader == null or not trader.visiting:
		return _refuse("That tradesperson is not at the desk.")
	if buys.is_empty() and sells.is_empty():
		return _refuse("Tick something to buy or sell first.")
	var def := data.trader_def(trader_id)
	var spent := 0
	var bought_items: Array[String] = []
	for uid: int in buys:
		var index := _stock_index(trader, uid)
		if index < 0:
			return _refuse("They have no such thing to sell.")
		var item_id := str(trader.stock[index]["item"])
		spent += Market.charge(data.item_def(item_id), trader.standing, tuning)
		bought_items.append(item_id)
	var earned := 0
	var sold_items: Array[String] = []
	for uid: int in sells:
		var entry := find_stored(uid)
		if entry.is_empty() or int(entry["lent"]) != 0 or entry["lost"]:
			return _refuse("That is not in the armoury to sell.")
		var offer := Market.pays(data.item_def(str(entry["item"])), def, trader.standing, tuning)
		if offer <= 0:
			return _refuse("%s does not buy %s." % [trader.name, data.item_name(str(entry["item"])).to_lower()])
		earned += offer
		sold_items.append(str(entry["item"]))
	if money.desk_budget + earned < spent:
		return _refuse("The desk budget cannot cover it.")
	if not _stamp("trade"):
		return _refuse(NO_SLOTS)

	for uid: int in buys:
		trader.stock.remove_at(_stock_index(trader, uid))
	for item_id: String in bought_items:
		_store(item_id)
	for uid: int in sells:
		armoury.remove_at(_stored_index(uid))
	money.earn(earned)
	money.spend(spent)
	var week := _current_week()
	week.earnings += earned
	week.spending += spent
	week.sales += earned
	week.purchases += spent
	var commission := 0
	if not sold_items.is_empty():
		commission = tuning.get_int("trade.commission_per_sale")
		money.pay_commission(commission)
	trader.standing = clampi(trader.standing + Market.standing_for_bill(earned + spent, tuning), 0, 100)
	trader.bills += 1
	var parts: Array[String] = []
	if not bought_items.is_empty():
		parts.append("bought %s for %d copper" % [_item_list(bought_items), spent])
	if not sold_items.is_empty():
		parts.append("sold %s for %d copper" % [_item_list(sold_items), earned])
	_log("Signed a bill with %s: %s." % [trader.name, " and ".join(PackedStringArray(parts))])
	return _done({"spent": spent, "earned": earned, "commission": commission})


## Sends a visiting tradesperson away without a deal. Free, but they notice.
func send_trader_away(trader_id: String) -> Dictionary:
	_record("send_trader_away", [trader_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var trader := find_trader(trader_id)
	if trader == null or not trader.visiting:
		return _refuse("That tradesperson is not at the desk.")
	if trader.bills == 0:
		trader.standing = clampi(trader.standing + tuning.get_int("trade.standing_sent_away"), 0, 100)
	_close_visit(trader)
	_log("%s packed up and left." % trader.name)
	return _done()


## Offers a posted quest to an adventurer who has come to the counter for
## work. Free. They take it or say why not; if they take it, dispatching them
## settles their request.
func offer_work(adventurer_id: String, quest_id: String) -> Dictionary:
	_record("offer_work", [adventurer_id, quest_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.is_in_town() or not ["slip", "work", "accepted"].has(adventurer.request_kind()):
		return _refuse("They have not asked for work.")
	if not board.has(quest_id):
		return _refuse("That quest is not on the board.")
	var quest: Quest = quests[quest_id]
	var answer := Spirits.answer_offer(adventurer, quest, tuning)
	var draw := _talk_rng("offer:%s:%s:%d" % [adventurer_id, quest_id, calendar.day])
	var line := _pick_line(draw, data.request_line_list("answers", answer))
	var accepted := answer == "accept"
	if accepted:
		adventurer.request = {"kind": "accepted", "day": calendar.day, "quest_id": quest_id,
			"text": str(adventurer.request.get("text", ""))}
	_log("Offered %s \"%s\". %s" % [adventurer.name, quest.title, "They took it." if accepted else "They said no."])
	return _done({"accepted": accepted, "line": line})


## Says no to what an adventurer came to the counter about. Free.
## with_reason: you tell them why, face to face in their file, rather than
## turning them away from the tray. How either lands is up to them: their
## sheet says how they take a refusal with a reason and one without, and some
## take a reason as care. Brushing off someone who wanted to talk hurts a
## little. Saying no to someone handing in their papers lets them go.
func refuse_request(adventurer_id: String, with_reason: bool = false) -> Dictionary:
	_record("refuse_request", [adventurer_id, with_reason])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.is_in_town() or not adventurer.has_request():
		return _refuse("They have not asked for anything.")
	var draw := _talk_rng("refuse:%s:%d" % [adventurer_id, calendar.day])
	var line := ""
	match adventurer.request_kind():
		"talk":
			_react(adventurer, "brushed_off")
			line = _pick_line(draw, data.request_line_list("answers", "talk_brushed_off"))
			_log("Told %s it would have to wait." % adventurer.name)
		"leaving":
			line = _pick_line(draw, data.request_line_list("answers", "let_go"))
			_depart(adventurer, str(adventurer.request.get("reason", "quit")), line)
		_:
			var change := Reactions.fire(adventurer, "refused_with_reason" if with_reason else "refused_no_reason",
				data.default_reactions)
			var sore := int(change["morale"]) + int(change["loyalty"]) < 0
			line = _pick_line(draw, data.request_line_list("answers", "refused_sore" if sore else "refused_kind"))
			_log("Said no to %s%s." % [adventurer.name, ", and why" if with_reason else ""])
	adventurer.request = {}
	return _done({"line": line})


## Sends someone after a party in the tracking book. Stamped.
## kind "news": one runner who goes to see how they are and comes back.
## kind "rescue": a party who go in to bring them home, and can save people
## who would otherwise die, if they get there in time and get through.
func send_search(party_id: int, kind: String, member_ids: Array) -> Dictionary:
	var ids := _unique_ids(member_ids)
	_record("send_search", [party_id, kind, ids.duplicate()])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var target := find_party(party_id)
	if target == null or not target.in_tracking_book() or target.is_search():
		return _refuse("That party is not in the tracking book.")
	for party: Party in parties:
		if party.is_search() and party.target_party_id == party_id and party.in_tracking_book():
			return _refuse("Someone is already out after them.")
	if kind != Party.KIND_NEWS and kind != Party.KIND_RESCUE:
		return _refuse("Send someone for news or to rescue them.")
	var min_size := 1 if kind == Party.KIND_NEWS else tuning.get_int("party.min_size")
	var max_size := 1 if kind == Party.KIND_NEWS else tuning.get_int("party.max_size")
	if kind == Party.KIND_NEWS and ids.size() != 1:
		return _refuse("A news run is one runner.")
	var checked := _check_members(ids, min_size, max_size)
	if checked.has("error"):
		return _refuse(str(checked["error"]))
	var members: Array[Adventurer] = []
	members.assign(checked["members"])
	if not _stamp("send_search"):
		return _refuse(NO_SLOTS)

	var search := _resolve_search(target, kind, members)
	parties.append(search)
	target.searched = true
	for adventurer: Adventurer in members:
		adventurer.place = Adventurer.Place.AWAY
		adventurer.idle_days = 0
		if search.fates[adventurer.id] == Outcome.FATE_DEAD:
			adventurer.alive = false
		if ["slip", "work", "accepted"].has(adventurer.request_kind()):
			adventurer.request = {}
	_log("Sent %s after the party on \"%s\", %s. Expected back on day %d." % [
		_join_names(_names_of(ids)), _quest_title(target),
		"for news" if kind == Party.KIND_NEWS else "to bring them home", search.expected_return_day])
	return _done({"party_id": search.id})


## Marks an overdue party missing, which stops complaints. Stamped.
func mark_missing(party_id: int) -> Dictionary:
	_record("mark_missing", [party_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var party := find_party(party_id)
	if party == null or not party.in_tracking_book():
		return _refuse("That party is not in the tracking book.")
	if party.marked_missing:
		return _refuse("That party is already marked missing.")
	if not party.is_overdue(calendar.day):
		return _refuse("A party can only be marked missing once it is overdue.")
	if not _stamp("mark_missing"):
		return _refuse(NO_SLOTS)
	party.marked_missing = true
	_log("Marked the party sent to \"%s\" as missing." % _quest_title(party))
	return _done()


## Marks a missing party dead: its members come off the roster and its quest
## is settled as failed. Stamped.
func mark_dead(party_id: int) -> Dictionary:
	_record("mark_dead", [party_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var party := find_party(party_id)
	if party == null or not party.in_tracking_book():
		return _refuse("That party is not in the tracking book.")
	if not party.marked_missing and not party.confirmed_lost:
		return _refuse("Mark the party missing before marking it dead.")
	if not _stamp("mark_dead"):
		return _refuse(NO_SLOTS)
	party.marked_dead = true
	party.quest_settled = true
	for entry: Dictionary in armoury:
		if int(entry["lent"]) == party.id:
			entry["lost"] = true
	var week := _current_week()
	for member_id: String in party.member_ids:
		var adventurer := find_adventurer(member_id)
		if adventurer.on_roster:
			adventurer.on_roster = false
			week.deaths += 1
	var quest: Quest = quests[party.quest_id]
	if party.is_search():
		_log("Marked %s, sent after the party on \"%s\", as dead." % [
			_join_names(_names_of(party.member_ids)), quest.title])
		return _done()
	week.failed += 1
	if quest.is_past_deadline(calendar.day):
		quest.status = Quest.Status.FAILED
	else:
		quest.status = Quest.Status.POSTED
		board.append(quest.id)
	_log("Marked the party sent to \"%s\" as dead. %s came off the roster." % [
		quest.title, _join_names(_names_of(party.member_ids))])
	return _done()


## Ends the day. After the last day of each week this queues the week's
## summary, after the last day of each month the month's, and after the last
## day of the campaign the campaign's.
func end_day() -> Dictionary:
	_record("end_day", [])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	_count_complaints()
	_close_the_desk()
	if calendar.is_week_end():
		notices.append({"type": "week_summary", "summary": week_summary(calendar.week())})
	if calendar.is_month_end():
		notices.append({"type": "month_summary", "summary": month_summary(calendar.month())})
	if calendar.is_campaign_end():
		campaign_over = true
		if calendar.months_in_campaign > 1:
			notices.append({"type": "campaign_summary", "summary": campaign_summary()})
		_log("The campaign is over.")
		return _done()
	calendar.advance()
	day_log.clear()
	day_log.append_array(_carried_log)
	_carried_log.clear()
	if calendar.day_of_month() == 1:
		_start_month()
	_ensure_week()
	_run_morning()
	return _done()


## Replays one entry from action_log.
func apply_action(action: Dictionary) -> Dictionary:
	var action_name := str(action.get("action", ""))
	var args: Array = action.get("args", [])
	if not ACTIONS.has(action_name):
		return _refuse("Unknown action: %s." % action_name)
	if get_method_argument_count(action_name) != args.size():
		return _refuse("%s takes %d arguments, not %d." % [action_name, get_method_argument_count(action_name), args.size()])
	return callv(action_name, args)


## Returns and clears the notices the screen has not shown yet.
func take_notices() -> Array[Dictionary]:
	var out := notices.duplicate(true)
	notices.clear()
	return out


# --- Lookups ---------------------------------------------------------------


func find_adventurer(adventurer_id: String) -> Adventurer:
	for adventurer: Adventurer in adventurers:
		if adventurer.id == adventurer_id:
			return adventurer
	return null


static func chat_key(adventurer_id: String) -> String:
	return "adventurer:" + adventurer_id


static func intake_key(quest_id: String) -> String:
	return "intake:" + quest_id


static func sign_up_key(adventurer_id: String) -> String:
	return "sign_up:" + adventurer_id


func find_party(party_id: int) -> Party:
	for party: Party in parties:
		if party.id == party_id:
			return party
	return null


# --- What the screen may see ----------------------------------------------


## Everything the player is allowed to know. Holds no true rank for an
## untested adventurer, no fit, no roll, no margin, no outcome before a
## debrief, and no hidden hazard before a debrief.
func view() -> Dictionary:
	var hall: Array[Dictionary] = []
	for adventurer: Adventurer in adventurers:
		if adventurer.is_in_town():
			hall.append(adventurer_view(adventurer))
	var desk: Array[Dictionary] = []
	for quest_id: String in intake:
		desk.append(client_view(quests[quest_id]))
	var applicant_rows: Array[Dictionary] = []
	for adventurer_id: String in applicants:
		applicant_rows.append(applicant_view(find_adventurer(adventurer_id)))
	var board_view: Array[Dictionary] = []
	for quest_id: String in board:
		board_view.append(quest_view(quests[quest_id]))
	var tracking: Array[Dictionary] = []
	var waiting: Array[Dictionary] = []
	var searching := {}
	for party: Party in parties:
		if party.is_search() and party.in_tracking_book():
			searching[party.target_party_id] = true
	var loot_offers: Array[Dictionary] = []
	for party: Party in parties:
		if party.in_tracking_book():
			tracking.append({
				"id": party.id,
				"kind": party.kind,
				"quest_id": party.quest_id,
				"quest_title": _quest_title(party),
				"members": _names_of(party.member_ids),
				"left_day": party.depart_day,
				"expected_return_day": party.expected_return_day,
				"status": party.status_name(calendar.day),
				"news": party.news,
				"known_return_day": party.known_return_day,
				"searching": searching.has(party.id),
				"can_mark_dead": party.marked_missing or party.confirmed_lost,
			})
		elif party.state == Party.State.WAITING_DEBRIEF:
			waiting.append({
				"id": party.id,
				"kind": party.kind,
				"quest_id": party.quest_id,
				"quest_title": _quest_title(party),
				"members": _names_of(party.survivor_ids()),
				"member_ids": party.survivor_ids(),
			})
		elif party.state == Party.State.DEBRIEFED and not party.loot.is_empty() and not party.loot_bought \
				and party.loot_day == calendar.day:
			var loot_names := Debrief.loot_words(party.loot, data)
			loot_offers.append({
				"party_id": party.id,
				"quest_title": _quest_title(party),
				"loot": loot_names,
				"price": party.loot_price,
			})
	var trader_rows: Array[Dictionary] = []
	for trader: Market.Trader in traders:
		if trader.visiting:
			trader_rows.append(trader_view(trader))
	var requests: Array[Dictionary] = []
	for adventurer: Adventurer in adventurers:
		if adventurer.is_in_town() and adventurer.has_request():
			requests.append(request_view(adventurer))
	return {
		"day": calendar.day,
		"month": calendar.month(),
		"months_in_campaign": calendar.months_in_campaign,
		"day_of_month": calendar.day_of_month(),
		"week": calendar.week(),
		"week_of_month": calendar.week_of_month(),
		"day_of_week": calendar.day_of_week(),
		"days_in_month": calendar.days_in_month,
		"slots_left": calendar.slots_left,
		"slots_per_day": calendar.slots_per_day,
		"desk_budget": money.desk_budget,
		"purse": money.purse,
		"completed_this_week": _current_week().completed,
		"quota": tuning.get_int("quota.completed_per_week"),
		"campaign_over": campaign_over,
		"ranks": data.ranks.duplicate(),
		"rank_test_cost": tuning.get_int("money.rank_test_cost"),
		"party_min": tuning.get_int("party.min_size"),
		"party_max": tuning.get_int("party.max_size"),
		"hall": hall,
		"desk": desk,
		"applicants": applicant_rows,
		"board": board_view,
		"tracking": tracking,
		"waiting_debrief": waiting,
		"log": day_log.duplicate(),
		"traders": trader_rows,
		"requests": requests,
		"armoury": armoury_view(),
		"loot_offers": loot_offers,
		"search_window_days": tuning.get_int("search.rescue_window_days"),
	}


## What the adventurer's file shows: the class and rank on file, what they
## claimed, past quests, their pay, and the clerk's notes. The true rank
## appears only once tested. Never their best class, skills, loyalty or morale.
func adventurer_view(adventurer: Adventurer) -> Dictionary:
	var about: Variant = adventurer.sheet.get("about", {})
	var out := {
		"id": adventurer.id,
		"name": adventurer.name,
		"class": adventurer.adventurer_class,
		"claimed_class": adventurer.class_claimed,
		"claimed_rank": data.rank_letter(adventurer.claimed_rank),
		"rank_on_file": data.rank_letter(adventurer.rank_on_file) if adventurer.rank_on_file > 0 else "",
		"people": adventurer.people,
		"age": adventurer.age,
		"description": str((about as Dictionary).get("description", "")) if about is Dictionary else "",
		"signed_day": adventurer.signed_day,
		"earned": adventurer.earned,
		"condition": adventurer.condition_name(),
		"available": adventurer.is_available(),
		"waiting_debrief": adventurer.place == Adventurer.Place.WAITING_DEBRIEF,
		"history": adventurer.history.duplicate(true),
		"notes": adventurer.notes,
		"request_kind": adventurer.request_kind(),
	}
	if adventurer.tested:
		out["tested_rank"] = data.rank_letter(adventurer.true_rank)
	if adventurer.has_request():
		out["request"] = request_view(adventurer)
	return out


## What someone at the counter has come about, in their words, and what you can do.
func request_view(adventurer: Adventurer) -> Dictionary:
	var request := adventurer.request
	var quest_id := str(request.get("quest_id", ""))
	return {
		"adventurer_id": adventurer.id,
		"name": adventurer.name,
		"class": adventurer.adventurer_class,
		"condition": adventurer.condition_name(),
		"kind": adventurer.request_kind(),
		"text": str(request.get("text", "")),
		"summary": _request_summary(adventurer),
		"quest_id": quest_id,
		"quest_title": _quest_title_by_id(quest_id) if not quest_id.is_empty() else "",
		"on_board": board.has(quest_id),
	}


## A visiting tradesperson: their greeting and how warmly they speak, their
## goods with prices, and what they would pay for each thing in the armoury.
func trader_view(trader: Market.Trader) -> Dictionary:
	var def := data.trader_def(trader.id)
	var stock: Array[Dictionary] = []
	for entry: Dictionary in trader.stock:
		var item := data.item_def(str(entry["item"]))
		stock.append(_item_row(entry, {"price": Market.charge(item, trader.standing, tuning)}))
	var wants: Array[Dictionary] = []
	for entry: Dictionary in armoury:
		if int(entry["lent"]) != 0 or entry["lost"]:
			continue
		var offer := Market.pays(data.item_def(str(entry["item"])), def, trader.standing, tuning)
		if offer > 0:
			wants.append(_item_row(entry, {"offer": offer}))
	var categories: Array[String] = []
	for category: Variant in def.get("buys", {}):
		categories.append(str(data.item_categories.get(category, category)))
	return {
		"id": trader.id,
		"name": trader.name,
		"trade": trader.trade,
		"attitude": Market.ATTITUDE_WORDS[Market.attitude(trader.standing, tuning)],
		"greeting": trader.greeting,
		"bills": trader.bills,
		"buys": categories,
		"stock": stock,
		"wants": wants,
	}


## Everything in the guild's stores: in store, lent out, or lost.
func armoury_view() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in armoury:
		var status := "In store"
		var lent := int(entry["lent"])
		if lent != 0:
			var party := find_party(lent)
			var title := _quest_title(party) if party != null else "?"
			status = "Lost with the party on \"%s\"" % title if entry["lost"] else "With the party on \"%s\"" % title
		out.append(_item_row(entry, {"status": status, "in_store": lent == 0 and not entry["lost"]}))
	return out


func _item_row(entry: Dictionary, extra: Dictionary) -> Dictionary:
	var item := data.item_def(str(entry["item"]))
	var row := {
		"uid": int(entry["uid"]),
		"item": str(entry["item"]),
		"name": str(item.get("name", "")),
		"kind": str(item.get("kind", "")),
		"category": str(data.item_categories.get(str(item.get("category", "")), "")),
		"description": str(item.get("description", "")),
	}
	row.merge(extra)
	return row
## An applicant waiting at the front desk. Until they have been seen, only
## their name, and the class whose kit they carry.
func applicant_view(applicant: Adventurer) -> Dictionary:
	var conversation: Conversation = conversations[sign_up_key(applicant.id)]
	var out := {
		"id": applicant.id,
		"name": applicant.name,
		"looks_like": applicant.class_claimed,
		"seen": conversation.started,
	}
	if conversation.started:
		out["mood"] = _mood(conversation)
	return out


## The sign-up form as the clerk has filled it in. Once the applicant has
## given their pitch it shows who they say they are.
func sign_up_form_view(applicant: Adventurer) -> Dictionary:
	var out := {
		"id": applicant.id,
		"name": applicant.name,
		"open": applicant.form_open,
		"class": applicant.form_class,
		"rating": data.rank_letter(applicant.form_rating) if applicant.form_rating > 0 else "",
		"notes": applicant.form_notes.duplicate(),
		"complete": not applicant.form_class.is_empty() and applicant.form_rating > 0,
		"classes": data.class_names(),
	}
	if applicant.form_open:
		out.merge({
			"people": applicant.people,
			"age": applicant.age,
			"claimed_class": applicant.class_claimed,
			"claimed_rank": data.rank_letter(applicant.claimed_rank),
		})
	if applicant.tested:
		out["tested_rank"] = data.rank_letter(applicant.true_rank)
	return out


## What a conversation shows: who said what, and what the player may say
## next. Holds no patience number. Empty if there is no such conversation.
func conversation_view(key: String) -> Dictionary:
	var conversation: Conversation = conversations.get(key)
	if conversation == null:
		return {}
	var ctx := _context_for(key)
	var choices: Array[Dictionary] = []
	if ctx != null:
		choices = conversation.choices(ctx)
	var out := {
		"key": key,
		"player": conversation.graph.player,
		"transcript": conversation.transcript.duplicate(true),
		"choices": choices,
		"ended": conversation.ended or ctx == null,
		"end_reason": conversation.end_reason,
		"mood": _mood(conversation),
	}
	if key.begins_with("intake:"):
		out["form"] = form_view(quests[key.trim_prefix("intake:")])
	elif key.begins_with("sign_up:"):
		out["form"] = sign_up_form_view(find_adventurer(key.trim_prefix("sign_up:")))
	return out


## A client waiting at the front desk. Until they have been seen, only who they are.
func client_view(quest: Quest) -> Dictionary:
	var conversation: Conversation = conversations[intake_key(quest.id)]
	var out := {
		"id": quest.id,
		"client_name": quest.client_name,
		"client_about": quest.client_about,
		"seen": conversation.started,
	}
	if conversation.started:
		out["title"] = quest.title
		out["mood"] = _mood(conversation)
	return out


## The posting form as the clerk has filled it in. Once the client has given
## their pitch it shows the basics they gave. The offer shows once the fee is
## being talked about.
func form_view(quest: Quest) -> Dictionary:
	var out := {
		"id": quest.id,
		"client_name": quest.client_name,
		"client_about": quest.client_about,
		"open": quest.form_open,
		"rating": data.rank_letter(quest.player_rating) if quest.player_rating > 0 else "",
		"party_size": quest.recommended_party_size,
		"fee_open": quest.fee_open,
		"agreed_reward": quest.agreed_reward,
		"rating_locked": quest.agreed_reward > 0,
		"notes": quest.notes.duplicate(),
		"complete": quest.player_rating > 0 and quest.recommended_party_size > 0 and quest.agreed_reward > 0,
	}
	if quest.form_open:
		var deadline: Variant = null
		if quest.has_deadline():
			deadline = quest.deadline_day()
		var tag_labels: Array[String] = []
		for tag: String in quest.visible_tags:
			tag_labels.append(data.tag_label(tag))
		out.merge({
			"title": quest.title,
			"client_text": quest.client_text,
			"claimed_rank": data.rank_letter(quest.claimed_rank),
			"visible_tags": tag_labels,
			"distance_days": quest.distance_days,
			"work_days": quest.work_days,
			"deadline_day": deadline,
			"trip_days": Outcome.expected_return_day(0, quest.distance_days, quest.work_days),
		})
	if quest.fee_open and quest.agreed_reward == 0:
		out["offer"] = Interview.new(data, quest, conversations[intake_key(quest.id)]).offer()
	return out



## What a slip shows. The true rank and hidden hazards appear only after a debrief.
func quest_view(quest: Quest) -> Dictionary:
	var deadline: Variant = null
	if quest.has_deadline():
		deadline = quest.deadline_day()
	var tag_labels: Array[String] = []
	for tag: String in quest.visible_tags:
		tag_labels.append(data.tag_label(tag))
	var out := {
		"id": quest.id,
		"title": quest.title,
		"client_text": quest.client_text,
		"claimed_rank": data.rank_letter(quest.claimed_rank),
		"visible_tags": tag_labels,
		"client_name": quest.client_name,
		"recommended_party_size": quest.recommended_party_size,
		"distance_days": quest.distance_days,
		"work_days": quest.work_days,
		"reward": quest.agreed_reward,
		"notes": quest.notes.duplicate(),
		"deadline_day": deadline,
		"rating": data.rank_letter(quest.player_rating) if quest.player_rating > 0 else "",
		"attempts": quest.attempts,
		# The trip the slip describes: there, the work, and back.
		"trip_days": Outcome.expected_return_day(0, quest.distance_days, quest.work_days),
	}
	if quest.debriefed:
		out["true_rank"] = data.rank_letter(quest.true_rank)
		out["true_party_size"] = quest.party_size
		var hazard_labels: Array[String] = []
		for hazard: String in quest.hidden_hazards:
			hazard_labels.append(data.tag_label(hazard))
		out["hidden_hazards"] = hazard_labels
	return out


func week_summary(week_number: int) -> Dictionary:
	return weeks[clampi(week_number, 1, weeks.size()) - 1].to_dict(tuning.get_int("quota.completed_per_week"))


## One month's figures: its weeks, their totals, and how well the quests
## debriefed that month were rated. month 0 means the current month.
func month_summary(month: int = 0) -> Dictionary:
	if month <= 0:
		month = calendar.month()
	var quota := tuning.get_int("quota.completed_per_week")
	var week_dicts: Array[Dictionary] = []
	var weeks_met := 0
	var totals := _zero_totals()
	for week: WeekStats in weeks:
		if week.month != month:
			continue
		var summary := week.to_dict(quota)
		week_dicts.append(summary)
		if summary["quota_met"]:
			weeks_met += 1
		_add_totals(totals, summary)
	var rated := 0
	var exact := 0
	var within_one := 0
	for quest: Quest in quests.values():
		if not quest.debriefed or quest.player_rating == 0:
			continue
		if calendar_month_of_day(quest.debriefed_day) != month:
			continue
		rated += 1
		var difference := absi(quest.player_rating - quest.true_rank)
		if difference == 0:
			exact += 1
		if difference <= 1:
			within_one += 1
	return {
		"month": month,
		"weeks": week_dicts,
		"weeks_quota_met": weeks_met,
		"totals": totals,
		"desk_budget": money.desk_budget,
		"purse": money.purse,
		"rating_accuracy": {
			"rated": rated,
			"exact": exact,
			"within_one": within_one,
			"percent_exact": SimMath.round_half_up(100.0 * exact / rated) if rated > 0 else 0,
		},
	}


## Every month so far, with the campaign's totals.
func campaign_summary() -> Dictionary:
	var months: Array[Dictionary] = []
	var totals := _zero_totals()
	var weeks_met := 0
	var week_count := 0
	for month: int in range(1, calendar.month() + 1):
		var summary := month_summary(month)
		months.append(summary)
		weeks_met += int(summary["weeks_quota_met"])
		week_count += (summary["weeks"] as Array).size()
		_add_totals(totals, summary["totals"])
	return {
		"months": months,
		"weeks_quota_met": weeks_met,
		"weeks": week_count,
		"totals": totals,
		"desk_budget": money.desk_budget,
		"purse": money.purse,
	}


func calendar_month_of_day(day: int) -> int:
	return floori(float(day - 1) / float(calendar.days_in_month)) + 1


static func _zero_totals() -> Dictionary:
	var totals := {}
	for key: String in Summary.TOTAL_KEYS:
		totals[key] = 0
	return totals


static func _add_totals(totals: Dictionary, figures: Dictionary) -> void:
	for key: String in Summary.TOTAL_KEYS:
		totals[key] += int(figures[key])


# --- Hidden values, for the F3 overlay and tests ---------------------------


func debug_view() -> Dictionary:
	var adventurer_rows: Array[Dictionary] = []
	for adventurer: Adventurer in adventurers:
		if adventurer.arrives_day > calendar.day:
			continue
		adventurer_rows.append({
			"id": adventurer.id,
			"name": adventurer.name,
			"true_rank": data.rank_letter(adventurer.true_rank),
			"claimed_rank": data.rank_letter(adventurer.claimed_rank),
			"class": adventurer.adventurer_class,
			"class_best": adventurer.class_best,
			"skills": adventurer.skills.duplicate(),
			"loyalty": adventurer.loyalty,
			"morale": adventurer.morale,
			"earned": adventurer.earned,
			"funds": adventurer.funds.duplicate(),
			"alive": adventurer.alive,
			"on_roster": adventurer.on_roster,
			"condition": adventurer.condition_name(),
			"heal_days_left": adventurer.heal_days_left,
			"place": ["in town", "away", "waiting for debrief", "applying", "left"][adventurer.place],
			"patience": (conversations[sign_up_key(adventurer.id)] as Conversation).patience
				if applicants.has(adventurer.id) else -1,
			"idle_days": adventurer.idle_days,
			"request": adventurer.request_kind(),
			"departed": adventurer.departed,
		})
	var party_rows: Array[Dictionary] = []
	for party: Party in parties:
		if party.state == Party.State.DEBRIEFED:
			continue
		party_rows.append({
			"id": party.id,
			"quest_title": _quest_title(party),
			"fit": party.fit.duplicate(true),
			"roll": party.roll,
			"margin": party.margin,
			"tier": str(party.tier["name"]),
			"returns": party.returns,
			"return_day": party.return_day,
			"expected_return_day": party.expected_return_day,
			"waiting_debrief": party.state == Party.State.WAITING_DEBRIEF,
			"marked_dead": party.marked_dead,
			"fates": party.fates.duplicate(true),
			"kind": party.kind,
			"kit": party.kit.duplicate(),
			"finding": party.finding.duplicate(true),
			"rescued_ids": party.rescued_ids.duplicate(),
		})
	var quest_rows: Array[Dictionary] = []
	for quest_id: String in intake + board:
		var quest: Quest = quests[quest_id]
		var hazard_labels: Array[String] = []
		for hazard: String in quest.hidden_hazards:
			hazard_labels.append(data.tag_label(hazard))
		quest_rows.append({
			"id": quest.id,
			"title": quest.title,
			"claimed_rank": data.rank_letter(quest.claimed_rank),
			"true_rank": data.rank_letter(quest.true_rank),
			"hidden_hazards": hazard_labels,
			"in_tray": intake.has(quest_id),
			"party_size": quest.party_size,
			"client": _client_debug(quest),
		})
	var trader_rows: Array[Dictionary] = []
	for trader: Market.Trader in traders:
		trader_rows.append({"name": trader.name, "standing": trader.standing, "visiting": trader.visiting})
	return {"seed": rng_seed, "adventurers": adventurer_rows, "parties": party_rows, "quests": quest_rows,
		"traders": trader_rows}


## The fit a party would have on a quest, carrying this kit, without dispatching it.
func debug_fit_preview(quest_id: String, member_ids: Array, kit_uids: Array = []) -> Dictionary:
	if not quests.has(quest_id):
		return {}
	var members: Array[Adventurer] = []
	for member_id: Variant in member_ids:
		var adventurer := find_adventurer(str(member_id))
		if adventurer != null:
			members.append(adventurer)
	var kit: Array[String] = []
	for uid: Variant in kit_uids:
		var entry := find_stored(int(uid))
		if not entry.is_empty():
			kit.append(str(entry["item"]))
	return Fit.breakdown(_fit_members(members), _fit_quest(quests[quest_id]), data, kit)


## The complete state, as plain data, for checking that two runs match.
func snapshot() -> Dictionary:
	var adventurer_rows: Array[Dictionary] = []
	for adventurer: Adventurer in adventurers:
		adventurer_rows.append(adventurer.snapshot())
	var quest_rows: Array[Dictionary] = []
	for quest: Quest in quests.values():
		quest_rows.append(quest.snapshot())
	var party_rows: Array[Dictionary] = []
	for party: Party in parties:
		party_rows.append(party.snapshot())
	var week_rows: Array[Dictionary] = []
	for week: WeekStats in weeks:
		week_rows.append(week.to_dict(tuning.get_int("quota.completed_per_week")))
	return {
		"day": calendar.day,
		"slots_left": calendar.slots_left,
		"desk_budget": money.desk_budget,
		"purse": money.purse,
		"campaign_over": campaign_over,
		"rng_state": str(rng.state),
		"adventurers": adventurer_rows,
		"quests": quest_rows,
		"quest_pool": quest_pool.duplicate(),
		"intake": intake.duplicate(),
		"applicants": applicants.duplicate(),
		"board": board.duplicate(),
		"parties": party_rows,
		"weeks": week_rows,
		"log": day_log.duplicate(),
		"notices": notices.duplicate(true),
		"conversations": _conversation_snapshots(),
		"armoury": armoury.duplicate(true),
		"traders": _trader_snapshots(),
		"next_uid": _next_uid,
		"last_trader": _last_trader_id,
	}


func _trader_snapshots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for trader: Market.Trader in traders:
		out.append(trader.snapshot())
	return out


# --- The morning -----------------------------------------------------------


func _run_morning() -> void:
	_arrive_parties()
	_heal_injuries()
	_settle_spirits()
	_tire_clients()
	_tire_applicants()
	_receive_slips()
	_receive_applicants()
	_expire_quests()
	_lapse_requests()
	_give_notice()
	_trader_visit()
	_adventurer_requests()


## Each morning, anyone in the hall who has had enough comes to the counter to
## hand in their papers: too low in morale and they quit adventuring, too low
## in loyalty and they leave for another guild. Unless you talk them round,
## they go at the end of the day.
func _give_notice() -> void:
	for adventurer: Adventurer in adventurers:
		if not adventurer.is_in_town() or adventurer.place != Adventurer.Place.IN_TOWN:
			continue
		if adventurer.request_kind() == "leaving":
			continue
		var reason := Spirits.leaving_reason(adventurer, tuning)
		if reason.is_empty():
			continue
		var draw := _talk_rng("notice:%s:%d" % [adventurer.id, calendar.day])
		adventurer.request = {"kind": "leaving", "day": calendar.day, "reason": reason,
			"text": _pick_line(draw, data.request_line_list("asks", reason))}
		_log("%s came to the counter. They want a word, and they look like they mean it." % adventurer.name)


## Each morning one tradesperson may come in, never the same one two days
## running. They bring a few of their goods and wait at the desk all day.
func _trader_visit() -> void:
	if traders.is_empty():
		return
	var draw := RandomNumberGenerator.new()
	draw.seed = ("%d|trader:%d" % [rng_seed, calendar.day]).hash()
	if draw.randi_range(1, 100) > tuning.get_int("trade.visit_chance_percent"):
		return
	var candidates: Array[Market.Trader] = []
	for trader: Market.Trader in traders:
		if trader.id != _last_trader_id or traders.size() == 1:
			candidates.append(trader)
	var trader: Market.Trader = candidates[draw.randi_range(0, candidates.size() - 1)]
	var def := data.trader_def(trader.id)
	_last_trader_id = trader.id
	trader.visiting = true
	trader.visit_day = calendar.day
	trader.bills = 0
	trader.stock.clear()
	for entry: Dictionary in def["sells"]:
		if trader.standing < int(entry.get("min_standing", 0)):
			continue
		for i: int in range(draw.randi_range(1, tuning.get_int("trade.stock_most_of_each"))):
			trader.stock.append({"uid": _new_uid(), "item": str(entry["item"])})
	var greetings: Array = (def["greetings"] as Dictionary).get(Market.attitude(trader.standing, tuning), [])
	trader.greeting = _pick_line(draw, greetings)
	_log("%s, the %s, came in to trade." % [trader.name, trader.trade])


## Each morning a few adventurers in the hall come to the counter: with a slip
## off the board they want to go on, asking for work, or, when their spirits
## are low, wanting to talk. Unanswered by the end of the day, they feel ignored.
func _adventurer_requests() -> void:
	var draw := RandomNumberGenerator.new()
	draw.seed = ("%d|requests:%d" % [rng_seed, calendar.day]).hash()
	var most := tuning.get_int("requests.most_per_day")
	var made := 0
	for adventurer: Adventurer in adventurers:
		if made >= most:
			break
		if not adventurer.is_available() or adventurer.has_request():
			continue
		var low := Reactions.morale_band(adventurer.morale, tuning) == "low"
		var chance := tuning.get_int("requests.low_morale_chance_percent") if low else tuning.get_int("requests.chance_percent")
		if draw.randi_range(1, 100) > chance:
			continue
		var request := {"day": calendar.day}
		if low:
			request["kind"] = "talk"
		elif not board.is_empty() and draw.randi_range(1, 100) <= tuning.get_int("requests.slip_percent"):
			var quest_id := Spirits.pick_slip(adventurer, board, quests, data, draw)
			request["kind"] = "slip"
			request["quest_id"] = quest_id
		else:
			var covered := Spirits.work_tags(adventurer)
			request["kind"] = "work"
			request["tag"] = covered[draw.randi_range(0, covered.size() - 1)] if not covered.is_empty() else ""
		request["text"] = _request_text(adventurer, request, draw)
		adventurer.request = request
		made += 1
		_log("%s came to the counter. %s" % [adventurer.name, _request_summary(adventurer)])


## At the end of the day: requests nobody answered sting, anyone who handed in
## their papers and was not talked round goes, tradespeople pack up, and
## anyone left idling in the hall grows restless.
func _close_the_desk() -> void:
	for adventurer: Adventurer in adventurers:
		if not adventurer.is_in_town():
			continue
		match adventurer.request_kind():
			"":
				pass
			"leaving":
				var draw := _talk_rng("leave:%s:%d" % [adventurer.id, calendar.day])
				_depart(adventurer, str(adventurer.request.get("reason", "quit")),
					_pick_line(draw, data.request_line_list("answers", "let_go")), true)
				adventurer.request = {}
				continue
			_:
				_react(adventurer, "request_ignored")
				_carried_log.append("%s waited at the counter all day and nobody answered them." % adventurer.name)
				adventurer.request = {}
		if adventurer.is_available() and adventurer.condition == Adventurer.Condition.HEALTHY:
			adventurer.idle_days += 1
			if adventurer.idle_days > tuning.get_int("requests.idle_after_days"):
				_react(adventurer, "idle")
	for trader: Market.Trader in traders:
		if not trader.visiting:
			continue
		if trader.bills == 0:
			trader.standing = clampi(trader.standing + tuning.get_int("trade.standing_left_waiting"), 0, 100)
			_carried_log.append("%s waited at the desk all day and left without a deal." % trader.name)
		_close_visit(trader)


## A slip request lapses quietly once its quest has left the board.
func _lapse_requests() -> void:
	for adventurer: Adventurer in adventurers:
		var kind := adventurer.request_kind()
		if (kind == "slip" or kind == "accepted") and not board.has(str(adventurer.request.get("quest_id", ""))):
			adventurer.request = {}


func _depart(adventurer: Adventurer, reason: String, line: String, overnight: bool = false) -> void:
	adventurer.on_roster = false
	adventurer.departed = reason
	adventurer.request = {}
	_current_week().departures += 1
	var words := "quit adventuring" if reason == "quit" else "left the guild"
	if overnight:
		_carried_log.append("%s %s last night." % [adventurer.name, words])
	else:
		_log("%s %s." % [adventurer.name, words])
	notices.append({"type": "departure", "name": adventurer.name, "reason": reason, "line": line})


func _arrive_parties() -> void:
	for party: Party in parties:
		if party.state != Party.State.AWAY or not party.returns or party.return_day > calendar.day:
			continue
		party.state = Party.State.WAITING_DEBRIEF
		var survivors := party.survivor_ids()
		for member_id: String in survivors:
			var adventurer := find_adventurer(member_id)
			adventurer.place = Adventurer.Place.WAITING_DEBRIEF
			adventurer.returned_day = calendar.day
			var fate: String = party.fates[member_id]
			if fate == Outcome.FATE_HURT:
				adventurer.injure(Adventurer.Condition.HURT, tuning)
			elif fate == Outcome.FATE_BADLY_HURT:
				adventurer.injure(Adventurer.Condition.BADLY_HURT, tuning)
		var names := _join_names(_names_of(survivors))
		for entry: Dictionary in armoury:
			if int(entry["lent"]) == party.id:
				entry["lent"] = 0
				entry["lost"] = false
		if party.marked_dead:
			var back_pay := tuning.get_int("overdue.back_pay")
			money.spend(back_pay)
			_current_week().spending += back_pay
			for member_id: String in survivors:
				find_adventurer(member_id).on_roster = true
			for adventurer: Adventurer in adventurers:
				if adventurer.on_roster and adventurer.alive:
					_react(adventurer, "comrade_back_from_dead")
			for member_id: String in survivors:
				_react(find_adventurer(member_id), "back_from_dead")
			notices.append({
				"type": "back_from_dead",
				"party_id": party.id,
				"quest_title": _quest_title(party),
				"names": _names_of(survivors),
				"back_pay": back_pay,
			})
			_log("%s walked into the hall, back from \"%s\". They had been marked dead. The desk paid %d copper in back pay." % [
				names, _quest_title(party), back_pay])
		elif party.is_search():
			_log("%s came back from going after the party on \"%s\", and wait in the hall to report." % [names, _quest_title(party)])
		else:
			_log("%s came back from \"%s\" and wait in the hall for a debrief." % [names, _quest_title(party)])


func _heal_injuries() -> void:
	for adventurer: Adventurer in adventurers:
		if not adventurer.is_in_town() or adventurer.returned_day == calendar.day:
			continue
		if adventurer.condition == Adventurer.Condition.HEALTHY:
			continue
		adventurer.heal_one_day()
		if adventurer.condition == Adventurer.Condition.HEALTHY:
			_log("%s has recovered." % adventurer.name)


func _receive_slips() -> void:
	var count := rng.randi_range(tuning.get_int("intake.min_slips_per_day"), tuning.get_int("intake.max_slips_per_day"))
	for i: int in range(count):
		if quest_pool.is_empty():
			return
		var index := rng.randi_range(0, quest_pool.size() - 1)
		var def_id := quest_pool[index]
		quest_pool.remove_at(index)
		var quest_id := Quest.instance_id(def_id, calendar.month())
		var quest := Quest.from_def(data.quest_def(def_id), data, calendar.day, quest_id)
		var key := intake_key(quest_id)
		Interview.draw_client(quest, data, "%d|quest:%s" % [rng_seed, quest_id])
		quests[quest_id] = quest
		conversations[key] = Conversation.new(data.dialogs["quest_intake"], key, "%d|%s" % [rng_seed, key], quest.client_patience)
		intake.append(quest_id)
		_log("%s, %s, came in and is waiting at the desk." % [quest.client_name, quest.client_about])


## Everyone due today walks in to sign up and waits at the desk. Their
## patience comes from their sheet or a generator of its own, never the
## simulation's rolls.
func _receive_applicants() -> void:
	for adventurer: Adventurer in adventurers:
		if adventurer.arrives_day != calendar.day or not adventurer.is_applying():
			continue
		var key := sign_up_key(adventurer.id)
		adventurer.applicant_patience = SignUp.draw_patience(adventurer, data, "%d|applicant:%s" % [rng_seed, adventurer.id])
		conversations[key] = Conversation.new(data.dialogs["sign_up"], key, "%d|%s" % [rng_seed, key], adventurer.applicant_patience)
		applicants.append(adventurer.id)
		_log("%s came in to sign up and is waiting at the desk." % adventurer.name)


## Each night, everyone waiting to sign up grows a little less patient.
## Anyone with none left goes away and does not come back.
func _tire_applicants() -> void:
	var loss := tuning.get_int("sign_up.overnight_patience_loss")
	for adventurer_id: String in applicants.duplicate():
		var conversation: Conversation = conversations[sign_up_key(adventurer_id)]
		conversation.spend_patience(loss)
		if conversation.patience > 0:
			continue
		var applicant := find_adventurer(adventurer_id)
		conversation.finish("walked_out")
		applicant.place = Adventurer.Place.LEFT
		applicants.erase(adventurer_id)
		_current_week().applicants_lost += 1
		_log("%s got tired of waiting to sign up and left town." % applicant.name)


## Each morning, everyone's spirits settle a little toward where they usually sit.
func _settle_spirits() -> void:
	var step := tuning.get_int("morale.daily_drift")
	for adventurer: Adventurer in adventurers:
		if adventurer.on_roster and adventurer.alive:
			Reactions.drift(adventurer, step)


func _expire_quests() -> void:
	for quest_id: String in intake + board:
		var quest: Quest = quests[quest_id]
		if not quest.is_past_deadline(calendar.day):
			continue
		if intake.has(quest_id):
			(conversations[intake_key(quest_id)] as Conversation).finish("expired")
		intake.erase(quest_id)
		board.erase(quest_id)
		quest.status = Quest.Status.EXPIRED
		_current_week().expired += 1
		_log("\"%s\" passed its deadline and expired." % quest.title)


## Each night, everyone still waiting at the desk grows a little less patient.
## Anyone with none left goes home and does not come back.
func _tire_clients() -> void:
	var loss := tuning.get_int("interview.overnight_patience_loss")
	for quest_id: String in intake.duplicate():
		var conversation: Conversation = conversations[intake_key(quest_id)]
		conversation.spend_patience(loss)
		if conversation.patience > 0:
			continue
		var quest: Quest = quests[quest_id]
		conversation.finish("walked_out")
		quest.status = Quest.Status.WALKED_OUT
		intake.erase(quest_id)
		_current_week().walked_out += 1
		_log("%s got tired of waiting and went home. \"%s\" will not be posted." % [quest.client_name, quest.title])



## At the end of each day, every party more than the allowed days overdue and
## not marked missing draws a complaint.
func _count_complaints() -> void:
	var limit := tuning.get_int("overdue.complaint_after_days")
	for party: Party in parties:
		if not party.in_tracking_book() or party.marked_missing or party.searched:
			continue
		var overdue := party.days_overdue(calendar.day)
		if overdue > limit:
			_current_week().complaints += 1
			_carried_log.append("Overnight, a family complained that the party sent to \"%s\" is %d days overdue." % [
				_quest_title(party), overdue])


## The first morning of a new month: every quest not in play can come in
## again, and everyone has their stories to tell afresh.
func _start_month() -> void:
	_refill_quest_pool()
	for adventurer: Adventurer in adventurers:
		adventurer.heard_hints.clear()
		adventurer.persuaded = false
	_log("Month %d begins." % calendar.month())


## Puts every quest back in the pool, except those at the desk, on the board, or away.
func _refill_quest_pool() -> void:
	var in_play: Dictionary = {}
	for quest: Quest in quests.values():
		if quest.status == Quest.Status.IN_TRAY or quest.status == Quest.Status.POSTED or quest.status == Quest.Status.AWAY:
			in_play[quest.def_id] = true
	quest_pool.clear()
	for def: Dictionary in data.quests:
		var def_id := str(def["id"])
		if not in_play.has(def_id):
			quest_pool.append(def_id)


## Adds the week's figures sheet the first time the calendar reaches it.
func _ensure_week() -> void:
	while weeks.size() < calendar.week():
		var number := weeks.size() + 1
		weeks.append(WeekStats.new(number, calendar.month_of_week(number), (number - 1) % calendar.weeks_in_month() + 1))


# --- Helpers -----------------------------------------------------------------


## The context that runs a conversation, or null if its subject has gone.
func _context_for(key: String) -> Object:
	var conversation: Conversation = conversations.get(key)
	if conversation == null:
		return null
	if key.begins_with("adventurer:"):
		var adventurer := find_adventurer(key.trim_prefix("adventurer:"))
		if adventurer == null or not adventurer.is_in_town():
			return null
		return _chat_context(adventurer, conversation)
	if key.begins_with("intake:"):
		var quest: Quest = quests.get(key.trim_prefix("intake:"))
		if quest == null:
			return null
		return Interview.new(data, quest, conversation)
	if key.begins_with("sign_up:"):
		var applicant := find_adventurer(key.trim_prefix("sign_up:"))
		if applicant == null:
			return null
		return _sign_up_context(applicant, key)
	return null


func _sign_up_context(applicant: Adventurer, key: String) -> SignUp:
	return SignUp.new(data, applicant, conversations[key])


## After anything said at the desk: if the applicant has walked out or been
## turned away, they leave for good.
func _settle_sign_up(applicant: Adventurer) -> void:
	var conversation: Conversation = conversations[sign_up_key(applicant.id)]
	if not conversation.ended or not applicants.has(applicant.id):
		return
	match conversation.end_reason:
		"walked_out":
			_log("%s lost heart and walked out without signing." % applicant.name)
		"turned_away":
			_log("Turned away %s." % applicant.name)
		_:
			return
	applicant.place = Adventurer.Place.LEFT
	applicants.erase(applicant.id)
	_current_week().applicants_lost += 1


## Something happened to an adventurer: their loyalty and morale move as
## their sheet says.
func _react(adventurer: Adventurer, event: String) -> void:
	Reactions.fire(adventurer, event, data.default_reactions)


## After anything said at the desk: if the client has walked out or been
## turned away, their quest leaves the desk for good.
func _settle_interview(quest: Quest) -> void:
	var conversation: Conversation = conversations[intake_key(quest.id)]
	if not conversation.ended or not intake.has(quest.id):
		return
	match conversation.end_reason:
		"walked_out":
			quest.status = Quest.Status.WALKED_OUT
			intake.erase(quest.id)
			_current_week().walked_out += 1
			_log("%s lost patience and walked out. \"%s\" will not be posted." % [quest.client_name, quest.title])
		"turned_away":
			quest.status = Quest.Status.REJECTED
			intake.erase(quest.id)
			_log("Turned away %s and their \"%s\"." % [quest.client_name, quest.title])


func _mood(conversation: Conversation) -> String:
	return conversation.mood(tuning.get_int("interview.mood_restless_percent"), tuning.get_int("interview.mood_losing_percent"))


func _client_debug(quest: Quest) -> Dictionary:
	var conversation: Conversation = conversations.get(intake_key(quest.id))
	return {
		"patience": conversation.patience if conversation != null else 0,
		"patience_start": quest.client_patience,
		"ceiling_percent": quest.ceiling_percent,
		"offer_percent": quest.offer_percent,
		"rumour_tag": quest.belief_rumour_tag,
		"difficulty": quest.belief_difficulty,
		"party": quest.belief_party,
	}



func _chat_context(adventurer: Adventurer, chat: Conversation) -> AdventurerChat:
	return AdventurerChat.new(adventurer, data, chat)


func _conversation_snapshots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var keys := conversations.keys()
	keys.sort()
	for key: Variant in keys:
		out.append((conversations[key] as Conversation).snapshot())
	return out


func _resolve_party(quest: Quest, members: Array[Adventurer], kit: Array[String] = []) -> Party:
	var party := Party.new()
	party.id = _next_party_id
	_next_party_id += 1
	party.quest_id = quest.id
	for adventurer: Adventurer in members:
		party.member_ids.append(adventurer.id)
	party.kit = kit.duplicate()
	party.depart_day = calendar.day
	party.fit = Fit.breakdown(_fit_members(members), _fit_quest(quest), data, kit)
	party.roll = _next_roll()
	party.margin = Outcome.margin(int(party.fit["fit"]), party.roll)
	party.tier = Outcome.tier_for_margin(party.margin, tuning)
	party.work_days = Outcome.work_days(quest.work_days, party.tier, tuning)
	party.fates = Outcome.roll_harm(party.member_ids, party.tier, rng)
	party.soaked = Loot.apply_soak(party.fates, party.member_ids, Loot.soak(kit, data))

	# Anyone who comes home hurt, newly or from before, slows the return.
	var anyone_injured := false
	for adventurer: Adventurer in members:
		var fate: String = party.fates[adventurer.id]
		if fate == Outcome.FATE_DEAD:
			continue
		if fate != Outcome.FATE_NONE or adventurer.condition != Adventurer.Condition.HEALTHY:
			anyone_injured = true
	party.returns = bool(party.tier["returns"]) and not party.survivor_ids().is_empty()
	party.return_day = calendar.day + Outcome.days_away(
		quest.distance_days, party.work_days, anyone_injured, party.tier, tuning)
	party.expected_return_day = Outcome.expected_return_day(calendar.day, quest.distance_days, quest.work_days)
	return party


## Decides, now and in secret, what a news run or rescue finds and does. A
## rescue that gets through and reaches a party in trouble in time saves
## everyone who would have died: they come home with the rescue, badly hurt.
func _resolve_search(target: Party, kind: String, members: Array[Adventurer]) -> Party:
	var quest: Quest = quests[target.quest_id]
	var search := Party.new()
	search.id = _next_party_id
	_next_party_id += 1
	search.kind = kind
	search.target_party_id = target.id
	search.quest_id = target.quest_id
	for adventurer: Adventurer in members:
		search.member_ids.append(adventurer.id)
	search.depart_day = calendar.day
	var finding := Search.assess(target, quest.distance_days, calendar.day + quest.distance_days)
	var anyone_injured := false

	if kind == Party.KIND_NEWS:
		search.tier = {"id": Party.KIND_NEWS, "name": "News run", "completed": true, "returns": true, "late_days": 0}
		search.work_days = 0
		for adventurer: Adventurer in members:
			search.fates[adventurer.id] = Outcome.FATE_NONE
			if quest.true_rank >= adventurer.true_rank + tuning.get_int("search.news_risk_ranks") \
					and rng.randi_range(1, 100) <= tuning.get_int("search.news_hurt_percent"):
				search.fates[adventurer.id] = Outcome.FATE_HURT
				anyone_injured = true
			elif adventurer.condition != Adventurer.Condition.HEALTHY:
				anyone_injured = true
		search.returns = true
	else:
		search.fit = Fit.breakdown(_fit_members(members), _fit_quest(quest), data, [], tuning.get_float("search.rescue_fit_bonus"))
		search.roll = _next_roll()
		search.margin = Outcome.margin(int(search.fit["fit"]), search.roll)
		var tier := Outcome.tier_for_margin(search.margin, tuning)
		search.tier = tier.duplicate()
		search.work_days = tuning.get_int("search.rescue_work_days")
		search.fates = Outcome.roll_harm(search.member_ids, tier, rng)
		for adventurer: Adventurer in members:
			var fate: String = search.fates[adventurer.id]
			if fate == Outcome.FATE_DEAD:
				continue
			if fate != Outcome.FATE_NONE or adventurer.condition != Adventurer.Condition.HEALTHY:
				anyone_injured = true
		search.returns = bool(tier["returns"]) and not search.survivor_ids().is_empty()

	search.return_day = calendar.day + Outcome.days_away(quest.distance_days, search.work_days, anyone_injured, search.tier, tuning)
	search.expected_return_day = Outcome.expected_return_day(calendar.day, quest.distance_days, search.work_days)

	if kind == Party.KIND_RESCUE:
		var dead: Array = finding["dead_ids"]
		if not bool(search.tier["completed"]) or not search.returns:
			finding["rescue"] = "failed"
		elif Search.in_time(target, finding, tuning.get_int("search.rescue_window_days")):
			finding["rescue"] = "saved"
			var saved: Array[String] = []
			saved.assign(dead)
			finding["saved_ids"] = saved
			for member_id: String in saved:
				target.fates[member_id] = Outcome.FATE_BADLY_HURT
				find_adventurer(member_id).alive = true
			target.rescued_ids = saved
			target.returns = true
			target.return_day = search.return_day
		elif not dead.is_empty() and finding["seen"] != Search.SEEN_GONE_HOME:
			finding["rescue"] = "too_late"
		else:
			finding["rescue"] = "not_needed"
	search.finding = finding
	return search


func _fit_members(members: Array[Adventurer]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for adventurer: Adventurer in members:
		out.append({
			"skills": adventurer.skills,
			"rank": adventurer.true_rank,
			"hurt": adventurer.condition == Adventurer.Condition.HURT,
			"misfiled": adventurer.is_misfiled(),
			"morale": adventurer.morale,
		})
	return out


func _fit_quest(quest: Quest) -> Dictionary:
	return {
		"true_rank": quest.true_rank,
		"party_size": quest.party_size,
		"visible_tags": quest.visible_tags,
		"hidden_hazards": quest.hidden_hazards,
	}


func _next_roll() -> int:
	if not forced_rolls.is_empty():
		return forced_rolls.pop_front()
	return rng.randi_range(tuning.get_int("roll.min"), tuning.get_int("roll.max"))


func _stamp(action_name: String) -> bool:
	return calendar.spend(tuning.get_int("slot_costs." + action_name))


func _current_week() -> WeekStats:
	return weeks[clampi(calendar.week(), 1, weeks.size()) - 1]


func _quest_title(party: Party) -> String:
	return (quests[party.quest_id] as Quest).title


func _names_of(ids: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for member_id: String in ids:
		var adventurer := find_adventurer(member_id)
		out.append(adventurer.name if adventurer != null else member_id)
	return out


func _join_names(names: Array[String]) -> String:
	if names.is_empty():
		return "Nobody"
	if names.size() == 1:
		return names[0]
	return "%s and %s" % [", ".join(PackedStringArray(names.slice(0, names.size() - 1))), names[names.size() - 1]]


## After a quest's debrief, beyond what _pay_and_react covers: being searched
## for, and being rescued.
func _spirits_after_quest(party: Party, survivors: Array[Adventurer]) -> void:
	for adventurer: Adventurer in survivors:
		if party.searched:
			_react(adventurer, "searched_for")
		if party.rescued_ids.has(adventurer.id):
			_react(adventurer, "rescued")


## Hands the kit out: gear is marked as lent to the party, consumables leave the armoury.
func _hand_out_kit(party: Party, uids: Array[int]) -> void:
	for uid: int in uids:
		var index := _stored_index(uid)
		var entry: Dictionary = armoury[index]
		if str(data.item_def(str(entry["item"]))["kind"]) == "gear":
			entry["lent"] = party.id
			party.gear_uids.append(uid)
		else:
			armoury.remove_at(index)


## Checks that every id is an adventurer free to go, and the party's size.
## Returns {"members": Array[Adventurer]} or {"error": String}.
func _check_members(ids: Array[String], min_size: int, max_size: int) -> Dictionary:
	if ids.size() < min_size or ids.size() > max_size:
		if min_size == max_size:
			return {"error": "Send %d adventurer%s." % [min_size, "" if min_size == 1 else "s"]}
		return {"error": "A party needs %d to %d adventurers." % [min_size, max_size]}
	var members: Array[Adventurer] = []
	for member_id: String in ids:
		var adventurer := find_adventurer(member_id)
		if adventurer == null or not adventurer.is_available():
			return {"error": "%s is not available." % (adventurer.name if adventurer != null else member_id)}
		members.append(adventurer)
	return {"members": members}


func _unique_ids(values: Array) -> Array[String]:
	var out: Array[String] = []
	for value: Variant in values:
		if not out.has(str(value)):
			out.append(str(value))
	return out


func _unique_uids(values: Array) -> Array[int]:
	var out: Array[int] = []
	for value: Variant in values:
		if not out.has(int(value)):
			out.append(int(value))
	return out


func _new_uid() -> int:
	_next_uid += 1
	return _next_uid - 1


## Puts a new item in the armoury.
func _store(item_id: String) -> void:
	armoury.append({"uid": _new_uid(), "item": item_id, "lent": 0, "lost": false})


## An armoury entry by uid, or an empty Dictionary.
func find_stored(uid: int) -> Dictionary:
	var index := _stored_index(uid)
	return armoury[index] if index >= 0 else {}


func _stored_index(uid: int) -> int:
	for i: int in range(armoury.size()):
		if int(armoury[i]["uid"]) == uid:
			return i
	return -1


func find_trader(trader_id: String) -> Market.Trader:
	for trader: Market.Trader in traders:
		if trader.id == trader_id:
			return trader
	return null


func _stock_index(trader: Market.Trader, uid: int) -> int:
	for i: int in range(trader.stock.size()):
		if int(trader.stock[i]["uid"]) == uid:
			return i
	return -1


func _close_visit(trader: Market.Trader) -> void:
	trader.visiting = false
	trader.stock.clear()
	trader.greeting = ""


## "a silvered blade and two healing draughts", in plain words.
func _item_list(item_ids: Array) -> String:
	var counts := {}
	var order: Array[String] = []
	for item_id: Variant in item_ids:
		var key := str(item_id)
		if not counts.has(key):
			counts[key] = 0
			order.append(key)
		counts[key] += 1
	var parts: Array[String] = []
	for key: String in order:
		var name := data.item_name(key).to_lower()
		parts.append(name if counts[key] == 1 else "%s (%d)" % [name, counts[key]])
	return _join_names(parts)


## A generator for something said, seeded from the month and what it is about,
## so talking never moves the rolls that decide outcomes.
func _talk_rng(about: String) -> RandomNumberGenerator:
	var out := RandomNumberGenerator.new()
	out.seed = ("%d|%s" % [rng_seed, about]).hash()
	return out


func _pick_line(talk_rng: RandomNumberGenerator, lines: Array) -> String:
	if lines.is_empty():
		return ""
	return str(lines[talk_rng.randi_range(0, lines.size() - 1)])


## What an adventurer says when they come to the counter, with the blanks filled.
func _request_text(adventurer: Adventurer, request: Dictionary, talk_rng: RandomNumberGenerator) -> String:
	var text := _pick_line(talk_rng, data.request_line_list("asks", str(request["kind"])))
	var quest_id := str(request.get("quest_id", ""))
	if quests.has(quest_id):
		var quest: Quest = quests[quest_id]
		text = text.replace("{quest}", quest.title).replace("{rating}", data.rank_letter(quest.player_rating))
	text = text.replace("{tag}", data.tag_label(str(request.get("tag", ""))).to_lower())
	return text.replace("{rank}", data.rank_letter(adventurer.claimed_rank))


## A short note of what someone at the counter wants, for the log and the desk.
func _request_summary(adventurer: Adventurer) -> String:
	match adventurer.request_kind():
		"slip":
			return "They want to go on \"%s\"." % _quest_title_by_id(str(adventurer.request["quest_id"]))
		"work":
			return "They are after %s work." % data.tag_label(str(adventurer.request["tag"])).to_lower()
		"accepted":
			return "They have said yes to \"%s\"." % _quest_title_by_id(str(adventurer.request["quest_id"]))
		"talk":
			return "They want to talk."
		"leaving":
			return "They are handing in their papers."
	return ""


func _quest_title_by_id(quest_id: String) -> String:
	return (quests[quest_id] as Quest).title if quests.has(quest_id) else quest_id


## Adventurer id -> name, for every adventurer.
func _name_map() -> Dictionary:
	var out := {}
	for adventurer: Adventurer in adventurers:
		out[adventurer.id] = adventurer.name
	return out


func _log(text: String) -> void:
	day_log.append(text)


func _record(action_name: String, args: Array) -> void:
	action_log.append({"action": action_name, "args": args.duplicate(true)})


func _refuse(message: String) -> Dictionary:
	return {"ok": false, "error": message}


func _done(extra: Dictionary = {}) -> Dictionary:
	var out := {"ok": true}
	out.merge(extra)
	return out
