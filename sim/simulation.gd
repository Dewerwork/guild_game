class_name Simulation
extends RefCounted
## The prototype's whole state and rules. Plain GDScript: no nodes, scenes, or UI.
##
## Every player action is a method here and returns a Dictionary: {"ok": true}
## plus any results, or {"ok": false, "error": String} if it was refused.
## All randomness comes from one seeded generator, so the same seed and the
## same actions always give the same campaign.
##
## The screen must read only view(), adventurer_view(), conversation_view()
## and recall(), which never hold a hidden value. debug_view() holds
## everything, for the F3 overlay and tests.

const NO_SLOTS := "No time slots left today."
const CAMPAIGN_OVER := "The campaign is over."

## The actions apply_action() will replay.
const ACTIONS: Array[String] = [
	"see_client", "set_form", "post_quest", "reject_quest", "dispatch", "debrief", "rank_test",
	"mark_missing", "mark_dead", "end_day", "talk", "choose", "ask", "overhear", "set_notes",
	"see_applicant", "set_sign_up", "sign_up", "turn_away_applicant", "set_file",
	"buy_loot", "trade", "send_trader_away", "send_search",
	"pick_loot", "haggle_strike", "end_debrief", "set_bill",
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
## Ids of adventurers at the desk today asking for work, first to ask first.
var requests: Array[String] = []
## Adventurer id -> the quest id they asked for today, or "".
var request_quests: Dictionary = {}
## Ids of adventurers at the desk for a word about their story, first to ask first.
var stories: Array[String] = []
## Every death the desk has learned of: {"day", "id"}.
var deaths_seen: Array[Dictionary] = []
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
## front desk, "sign_up:<id>" for each applicant, "request:<id>" for each
## adventurer asking for work, "story:<id>" for a story beat waiting for an
## answer, "adventurer:<id>" for chats in the hall.
var conversations: Dictionary = {}
## Every action called, in order, for replaying.
var action_log: Array[Dictionary] = []
## The guild's stores: [{"uid": int, "item": String, "lent": party id or 0, "lost": bool}].
## Gear lent out comes back with its party; gear with a party marked dead is
## lost until they walk back in.
var armoury: Array[Dictionary] = []
## Every tradesperson, visiting or not. Their standing lasts all month.
var traders: Array[Market.Trader] = []
## Chemistry.pair_key -> quests the pair has completed together.
var quests_together: Dictionary = {}
## Everything that has happened, as it really happened. See EventLog.
var events := EventLog.new()
## Everything the clerk has seen, been told, or written down. See ClerkKnowledge.
var knowledge := ClerkKnowledge.new()
## What each pair of people are to each other, and what moves their feelings. See Relations.
var relations := Relations.new()
## Today in the hall (see HallLife): who sits at each table, who stands, and
## what passed between each pair at a table.
var hall_tables: Array = []
var hall_standing: Array = []
var hall_exchanges: Array[Dictionary] = []
## What two people say when overheard. See ExchangeBank.
var exchange_bank: ExchangeBank
## Exchanges the clerk has read, by overheard_key(): {"day", "index", "a", "b",
## "interaction", "lines", "event", "exchange_id"}. They stay readable.
var overheard: Dictionary = {}
## Exchange id -> the day the clerk last read it, for the 7-day rule.
var heard_exchanges: Dictionary = {}
## "asker>other" -> the day the clerk last asked them to patch things up.
var mediated_on: Dictionary = {}
## Adventurer id -> why they are at the desk: "work", "with", "not_with" or "farewell".
var request_kinds: Dictionary = {}
## Adventurer id -> the person a with or not_with request names.
var request_people: Dictionary = {}
## Adventurer id -> {"reason", "follows"} for someone who comes to say goodbye
## next morning (Farewell), and then for the farewell at the desk.
var farewells_pending: Dictionary = {}
var farewell_reasons: Dictionary = {}
## Adventurer id -> {"day", "reason", "tag", "person"}: the last refusal the
## clerk saw on the dispatch form. What the clerk saw, so a promise can follow it.
var refusals_seen: Dictionary = {}
## Every line anyone may say in a chat. See LineBank.
var line_bank: LineBank
## Conversation key -> the last lines chosen in it, with why, for the F3
## overlay. Not part of the game's state.
var talk_traces: Dictionary = {}
## Every line said in a chat in the hall, for the line report in
## tools/play_month.gd: {"day", "speaker", "kind", "topic", "line", "variant",
## "source"}. Not part of the game's state.
var line_log: Array[Dictionary] = []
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
	line_bank = LineBank.new(data)
	exchange_bank = ExchangeBank.new(data)
	for def: Dictionary in data.adventurers:
		adventurers.append(Adventurer.from_def(def, data))
	for adventurer: Adventurer in adventurers:
		if adventurer.on_roster:
			_ensure_relations(adventurer)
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
	_ensure_relations(applicant)
	_current_week().signed += 1
	_react(applicant, "signed")
	_write_event("signed_on", 2, {applicant.id: "signed", EventLog.CLERK: "signed_them"},
		{"class": applicant.adventurer_class, "rank": data.rank_letter(applicant.rank_on_file)})
	if applicant.form_class != applicant.class_claimed:
		_react(applicant, "filed_other_class")
		_write_filed(applicant, "class", applicant.form_class, applicant.rating_explained)
	if applicant.form_rating < applicant.claimed_rank:
		_react(applicant, "rating_explained" if applicant.rating_explained else "rated_below_claim")
		_write_filed(applicant, "rank", data.rank_letter(applicant.form_rating), applicant.rating_explained)
	elif applicant.form_rating > applicant.claimed_rank:
		_react(applicant, "rated_above_claim")
		_write_filed(applicant, "rank", data.rank_letter(applicant.form_rating), false)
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


## Changes what is on someone's file. Free. field "class" re-files them in
## another class; field "rank" re-rates them. They react only when the file
## crosses what they claimed: filed away from their own class, or rated to
## the other side of their claim.
func set_file(adventurer_id: String, field: String, value: Variant) -> Dictionary:
	_record("set_file", [adventurer_id, field, value])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.on_roster or not adventurer.alive:
		return _refuse("Only someone on the roster has a file to change.")
	match field:
		"class":
			var cls := str(value)
			if not data.classes.has(cls):
				return _refuse("The guild has no class called %s." % cls)
			if cls == adventurer.adventurer_class:
				return _done()
			var was_their_own := adventurer.adventurer_class == adventurer.class_claimed
			adventurer.adventurer_class = cls
			if was_their_own and cls != adventurer.class_claimed:
				_react(adventurer, "filed_other_class")
			_write_filed(adventurer, "class", cls, false)
			_log("Re-filed %s as %s %s." % [adventurer.name, SignUp._article_for_word(cls), cls])
		"rank":
			var letter := str(value)
			if not data.ranks.has(letter):
				return _refuse("Rate them from %s to %s." % [data.ranks[0], data.ranks[data.ranks.size() - 1]])
			var rating := data.rank_value(letter)
			if rating == adventurer.rank_on_file:
				return _done()
			var before := signi(adventurer.rank_on_file - adventurer.claimed_rank)
			var after := signi(rating - adventurer.claimed_rank)
			adventurer.rank_on_file = rating
			if after != before and after < 0:
				_react(adventurer, "rated_below_claim")
			elif after != before and after > 0:
				_react(adventurer, "rated_above_claim")
			_write_filed(adventurer, "rank", letter, false)
			_log("Re-rated %s at %s on file." % [adventurer.name, letter])
		_:
			return _refuse("The file has no %s." % field)
	return _done({"adventurer": adventurer_view(adventurer)})


## Sends a party out on a posted quest. Stamped. The outcome is decided now
## and stays hidden until the debrief. Anyone who will not go says why, for
## free, and nobody is sent.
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
	var quest: Quest = quests[quest_id]
	for adventurer: Adventurer in members:
		var refusal := _refusal(adventurer, quest, members)
		if not refusal.is_empty():
			_log("%s would not go on \"%s\"." % [adventurer.name, quest.title])
			refusals_seen[adventurer.id] = {"day": calendar.day, "reason": str(refusal["reason"]), "tag": str(refusal.get("tag", "")),
				"person": str(refusal.get("person", ""))}
			return _done_refused("%s won't go: “%s”" % [adventurer.name, refusal["line"]],
				{"refused_by": adventurer.id, "reason": str(refusal["reason"]), "person": str(refusal.get("person", ""))})
	if not _stamp("dispatch"):
		return _refuse(NO_SLOTS)

	var party := _resolve_party(quest, members, kit_items)
	parties.append(party)
	_hand_out_kit(party, uids)
	_write_sent_out(party, quest, members)
	_check_promises(members, quest)
	for adventurer: Adventurer in members:
		adventurer.place = Adventurer.Place.AWAY
		adventurer.away_since = calendar.day
		if party.fates[adventurer.id] == Outcome.FATE_DEAD:
			adventurer.alive = false
		for tag: String in adventurer.dreads:
			if quest.visible_tags.has(tag):
				_react(adventurer, "dispatched_on_dread")
		for other: Adventurer in members:
			if other != adventurer:
				_react(adventurer, "paired_with:" + other.id)
		# Going out with someone dear is a comfort; being sent apart from a partner is not.
		if _dear_among(adventurer, members) != null:
			_react(adventurer, "sent_with_dear")
		elif _parted_from_partner(adventurer, members):
			_react(adventurer, "split_up")
		if not uids.is_empty():
			_react(adventurer, "given_kit")
	quest.status = Quest.Status.AWAY
	quest.attempts += 1
	board.erase(quest_id)
	_log("Sent %s to \"%s\"%s. Expected back on day %d." % [
		_join_names(_names_of(ids)), quest.title,
		" with %s" % _item_list(kit_items) if not kit_items.is_empty() else "", party.expected_return_day])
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
		var payment := Money.client_payment(quest.agreed_reward, {"pay_multiplier": _pay_multiplier(party)})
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
				deaths_seen.append({"day": calendar.day, "id": adventurer.id})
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
	var first_for: Array[String] = []
	for adventurer: Adventurer in survivors:
		if outcome["result"] == "completed" and adventurer.completed_quests == 0:
			first_for.append(adventurer.id)
	# How each of them did is judged before they learn from it.
	DebriefTalk.assess(party, quest, survivors, data)
	# Whether they would own up to a hidden hazard when asked: the most honest
	# of them answers (see DebriefTalk).
	var reported := DebriefTalk.is_honest(DebriefTalk.most(survivors, "honesty", tuning), tuning)
	_pay_and_react(party, quest, outcome)
	_spirits_after_quest(party, survivors)
	_write_trip_events(party, quest, {
		"kind": Party.KIND_QUEST,
		"result": str(outcome["result"]),
		"completed": outcome["result"] == "completed",
		"share": int(outcome.get("share", 0)),
		"short_pay": outcome["result"] == "completed" and _pay_multiplier(party) < 1.0,
		"guild_fee": int(outcome["guild_fee"]),
		"first_for": first_for,
		"hazards_reported": reported,
	})
	_remember_debrief(party, quest, outcome["result"] == "completed")
	var voices := _party_voices(party, completed)
	voices.append_array(_grow(party, quest, completed))

	var lead := DebriefTalk.most(survivors, "sociability", tuning)
	var seller := DebriefTalk.most(survivors, "ambition", tuning)
	party.lead_id = lead.id if lead != null else ""
	party.seller_id = seller.id if seller != null else ""
	if not party.quest_settled:
		party.loot = Loot.roll(quest, party.tier, survivors.size(), data, "%d|loot:%d" % [rng_seed, party.id])
	party.loot_wear = Loot.roll_wear(party.loot.size(), tuning, "%d|wear:%d" % [rng_seed, party.id])
	party.loot_said = DebriefTalk.claimed_wear(party.loot_wear, seller, tuning)
	party.loot_picks.assign(range(party.loot.size()))
	party.loot_price = DebriefTalk.asking(party, party.loot_picks, seller, data)
	party.loot_day = calendar.day

	party.state = Party.State.DEBRIEFED
	party.report = Debrief.build(quest, party, outcome, data, voices)
	var key := debrief_key(party.id)
	var minutes_talk := Conversation.new(data.dialogs["debrief"], key, "%d|debrief:%d|talk" % [rng_seed, party.id])
	conversations[key] = minutes_talk
	minutes_talk.start(_debrief_context(party, minutes_talk))
	party.report["text"] = Debrief.minutes(minutes_talk.transcript)
	_log("Debriefed the party back from \"%s\": %s." % [quest.title, str(party.tier["name"]).to_lower()])
	return _done({"report": party.report.duplicate(true), "conversation": conversation_view(key)})


## Ticks which of a debriefed party's loot the clerk wants. Free. Only until
## they have named their price for it. picks are indices into their loot.
func pick_loot(party_id: int, picks: Array) -> Dictionary:
	var chosen: Array[int] = []
	for index: Variant in picks:
		if not chosen.has(int(index)):
			chosen.append(int(index))
	chosen.sort()
	_record("pick_loot", [party_id, chosen.duplicate()])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var party := find_party(party_id)
	if party == null or party.state != Party.State.DEBRIEFED or party.loot.is_empty():
		return _refuse("That party has nothing to sell.")
	if not _loot_on_offer(party):
		return _refuse("They sold it elsewhere.")
	if party.bargain != null:
		return _refuse("They have already named their price.")
	for index: int in chosen:
		if index < 0 or index >= party.loot.size():
			return _refuse("No such thing to pick.")
	party.loot_picks = chosen
	party.loot_price = DebriefTalk.asking(party, chosen, find_adventurer(party.seller_id), data)
	return _done({"asking": party.loot_price, "conversation": conversation_view(debrief_key(party.id))})


## Stops the needle on the haggle's bar, at `at` thousandths of the way along
## (0 to 1000). Free. key is the conversation the haggle belongs to:
## "debrief:<party id>" or "trade:<trader id>".
func haggle_strike(key: String, at: int) -> Dictionary:
	_record("haggle_strike", [key, at])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var bargain := _bargain_for(key)
	var conversation: Conversation = conversations.get(key)
	var ctx := _context_for(key)
	if bargain == null or not bargain.is_open() or conversation == null or not conversation.is_open() or ctx == null:
		return _refuse("There is no haggle under way.")
	if bargain.phase != Bargain.STRIKE:
		return _refuse("Make your case first.")
	var hit := bargain.strike(clampi(at, 0, Bargain.BAR), tuning)
	_after_strike(key)
	conversation.interject("struck", ctx)
	_settle_bargain(key)
	return _done({"hit": hit, "conversation": conversation_view(key)})


## Buys the loot a debriefed party has ticked for the guild, at the price
## haggled, or at their asking price if no price has been named. Free. The
## offer stands only while the debrief is open, on the day of the debrief.
func buy_loot(party_id: int) -> Dictionary:
	_record("buy_loot", [party_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var party := find_party(party_id)
	if party == null or party.state != Party.State.DEBRIEFED or party.loot.is_empty():
		return _refuse("That party has nothing to sell.")
	if party.loot_bought:
		return _refuse("You have already bought it.")
	if party.loot_declined:
		return _refuse("You turned it down.")
	if not _loot_on_offer(party):
		return _refuse("They sold it elsewhere.")
	if party.loot_picks.is_empty():
		return _refuse("Tick something to buy first.")
	var price := DebriefTalk.price_now(party, find_adventurer(party.seller_id), data)
	if not money.can_afford(price):
		return _refuse("The desk budget cannot cover it.")
	_buy_lot(party, price)
	var key := debrief_key(party.id)
	var ctx := _context_for(key)
	if ctx != null:
		(conversations[key] as Conversation).interject("sold", ctx)
	return _done({"spent": price, "conversation": conversation_view(key)})


## Ends a debrief: the party say goodbye and go to the tables. Free. Anything
## of theirs still unsold goes elsewhere.
func end_debrief(party_id: int) -> Dictionary:
	_record("end_debrief", [party_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var key := debrief_key(party_id)
	var conversation: Conversation = conversations.get(key)
	var ctx := _context_for(key)
	if conversation == null or not conversation.is_open() or ctx == null:
		return _refuse("That debrief is over.")
	conversation.interject("goodbye_aside", ctx)
	conversation.finish("filed")
	_settle_bargain(key)
	return _done({"conversation": conversation_view(key)})


## Pays for a party's ticked loot and puts it in the armoury, each piece in
## the state it is really in. Everyone who came back is glad of the sale; the
## seller minds a hard bargain.
func _buy_lot(party: Party, price: int) -> void:
	money.spend(price)
	var week := _current_week()
	week.spending += price
	week.purchases += price
	party.loot_bought = true
	party.loot_price = price
	var bought: Array[String] = []
	for index: int in party.loot_picks:
		_store(party.loot[index], party.loot_wear[index] if index < party.loot_wear.size() else "sound")
		bought.append(party.loot[index])
	if party.bargain != null and party.bargain.is_open():
		party.bargain.accept()
	for member_id: String in party.survivor_ids():
		_react(find_adventurer(member_id), "loot_bought")
	var seller := find_adventurer(party.seller_id)
	if seller != null and party.bargain != null \
			and party.bargain.terms >= tuning.get_int("bargain.hard_bargain_percent"):
		_react(seller, "loot_haggled_hard")
	_log("Bought %s from the party back from \"%s\" for %d copper." % [_item_list(bought), _quest_title(party), price])


## True while a debriefed party's loot can still be bought: on the day of the
## debrief, while the talk is open, and until it is bought or turned down.
func _loot_on_offer(party: Party) -> bool:
	if party.loot_day != calendar.day or not DebriefTalk.loot_open(party):
		return false
	var debrief_talk: Conversation = conversations.get(debrief_key(party.id))
	return debrief_talk != null and debrief_talk.is_open()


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
				deaths_seen.append({"day": calendar.day, "id": adventurer.id})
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
	_write_trip_events(party, quests[party.quest_id], {
		"kind": party.kind,
		"result": str(party.finding["rescue"]),
		"completed": false,
		"share": 0,
		"short_pay": false,
		"guild_fee": 0,
		"first_for": [],
		"hazards_reported": true,
	})
	if not saved.is_empty():
		var people := {}
		for saved_id: Variant in saved:
			people[str(saved_id)] = "rescued"
		for member_id: String in party.survivor_ids():
			people[member_id] = "rescuer"
		people[EventLog.CLERK] = "debriefed"
		_write_event("rescued", 4, people, {}, party.survivor_ids(), party.quest_id)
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
		var carriers: Array[Adventurer] = []
		for member_id: String in survivors:
			carriers.append(find_adventurer(member_id))
		var loot := 1.0 + (float(party.talents.get("loot_percent", 0)) + Attributes.loot_percent(carriers, tuning)) / 100.0
		share = floori(float(int(outcome["payment"]) - int(outcome["guild_fee"])) * loot / float(survivors.size()))
		outcome["share"] = share
		for i: int in range(survivors.size()):
			for j: int in range(i + 1, survivors.size()):
				var key := Chemistry.pair_key(survivors[i], survivors[j])
				quests_together[key] = int(quests_together.get(key, 0)) + 1
	var cushion := {"morale_cushion": int(party.talents.get("party_morale_cushion", 0))}
	for member_id: String in survivors:
		var adventurer := find_adventurer(member_id)
		if outcome["result"] == "completed":
			adventurer.earned += share
			var fund := adventurer.fund_def()
			if not fund.is_empty():
				var fund_id := str(fund.get("id", "fund"))
				var sent := floori(float(share) * float(adventurer.sends_home_percent()) / 100.0)
				adventurer.funds[fund_id] = int(adventurer.funds.get(fund_id, 0)) + sent
			_react(adventurer, "first_completed_quest", cushion)
			_react(adventurer, "paid", cushion)
			if _pay_multiplier(party) < 1.0:
				_react(adventurer, "paid_less_than_slip", cushion)
		var own_fate: String = party.fates[member_id]
		if own_fate != Outcome.FATE_NONE:
			_react(adventurer, "hurt", cushion)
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
			_react(adventurer, "party_member_hurt", cushion)
		if others_badly_hurt:
			_react(adventurer, "party_member_badly_hurt", cushion)
			if _blames_clerk(adventurer, party, quest):
				adventurer.trust = clampi(adventurer.trust + tuning.get_int("bond.blame_trust"), 0, 100)
		for tag: String in adventurer.dreads:
			if quest.hidden_hazards.has(tag):
				_react(adventurer, "found_dread", cushion)


## Every survivor learns from the job. Anyone who rises a rank lets it show
## in a line of their own, without naming it. Returns those lines.
func _grow(party: Party, quest: Quest, completed: bool) -> Array[Dictionary]:
	var given := {}
	for member_id: String in party.member_ids:
		given[member_id] = int(Growth.talent_percents(find_adventurer(member_id), data)["partners"])
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|grown:%d" % [rng_seed, party.id]).hash()
	var out: Array[Dictionary] = []
	for member_id: String in party.survivor_ids():
		var adventurer := find_adventurer(member_id)
		var percent := int(Growth.talent_percents(adventurer, data)["own"])
		for other_id: String in party.member_ids:
			if other_id != member_id:
				percent += int(given[other_id])
				# A pupil learns more with their mentor beside them.
				var pair := relations.pair_of(member_id, other_id)
				if str(pair.get("kind", "")) == "mentor" and str(pair.get("who", "")) == other_id:
					percent += tuning.get_int("mentor.xp_percent")
		var amount := roundi(Growth.base_xp(adventurer, quest.true_rank, completed, tuning) * float(100 + percent) / 100.0)
		if amount <= 0 or Growth.gain(adventurer, amount, rng_seed, data) == 0:
			continue
		_write_event("rose_a_rank", 2, {adventurer.id: "grew"}, {"rank": data.rank_letter(adventurer.true_rank)},
			[], quest.id, false)
		var lines := adventurer.voice_lines("grown")
		if lines.is_empty():
			lines = data.default_voice.get("grown", [])
		if not lines.is_empty():
			out.append({"name": adventurer.name, "text": str(lines[picker.randi_range(0, lines.size() - 1)])})
	return out


## The share of the agreed fee the client pays: the tier's multiplier, or the
## full fee for a Costly success when someone in the party can talk the client round.
func _pay_multiplier(party: Party) -> float:
	var multiplier := float(party.tier["pay_multiplier"])
	if bool(party.talents.get("costly_pays_full", false)) and str(party.tier["id"]) == "costly_success":
		multiplier = maxf(multiplier, 1.0)
	return multiplier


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


## Pays for a test that shows an adventurer's true rank as it is today.
## They can sit another on a later day, once they may have grown. Stamped.
func rank_test(adventurer_id: String) -> Dictionary:
	_record("rank_test", [adventurer_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not (adventurer.is_in_town() or applicants.has(adventurer_id)):
		return _refuse("Only an adventurer in town, or an applicant at the desk, can sit a rank test.")
	if adventurer.tested_day == calendar.day:
		return _refuse("%s has already sat a rank test today." % adventurer.name)
	var cost := tuning.get_int("money.rank_test_cost")
	if not money.can_afford(cost):
		return _refuse("The desk budget cannot cover a rank test.")
	if not _stamp("rank_test"):
		return _refuse(NO_SLOTS)
	money.spend(cost)
	_current_week().spending += cost
	adventurer.tested = true
	adventurer.tested_rank = adventurer.true_rank
	adventurer.tested_day = calendar.day
	var letter := data.rank_letter(adventurer.true_rank)
	_write_event("rank_tested", 2, {adventurer.id: "tested", EventLog.CLERK: "ordered_test"}, {"rank": letter})
	_log("%s sat a rank test and tested at rank %s." % [adventurer.name, letter])
	var out := {"rank": letter}
	if applicants.has(adventurer_id):
		var key := sign_up_key(adventurer_id)
		(conversations[key] as Conversation).interject("tested", _sign_up_context(adventurer, key))
		out["conversation"] = conversation_view(key)
	return _done(out)


## Starts a chat with an adventurer in the hall, ending any chat already
## open with them. Free. They open with what is on their mind, or a greeting;
## someone with no patience left today says so, and the chat ends. Returns
## the conversation's view.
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
	talk_traces.erase(key)
	chat.start(HallTalk.new(self, adventurer, chat), "not_today" if patience_left(adventurer) <= 0 else "")
	_learn_from_lines(key, 0)
	return _done({"conversation": conversation_view(key)})


## Raises a topic in a chat in the hall, in an approach: "warm",
## "businesslike" or "pressing". Free. It spends their patience; the approach
## moves how they feel toward the clerk. Topic ids are as conversation_view()
## lists them: "keeping", "yourself", "work", "quest:<id>", "person:<id>".
func ask(key: String, topic_id: String, approach: String) -> Dictionary:
	_record("ask", [key, topic_id, approach])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var conversation: Conversation = conversations.get(key)
	if conversation == null or not conversation.is_open() or not key.begins_with("adventurer:"):
		return _refuse("That conversation is over.")
	if approach_def(approach).is_empty():
		return _refuse("Ask warmly, in a businesslike way, or pressingly.")
	var ctx := _context_for(key) as HallTalk
	if ctx == null:
		return _refuse("Nobody is there to talk to.")
	var before := conversation.transcript.size()
	if not conversation.ask(topic_id, approach, ctx):
		return _refuse("That is not something you can ask about now.")
	_learn_from_lines(key, before)
	return _done({"conversation": conversation_view(key)})


## Listens in on two people at a table: one of today's audible exchanges,
## by its index in view()["overheard"]. Free, and not stamped; recorded so a
## replay reads the same words. What the clerk did not listen to is gone by
## nightfall. Returns the exchange as a conversation view, which stays
## readable afterwards by its key.
func overhear(day: int, index: int) -> Dictionary:
	_record("overhear", [day, index])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if day != calendar.day or index < 0 or index >= hall_exchanges.size() or not bool(hall_exchanges[index].get("audible", false)):
		return _refuse("There is nothing to overhear there now.")
	var key := overheard_key(day, index)
	var exchange := hall_exchanges[index]
	if not overheard.has(key):
		var lines: Array = exchange.get("lines", [])
		overheard[key] = {"day": day, "index": index, "a": str(exchange["a"]), "b": str(exchange["b"]),
			"interaction": str(exchange["interaction"]), "lines": lines.duplicate(true), "event": int(exchange.get("event", 0)),
			"exchange_id": str(exchange.get("exchange_id", ""))}
		if not str(exchange.get("exchange_id", "")).is_empty():
			heard_exchanges[str(exchange["exchange_id"])] = day
		var words := PackedStringArray()
		for line: Dictionary in lines:
			if not str(line.get("text", "")).is_empty():
				words.append("%s: %s" % [line["name"], line["text"]])
		knowledge.add_overheard(day, key, [exchange["a"], exchange["b"]],
			" ".join(words) if not words.is_empty() else "They sat together without saying much.", int(exchange.get("event", 0)))
		exchange["read"] = true
	return _done({"conversation": conversation_view(key)})


static func overheard_key(day: int, index: int) -> String:
	return "overheard:%d:%d" % [day, index]


## What the clerk knows that bears on a line said in a conversation, or
## overheard: earlier conversations, the debrief, what is on file, newest
## first. A read, like view(): nothing changes and it is not recorded. Never
## anything the clerk does not hold. Returns {"ok", "entries": [{"day", "how", "from", "words"}]}.
func recall(key: String, line_index: int) -> Dictionary:
	var refs: Dictionary = {}
	if key.begins_with("overheard:"):
		var record: Dictionary = overheard.get(key, {})
		if record.is_empty() or line_index < 0 or line_index >= (record["lines"] as Array).size():
			return _refuse("There is no such line.")
		refs = {"people": [record["a"], record["b"]]}
		if int(record["event"]) > 0:
			refs["events"] = [int(record["event"])]
	else:
		var conversation: Conversation = conversations.get(key)
		if conversation == null or line_index < 0 or line_index >= conversation.transcript.size():
			return _refuse("There is no such line.")
		refs = conversation.transcript[line_index].get("refs", {})
	var names := _name_map()
	var out: Array[Dictionary] = []
	for entry: Dictionary in knowledge.bearing_on(refs, key, line_index):
		if key.begins_with("overheard:") and entry["conversation"] == key:
			continue
		out.append({
			"day": int(entry["day"]),
			"how": str(entry["how"]),
			"from": str(names.get(str(entry["from"]), "")),
			"words": str(entry["words"]),
		})
	return _done({"entries": out})


## Says one of the choices on offer in a conversation. Free.
## key is "adventurer:<id>", "intake:<quest id>", "sign_up:<id>", "request:<id>" or "story:<id>".
## Answering a request with a yes returns "dispatch_quest": the quest they asked for.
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
	var before := conversation.transcript.size()
	if not conversation.choose(choice_id, ctx):
		return _refuse("That is not something you can say now.")
	if ctx is HallTalk:
		_learn_from_lines(key, before)
	var extra := {}
	if ctx is Interview:
		_settle_interview((ctx as Interview).quest)
	elif ctx is SignUp:
		_settle_sign_up((ctx as SignUp).applicant)
	elif ctx is WorkRequest:
		var granted := _settle_request((ctx as WorkRequest).adventurer)
		if not granted.is_empty():
			extra["dispatch_quest"] = granted
	elif ctx is Farewell:
		_settle_request((ctx as Farewell).adventurer)
	elif ctx is HallTalk:
		_settle_chat((ctx as HallTalk).adventurer)
	elif ctx is Story:
		_settle_story((ctx as Story).adventurer)
	elif ctx is DebriefTalk or ctx is TradeTalk:
		_settle_bargain(key)
	extra["conversation"] = conversation_view(key)
	return _done(extra)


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
	var priced := _price_bill(trader, buys, sells)
	if not priced["ok"]:
		return priced
	# Terms talked over hold only for the bill they were talked over.
	var terms := 0
	var bargain := trader.bargain
	if bargain != null and (bargain.is_open() or bargain.phase == Bargain.ACCEPTED):
		if not _same_uids(buys, trader.bill_buys) or not _same_uids(sells, trader.bill_sells):
			return _refuse("That isn't the bill you shook on.")
		terms = bargain.terms
	var spent := TradeTalk.spend_at(int(priced["spend"]), terms)
	var earned := TradeTalk.earn_at(int(priced["earn"]), terms)
	if money.desk_budget + earned < spent:
		return _refuse("The desk budget cannot cover it.")
	if not _stamp("trade"):
		return _refuse(NO_SLOTS)

	var bought_items: Array[String] = []
	for uid: int in buys:
		var index := _stock_index(trader, uid)
		bought_items.append(str(trader.stock[index]["item"]))
		trader.stock.remove_at(index)
	for item_id: String in bought_items:
		_store(item_id)
	var sold_items: Array[String] = []
	for uid: int in sells:
		var index := _stored_index(uid)
		sold_items.append(str(armoury[index]["item"]))
		armoury.remove_at(index)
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
	var lift := Market.standing_for_bill(earned + spent, tuning)
	if terms >= tuning.get_int("bargain.hard_bargain_percent"):
		lift += tuning.get_int("trade_bargain.standing_hard_bargain")
	trader.standing = clampi(trader.standing + lift, 0, 100)
	trader.bills += 1
	# The haggle is spent on this bill; they haggle once a visit.
	trader.bargain = null
	trader.bill_buys.clear()
	trader.bill_sells.clear()
	var parts: Array[String] = []
	if not bought_items.is_empty():
		parts.append("bought %s for %d copper" % [_item_list(bought_items), spent])
	if not sold_items.is_empty():
		parts.append("sold %s for %d copper" % [_item_list(sold_items), earned])
	_log("Signed a bill with %s: %s." % [trader.name, " and ".join(PackedStringArray(parts))])
	return _done({"spent": spent, "earned": earned, "commission": commission})


## Ticks the bill under discussion with a visiting tradesperson, before
## asking them for better terms on it. Free. It cannot change while they are
## haggling over it, or once terms are agreed and not yet signed.
func set_bill(trader_id: String, buy_uids: Array, sell_uids: Array) -> Dictionary:
	var buys := _unique_uids(buy_uids)
	var sells := _unique_uids(sell_uids)
	_record("set_bill", [trader_id, buys.duplicate(), sells.duplicate()])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var trader := find_trader(trader_id)
	if trader == null or not trader.visiting:
		return _refuse("That tradesperson is not at the desk.")
	if _bill_locked(trader):
		return _refuse("The bill is already being haggled over.")
	var priced := _price_bill(trader, buys, sells)
	if not priced["ok"]:
		return priced
	trader.bill_buys = buys
	trader.bill_sells = sells
	return _done({"conversation": conversation_view(trade_key(trader.id))})


## True while a tradesperson's bill is being haggled over, or agreed and not yet signed.
func _bill_locked(trader: Market.Trader) -> bool:
	var bargain := trader.bargain
	return bargain != null and (bargain.is_open() or bargain.phase == Bargain.ACCEPTED) \
		and (not trader.bill_buys.is_empty() or not trader.bill_sells.is_empty())


## What a bill comes to at a tradesperson's prices: {"ok", "spend", "earn"}, or
## a refusal if something on it cannot be bought or sold.
func _price_bill(trader: Market.Trader, buys: Array[int], sells: Array[int]) -> Dictionary:
	var def := data.trader_def(trader.id)
	var spend := 0
	for uid: int in buys:
		var index := _stock_index(trader, uid)
		if index < 0:
			return _refuse("They have no such thing to sell.")
		spend += Market.charge(data.item_def(str(trader.stock[index]["item"])), trader.standing, tuning)
	var earn := 0
	for uid: int in sells:
		var entry := find_stored(uid)
		if entry.is_empty() or int(entry["lent"]) != 0 or entry["lost"]:
			return _refuse("That is not in the armoury to sell.")
		var offer := Market.pays(data.item_def(str(entry["item"])), def, trader.standing, tuning, _wear_percent(entry))
		if offer <= 0:
			return _refuse("%s does not buy %s." % [trader.name, data.item_name(str(entry["item"])).to_lower()])
		earn += offer
	return {"ok": true, "spend": spend, "earn": earn}


static func _same_uids(a: Array[int], b: Array[int]) -> bool:
	var left := a.duplicate()
	var right := b.duplicate()
	left.sort()
	right.sort()
	return left == right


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
	# Going after a party means going where it went, so anyone who would not
	# take that job will not go after it either.
	var quest: Quest = quests[target.quest_id]
	for adventurer: Adventurer in members:
		var line := _refusal_line(adventurer, quest, members.size())
		if not line.is_empty():
			_log("%s would not go after the party on \"%s\"." % [adventurer.name, quest.title])
			return _done_refused("%s won't go: “%s”" % [adventurer.name, line], {"refused_by": adventurer.id})
	if not _stamp("send_search"):
		return _refuse(NO_SLOTS)

	var search := _resolve_search(target, kind, members)
	parties.append(search)
	target.searched = true
	_write_sent_out(search, quest, members)
	_check_promises(members, quest)
	for adventurer: Adventurer in members:
		adventurer.place = Adventurer.Place.AWAY
		adventurer.away_since = calendar.day
		if search.fates[adventurer.id] == Outcome.FATE_DEAD:
			adventurer.alive = false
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
	var people := {}
	for member_id: String in party.member_ids:
		people[member_id] = "missing"
	people[EventLog.CLERK] = "marked_them"
	_write_event("marked_missing", 3, people, {}, [], party.quest_id)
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
	var people := {}
	for member_id: String in party.member_ids:
		people[member_id] = "marked_dead"
	people[EventLog.CLERK] = "marked_them"
	var hall := _in_hall(people)
	for adventurer_id: String in hall:
		people[adventurer_id] = "in_hall"
	_write_event("marked_dead", 5, people, {}, hall, party.quest_id)
	for member_id: String in party.member_ids:
		var adventurer := find_adventurer(member_id)
		if adventurer.on_roster:
			adventurer.on_roster = false
			week.deaths += 1
			deaths_seen.append({"day": calendar.day, "id": adventurer.id})
	Grief.on_deaths(self, party.member_ids)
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
	_ignore_requests()
	_close_debriefs()
	_traders_pack_up()
	if calendar.is_week_end():
		_drift_relations()
		Romance.weekly(self)
		_departures()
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


static func request_key(adventurer_id: String) -> String:
	return "request:" + adventurer_id


static func trade_key(trader_id: String) -> String:
	return "trade:%s" % trader_id


static func debrief_key(party_id: int) -> String:
	return "debrief:%d" % party_id


static func story_key(adventurer_id: String) -> String:
	return "story:" + adventurer_id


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
			var row := adventurer_view(adventurer)
			# Something on their mind shows in the hall, as behaviour, until they have told it.
			row["has_word"] = not HallTalk.opener_memory(adventurer, calendar.day, tuning).is_empty()
			row["table"] = _table_of(adventurer.id)
			hall.append(row)
	var desk: Array[Dictionary] = []
	for quest_id: String in intake:
		desk.append(client_view(quests[quest_id]))
	var applicant_rows: Array[Dictionary] = []
	for adventurer_id: String in applicants:
		applicant_rows.append(applicant_view(find_adventurer(adventurer_id)))
	var story_rows: Array[Dictionary] = []
	for adventurer_id: String in stories:
		var teller := find_adventurer(adventurer_id)
		story_rows.append({"id": adventurer_id, "name": teller.name, "class": teller.adventurer_class})
	var request_rows: Array[Dictionary] = []
	for adventurer_id: String in requests:
		var asking := find_adventurer(adventurer_id)
		var kind := str(request_kinds.get(adventurer_id, "work"))
		var about := find_adventurer(str(request_people.get(adventurer_id, "")))
		var about_name := about.name if about != null else ""
		if kind == "farewell":
			about_name = str((farewell_reasons.get(adventurer_id, {}) as Dictionary).get("follows", ""))
		request_rows.append({"id": adventurer_id, "name": asking.name, "class": asking.adventurer_class, "kind": kind, "about": about_name})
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
		elif party.state == Party.State.DEBRIEFED and not party.is_search() and _loot_on_offer(party):
			var loot_names := Debrief.loot_words(party.loot, data)
			loot_offers.append({
				"party_id": party.id,
				"quest_title": _quest_title(party),
				"loot": loot_names,
				"price": DebriefTalk.price_now(party, find_adventurer(party.seller_id), data),
			})
	var trader_rows: Array[Dictionary] = []
	for trader: Market.Trader in traders:
		if trader.visiting:
			trader_rows.append(trader_view(trader))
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
		"classes": data.class_names(),
		"rank_test_cost": tuning.get_int("money.rank_test_cost"),
		"party_min": tuning.get_int("party.min_size"),
		"party_max": tuning.get_int("party.max_size"),
		"hall": hall,
		"hall_groups": hall_tables.duplicate(true),
		"overheard": _audible_view(),
		"desk": desk,
		"applicants": applicant_rows,
		"requests": request_rows,
		"stories": story_rows,
		"board": board_view,
		"tracking": tracking,
		"waiting_debrief": waiting,
		"log": day_log.duplicate(),
		"traders": trader_rows,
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
		"kit": _kit_view(adventurer),
		"company": _company_of(adventurer),
		"retired": adventurer.retired,
		"promises": adventurer.promises.map(func(promise: Dictionary) -> String: return "Promised %s." % promise["words"]),
	}
	if adventurer.tested:
		out["tested_rank"] = data.rank_letter(adventurer.tested_rank)
		out["tested_day"] = adventurer.tested_day
	return out


## What anyone can see they carry: each item's name and kind, and whether it
## has been seen to. Never what it does to their work.
func _kit_view(adventurer: Adventurer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item: Dictionary in adventurer.kit:
		var state := ""
		if item.get("fixed", false) and item.get("fix") is Dictionary:
			state = str((item["fix"] as Dictionary).get("how", "seen to"))
		out.append({"item": str(item.get("item", "")), "type": str(item.get("type", "")), "state": state})
	return out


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
		var offer := Market.pays(data.item_def(str(entry["item"])), def, trader.standing, tuning, _wear_percent(entry))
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
		"wear": str(entry.get("wear", "sound")),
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
		out["tested_rank"] = data.rank_letter(applicant.tested_rank)
	return out


## What a conversation shows: who said what, and what the player may say
## next. Holds no patience number. Empty if there is no such conversation.
func conversation_view(key: String) -> Dictionary:
	if key.begins_with("overheard:"):
		return _overheard_view(key)
	var conversation: Conversation = conversations.get(key)
	if conversation == null:
		return {}
	var ctx := _context_for(key)
	var choices: Array[Dictionary] = []
	if ctx != null:
		choices = conversation.choices(ctx)
	var transcript: Array[Dictionary] = []
	for i: int in range(conversation.transcript.size()):
		var line: Dictionary = conversation.transcript[i]
		var shown := {"speaker": line["speaker"], "name": line["name"], "text": line["text"], "index": i}
		if not str(line.get("aside", "")).is_empty():
			shown["aside"] = str(line["aside"])
		if line.has("refs"):
			shown["can_recall"] = true
		transcript.append(shown)
	var out := {
		"key": key,
		"player": conversation.graph.player,
		"transcript": transcript,
		"choices": choices,
		"ended": conversation.ended or ctx == null,
		"end_reason": conversation.end_reason,
		"mood": _mood(conversation),
	}
	if ctx != null and conversation.has_topics():
		var approaches: Array[Dictionary] = []
		for approach: Variant in data.talk_approaches.get("order", []):
			approaches.append({"id": str(approach), "label": str(approach_def(str(approach)).get("label", approach))})
		out["approaches"] = approaches
	if key.begins_with("intake:"):
		out["form"] = form_view(quests[key.trim_prefix("intake:")])
	elif key.begins_with("sign_up:"):
		out["form"] = sign_up_form_view(find_adventurer(key.trim_prefix("sign_up:")))
	elif key.begins_with("debrief:"):
		var party := find_party(int(key.trim_prefix("debrief:")))
		if party != null:
			out["sheet"] = debrief_view(party)
			out["mood"] = party.bargain.mood(tuning) if party.bargain != null else ""
	elif key.begins_with("trade:"):
		var trader := find_trader(key.trim_prefix("trade:"))
		if trader != null:
			out["bill"] = bill_view(trader)
			out["mood"] = trader.bargain.mood(tuning) if trader.bargain != null else ""
	return out


## The bill under discussion with a tradesperson, at their prices and at the
## terms talked over. Never their limit or their temper.
func bill_view(trader: Market.Trader) -> Dictionary:
	var priced := _price_bill(trader, trader.bill_buys, trader.bill_sells)
	var spend := int(priced.get("spend", 0))
	var earn := int(priced.get("earn", 0))
	var terms := trader.bargain.terms if trader.bargain != null and trader.bargain.phase != Bargain.DECLINED else 0
	var out := {
		"buys": trader.bill_buys.duplicate(),
		"sells": trader.bill_sells.duplicate(),
		"list_spend": spend,
		"list_earn": earn,
		"spend": TradeTalk.spend_at(spend, terms),
		"earn": TradeTalk.earn_at(earn, terms),
		"terms": terms,
		"locked": _bill_locked(trader),
		"agreed": trader.bargain != null and trader.bargain.phase == Bargain.ACCEPTED,
		"haggled": trader.haggled,
		"bargain": {},
	}
	if trader.bargain != null:
		out["bargain"] = trader.bargain.public_view(tuning)
	return out


## The debrief's paper, beside the talk: what the desk settled at the stamp,
## and what the party has told the clerk so far. Never what they have not said.
func debrief_view(party: Party) -> Dictionary:
	var quest: Quest = quests[party.quest_id]
	var report := party.report
	var member_rows: Array[Dictionary] = []
	for member_id: String in party.member_ids:
		var adventurer := find_adventurer(member_id)
		var dead: bool = party.fates.get(member_id, "") == Outcome.FATE_DEAD
		member_rows.append({
			"id": member_id,
			"name": adventurer.name,
			"class": adventurer.adventurer_class,
			"condition": "Dead" if dead else adventurer.condition_name(),
			"lead": member_id == party.lead_id,
			"seller": member_id == party.seller_id,
			"said": str(party.said_bands.get(member_id, "")),
		})
	var kit_names: Array[String] = []
	for item_id: String in party.kit:
		if not kit_names.has(data.item_name(item_id)):
			kit_names.append(data.item_name(item_id))
	var loot_rows: Array[Dictionary] = []
	for i: int in range(party.loot.size()):
		var item := data.item_def(party.loot[i])
		loot_rows.append({
			"index": i,
			"item": party.loot[i],
			"name": str(item.get("name", "")),
			"category": str(data.item_categories.get(str(item.get("category", "")), "")),
			"said": party.loot_said[i] if party.loot_told and i < party.loot_said.size() else "",
			"picked": party.loot_picks.has(i),
		})
	var loot_state := "none"
	if party.loot.is_empty():
		loot_state = "none"
	elif party.loot_bought:
		loot_state = "bought"
	elif party.loot_declined:
		loot_state = "declined"
	elif not _loot_on_offer(party):
		loot_state = "gone"
	elif party.bargain != null:
		loot_state = "haggling"
	else:
		loot_state = "offered"
	var out := {
		"party_id": party.id,
		"quest_id": quest.id,
		"quest_title": quest.title,
		"outcome": str(report.get("outcome", "")),
		"claimed_rank": data.rank_letter(quest.claimed_rank),
		"rating": data.rank_letter(quest.player_rating) if quest.player_rating > 0 else "",
		"recommended_party_size": quest.recommended_party_size,
		"members": member_rows,
		"result": str(report.get("result", "")),
		"result_text": str(report.get("result_text", "")),
		"payment": int(report.get("payment", 0)),
		"guild_fee": int(report.get("guild_fee", 0)),
		"commission": int(report.get("commission", 0)),
		"share": int(report.get("share", 0)),
		"injuries": (report.get("injuries", []) as Array).duplicate(true),
		"deaths": (report.get("deaths", []) as Array).duplicate(),
		"rescued": (report.get("rescued", []) as Array).duplicate(),
		"notes": party.debrief_notes.duplicate(),
		"kit": kit_names,
		"loot": loot_rows,
		"loot_state": loot_state,
		"can_pick": loot_state == "offered",
		"asking": party.loot_price,
		"bargain": {},
	}
	_add_told(out, quest)
	if party.bargain != null:
		var haggle := party.bargain.public_view(tuning)
		haggle["opening"] = party.loot_opening
		haggle["price"] = DebriefTalk.price_now(party, find_adventurer(party.seller_id), data)
		out["bargain"] = haggle
	return out


## What a debrief has told the clerk about a quest: its true rank, the party
## it needed, and any hidden hazard someone owned up to, each once asked.
func _add_told(out: Dictionary, quest: Quest) -> void:
	if quest.told.has("rank"):
		out["true_rank"] = data.rank_letter(quest.true_rank)
	if quest.told.has("size"):
		out["true_party_size"] = quest.party_size
	if quest.told.has("hazards"):
		var hazard_labels: Array[String] = []
		if quest.hazards_reported:
			for hazard: String in quest.hidden_hazards:
				hazard_labels.append(data.tag_label(hazard))
		out["hidden_hazards"] = hazard_labels
		out["hazards_reported"] = quest.hazards_reported


## An exchange the clerk has read, as a conversation: both speak, the clerk
## says nothing, and each line can be recalled.
func _overheard_view(key: String) -> Dictionary:
	var record: Dictionary = overheard.get(key, {})
	if record.is_empty():
		return {}
	var transcript: Array[Dictionary] = []
	var lines: Array = record["lines"]
	for i: int in range(lines.size()):
		var line: Dictionary = lines[i]
		var shown := {"speaker": str(line.get("speaker", "a")), "name": str(line.get("name", "")), "text": str(line.get("text", "")),
			"index": i, "can_recall": true}
		if not str(line.get("aside", "")).is_empty():
			shown["aside"] = str(line["aside"])
		transcript.append(shown)
	var names := _name_map()
	return {
		"key": key,
		"player": "clerk",
		"transcript": transcript,
		"choices": [],
		"ended": true,
		"end_reason": "overheard",
		"mood": "",
		"heading": "Overheard: %s and %s" % [names.get(record["a"], record["a"]), names.get(record["b"], record["b"])],
	}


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
	# What a debrief has told the clerk, piece by piece as they asked.
	_add_told(out, quest)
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
			"xp": adventurer.xp,
			"potential": data.rank_letter(adventurer.potential),
			"attributes": adventurer.attributes.duplicate(),
			"kit_fit": adventurer.kit_fit(),
			"alive": adventurer.alive,
			"on_roster": adventurer.on_roster,
			"condition": adventurer.condition_name(),
			"heal_days_left": adventurer.heal_days_left,
			"place": ["in town", "away", "waiting for debrief", "applying", "left"][adventurer.place],
			"patience": (conversations[sign_up_key(adventurer.id)] as Conversation).patience
				if applicants.has(adventurer.id) else -1,
			"trust": adventurer.trust,
			"liking": adventurer.liking,
			"resting_point": Memory.resting_point(adventurer, calendar.day, tuning),
			"memories": _memory_rows(adventurer),
			"patience_left": adventurer.patience_left,
			"patience_allowance": patience_allowance(adventurer),
			"relations": adventurer.relations.duplicate(true),
			"grieving_days": Grief.days_left(adventurer, calendar.day),
			"grieving_for": adventurer.grieving_for if Grief.is_grieving(adventurer, calendar.day) else "",
			"retired": adventurer.retired,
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
	# Haggles under way, with what the screen never shows.
	var bargain_rows: Array[Dictionary] = []
	for party: Party in parties:
		if party.bargain != null and party.bargain.is_open():
			bargain_rows.append(_bargain_debug("Loot from \"%s\"" % _quest_title(party), party.bargain, party.loot_wear))
	for trader: Market.Trader in traders:
		if trader.bargain != null and trader.bargain.is_open():
			bargain_rows.append(_bargain_debug(trader.name, trader.bargain, []))
	return {"seed": rng_seed, "adventurers": adventurer_rows, "parties": party_rows, "quests": quest_rows,
		"traders": trader_rows, "talk_trace": talk_traces.duplicate(true), "draft_lines": line_bank.draft_count(),
		"bargains": bargain_rows, "pairs": relations.pairs.duplicate(true), "hall_exchanges": hall_exchanges.duplicate(true)}


func _bargain_debug(label: String, bargain: Bargain, wear: Array[String]) -> Dictionary:
	return {"label": label, "terms": bargain.terms, "limit": bargain.limit, "temper": bargain.temper,
		"temper_start": bargain.temper_start, "strength": bargain.strength, "wear": wear.duplicate()}


## Each of their memories as it sits with them today, newest first.
func _memory_rows(adventurer: Adventurer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(adventurer.memories.size() - 1, -1, -1):
		var memory: Dictionary = adventurer.memories[i]
		var event := events.find(int(memory["event"]))
		out.append({
			"event": int(memory["event"]),
			"type": str(event.get("type", "")),
			"day": int(event.get("day", 0)),
			"part": str(memory["part"]),
			"via": str(memory["via"]),
			"valence": int(memory["valence"]),
			"strength": int(memory["strength"]),
			"effective": snappedf(Memory.effective(memory, calendar.day), 0.1),
			"faded": Memory.is_faded(memory, calendar.day, tuning),
			"floor": int(memory["floor"]),
			"half_life": int(memory["half_life"]),
			"told_clerk": bool(memory["told_clerk"]),
		})
	return out


## The fit a party would have on a quest, carrying this kit, without dispatching it.
func debug_fit_preview(quest_id: String, member_ids: Array, kit_uids: Array = []) -> Dictionary:
	if not quests.has(quest_id):
		return {}
	var members: Array[Adventurer] = []
	for member_id: Variant in member_ids:
		var adventurer := find_adventurer(str(member_id))
		if adventurer != null:
			members.append(adventurer)
	var quest: Quest = quests[quest_id]
	var extras := _fit_extras(members, quest, Talents.combine(members, data))
	var lent: Array[String] = []
	for uid: Variant in kit_uids:
		var entry := find_stored(int(uid))
		if not entry.is_empty():
			lent.append(str(entry["item"]))
	extras["armoury"] = lent
	return Fit.breakdown(_fit_members(members), _fit_quest(quest), data, extras)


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
		"requests": requests.duplicate(),
		"stories": stories.duplicate(),
		"deaths_seen": deaths_seen.duplicate(true),
		"request_quests": request_quests.duplicate(),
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
		"quests_together": quests_together.duplicate(),
		"events": events.snapshot(),
		"knowledge": knowledge.snapshot(),
		"relations": relations.snapshot(),
		"hall": {"tables": hall_tables.duplicate(true), "standing": hall_standing.duplicate(), "exchanges": hall_exchanges.duplicate(true)},
		"overheard": overheard.duplicate(true),
		"heard_exchanges": heard_exchanges.duplicate(),
		"mediated_on": mediated_on.duplicate(),
		"request_kinds": request_kinds.duplicate(),
		"request_people": request_people.duplicate(),
		"farewells_pending": farewells_pending.duplicate(true),
		"farewell_reasons": farewell_reasons.duplicate(true),
		"refusals_seen": refusals_seen.duplicate(true),
	}


func _trader_snapshots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for trader: Market.Trader in traders:
		out.append(trader.snapshot())
	return out


# --- The morning -----------------------------------------------------------


func _run_morning() -> void:
	_update_resting()
	_arrive_parties()
	_heal_injuries()
	_run_out_promises()
	_settle_spirits()
	_hall_life()
	Romance.daily(self)
	_tire_clients()
	_tire_applicants()
	_receive_slips()
	_receive_applicants()
	_expire_quests()
	_receive_farewells()
	_receive_requests()
	_check_stories()
	_trader_visit()
	_refill_patience()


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
	trader.bill_buys.clear()
	trader.bill_sells.clear()
	trader.bargain = null
	trader.haggled = false
	trader.walk_noted = false
	var key := trade_key(trader.id)
	var terms_talk := Conversation.new(data.dialogs["trade_talk"], key, "%d|trade_talk:%s:%d" % [rng_seed, trader.id, calendar.day])
	conversations[key] = terms_talk
	terms_talk.start(_trade_context(trader, terms_talk))
	_log("%s, the %s, came in to trade." % [trader.name, trader.trade])

## At the end of the day, tradespeople pack up. One left waiting all day
## without a bill thinks less of the guild.
func _traders_pack_up() -> void:
	for trader: Market.Trader in traders:
		if not trader.visiting:
			continue
		if trader.bills == 0:
			trader.standing = clampi(trader.standing + tuning.get_int("trade.standing_left_waiting"), 0, 100)
			_carried_log.append("%s waited at the desk all day and left without a deal." % trader.name)
		_close_visit(trader)


func _arrive_parties() -> void:
	for party: Party in parties:
		if party.state != Party.State.AWAY or not party.returns or party.return_day > calendar.day:
			continue
		party.state = Party.State.WAITING_DEBRIEF
		var survivors := party.survivor_ids()
		var home: Array[Adventurer] = []
		for member_id: String in survivors:
			home.append(find_adventurer(member_id))
		var medic := FieldSkills.has_medic(home, tuning)
		for member_id: String in survivors:
			var adventurer := find_adventurer(member_id)
			adventurer.place = Adventurer.Place.WAITING_DEBRIEF
			adventurer.returned_day = calendar.day
			var fate: String = party.fates[member_id]
			if fate == Outcome.FATE_HURT:
				adventurer.injure(Adventurer.Condition.HURT, tuning)
			elif fate == Outcome.FATE_BADLY_HURT:
				adventurer.injure(Adventurer.Condition.BADLY_HURT, tuning)
			if fate == Outcome.FATE_HURT or fate == Outcome.FATE_BADLY_HURT:
				# A hardy constitution, and a medic in the party, each take a day off healing.
				var sooner := (1 if Attributes.is_hardy(adventurer, tuning) else 0) + (1 if medic else 0)
				adventurer.heal_days_left = maxi(1, adventurer.heal_days_left - sooner)
			_form_pending(adventurer)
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
				_ensure_relations(find_adventurer(member_id))
			var people := {}
			for member_id: String in survivors:
				people[member_id] = "came_back"
			people[EventLog.CLERK] = "took_them_back"
			var hall := _in_hall(people)
			for adventurer_id: String in hall:
				people[adventurer_id] = "in_hall"
			_write_event("came_back", 5, people, {"back_pay": back_pay}, hall, party.quest_id)
			Grief.ended_for(self, survivors)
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
		_write_event("turned_away", 2, {applicant.id: "walked_out"}, {"how": "tired_of_waiting"})
		applicant.place = Adventurer.Place.LEFT
		applicants.erase(adventurer_id)
		_current_week().applicants_lost += 1
		_log("%s got tired of waiting to sign up and left town." % applicant.name)


## Each morning, everyone's spirits settle a little toward where they settle
## now: where they usually sit, moved by what they remember.
func _settle_spirits() -> void:
	var step := tuning.get_int("morale.daily_drift")
	for adventurer: Adventurer in adventurers:
		if adventurer.on_roster and adventurer.alive:
			Reactions.drift(adventurer, step, Memory.resting_point(adventurer, calendar.day, tuning))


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


## The first morning of a new month: every quest not in play can come in again.
func _start_month() -> void:
	_refill_quest_pool()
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


## Each morning a few adventurers in town may come to the desk asking for
## work: the more ambitious, the likelier. Drawn with a generator of the
## day's own, so it never moves the simulation's rolls.
func _receive_requests() -> void:
	var base := tuning.get_int("work_requests.chance_percent")
	if base <= 0:
		return
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|requests:%d" % [rng_seed, calendar.day]).hash()
	for adventurer: Adventurer in adventurers:
		if requests.size() >= tuning.get_int("work_requests.max_per_day"):
			return
		if not adventurer.is_available() or requests.has(adventurer.id):
			continue
		if calendar.day - adventurer.last_request_day < tuning.get_int("work_requests.cooldown_days"):
			continue
		# Someone with a partner, a mentor or a close friend may ask to go out
		# with them; someone with a grudge, a feud or distrust may ask not to.
		var with_id := _would_ask_with(adventurer)
		if not with_id.is_empty() and picker.randi_range(1, 100) <= tuning.get_int("work_requests.with_percent"):
			_open_request(adventurer, "with", with_id)
			continue
		var not_with_id := _would_ask_not_with(adventurer)
		if not not_with_id.is_empty() and picker.randi_range(1, 100) <= tuning.get_int("work_requests.not_with_percent"):
			_open_request(adventurer, "not_with", not_with_id)
			continue
		var chance := base + floori(float(adventurer.temperament("ambition", tuning) - 50) / 2.0)
		if picker.randi_range(1, 100) > chance:
			continue
		_open_request(adventurer)


## Puts someone at the desk: asking for work (with the quest they would
## like), asking to go out with someone or not to, or come to say goodbye.
func _open_request(adventurer: Adventurer, kind: String = "work", person_id: String = "") -> void:
	adventurer.last_request_day = calendar.day
	adventurer.request_answer = ""
	var key := request_key(adventurer.id)
	request_kinds[adventurer.id] = kind
	request_people[adventurer.id] = person_id
	request_quests[adventurer.id] = _wanted_quest(adventurer) if kind == "work" else ""
	var graph: DialogScript = data.dialogs["farewell" if kind == "farewell" else "work_request"]
	var asking := Conversation.new(graph, key, "%d|%s#%d" % [rng_seed, key, calendar.day])
	conversations[key] = asking
	requests.append(adventurer.id)
	asking.start(_context_for(key))
	var other := find_adventurer(person_id)
	match kind:
		"with":
			_log("%s came to the desk asking to go out with %s next time." % [adventurer.name, other.name if other != null else "someone"])
		"not_with":
			_log("%s came to the desk asking not to be sent out with %s." % [adventurer.name, other.name if other != null else "someone"])
		"farewell":
			_log("%s came to the desk to say goodbye." % adventurer.name)
		_:
			_log("%s came to the desk asking for work." % adventurer.name)


## Whom they would ask to go out with: their partner (a couple, or married
## in together or never_split mode), their mentor, or a close friend; the
## one they like best. "" when nobody.
func _would_ask_with(adventurer: Adventurer) -> String:
	var best := ""
	var best_liking := -1000
	for other: Adventurer in adventurers:
		if other == adventurer or not other.on_roster or not other.alive:
			continue
		var pair := relations.pair_of(adventurer.id, other.id)
		var romance := str(pair.get("romance", ""))
		var kind := str(pair.get("kind", ""))
		var fits := romance == "couple" or (romance == "married" and str(pair.get("mode", "")) != "one_retires") \
			or (kind == "mentor" and str(pair.get("who", "")) == other.id) or kind == "close_friends"
		if fits and _liking_for(adventurer, other.id) > best_liking:
			best = other.id
			best_liking = _liking_for(adventurer, other.id)
	return best


## Whom they would ask not to be sent out with: a grudge they hold, a feud,
## or someone they distrust (shunned_by). "" when nobody.
func _would_ask_not_with(adventurer: Adventurer) -> String:
	var shunned := shunned_by(adventurer)
	return shunned.id if shunned != null else ""


## Someone about to leave comes to the desk the next morning instead, when
## their trust in the clerk is farewell.trust_at or more or their liking
## farewell.liking_at or more (REL-18). Returns whether they will.
func offer_farewell(adventurer: Adventurer, reason: String, follows: String) -> bool:
	if reason == "story" or not _farewell_due(adventurer):
		return false
	farewells_pending[adventurer.id] = {"reason": reason, "follows": follows}
	return true


func _farewell_due(adventurer: Adventurer) -> bool:
	return adventurer.trust >= tuning.get_int("farewell.trust_at") or adventurer.liking >= tuning.get_int("farewell.liking_at")


## Each morning, anyone who was to say goodbye comes to the desk, before
## anyone asking for work. It costs no slot.
func _receive_farewells() -> void:
	var ids := farewells_pending.keys()
	ids.sort()
	for id: Variant in ids:
		var adventurer := find_adventurer(str(id))
		if adventurer == null or not adventurer.alive:
			farewells_pending.erase(id)
			continue
		if adventurer.place != Adventurer.Place.IN_TOWN or requests.has(str(id)):
			continue
		farewell_reasons[str(id)] = farewells_pending[id]
		farewells_pending.erase(id)
		_open_request(adventurer, "farewell")


## After a farewell: they stay (loyalty up to farewell.stay_loyalty, and a
## promise if one was made) or go. Either way it writes farewell.
func _settle_farewell(adventurer: Adventurer, answer: String) -> void:
	var pending: Dictionary = farewell_reasons.get(adventurer.id, {})
	farewell_reasons.erase(adventurer.id)
	var reason := str(pending.get("reason", "loyalty"))
	var follows := str(pending.get("follows", ""))
	var stayed := answer.begins_with("stayed")
	var choice := answer.get_slice(":", 1) if answer.contains(":") else answer
	_write_event("farewell", 3, {adventurer.id: "leaving", EventLog.CLERK: "heard"},
		{"reason": reason, "stayed": stayed, "answer": choice, "words": "They stayed." if stayed else "They went."})
	if stayed:
		adventurer.loyalty = maxi(adventurer.loyalty, tuning.get_int("farewell.stay_loyalty"))
		if reason == "grief":
			adventurer.grieving_bereaved = false
		if choice == "promise":
			make_promise(adventurer, Farewell.promise_kind(reason), "")
		_log("%s came to say goodbye, and stayed." % adventurer.name)
	elif reason == "retired":
		_log("%s said goodbye to the roster." % adventurer.name)
	else:
		_leave_guild(adventurer, reason, "", follows)


# --- Promises (TLK-10) ------------------------------------------------------


## The clerk promises something. kind is one of Promises.KINDS; arg is the
## person's id, the tag, or "". Not an action of its own: it is made from a
## chat topic or a request, which are recorded. Returns the promise, or {}
## when the same one is already open or the kind is unknown.
func make_promise(adventurer: Adventurer, kind: String, arg: String) -> Dictionary:
	var def: Dictionary = (data.talk_promises.get("kinds", {}) as Dictionary).get(kind, {})
	if def.is_empty():
		return {}
	var terms := str(Promises.TERMS.get(kind, ""))
	var person_id := arg if terms == "person" else ""
	var tag := arg if terms == "tag" else ""
	for open: Dictionary in adventurer.promises:
		if open["kind"] == kind and open["person"] == person_id and open["tag"] == tag:
			return {}
	var promise := {"kind": kind, "person": person_id, "tag": tag, "until": calendar.day + int(def["days"]),
		"made": calendar.day, "words": "", "event": 0}
	promise["words"] = Promises.words(def, "file", _promise_values(adventurer, promise))
	promise["event"] = _write_event("promise_made", 2, {adventurer.id: "promised", EventLog.CLERK: "promised_them"},
		{"kind": kind, "person": person_id, "tag": tag, "until": promise["until"], "words": promise["words"]})
	adventurer.promises.append(promise)
	_log("Promised %s %s." % [adventurer.name, promise["words"]])
	return promise


## The clerk's words for a promise about to be made.
func promise_clerk_words(adventurer: Adventurer, kind: String, arg: String) -> String:
	var def: Dictionary = (data.talk_promises.get("kinds", {}) as Dictionary).get(kind, {})
	if def.is_empty():
		return ""
	var terms := str(Promises.TERMS.get(kind, ""))
	var promise := {"kind": kind, "person": arg if terms == "person" else "", "tag": arg if terms == "tag" else "",
		"until": calendar.day + int(def["days"])}
	return Promises.words(def, "clerk", _promise_values(adventurer, promise))


func _promise_values(adventurer: Adventurer, promise: Dictionary) -> Dictionary:
	var other := find_adventurer(str(promise.get("person", "")))
	var tag := str(promise.get("tag", ""))
	return {
		"name": HallTalk.short_name(adventurer.name),
		"person": HallTalk.short_name(other.name) if other != null else "them",
		"tag": data.tag_label(tag).to_lower() if data.tags.has(tag) else tag,
		"until": str(promise.get("until", 0)),
	}


## Promises the clerk could make this person now, from what the clerk knows:
## to keep them from someone they fell out with (a known falling-out); to
## keep them and a known partner together; no work of a tag they refused for
## dread this week; rest, after a refusal for grief this week; and work soon,
## after turning down their request for work this week. Each
## {"kind", "arg", "label"}, leaving out any already made.
func promise_offers(adventurer: Adventurer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var kinds: Dictionary = data.talk_promises.get("kinds", {})
	var open := {}
	for promise: Dictionary in adventurer.promises:
		open["%s:%s%s" % [promise["kind"], promise["person"], promise["tag"]]] = true
	var add := func(kind: String, arg: String) -> void:
		if open.has("%s:%s" % [kind, arg]) or not kinds.has(kind):
			return
		var promise := {"kind": kind, "person": arg if Promises.TERMS[kind] == "person" else "", "tag": arg if Promises.TERMS[kind] == "tag" else ""}
		out.append({"kind": kind, "arg": arg, "label": Promises.words(kinds[kind], "label", _promise_values(adventurer, promise))})
	for other_id: String in known_fallings_out(adventurer.id):
		add.call("keep_apart", other_id)
	var partner_id := _known_partner_of(adventurer)
	if not partner_id.is_empty():
		add.call("keep_together", partner_id)
	var week := tuning.get_int("calendar.days_per_week")
	var seen: Dictionary = refusals_seen.get(adventurer.id, {})
	if not seen.is_empty() and calendar.day - int(seen["day"]) < week:
		if seen["reason"] == "dread" and not str(seen["tag"]).is_empty():
			add.call("no_tag", str(seen["tag"]))
		elif seen["reason"] == "grieving":
			add.call("rest", "")
	for entry: Dictionary in knowledge.entries:
		if calendar.day - int(entry["day"]) >= week:
			continue
		for event_id: Variant in entry["events"]:
			var event := events.find(int(event_id))
			if event.get("type", "") == "asked_for_work" and (event["people"] as Dictionary).get(adventurer.id, "") == "asked" \
					and str((event["facts"] as Dictionary).get("kind", "work")) == "work" \
					and str((event["facts"] as Dictionary).get("answer", "")).begins_with("refused"):
				add.call("work_soon", "")
	return out


## A partner the clerk knows of: a spouse from a wedding the clerk saw, or
## someone they told the clerk they are courting or a couple with, while the
## pair still stands. "" when none.
func _known_partner_of(adventurer: Adventurer) -> String:
	var partner_id := relations.romance_partner(adventurer.id)
	if partner_id.is_empty():
		return ""
	var key := Chemistry.pair_key(adventurer.id, partner_id)
	for entry: Dictionary in knowledge.entries:
		if (entry["facts"] as Array).has("romance:" + key):
			return partner_id
		for event_id: Variant in entry["events"]:
			var event := events.find(int(event_id))
			if event.get("type", "") == "married" and (event["people"] as Dictionary).has(adventurer.id) \
					and (event["people"] as Dictionary).has(partner_id):
				return partner_id
	return ""


## The dispatch form's red ink: each promise this party would break, in words.
func promise_warnings(quest_id: String, member_ids: Array) -> Array[String]:
	var out: Array[String] = []
	var quest: Quest = quests.get(quest_id)
	if quest == null:
		return out
	var members: Array[Adventurer] = []
	for id: Variant in member_ids:
		var member := find_adventurer(str(id))
		if member != null:
			members.append(member)
	var kinds: Dictionary = data.talk_promises.get("kinds", {})
	for adventurer: Adventurer in adventurers:
		for promise: Dictionary in adventurer.promises:
			var other := find_adventurer(str(promise["person"]))
			if Promises.on_dispatch(promise, adventurer, members, quest.visible_tags.has(str(promise["tag"])), other) == "broken":
				var warning := Promises.words(kinds.get(promise["kind"], {}), "warning", _promise_values(adventurer, promise))
				if not warning.is_empty():
					out.append(warning)
	return out


## A party has gone out: every promise it keeps or breaks is settled.
func _check_promises(members: Array[Adventurer], quest: Quest) -> void:
	for adventurer: Adventurer in adventurers:
		if adventurer.promises.is_empty():
			continue
		for promise: Dictionary in adventurer.promises.duplicate():
			var other := find_adventurer(str(promise["person"]))
			var outcome := Promises.on_dispatch(promise, adventurer, members, quest.visible_tags.has(str(promise["tag"])), other)
			if not outcome.is_empty():
				_settle_promise(adventurer, promise, outcome == "kept")


## Each morning, promises whose days have run out are kept or broken by it.
func _run_out_promises() -> void:
	for adventurer: Adventurer in adventurers:
		for promise: Dictionary in adventurer.promises.duplicate():
			if calendar.day > int(promise["until"]):
				_settle_promise(adventurer, promise, Promises.on_run_out(promise) == "kept")


## Keeping a promise is promise.kept_trust; breaking one is
## promise.broken_trust and promise.broken_liking, and a size 3 memory.
func _settle_promise(adventurer: Adventurer, promise: Dictionary, kept: bool) -> void:
	adventurer.promises.erase(promise)
	if kept:
		adventurer.trust = clampi(adventurer.trust + tuning.get_int("promise.kept_trust"), 0, 100)
	else:
		adventurer.trust = clampi(adventurer.trust + tuning.get_int("promise.broken_trust"), 0, 100)
		adventurer.liking = clampi(adventurer.liking + tuning.get_int("promise.broken_liking"), 0, 100)
	_write_event("promise_kept" if kept else "promise_broken", 2 if kept else 3,
		{adventurer.id: "promised", EventLog.CLERK: "promised_them"},
		{"kind": promise["kind"], "person": promise["person"], "tag": promise["tag"], "until": promise["until"], "words": promise["words"]})
	_log("%s the promise to %s %s." % ["Kept" if kept else "Broke", adventurer.name, promise["words"]])


## A death or a departure ends every promise made to them, or about them,
## without it being kept or broken.
func _end_promises_about(adventurer_id: String) -> void:
	for adventurer: Adventurer in adventurers:
		if adventurer.id == adventurer_id:
			adventurer.promises.clear()
			continue
		for promise: Dictionary in adventurer.promises.duplicate():
			if str(promise["person"]) == adventurer_id:
				adventurer.promises.erase(promise)


## The quest on the board they would ask for, or "". The ambitious want the
## hardest job that uses their skills, even above their rank on file; the rest
## want the easiest job within it.
func _wanted_quest(adventurer: Adventurer) -> String:
	var ambitious := adventurer.temperament("ambition", tuning) >= tuning.get_int("work_requests.ambitious_at")
	var best := ""
	var best_rating := 0
	for quest_id: String in board:
		var quest: Quest = quests[quest_id]
		if ambitious:
			var suits := false
			for tag: String in quest.visible_tags:
				if adventurer.skill(tag) >= 1:
					suits = true
			if suits and quest.player_rating > best_rating:
				best = quest_id
				best_rating = quest.player_rating
		elif quest.player_rating <= adventurer.rank_on_file and (best.is_empty() or quest.player_rating < best_rating):
			best = quest_id
			best_rating = quest.player_rating
	return best


## After an answer to a request: they take it as their sheet says, and leave
## the desk. Returns the quest id if the answer was yes, otherwise "".
func _settle_request(adventurer: Adventurer) -> String:
	var conversation: Conversation = conversations[request_key(adventurer.id)]
	if not conversation.ended or not requests.has(adventurer.id):
		return ""
	requests.erase(adventurer.id)
	var kind := str(request_kinds.get(adventurer.id, "work"))
	var answer := adventurer.request_answer
	adventurer.request_answer = ""
	if kind == "farewell":
		_settle_farewell(adventurer, answer)
		return ""
	var person := find_adventurer(str(request_people.get(adventurer.id, "")))
	if WorkRequest.ANSWERS.has(answer):
		_write_asked_for_work(adventurer, answer)
	match answer:
		"granted":
			_react(adventurer, "request_granted")
			var quest_id := str(request_quests.get(adventurer.id, ""))
			_log("Told %s they could go on \"%s\"." % [adventurer.name, (quests[quest_id] as Quest).title])
			return quest_id
		"promised":
			_react(adventurer, "request_granted")
			if person != null:
				make_promise(adventurer, "send_with" if kind == "with" else "keep_apart", person.id)
		"promised_soon":
			_react(adventurer, "refused_with_reason")
			make_promise(adventurer, "work_soon", "")
		"refused_with_reason", "refused_no_reason":
			_react(adventurer, answer)
			_log("Turned down %s's request%s." % [adventurer.name, ", with a reason" if answer == "refused_with_reason" else ""])
	return ""


## At the end of the day, anyone still waiting for an answer takes the silence
## as a refusal without a reason.
func _ignore_requests() -> void:
	for adventurer_id: String in requests.duplicate():
		var adventurer := find_adventurer(adventurer_id)
		(conversations[request_key(adventurer_id)] as Conversation).finish("ignored")
		requests.erase(adventurer_id)
		if str(request_kinds.get(adventurer_id, "work")) == "farewell":
			# Nobody heard them out: they go as they meant to.
			_settle_farewell(adventurer, "ignored")
			continue
		_write_asked_for_work(adventurer, "ignored")
		_react(adventurer, "refused_no_reason")
		_carried_log.append("%s waited all day for an answer, and went home without one." % adventurer.name)


## Why someone will not go on this quest, in their own words, or "" if they
## will. Low spirits, a dread they cannot face today, or a job far above the
## rank on file for someone not brave enough. Someone who never refuses always goes.
func _refusal_line(adventurer: Adventurer, quest: Quest, party_size: int = 1) -> String:
	var members: Array[Adventurer] = [adventurer]
	for i: int in range(party_size - 1):
		members.append(null)
	return str(_refusal(adventurer, quest, members).get("line", ""))


## Why they will not go on this quest with these people, or {} when they
## will: {"reason": one of LineBank.REFUSAL_REASONS, "person": who it is
## about, or "", "line": what they say}. In order: working alone, low
## spirits, a dread, a job far above their rank, a grudge against someone
## in the party (refusal.grudge_at), a spouse they will not go without
## (never_split, unless the spouse is hurt, away or dead), and grief.
func _refusal(adventurer: Adventurer, quest: Quest, members: Array[Adventurer]) -> Dictionary:
	var reason := ""
	var person := ""
	var dreaded := ""
	# Someone whose story has them working alone will not go out with others,
	# even if they otherwise never refuse.
	if adventurer.story_flags.has("solo_only") and members.size() > 1:
		reason = "solo"
	elif bool(adventurer.sheet.get("never_refuses", false)):
		return {}
	elif adventurer.morale <= tuning.get_int("refusal.morale_at"):
		reason = "low_spirits"
	if reason.is_empty() and adventurer.morale <= tuning.get_int("refusal.dread_morale_at"):
		for tag: String in adventurer.dreads:
			if quest.visible_tags.has(tag) and reason.is_empty():
				reason = "dread"
				dreaded = tag
	if reason.is_empty() and quest.player_rating - adventurer.rank_on_file >= tuning.get_int("refusal.rank_gap") \
			and adventurer.temperament("courage", tuning) < tuning.get_int("refusal.brave_at"):
		reason = "rank"
	if reason.is_empty():
		var grudge_at := tuning.get_int("refusal.grudge_at")
		for other: Adventurer in members:
			if other != null and other != adventurer and _liking_for(adventurer, other.id) <= grudge_at:
				reason = "grudge"
				person = other.id
				break
	if reason.is_empty() and Romance.mode_of(self, adventurer) == "never_split":
		var spouse := Romance.partner_of(self, adventurer, "married")
		if spouse != null and not members.has(spouse) and spouse.is_available() and spouse.condition == Adventurer.Condition.HEALTHY:
			reason = "never_split"
			person = spouse.id
	if reason.is_empty() and Grief.is_grieving(adventurer, calendar.day):
		reason = "grieving"
		person = adventurer.grieving_for
	if reason.is_empty():
		return {}
	return {"reason": reason, "person": person, "tag": dreaded, "line": _wont_go_line(adventurer, reason, person)}


## What they say when they will not go. A refusal that names someone (a
## grudge, a spouse, grief) comes from the line bank's wont_go lines, in
## their voice where the sheet has one; the rest from the sheet's voice.
func _wont_go_line(adventurer: Adventurer, reason: String = "", person_id: String = "") -> String:
	if LineBank.BANK_REASONS.has(reason):
		var other := find_adventurer(person_id)
		var facts := {"reason": reason, "person": person_id, "condition": adventurer.condition_name().to_lower().replace(" ", "_"),
			"morale_band": Reactions.morale_band(adventurer.morale, tuning), "trust": adventurer.trust, "liking": adventurer.liking}
		var query := {"speaker": adventurer.id, "kind": "wont_go", "topic": "", "approach": "", "facts": facts, "need_condition": false}
		var rng := RandomNumberGenerator.new()
		rng.seed = ("%d|wont_go:%d:%s" % [rng_seed, calendar.day, adventurer.id]).hash()
		var picked := line_bank.choose(query, LineBank.voice_lines_of(adventurer), adventurer.heard_lines, calendar.day,
			tuning.get_int("talk.repeat_days"), rng)
		if picked.has("line"):
			adventurer.heard_lines["%s#%d" % [picked["line"]["id"], int(picked["variant"])]] = calendar.day
			return LineBank.fill(str(picked["text"]), {"name": HallTalk.short_name(adventurer.name),
				"person": HallTalk.short_name(other.name) if other != null else "them"})
	var lines := adventurer.voice_lines("wont_go")
	if lines.is_empty():
		lines = data.default_voice.get("wont_go", [])
	if lines.is_empty():
		return "No."
	return str(lines[(calendar.day + adventurer.id.length()) % lines.size()])


## Someone dear in the party with them: a spouse, a partner or a close friend.
func _dear_among(adventurer: Adventurer, members: Array[Adventurer]) -> Adventurer:
	for other: Adventurer in members:
		if other == adventurer:
			continue
		var pair := relations.pair_of(adventurer.id, other.id)
		if Romance.COUPLED.has(str(pair.get("romance", ""))) or str(pair.get("kind", "")) == "close_friends":
			return other
	return null


## Sent out while their partner or spouse, who could have come, stays behind.
func _parted_from_partner(adventurer: Adventurer, members: Array[Adventurer]) -> bool:
	var partner := Romance.partner_of(self, adventurer)
	if partner == null or members.has(partner):
		return false
	var romance := str(relations.pair_of(adventurer.id, partner.id).get("romance", ""))
	return Romance.COUPLED.has(romance) and partner.is_available()


## At the end of each week, anyone in town whose loyalty has run out leaves
## the guild; so may someone grieving for a spouse, partner, kin or like
## kin (grief.leave_percent); and so does anyone who only stayed for someone
## now gone: their sheet's leaves_with, a spouse who has left, or a partner
## or kin who has left whom they like leave.follow_liking_at or more. The
## followers go in a second pass, so a couple leave in the same week.
func _departures() -> void:
	var leave_at := tuning.get_int("loyalty.leave_at")
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|departures:%d" % [rng_seed, calendar.day]).hash()
	for adventurer: Adventurer in adventurers:
		if not adventurer.on_roster or not adventurer.alive or adventurer.place != Adventurer.Place.IN_TOWN \
				or farewells_pending.has(adventurer.id):
			continue
		if adventurer.loyalty <= leave_at:
			_depart(adventurer, "loyalty", "")
		elif Grief.is_grieving(adventurer, calendar.day) and adventurer.grieving_bereaved \
				and rng.randi_range(1, 100) <= tuning.get_int("grief.leave_percent"):
			var lost := find_adventurer(adventurer.grieving_for)
			_depart(adventurer, "grief", lost.name if lost != null else "")
	for adventurer: Adventurer in adventurers:
		if not adventurer.on_roster or not adventurer.alive or adventurer.place != Adventurer.Place.IN_TOWN \
				or farewells_pending.has(adventurer.id):
			continue
		var other := _gone_dear(adventurer)
		if other != null:
			_depart(adventurer, "follows", other.name)
	Romance.clear_gone(self)


## Leaves now, or comes to say goodbye first when the bond allows (offer_farewell).
func _depart(adventurer: Adventurer, reason: String, follows: String) -> void:
	if not offer_farewell(adventurer, reason, follows):
		_leave_guild(adventurer, reason, "", follows)


## Someone this person would leave the guild for, now gone: their sheet's
## leaves_with, a spouse who has left, or a partner or kin who has left whom
## they like leave.follow_liking_at or more. Null when nobody.
func _gone_dear(adventurer: Adventurer) -> Adventurer:
	var named := str(adventurer.sheet.get("leaves_with", ""))
	var other := find_adventurer(named) if not named.is_empty() else null
	if other != null and other.is_gone():
		return other
	var follow_at := tuning.get_int("leave.follow_liking_at")
	for candidate: Adventurer in adventurers:
		if candidate == adventurer or candidate.place != Adventurer.Place.LEFT:
			continue
		var pair := relations.pair_of(adventurer.id, candidate.id)
		var romance := str(pair.get("romance", ""))
		var kind := str(pair.get("kind", ""))
		if romance == "married":
			return candidate
		if (romance == "couple" or kind == "kin" or kind == "like_kin") and _liking_for(adventurer, candidate.id) >= follow_at:
			return candidate
	return null


## Takes someone off the roster for good and tells the desk with a notice.
## reason is "loyalty", "follows", "grief" or "story"; why is the story's
## words; follows names whom they go after, or whom they lost.
func _leave_guild(adventurer: Adventurer, reason: String, why: String = "", follows: String = "") -> void:
	var people := {adventurer.id: "left"}
	var hall := _in_hall(people)
	for adventurer_id: String in hall:
		people[adventurer_id] = "in_hall"
	_write_event("left_guild", 4, people, {"reason": reason, "why": why}, hall)
	adventurer.place = Adventurer.Place.LEFT
	adventurer.on_roster = false
	_end_promises_about(adventurer.id)
	applicants.erase(adventurer.id)
	requests.erase(adventurer.id)
	stories.erase(adventurer.id)
	_current_week().departures += 1
	var line := str(adventurer.goodbyes[0]) if not adventurer.goodbyes.is_empty() else ""
	notices.append({
		"type": "departure",
		"id": adventurer.id,
		"name": adventurer.name,
		"line": line,
		"reason": reason,
		"follows": follows,
		"why": why,
	})
	_log("%s has left the guild." % adventurer.name)


## After a hall chat, the desk pays for what was agreed: seeing to their kit,
## or a courier to carry their pay home, which they take kindly.
func _settle_chat(adventurer: Adventurer) -> void:
	if not adventurer.kit_seen_to_pending.is_empty():
		_write_event("kit_seen_to", 1, {adventurer.id: "kit_owner", EventLog.CLERK: "saw_to_it"},
			{"item": adventurer.kit_seen_to_pending})
		adventurer.kit_seen_to_pending = ""
	if adventurer.kit_cost_pending > 0:
		var kit_cost := adventurer.kit_cost_pending
		adventurer.kit_cost_pending = 0
		money.spend(kit_cost)
		_current_week().spending += kit_cost
		_log("The desk paid %d copper to see to %s's kit." % [kit_cost, adventurer.name])
	if not adventurer.courier_pending:
		return
	adventurer.courier_pending = false
	var cost := tuning.get_int("money.courier_cost")
	money.spend(cost)
	_current_week().spending += cost
	_react(adventurer, "sent_money_home_safely")
	_write_event("pay_carried_home", 1, {adventurer.id: "sender", EventLog.CLERK: "carried_it"}, {"cost": cost})
	_log("The desk paid %d copper for a courier to carry %s's pay home." % [cost, adventurer.name])


## Each morning, anyone whose rest or leave is over is free to go out again.
func _update_resting() -> void:
	for adventurer: Adventurer in adventurers:
		adventurer.resting = adventurer.resting_until > calendar.day


## What each survivor will remember of this debrief, for story beats that
## follow one the next morning.
func _remember_debrief(party: Party, quest: Quest, completed: bool) -> void:
	var survivors := party.survivor_ids()
	var tags: Array = quest.visible_tags + quest.hidden_hazards
	var badly: Array = []
	var anyone_hurt := {}
	for member_id: String in party.member_ids:
		var fate: String = party.fates[member_id]
		if fate == Outcome.FATE_BADLY_HURT or fate == Outcome.FATE_DEAD:
			badly.append(member_id)
		if fate != Outcome.FATE_NONE:
			anyone_hurt[member_id] = true
	for member_id: String in survivors:
		var adventurer := find_adventurer(member_id)
		if completed:
			adventurer.completed_quests += 1
		var others_hurt := false
		for other_id: String in anyone_hurt:
			if other_id != member_id:
				others_hurt = true
		var partners: Array = party.member_ids.filter(func(id: String) -> bool: return id != member_id)
		adventurer.last_debrief = {
			"day": calendar.day,
			"tags": tags.duplicate(),
			"hidden": quest.hidden_hazards.duplicate(),
			"completed": completed,
			"self_hurt": anyone_hurt.has(member_id),
			"others_hurt": others_hurt,
			"badly_hurt": badly.filter(func(id: String) -> bool: return id != member_id),
			"partners": partners,
		}


## Each morning, story beats whose time has come: at most one per person and
## stories.max_per_day in all. A beat with choices brings them to the desk;
## one without arrives as a notice.
func _check_stories() -> void:
	var most := tuning.get_int("stories.max_per_day")
	var fired := 0
	for adventurer: Adventurer in adventurers:
		if fired >= most:
			return
		if not adventurer.on_roster or not adventurer.alive or adventurer.place != Adventurer.Place.IN_TOWN:
			continue
		if stories.has(adventurer.id) or requests.has(adventurer.id):
			continue
		for entry: Variant in adventurer.sheet.get("arc", []):
			var beat := entry as Dictionary
			if beat == null or not beat.has("when") or adventurer.fired_beats.has(str(beat["id"])):
				continue
			if str(beat["id"]) == "sign_up" or not _beat_holds(adventurer, beat, beat["when"]):
				continue
			_fire_beat(adventurer, beat)
			fired += 1
			break


## True if every condition holds for this adventurer now. Conditions about a
## debrief only hold the morning after it.
func _beat_holds(adventurer: Adventurer, beat: Dictionary, conditions: Dictionary) -> bool:
	var with_id := str(beat.get("with", ""))
	if not with_id.is_empty() and find_adventurer(with_id) == null:
		return false
	var last := adventurer.last_debrief
	var fresh := not last.is_empty() and int(last["day"]) == calendar.day - 1
	for key: String in conditions:
		var value: Variant = conditions[key]
		var holds := true
		match key:
			"fund_at_least":
				var total := 0
				for fund_id: Variant in adventurer.funds:
					total += int(adventurer.funds[fund_id])
				holds = total >= int(value)
			"completed_quests_at_least":
				holds = adventurer.completed_quests >= int(value)
			"loyalty_at_least":
				holds = adventurer.loyalty >= int(value)
			"loyalty_below":
				holds = adventurer.loyalty < int(value)
			"morale_at_least":
				holds = adventurer.morale >= int(value)
			"morale_below":
				holds = adventurer.morale < int(value)
			"rank_at_least":
				holds = adventurer.true_rank >= data.rank_value(str(value))
			"filed_as":
				holds = adventurer.adventurer_class == str(value)
			"not_filed_as":
				holds = adventurer.adventurer_class != str(value)
			"days_signed_at_least":
				holds = calendar.day - maxi(1, adventurer.signed_day) >= int(value)
			"after_beat":
				holds = adventurer.fired_beats.has(str(value))
			"quests_with":
				var pair := Chemistry.pair_key(adventurer.id, str(value["id"]))
				holds = int(quests_together.get(pair, 0)) >= int(value.get("at_least", 1))
			"in_hall_with":
				var other := find_adventurer(str(value))
				holds = other != null and other.is_in_town()
			"debrief_tag":
				holds = fresh and (last["tags"] as Array).has(str(value))
			"debrief_hidden":
				holds = fresh and (last["hidden"] as Array).has(str(value))
			"debrief_completed":
				holds = fresh and bool(last["completed"]) == bool(value)
			"debrief_self_hurt":
				holds = fresh and bool(last["self_hurt"]) == bool(value)
			"debrief_others_hurt":
				holds = fresh and bool(last["others_hurt"]) == bool(value)
			"debrief_badly_hurt":
				holds = fresh and (last["badly_hurt"] as Array).has(str(value))
			"debrief_with":
				holds = fresh and (last["partners"] as Array).has(str(value))
			"roster_death":
				var since := maxi(1, adventurer.signed_day)
				holds = deaths_seen.any(func(death: Dictionary) -> bool:
					return int(death["day"]) >= since and death["id"] != adventurer.id) == bool(value)
			"board_quest":
				holds = board.any(func(quest_id: String) -> bool:
					var quest: Quest = quests[quest_id]
					return quest.visible_tags.has(str(value["tag"])) \
						and quest.distance_days >= int(value.get("distance_at_least", 0)))
			"kind_with":
				holds = relations.kind_of(adventurer.id, str(value["with"])) == str(value["kind"])
			"romance_with":
				holds = str(relations.pair_of(adventurer.id, str(value["with"])).get("romance", "")) == str(value["romance"])
			"liking_at_least_for":
				holds = _liking_for(adventurer, str(value["with"])) >= int(value["value"])
			"liking_below_for":
				holds = _liking_for(adventurer, str(value["with"])) < int(value["value"])
			"married":
				holds = _in_romance(adventurer, "married") == bool(value)
			"in_feud":
				holds = _in_kind(adventurer, "feud") == bool(value)
			"grieving":
				holds = Grief.is_grieving(adventurer, calendar.day) == bool(value)
			"flag":
				holds = adventurer.story_flags.has(str(value))
			"not_flag":
				holds = not adventurer.story_flags.has(str(value))
			"kit_unfixed":
				holds = (adventurer.kit_fit() < 0) == bool(value)
			_:
				holds = false
		if not holds:
			return false
	return true


## A beat happens. The first branch that holds is picked by how things stand
## now. Without choices, a notice tells the desk what was said, and the beat's
## effects and the branch's apply. With choices, those effects apply and they
## come to the desk to have a word. A beat that sees them leave the guild ends
## with the departure notice.
func _fire_beat(adventurer: Adventurer, beat: Dictionary) -> void:
	adventurer.fired_beats.append(str(beat["id"]))
	var scene_people := {adventurer.id: "told"}
	var scene_with := str(beat.get("with", ""))
	if not scene_with.is_empty() and find_adventurer(scene_with) != null:
		scene_people[scene_with] = "with"
	scene_people[EventLog.CLERK] = "heard"
	_write_event("story_scene", 3, scene_people, {"beat": str(beat["id"]), "title": str(beat.get("title", ""))})
	var branch := -1
	var branches: Array = beat.get("branches", [])
	for i: int in range(branches.size()):
		if _beat_holds(adventurer, beat, (branches[i] as Dictionary).get("when", {})):
			branch = i
			break
	var with_id := str(beat.get("with", ""))
	var other := find_adventurer(with_id) if not with_id.is_empty() else null
	var has_choices := not (beat.get("choices", []) as Array).is_empty()
	if not has_choices:
		var lines: Array[Dictionary] = []
		for line: Variant in Story.opening_lines(beat, branch):
			var speaker := str(line["speaker"])
			var who := adventurer.name if speaker == "self" else (other.name if speaker == "other" and other != null else "")
			lines.append({"name": who, "text": str(line["text"])})
		notices.append({"type": "story", "id": adventurer.id, "name": adventurer.name,
			"title": str(beat.get("title", "")), "lines": lines})
		_log("%s: %s." % [adventurer.name, str(beat.get("title", "a story"))])
	_apply_story_effects(adventurer, beat.get("effects", {}), beat)
	if branch >= 0:
		_apply_story_effects(adventurer, (branches[branch] as Dictionary).get("effects", {}), beat)
	if not has_choices or not adventurer.on_roster:
		return
	adventurer.story_beat = str(beat["id"])
	adventurer.story_branch = branch
	adventurer.story_pick = -1
	var key := story_key(adventurer.id)
	var scene := Conversation.new(data.dialogs["story"], key, "%d|%s#%s" % [rng_seed, key, beat["id"]])
	conversations[key] = scene
	stories.append(adventurer.id)
	scene.start(_context_for(key))
	_log("%s would like a word." % adventurer.name)


## After the clerk answers a story beat: the choice's effects apply, and they
## leave the desk.
func _settle_story(adventurer: Adventurer) -> void:
	var conversation: Conversation = conversations[story_key(adventurer.id)]
	if not conversation.ended or not stories.has(adventurer.id):
		return
	stories.erase(adventurer.id)
	var beat := Story.beat_of(adventurer.sheet, adventurer.story_beat)
	var choices: Array = beat.get("choices", [])
	var pick := adventurer.story_pick
	adventurer.story_beat = ""
	adventurer.story_branch = -1
	adventurer.story_pick = -1
	if pick >= 0 and pick < choices.size():
		_apply_story_effects(adventurer, (choices[pick] as Dictionary).get("effects", {}), beat)


## What a story beat does to someone. "other" applies its effects to the
## beat's "with".
func _apply_story_effects(adventurer: Adventurer, effects: Dictionary, beat: Dictionary) -> void:
	for key: String in effects:
		var value: Variant = effects[key]
		match key:
			"loyalty":
				adventurer.loyalty = clampi(adventurer.loyalty + int(value), 0, 100)
			"morale":
				adventurer.morale = clampi(adventurer.morale + int(value), 0, 100)
			"trust":
				adventurer.trust = clampi(adventurer.trust + int(value), 0, 100)
			"liking":
				adventurer.liking = clampi(adventurer.liking + int(value), 0, 100)
			"flag":
				for flag: Variant in (value if value is Array else [value]):
					if not adventurer.story_flags.has(str(flag)):
						adventurer.story_flags.append(str(flag))
			"clear_flag":
				for flag: Variant in (value if value is Array else [value]):
					adventurer.story_flags.erase(str(flag))
			"rest_days":
				adventurer.resting_until = maxi(adventurer.resting_until, calendar.day + int(value))
				adventurer.resting = true
			"fix_kit":
				for item: Dictionary in adventurer.kit:
					if item.get("fix") is Dictionary:
						item["fixed"] = true
			"refile":
				adventurer.adventurer_class = str(value)
			"fund":
				adventurer.fund_override = (value as Dictionary).duplicate()
			"sends_home_percent":
				adventurer.sends_home_override = int(value)
			"fund_closed":
				if bool(value):
					adventurer.fund_override = {"closed": true}
			"fund_add":
				var fund := adventurer.fund_def()
				var fund_id := str(fund.get("id", "fund"))
				adventurer.funds[fund_id] = int(adventurer.funds.get(fund_id, 0)) + int(value)
			"desk_pays":
				money.spend(int(value))
				_current_week().spending += int(value)
			"chemistry":
				for other_id: Variant in value:
					var other := find_adventurer(str(other_id))
					if other != null:
						relations.change(adventurer, other,
							{"liking": roundi(float(value[other_id]) * tuning.get_float("relations.liking_per_chemistry"))}, tuning)
			"relation":
				_relation_effect(adventurer, value, false)
			"relation_both":
				_relation_effect(adventurer, value, true)
			"temperament":
				for trait_name: Variant in value:
					adventurer.temperament_overrides[str(trait_name)] = int(value[trait_name])
			"masks_morale":
				adventurer.masks_morale = bool(value)
			"dreads_remove":
				for tag: Variant in value:
					adventurer.dreads.erase(str(tag))
			"other":
				var other := find_adventurer(str(beat.get("with", "")))
				if other != null and other.on_roster:
					_apply_story_effects(other, value, {})
	_update_kinds_of(adventurer)
	# Leaving comes last, so everything else has been settled first.
	if effects.has("leave") and adventurer.on_roster:
		_leave_guild(adventurer, "story", str(effects["leave"]))


# --- Talk --------------------------------------------------------------------


## Each morning, everyone's patience for talking is refilled.
func _refill_patience() -> void:
	for adventurer: Adventurer in adventurers:
		adventurer.patience_left = patience_allowance(adventurer)


## How much talking they will put up with in a day: talk.patience_base, more
## for the sociable and for those who like the clerk, less in low spirits.
func patience_allowance(adventurer: Adventurer) -> int:
	var total := tuning.get_int("talk.patience_base")
	total += roundi(float(adventurer.temperament("sociability", tuning) - 50) / tuning.get_float("talk.patience_per_sociability"))
	total += roundi(float(adventurer.liking - 50) / tuning.get_float("talk.patience_per_liking"))
	total += tuning.get_int("talk.patience_by_morale." + Reactions.morale_band(adventurer.morale, tuning))
	return clampi(total, tuning.get_int("talk.patience_min"), tuning.get_int("talk.patience_max"))


func patience_left(adventurer: Adventurer) -> int:
	return adventurer.patience_left


## "low" with talk.patience_low_at or less left, "high" with more than
## talk.patience_base, otherwise "steady". For their lines and asides only.
func patience_band(adventurer: Adventurer) -> String:
	if adventurer.patience_left <= tuning.get_int("talk.patience_low_at"):
		return "low"
	if adventurer.patience_left > tuning.get_int("talk.patience_base"):
		return "high"
	return "steady"


## An approach from data/talk/approaches.json, or {}.
func approach_def(approach: String) -> Dictionary:
	var found: Variant = (data.talk_approaches.get("approaches", {}) as Dictionary).get(approach, {})
	return found if found is Dictionary else {}


## A topic raised in an approach: it costs patience (the topic's cost, moved
## by the approach, never below 1), and the approach moves liking and trust
## as their temperament takes it. Pressing that lowers liking is remembered.
func take_approach(adventurer: Adventurer, topic_id: String, approach: String) -> void:
	var def := approach_def(approach)
	var topic_def: Dictionary = (data.talk_topics.get("topics", {}) as Dictionary).get(topic_id.get_slice(":", 0), {})
	var base_cost := int(topic_def.get("cost", 1))
	var cost := base_cost + int(def.get("patience", 0))
	var liking := int(def.get("liking", 0))
	var trust := int(def.get("trust", 0))
	for rule: Variant in def.get("rules", []):
		var score := adventurer.temperament(str(rule["trait"]), tuning)
		if rule.has("at_least") and score < int(rule["at_least"]):
			continue
		if rule.has("below") and score >= int(rule["below"]):
			continue
		cost += int(rule.get("patience", 0))
		liking += int(rule.get("liking", 0))
		trust += int(rule.get("trust", 0))
	cost = maxi(1, cost) if base_cost > 0 else 0
	adventurer.patience_left = maxi(0, adventurer.patience_left - cost)
	var liked := _talk_bond(adventurer, "liking", liking)
	_talk_bond(adventurer, "trust", trust)
	if liked < 0 and bool(def.get("pressed_event", false)):
		_write_event("pressed_hard", 1, {adventurer.id: "pressed", EventLog.CLERK: "pressed_them"})


## They tell the clerk a guarded fact: remembered, and it deepens their trust.
func confide(adventurer: Adventurer, fact: Dictionary) -> void:
	_write_event("confided", 2, {adventurer.id: "confided", EventLog.CLERK: "heard"},
		{"fact": str(fact["id"]), "kind": str(fact.get("kind", ""))})
	_talk_bond(adventurer, "trust", tuning.get_int("bond.confided_trust"))


## Moves trust or liking by what talk did. Gains are capped at
## talk.bond_cap_per_day each, per person per day; losses are not.
## Returns the change applied.
func _talk_bond(adventurer: Adventurer, field: String, change: int) -> int:
	if adventurer.talk_day != calendar.day:
		adventurer.talk_day = calendar.day
		adventurer.talk_trust_gained = 0
		adventurer.talk_liking_gained = 0
	var gained := adventurer.talk_trust_gained if field == "trust" else adventurer.talk_liking_gained
	if change > 0:
		change = mini(change, maxi(0, tuning.get_int("talk.bond_cap_per_day") - gained))
	var before: int = adventurer.get(field)
	adventurer.set(field, clampi(before + change, 0, 100))
	var applied: int = int(adventurer.get(field)) - before
	if applied > 0:
		if field == "trust":
			adventurer.talk_trust_gained += applied
		else:
			adventurer.talk_liking_gained += applied
	return applied


## After lines are said in a chat: whatever they referred to, the clerk now
## knows, and each memory told is marked told.
func _learn_from_lines(key: String, from_index: int) -> void:
	var conversation: Conversation = conversations.get(key)
	var speaker := find_adventurer(key.get_slice(":", 1))
	if conversation == null or speaker == null:
		return
	for i: int in range(from_index, conversation.transcript.size()):
		var line: Dictionary = conversation.transcript[i]
		if line["speaker"] != "adventurer" or not line.has("refs"):
			continue
		var refs: Dictionary = line["refs"]
		var told: Array = refs.get("events", [])
		if told.is_empty() and (refs.get("facts", []) as Array).is_empty() and (refs.get("people", []) as Array).is_empty():
			continue
		knowledge.add_heard(calendar.day, speaker.id, key, i, str(line["text"]), refs)
		for memory: Dictionary in speaker.memories:
			if told.has(int(memory["event"])):
				memory["told_clerk"] = true


## The quests the clerk knows this person went on, most recent first: the
## clerk sent them. Built from the clerk's knowledge only.
func known_quests_of(adventurer_id: String) -> Array[String]:
	var out: Array[String] = []
	for i: int in range(knowledge.entries.size() - 1, -1, -1):
		var entry: Dictionary = knowledge.entries[i]
		if entry["how"] == "heard":
			continue
		for event_id: Variant in entry["events"]:
			var event := events.find(int(event_id))
			if event["type"] == "sent_out" and (event["people"] as Dictionary).get(adventurer_id, "") == "member" \
					and not out.has(str(event["quest"])) and quests.has(str(event["quest"])):
				out.append(str(event["quest"]))
	return out


## The people on the roster the clerk has seen this person work with, or
## heard them name, most recent first. Built from the clerk's knowledge only.
func known_people_of(adventurer_id: String) -> Array[String]:
	var out: Array[String] = []
	for i: int in range(knowledge.entries.size() - 1, -1, -1):
		var entry: Dictionary = knowledge.entries[i]
		var found: Array = []
		if entry["how"] == "heard" and entry["from"] == adventurer_id:
			found = entry["about"]
		elif (entry["how"] == "overheard" or (entry["how"] == "saw" and (entry["events"] as Array).is_empty())) \
				and (entry["about"] as Array).has(adventurer_id):
			found = entry["about"]
		elif entry["how"] != "heard":
			for event_id: Variant in entry["events"]:
				var event := events.find(int(event_id))
				var people: Dictionary = event["people"]
				if event["type"] == "sent_out" and people.get(adventurer_id, "") == "member":
					found = people.keys()
		for other_id: Variant in found:
			var other := find_adventurer(str(other_id))
			if other != null and other.id != adventurer_id and other.on_roster and not out.has(other.id):
				out.append(other.id)
	return out


## A quest's title as the clerk knows it, or "".
func quest_title(quest_id: String) -> String:
	var quest: Quest = quests.get(quest_id)
	return quest.title if quest != null else ""


func _quest_titles() -> Dictionary:
	var out := {}
	for quest_id: Variant in quests:
		out[quest_id] = (quests[quest_id] as Quest).title
	return out


## Keeps the last lines chosen in a conversation, with why, for the F3 overlay.
func trace_line(key: String, trace: Dictionary, values: Dictionary) -> void:
	if trace.is_empty():
		return
	if not talk_traces.has(key):
		talk_traces[key] = []
	var entry := trace.duplicate(true)
	entry["values"] = values.duplicate()
	(talk_traces[key] as Array).append(entry)
	while (talk_traces[key] as Array).size() > 20:
		(talk_traces[key] as Array).pop_front()


# --- Relationships -------------------------------------------------------------


## Gives someone feelings toward everyone on the roster, and a pair with
## each, where they have none yet: on sign-up, and on walking back in.
func _ensure_relations(adventurer: Adventurer) -> void:
	for other: Adventurer in adventurers:
		if other != adventurer and other.on_roster and other.alive:
			relations.ensure(adventurer, other, tuning, quests_together, calendar.day)


## How a feels about b, for later systems: {"liking", "trust", "respect", "attraction"}, or {}.
func relation(a_id: String, b_id: String) -> Dictionary:
	var a := find_adventurer(a_id)
	if a == null or not a.relations.has(b_id):
		return {}
	return (a.relations[b_id] as Dictionary).duplicate()


## What an event does to how people feel about each other, by the rules in
## data/relations/events.json, applied in roster order; then any change of
## kind it brought about.
func _relate_from_event(event: Dictionary) -> void:
	var type := str(event["type"])
	if type == "relation_changed":
		return
	var facts: Dictionary = event["facts"]
	var moved: Dictionary = {}
	for rule: Dictionary in data.relations_rules:
		if str(rule.get("event", "")) != type:
			continue
		if rule.has("tier") and not (rule["tier"] as Array).has(str(facts.get("tier", ""))):
			continue
		var wanted: Variant = rule.get("fact", {})
		var fits := true
		if wanted is Dictionary:
			for key: Variant in wanted:
				if facts.get(str(key)) != wanted[key]:
					fits = false
		if not fits:
			continue
		var deltas := {}
		for field: String in ["liking", "trust", "respect"]:
			if rule.has(field):
				deltas[field] = int(rule[field])
		for from: Adventurer in _people_in_part(event, str(rule.get("from", ""))):
			for to: Adventurer in _people_in_part(event, str(rule.get("to", ""))):
				if from == to or not from.relations.has(to.id) or not _rule_fits(rule, from, to):
					continue
				if not relations.change(from, to, deltas, tuning).is_empty():
					moved[Chemistry.pair_key(from.id, to.id)] = [from, to]
	for key: Variant in moved:
		var pair: Array = moved[key]
		_update_kind(pair[0], pair[1])


## Everyone alive who played this part in the event, in roster order. "hall"
## is everyone in town who is not in it.
func _people_in_part(event: Dictionary, part: String) -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	for adventurer: Adventurer in adventurers:
		if part == "hall":
			if adventurer.is_in_town() and not (event["people"] as Dictionary).has(adventurer.id):
				out.append(adventurer)
		elif adventurer.alive and EventLog.part_of(event, adventurer.id) == part:
			out.append(adventurer)
	return out


func _rule_fits(rule: Dictionary, from: Adventurer, to: Adventurer) -> bool:
	var feelings: Dictionary = from.relations[to.id]
	if rule.has("from_liking_at_least") and int(feelings["liking"]) < int(rule["from_liking_at_least"]):
		return false
	if rule.has("from_liking_at_most") and int(feelings["liking"]) > int(rule["from_liking_at_most"]):
		return false
	if bool(rule.get("from_holds_grudge", false)) and int(feelings["liking"]) > tuning.get_int("relations.grudge_at"):
		return false
	if rule.has("from_trait") and from.temperament(str(rule["from_trait"]), tuning) < int(rule.get("from_trait_at_least", 0)):
		return false
	if rule.has("pair_kind") and relations.kind_of(from.id, to.id) != str(rule["pair_kind"]):
		return false
	return true


## Works out what a pair are to each other now. A change into or out of a
## friendship, grudge, feud, mentorship or rivalry is remembered by both, and
## by nobody else: it shows only in what they say and do.
func _update_kind(a: Adventurer, b: Adventurer) -> void:
	var changed := relations.update_kind(a, b, tuning, quests_together, calendar.day)
	if changed.is_empty():
		return
	if not Relations.REMEMBERED_KINDS.has(str(changed["from"])) and not Relations.REMEMBERED_KINDS.has(str(changed["to"])):
		return
	var record := relations.pair_of(a.id, b.id)
	_write_event("relation_changed", 3 if changed["to"] == "feud" else 2, {a.id: "party", b.id: "party"},
		{"from": str(changed["from"]), "to": str(changed["to"]), "who": str(record.get("who", ""))}, [], "", false)


func _update_kinds_of(adventurer: Adventurer) -> void:
	for other: Adventurer in adventurers:
		if other != adventurer and adventurer.relations.has(other.id):
			_update_kind(adventurer, other)


## At the end of each week, feelings nothing moved drift back toward where
## they started, and every pair's kind is looked at again.
func _drift_relations() -> void:
	relations.drift_week(adventurers, tuning)
	for i: int in range(adventurers.size()):
		for j: int in range(i + 1, adventurers.size()):
			if adventurers[i].relations.has(adventurers[j].id):
				_update_kind(adventurers[i], adventurers[j])


## A story beat moves how someone feels about another: {"with": id, "liking", ...}.
func _relation_effect(adventurer: Adventurer, value: Dictionary, both: bool) -> void:
	var other := find_adventurer(str(value.get("with", "")))
	if other == null:
		return
	var deltas := {}
	for field: String in Relations.FIELDS:
		if value.has(field):
			deltas[field] = int(value[field])
	relations.change(adventurer, other, deltas, tuning)
	if both:
		relations.change(other, adventurer, deltas, tuning)


func _liking_for(adventurer: Adventurer, other_id: String) -> int:
	return int((adventurer.relations.get(other_id, {}) as Dictionary).get("liking", 0))


func _in_romance(adventurer: Adventurer, romance: String) -> bool:
	for other_id: Variant in adventurer.relations:
		if str(relations.pair_of(adventurer.id, str(other_id)).get("romance", "")) == romance:
			return true
	return false


func _in_kind(adventurer: Adventurer, kind: String) -> bool:
	for other_id: Variant in adventurer.relations:
		if relations.kind_of(adventurer.id, str(other_id)) == kind:
			return true
	return false


# --- The hall ------------------------------------------------------------------


## Each morning, the day in the hall is decided (HallLife): who sits with
## whom, and what passes between them. The clerk sees the seating.
func _hall_life() -> void:
	var today := HallLife.run(self, calendar.day > 1)
	hall_tables = today["tables"]
	hall_standing = today["standing"]
	hall_exchanges = today["exchanges"]
	for table: Array in hall_tables:
		if table.size() >= 2:
			knowledge.add_seen(calendar.day, "%s sat together." % _join_names(_names_of_ids(table)), table)
	# What the clerk could overhear today, and the words of it, chosen now so
	# the note shows what the hall decided.
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|overheard:%d" % [rng_seed, calendar.day]).hash()
	var roster: Array = adventurers.map(func(person: Adventurer) -> String: return person.id)
	for index: int in HallLife.audible(hall_exchanges, exchange_bank, roster, tuning.get_int("hall.overheard_per_day")):
		var exchange := hall_exchanges[index]
		var a := find_adventurer(str(exchange["a"]))
		var b := find_adventurer(str(exchange["b"]))
		var picked := exchange_bank.choose(str(exchange["interaction"]), a, b, _exchange_facts(a, b), heard_exchanges,
			calendar.day, tuning.get_int("talk.repeat_days"), picker)
		exchange["audible"] = true
		exchange["read"] = false
		exchange["exchange_id"] = str(picked["exchange"]["id"]) if picked.has("exchange") else ""
		exchange["lines"] = exchange_bank.fill(picked["exchange"], a, b, picker) if picked.has("exchange") else []


## What is true of a pair, for choosing what they say to each other.
func _exchange_facts(a: Adventurer, b: Adventurer) -> Dictionary:
	var pair := relations.pair_of(a.id, b.id)
	var ab := _liking_for(a, b.id)
	var ba := _liking_for(b, a.id)
	return {
		"liking_ab": ab, "liking_ba": ba, "liking_min": mini(ab, ba),
		"kind": str(pair.get("kind", "none")), "romance": str(pair.get("romance", "")),
		"compatibility": int(pair.get("compatibility", 50)), "feud": str(pair.get("kind", "")) == "feud",
		"grieving": Grief.is_grieving(a, calendar.day) or Grief.is_grieving(b, calendar.day),
		"morale_band": Reactions.morale_band(a.morale, tuning), "condition": a.condition_name().to_lower().replace(" ", "_"),
	}


## Fallings-out the clerk knows of for this person, as ids: an overheard
## argument, or someone they named as not to go out with. One the clerk
## has already seen patched up is left out. Built from the clerk's knowledge only.
func known_fallings_out(adventurer_id: String) -> Array[String]:
	var out: Array[String] = []
	var settled := {}
	for entry: Dictionary in knowledge.entries:
		var others: Array = []
		for event_id: Variant in entry["events"]:
			var event := events.find(int(event_id))
			var facts: Dictionary = event.get("facts", {})
			if event.get("type", "") == "hall_exchange" and str(facts.get("interaction", "")) == "argument" \
					and entry["how"] == "overheard" and (entry["about"] as Array).has(adventurer_id):
				others = entry["about"]
			if event.get("type", "") == "mediated" and bool(facts.get("worked", false)) \
					and (event["people"] as Dictionary).get(adventurer_id, "") == "asked":
				settled[str(facts.get("with", ""))] = true
		if entry["how"] == "heard" and entry["from"] == adventurer_id:
			others = entry.get("falling_out", [])
		for other_id: Variant in others:
			var other := find_adventurer(str(other_id))
			if other != null and other.id != adventurer_id and other.on_roster and not out.has(other.id):
				out.append(other.id)
	return out.filter(func(id: String) -> bool: return not settled.has(id))


## The clerk asks someone to make it up with another. It works on a roll of
## mediate.base_percent, plus trust in the clerk above 50 over 2, plus
## empathy above 50 over 4, less how far their liking sits below the grudge
## line, with the approach's own adjustment. If it works their liking rises
## by mediate.liking and they sit with the other next morning, once every
## side that holds something has let it go; if not, trust in the clerk falls. Either way it is a mediated event. Returns {"worked", "percent"}.
func mediate(adventurer: Adventurer, other: Adventurer, approach: String, roll: int) -> Dictionary:
	mediated_on[Relations.direction_key(adventurer.id, other.id)] = calendar.day
	var percent := tuning.get_int("mediate.base_percent")
	percent += maxi(0, adventurer.trust - 50) / 2
	percent += maxi(0, adventurer.temperament("empathy", tuning) - 50) / 4
	percent -= maxi(0, tuning.get_int("relations.grudge_at") - _liking_for(adventurer, other.id))
	percent += int(approach_def(approach).get("mediate", 0))
	var worked := roll <= percent
	if worked:
		relations.change(adventurer, other, {"liking": tuning.get_int("mediate.liking")}, tuning)
		var pair := relations.pair_of(adventurer.id, other.id)
		if not pair.has("patched"):
			pair["patched"] = {}
		pair["patched"][adventurer.id] = calendar.day + 1
		_update_kind(adventurer, other)
	else:
		_talk_bond(adventurer, "trust", tuning.get_int("mediate.failed_trust"))
	_write_event("mediated", 2, {adventurer.id: "asked", other.id: "about", EventLog.CLERK: "mediated"},
		{"with": other.id, "worked": worked, "percent": percent})
	return {"worked": worked, "percent": percent}


## The person on the roster they like best, if they like anyone at all, or null.
func dearest_of(adventurer: Adventurer) -> Adventurer:
	var best: Adventurer = null
	for other: Adventurer in adventurers:
		if other == adventurer or not other.on_roster or not other.alive or not adventurer.relations.has(other.id):
			continue
		if _liking_for(adventurer, other.id) > 0 and (best == null or _liking_for(adventurer, other.id) > _liking_for(adventurer, best.id)):
			best = other
	return best


## Someone on the roster they would rather not go out with: a grudge they
## hold, a feud, or someone they trust relations.distrust_at or less. The
## one they like least, or null.
func shunned_by(adventurer: Adventurer) -> Adventurer:
	var worst: Adventurer = null
	for other: Adventurer in adventurers:
		if other == adventurer or not other.on_roster or not other.alive or not adventurer.relations.has(other.id):
			continue
		var pair := relations.pair_of(adventurer.id, other.id)
		var kind := str(pair.get("kind", "none"))
		var shuns := kind == "feud" or (kind == "grudge" and str(pair.get("who", "")) == adventurer.id) \
			or int(adventurer.relations[other.id]["trust"]) <= tuning.get_int("relations.distrust_at")
		if shuns and (worst == null or _liking_for(adventurer, other.id) < _liking_for(adventurer, worst.id)):
			worst = other
	return worst


## The table they sit at today, or -1.
func _unused_marker() -> void:
	pass


## Today's exchanges the clerk could listen in on: which table, and whether
## they have. Never who or what: the bubble shows only where.
func _audible_view() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(hall_exchanges.size()):
		var exchange := hall_exchanges[i]
		if bool(exchange.get("audible", false)):
			out.append({"day": calendar.day, "index": i, "table": int(exchange.get("table", -1)), "read": bool(exchange.get("read", false))})
	return out


## The table they sit at today, or -1.
func _table_of(adventurer_id: String) -> int:
	for t: int in range(hall_tables.size()):
		if (hall_tables[t] as Array).has(adventurer_id):
			return t
	return -1


## The two or three people the clerk has seen them sit with most over the
## last hall.company_days days, by name. Never a number.
func _company_of(adventurer: Adventurer) -> Array[String]:
	var counts := {}
	var since := calendar.day - tuning.get_int("hall.company_days")
	for entry: Dictionary in knowledge.entries:
		if entry["how"] != "saw" or not (entry["events"] as Array).is_empty() or int(entry["day"]) < since:
			continue
		var about: Array = entry["about"]
		if not about.has(adventurer.id):
			continue
		for other_id: Variant in about:
			if other_id != adventurer.id:
				counts[other_id] = int(counts.get(other_id, 0)) + 1
	var ids := counts.keys()
	ids.sort_custom(func(x: Variant, y: Variant) -> bool:
		if counts[x] != counts[y]:
			return int(counts[x]) > int(counts[y])
		return str(x) < str(y))
	var out: Array[String] = []
	for other_id: Variant in ids.slice(0, 3):
		var other := find_adventurer(str(other_id))
		if other != null:
			out.append(other.name)
	return out


func _names_of_ids(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id: Variant in ids:
		var adventurer := find_adventurer(str(id))
		out.append(adventurer.name if adventurer != null else str(id))
	return out


## How many pairs of rivals a party holds.
func _rival_pairs(members: Array[Adventurer]) -> int:
	var count := 0
	for i: int in range(members.size()):
		for j: int in range(i + 1, members.size()):
			if relations.kind_of(members[i].id, members[j].id) == "rivals":
				count += 1
	return count


# --- The record --------------------------------------------------------------


## Writes an event to the log, as it really happened, and lets everyone in it
## form their own memory of it. Anyone away from town forms it on the day
## they come back; the dead form none. Returns the event's id.
func _write_event(type: String, size: int, people: Dictionary, facts: Dictionary = {},
		witnesses: Array = [], quest_id: String = "", clerk_knows: bool = true) -> int:
	var event_id := events.write(calendar.day, type, size, people, facts, witnesses, quest_id, clerk_knows)
	var event := events.find(event_id)
	if clerk_knows:
		knowledge.add_event(calendar.day, event, ClerkKnowledge.describe(event, data.lines_generic, _name_map(), _quest_titles(), data))
	for person_id: String in EventLog.rememberers(event):
		var adventurer := find_adventurer(person_id)
		if adventurer == null or not adventurer.alive:
			continue
		if adventurer.place == Adventurer.Place.AWAY:
			adventurer.pending_memories.append({"event": event_id, "part": EventLog.part_of(event, person_id)})
		else:
			_form_memory(adventurer, event)
	_relate_from_event(event)
	return event_id


func _form_memory(adventurer: Adventurer, event: Dictionary) -> void:
	Memory.form(adventurer, event, EventLog.part_of(event, adventurer.id), calendar.day, data.appraisal, tuning,
		_closeness(adventurer, event))


## Back in town: they form the memories of what happened while they were away.
func _form_pending(adventurer: Adventurer) -> void:
	for pending: Dictionary in adventurer.pending_memories:
		var event := events.find(int(pending["event"]))
		if not event.is_empty():
			_form_memory(adventurer, event)
	adventurer.pending_memories.clear()


## How much they like whoever the event is about (the most, if several), or
## null if it is about nobody else.
func _closeness(adventurer: Adventurer, event: Dictionary) -> Variant:
	# A change between two people is felt for what it is, not scaled by how
	# much they like the other: a grudge would otherwise barely register.
	if str(event["type"]) == "relation_changed":
		return null
	var best: Variant = null
	for other_id: String in EventLog.subjects_for(event, adventurer.id):
		var other := find_adventurer(other_id)
		if other == null:
			continue
		var feeling := _feeling_toward(adventurer, other)
		if best == null or feeling > float(best):
			best = feeling
	return best


## How a feels about b: their chemistry, warmed by quests finished together.
func feeling_toward(a: Adventurer, b: Adventurer) -> float:
	return _feeling_toward(a, b)


func _feeling_toward(a: Adventurer, b: Adventurer) -> float:
	return Chemistry.feeling(a, b, tuning)


## Ids of everyone in the hall not already in people, in roster order. With
## no gossip yet, news the whole hall sees (a death, someone marked dead,
## someone walking back in, someone leaving) reaches them this way.
func _in_hall(people: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for adventurer: Adventurer in adventurers:
		if adventurer.is_in_town() and not people.has(adventurer.id):
			out.append(adventurer.id)
	return out


## The file's class or rank changed. field is "class" or "rank"; filed is the
## class, or the rank letter, now on file.
func _write_filed(adventurer: Adventurer, field: String, filed: String, explained: bool) -> void:
	var claimed := adventurer.class_claimed
	var direction := "back" if filed == claimed else "away"
	if field == "rank":
		claimed = data.rank_letter(adventurer.claimed_rank)
		var gap := data.rank_value(filed) - adventurer.claimed_rank
		direction = "at" if gap == 0 else ("above" if gap > 0 else ("below_explained" if explained else "below"))
	_write_event("filed", 2 if direction == "away" else 1, {adventurer.id: "filed", EventLog.CLERK: "filed_them"},
		{"field": field, "claimed": claimed, "filed": filed, "direction": direction, "explained": explained})


## A party sets out: on a quest, or after another party.
func _write_sent_out(party: Party, quest: Quest, members: Array[Adventurer]) -> void:
	var people := {}
	var dread_for: Array[String] = []
	for adventurer: Adventurer in members:
		people[adventurer.id] = "member"
		if adventurer.dreads.any(func(tag: String) -> bool: return quest.visible_tags.has(tag)):
			dread_for.append(adventurer.id)
	people[EventLog.CLERK] = "sent_them"
	_write_event("sent_out", 1, people, {"kind": party.kind, "tags": quest.visible_tags.duplicate(), "dread_for": dread_for},
		party.member_ids.duplicate(), quest.id)


## What happened on the road, and the return, for a party being debriefed:
## who would not turn back, whom a talent spared, who was hurt, who died, who
## met a hidden hazard they dread, and the return itself. Built only from what
## the simulation already decided. returned holds the facts of the return.
func _write_trip_events(party: Party, quest: Quest, returned: Dictionary) -> void:
	var survivors := party.survivor_ids()
	# One quest can only move a pair's feelings so far (relations.quest_cap).
	relations.set_cap("party:%d" % party.id, party.talents.get("warm_up", {}))
	if not party.pressed_on_by.is_empty():
		var pressing := {party.pressed_on_by: "pressed_on"}
		for member_id: String in party.member_ids:
			if member_id != party.pressed_on_by:
				pressing[member_id] = "member"
		var went_badly := not bool(returned.get("completed", false)) \
			or party.member_ids.any(func(id: String) -> bool: return party.fates[id] != Outcome.FATE_NONE)
		_write_event("pressed_on", 3, pressing, {"went_badly": went_badly}, survivors, quest.id)
	for save: Dictionary in party.spared:
		_write_event("took_the_blow", 4 if bool(save["life"]) else 3,
			{str(save["holder"]): "shielded", str(save["spared"]): "spared"}, {"life": bool(save["life"])},
			survivors, quest.id, false)
	for member_id: String in party.member_ids:
		var fate: String = party.fates[member_id]
		if fate != Outcome.FATE_HURT and fate != Outcome.FATE_BADLY_HURT:
			continue
		var badly := fate == Outcome.FATE_BADLY_HURT
		var hurt_people := {member_id: "hurt"}
		for other_id: String in survivors:
			if other_id != member_id:
				hurt_people[other_id] = "saw"
		_write_event("hurt", 3 if badly else 2, hurt_people,
			{"condition": Adventurer.CONDITION_NAMES[Adventurer.Condition.BADLY_HURT if badly else Adventurer.Condition.HURT]},
			survivors, quest.id)
	for member_id: String in party.member_ids:
		if party.fates[member_id] != Outcome.FATE_DEAD:
			continue
		var died_people := {member_id: "died"}
		for other_id: String in survivors:
			died_people[other_id] = "saw"
		var hall := _in_hall(died_people)
		for adventurer_id: String in hall:
			died_people[adventurer_id] = "in_hall"
		_write_event("died", 5, died_people, {}, survivors + hall, quest.id)
	Grief.on_deaths(self, party.member_ids.filter(func(id: String) -> bool: return party.fates[id] == Outcome.FATE_DEAD))
	for member_id: String in survivors:
		var adventurer := find_adventurer(member_id)
		for tag: String in adventurer.dreads:
			if quest.hidden_hazards.has(tag):
				_write_event("found_dread", 3, {member_id: "faced"}, {"tag": tag}, survivors, quest.id, false)
				break
	var people := {}
	for member_id: String in survivors:
		people[member_id] = "member"
	people[EventLog.CLERK] = "debriefed"
	var tier_id := str(party.tier.get("id", ""))
	var size_path := "memory.quest_size_by_tier." + tier_id
	var facts := returned.duplicate(true)
	facts.merge({
		"tier": tier_id,
		"tier_name": str(party.tier.get("name", "")),
		"posted_rank": data.rank_letter(quest.player_rating) if quest.player_rating > 0 else "",
		"true_rank": data.rank_letter(quest.true_rank),
		"tags": quest.visible_tags.duplicate(),
		"hidden": quest.hidden_hazards.duplicate(),
	}, true)
	_write_event("quest_returned", tuning.get_int(size_path) if tuning.has(size_path) else 2, people, facts,
		survivors, quest.id)
	relations.clear_cap()


## Someone asked for work and was answered: "granted", "refused_with_reason",
## "refused_no_reason", or "ignored".
func _write_asked_for_work(adventurer: Adventurer, answer: String) -> void:
	var curt := answer == "refused_no_reason" or answer == "ignored"
	_write_event("asked_for_work", 2 if curt else 1, {adventurer.id: "asked", EventLog.CLERK: "answered"},
		{"answer": answer, "wanted": str(request_quests.get(adventurer.id, "")), "kind": str(request_kinds.get(adventurer.id, "work")),
		"person": str(request_people.get(adventurer.id, ""))})


## They blame the clerk for a friend's bad injury or death when the debrief
## shows the quest was harder than the clerk posted it. They can see both on
## the slip after the debrief, so this uses only what they know.
func _blames_clerk(adventurer: Adventurer, party: Party, quest: Quest) -> bool:
	if quest.player_rating <= 0 or quest.player_rating >= quest.true_rank:
		return false
	for other_id: String in party.member_ids:
		var fate: String = party.fates[other_id]
		if other_id == adventurer.id or (fate != Outcome.FATE_BADLY_HURT and fate != Outcome.FATE_DEAD):
			continue
		var other := find_adventurer(other_id)
		if other != null and _feeling_toward(adventurer, other) >= tuning.get_float("memory.friend_at"):
			return true
	return false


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
		return HallTalk.new(self, adventurer, conversation)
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
	if key.begins_with("request:"):
		var asking := find_adventurer(key.trim_prefix("request:"))
		if asking == null:
			return null
		return _request_context(asking, conversation)
	if key.begins_with("debrief:"):
		var party := find_party(int(key.trim_prefix("debrief:")))
		if party == null or party.is_search() or party.state != Party.State.DEBRIEFED:
			return null
		return _debrief_context(party, conversation)
	if key.begins_with("trade:"):
		var trader := find_trader(key.trim_prefix("trade:"))
		if trader == null or not trader.visiting:
			return null
		return _trade_context(trader, conversation)
	if key.begins_with("story:"):
		var teller := find_adventurer(key.trim_prefix("story:"))
		if teller == null or teller.story_beat.is_empty():
			return null
		return _story_context(teller, conversation)
	return null


func _debrief_context(party: Party, conversation: Conversation) -> DebriefTalk:
	var everyone: Array = []
	for member_id: String in party.member_ids:
		everyone.append(find_adventurer(member_id))
	var others: Array = []
	for quest_id: String in board + intake:
		others.append(quests[quest_id])
	return DebriefTalk.new(data, party, quests[party.quest_id], everyone, conversation, {
		"budget": money.desk_budget,
		"quests_together": quests_together,
		"others": others,
		"bargain_seed": "%d|bargain:%s" % [rng_seed, debrief_key(party.id)],
	})


func _trade_context(trader: Market.Trader, conversation: Conversation) -> TradeTalk:
	var priced := _price_bill(trader, trader.bill_buys, trader.bill_sells)
	return TradeTalk.new(data, trader, conversation, {
		"list_spend": int(priced.get("spend", 0)),
		"list_earn": int(priced.get("earn", 0)),
		"bargain_seed": "%d|bargain:%s:%d" % [rng_seed, trade_key(trader.id), trader.visit_day],
	})


## The haggle a conversation is about, or null.
func _bargain_for(key: String) -> Bargain:
	if key.begins_with("debrief:"):
		var party := find_party(int(key.trim_prefix("debrief:")))
		return party.bargain if party != null else null
	if key.begins_with("trade:"):
		var trader := find_trader(key.trim_prefix("trade:"))
		return trader.bargain if trader != null else null
	return null


## After a strike: the price on the table follows the terms.
func _after_strike(key: String) -> void:
	if key.begins_with("debrief:"):
		var party := find_party(int(key.trim_prefix("debrief:")))
		party.loot_price = DebriefTalk.price_now(party, find_adventurer(party.seller_id), data)


## After anything said or done in a haggle: an agreed price is paid, and a
## sale turned down, or left hanging when the talk ends, is noticed.
func _settle_bargain(key: String) -> void:
	if key.begins_with("trade:"):
		var trader := find_trader(key.trim_prefix("trade:"))
		if trader != null and trader.bargain != null and trader.bargain.walked and not trader.walk_noted:
			trader.walk_noted = true
			trader.standing = clampi(trader.standing + tuning.get_int("trade_bargain.standing_walked_off"), 0, 100)
			_log("%s lost patience with your haggling." % trader.name)
		return
	if not key.begins_with("debrief:"):
		return
	var party := find_party(int(key.trim_prefix("debrief:")))
	if party == null or party.loot.is_empty() or party.loot_bought:
		return
	var seller := find_adventurer(party.seller_id)
	if party.bargain != null and party.bargain.phase == Bargain.ACCEPTED:
		var price := DebriefTalk.price_now(party, seller, data)
		if money.can_afford(price):
			_buy_lot(party, price)
			return
		party.loot_declined = true
	var debrief_talk: Conversation = conversations.get(key)
	var ended := debrief_talk == null or not debrief_talk.is_open()
	# Walking away from a price they named is turning it down.
	if ended and party.bargain != null and party.bargain.is_open():
		party.bargain.decline()
		party.loot_declined = true
	if party.loot_declined and party.bargain != null and party.bargain.phase != Bargain.DECLINED:
		party.bargain.decline()
	if party.loot_declined and not party.loot_settled:
		party.loot_settled = true
		if seller != null:
			_react(seller, "loot_declined")
		_log("Turned down what the party back from \"%s\" brought back." % _quest_title(party))


## At the end of the day, any debrief still open is over.
func _close_debriefs() -> void:
	for party: Party in parties:
		var key := debrief_key(party.id)
		var debrief_talk: Conversation = conversations.get(key)
		if debrief_talk != null and debrief_talk.is_open():
			debrief_talk.finish("day_over")
			_settle_bargain(key)


func _story_context(teller: Adventurer, conversation: Conversation) -> Story:
	var beat := Story.beat_of(teller.sheet, teller.story_beat)
	var with_id := str(beat.get("with", ""))
	return Story.new(data, teller, beat, conversation, find_adventurer(with_id) if not with_id.is_empty() else null)


## The quest they asked for, while it is still on the board.
func _request_context(asking: Adventurer, conversation: Conversation) -> Object:
	var kind := str(request_kinds.get(asking.id, "work"))
	if kind == "farewell":
		var pending: Dictionary = farewell_reasons.get(asking.id, {})
		var reason := str(pending.get("reason", "loyalty"))
		var offer := Farewell.promise_kind(reason)
		return Farewell.new(data, asking, conversation, tuning, reason, str(pending.get("follows", "")),
			promise_clerk_words(asking, offer, "") if not offer.is_empty() else "")
	var wanted: Quest = null
	var quest_id := str(request_quests.get(asking.id, ""))
	if board.has(quest_id):
		wanted = quests[quest_id]
	var person := find_adventurer(str(request_people.get(asking.id, "")))
	var promise_kind := "send_with" if kind == "with" else ("keep_apart" if kind == "not_with" else "")
	return WorkRequest.new(data, asking, conversation, wanted, kind, person,
		promise_clerk_words(asking, promise_kind, person.id) if person != null else "")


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
			_write_event("turned_away", 2, {applicant.id: "walked_out"}, {"how": "walked_out"})
		"turned_away":
			_log("Turned away %s." % applicant.name)
			_write_event("turned_away", 2, {applicant.id: "turned_away", EventLog.CLERK: "turned_them_away"},
				{"how": "turned_away"})
		_:
			return
	applicant.place = Adventurer.Place.LEFT
	applicants.erase(applicant.id)
	_current_week().applicants_lost += 1


## Something happened to an adventurer: their loyalty and morale move as
## their sheet says. A default reaction to a friend's injury is scaled by
## their empathy. options may carry "morale_cushion": percent off any morale loss.
func _react(adventurer: Adventurer, event: String, options: Dictionary = {}) -> void:
	var all := {
		"empathy": adventurer.temperament("empathy", tuning),
		"empathy_norm": tuning.get_int("temperament.empathy_norm"),
		"welcome_reason_at": tuning.get_int("bond.welcome_reason_at"),
		"welcome_reason_morale": tuning.get_int("bond.welcome_reason_morale"),
	}
	all.merge(options, true)
	Reactions.fire(adventurer, event, data.default_reactions, all)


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



## Ids of everyone this adventurer has completed a quest with.
func quested_with(adventurer_id: String) -> Array:
	var out: Array = []
	for key: Variant in quests_together:
		var pair := str(key).split("|")
		if pair.has(adventurer_id):
			out.append(pair[1] if pair[0] == adventurer_id else pair[0])
	return out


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
	party.talents = Talents.combine(members, data)
	var extras := _fit_extras(members, quest, party.talents)
	extras["armoury"] = kit
	party.fit = Fit.breakdown(_fit_members(members), _fit_quest(quest), data, extras)
	party.roll = _next_roll()
	party.margin = Outcome.margin(int(party.fit["fit"]), party.roll)
	party.tier = Outcome.tier_for_margin(party.margin, tuning)
	_maybe_press_on(party, members)
	var cap := float(party.talents["work_multiplier_cap"])
	if cap >= 0.0 and float(party.tier["work_multiplier"]) > cap:
		party.tier = party.tier.duplicate()
		party.tier["work_multiplier"] = cap
	party.work_days = Outcome.work_days(quest.work_days, party.tier, tuning)
	party.fates = Outcome.roll_harm(party.member_ids, party.tier, rng)
	_apply_harm_talents(party, quest)
	party.soaked = Loot.apply_soak(party.fates, party.member_ids, Loot.soak(kit, data))
	var knees_days := _apply_trip_penalties(party, members, quest)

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
	party.return_day += knees_days
	var sooner := int(party.talents["days_away_less"])
	if sooner > 0:
		var soonest := calendar.day + 2 * quest.distance_days + tuning.get_int("duration.min_work_days")
		party.return_day = maxi(soonest, party.return_day - sooner)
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
		search.fit = _rescue_fit(members, quest)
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
## A Retreat may become a Costly success if someone brave enough will not let
## the party turn back. The chance comes from the bravest member's courage,
## drawn with a generator of the party's own; pressing on gets someone badly hurt.
func _maybe_press_on(party: Party, members: Array[Adventurer]) -> void:
	if str(party.tier["id"]) != "retreat" or members.is_empty():
		return
	var bravest := members[0]
	for adventurer: Adventurer in members:
		if adventurer.temperament("courage", tuning) > bravest.temperament("courage", tuning):
			bravest = adventurer
	var chance := (bravest.temperament("courage", tuning) - 50) * tuning.get_int("temperament.press_on_percent_per_point")
	# Rivals push each other on.
	chance += _rival_pairs(members) * tuning.get_int("rivals.press_on_percent")
	if chance <= 0:
		return
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|press_on:%d" % [rng_seed, party.id]).hash()
	if picker.randi_range(1, 100) > chance:
		return
	var pressed := Outcome.tier_by_id("costly_success", tuning).duplicate()
	pressed["harm"] = "one_badly_hurt"
	party.tier = pressed
	party.pressed_on_by = bravest.id


## Talents that change who comes home hurt, after the harm is drawn: Shield
## wall takes the one injury, Hold the line saves one life (if the party comes
## home at all), Shoulder to the Door and the like spare one ally an injury.
func _apply_harm_talents(party: Party, quest: Quest) -> void:
	var hurt_fates := [Outcome.FATE_HURT, Outcome.FATE_BADLY_HURT]
	var shield := str(party.talents["takes_one_hurt"])
	var harm := str(party.tier["harm"])
	if not shield.is_empty() and (harm == "one_hurt" or harm == "one_badly_hurt"):
		for member_id: String in party.member_ids:
			if member_id != shield and hurt_fates.has(party.fates[member_id]):
				party.fates[shield] = party.fates[member_id]
				party.fates[member_id] = Outcome.FATE_NONE
				party.spared.append({"holder": shield, "spared": member_id, "life": false})
				break
	var saver := str(party.talents["prevents_one_death"])
	if not saver.is_empty() and bool(party.tier["returns"]):
		for member_id: String in party.member_ids:
			if party.fates[member_id] == Outcome.FATE_DEAD:
				party.fates[member_id] = Outcome.FATE_BADLY_HURT
				if member_id != saver:
					party.spared.append({"holder": saver, "spared": member_id, "life": true})
				break
	for guard: Dictionary in party.talents["injury_guards"]:
		var tags: Array = guard["tags"]
		if not tags.is_empty() and not tags.any(func(tag: Variant) -> bool:
				return quest.visible_tags.has(str(tag)) or quest.hidden_hazards.has(str(tag))):
			continue
		for member_id: String in party.member_ids:
			if member_id != str(guard["id"]) and hurt_fates.has(party.fates[member_id]):
				party.fates[member_id] = Outcome.FATE_NONE
				party.spared.append({"holder": str(guard["id"]), "spared": member_id, "life": false})
				break


## Long trips are hard on some: anyone whose sheet has a trip_penalty slows
## the party on a quest far enough out, and comes home hurt if nothing worse
## happened. Returns the extra days.
func _apply_trip_penalties(party: Party, members: Array[Adventurer], quest: Quest) -> int:
	var extra := 0
	for adventurer: Adventurer in members:
		var penalty: Variant = adventurer.sheet.get("trip_penalty", {})
		if not penalty is Dictionary or quest.distance_days < int((penalty as Dictionary).get("from_distance", 999)):
			continue
		extra = maxi(extra, int(penalty.get("extra_days", 0)))
		if str(penalty.get("comes_back", "")) == "hurt" and party.fates[adventurer.id] == Outcome.FATE_NONE:
			party.fates[adventurer.id] = Outcome.FATE_HURT
	return extra


## What the party brings as a whole: chemistry, talents for this quest,
## attributes, kit, and how ready it is for hidden hazards (the best of a
## talent or an expert's field skill for each tag, plus Wisdom).
func _fit_extras(members: Array[Adventurer], quest: Quest, combined: Dictionary) -> Dictionary:
	var talent_relief: Dictionary = combined["hazard_relief"]
	var field_relief := FieldSkills.relief(members, tuning)
	var wisdom := Attributes.wisdom_relief(members, tuning)
	var relief := {}
	for tag: String in data.tags:
		var percent := maxi(int(talent_relief.get(tag, 0)), int(field_relief.get(tag, 0))) + wisdom
		if percent > 0:
			relief[tag] = mini(100, percent)
	var kit := 0
	for adventurer: Adventurer in members:
		kit += adventurer.kit_fit()
	return {
		"bonus": float(_rival_pairs(members)) * tuning.get_float("rivals.fit"),
		"cohesion": Chemistry.party_cohesion(members, combined, tuning),
		"talent_fit": Talents.fit_bonus(combined, quest.visible_tags, quest.work_days),
		"attribute_fit": Attributes.fit_bonus(members, quest.visible_tags + quest.hidden_hazards, tuning),
		"kit": float(kit),
		"hazard_relief": relief,
	}


## The fit of a rescue party: as for a quest, plus a bonus for only having to
## get people out.
func _rescue_fit(members: Array[Adventurer], quest: Quest) -> Dictionary:
	var extras := _fit_extras(members, quest, Talents.combine(members, data))
	extras["bonus"] = tuning.get_float("search.rescue_fit_bonus")
	return Fit.breakdown(_fit_members(members), _fit_quest(quest), data, extras)


func _fit_members(members: Array[Adventurer]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for adventurer: Adventurer in members:
		out.append({
			"skills": adventurer.skills,
			"rank": adventurer.true_rank,
			"hurt": adventurer.condition == Adventurer.Condition.HURT,
			"misfiled": adventurer.is_misfiled(),
			"morale": adventurer.morale,
			"discipline": adventurer.temperament("discipline", tuning),
		})
	return out


func _fit_quest(quest: Quest) -> Dictionary:
	return {
		"true_rank": quest.true_rank,
		"party_size": quest.party_size,
		"visible_tags": quest.visible_tags,
		"hidden_hazards": quest.hidden_hazards,
		"work_days": quest.work_days,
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


## Puts a new item in the armoury. wear is "worn", "sound" or "fine": what
## the piece is worth against a sound one when it is sold on.
func _store(item_id: String, wear: String = "sound") -> void:
	armoury.append({"uid": _new_uid(), "item": item_id, "lent": 0, "lost": false, "wear": wear})


## What an armoury entry is worth against a sound one, in percent.
func _wear_percent(entry: Dictionary) -> float:
	return Market.wear_value(str(entry.get("wear", "sound")), tuning)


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
	var terms_talk: Conversation = conversations.get(trade_key(trader.id))
	if terms_talk != null and terms_talk.is_open():
		terms_talk.finish("left")
	trader.visiting = false
	trader.stock.clear()
	trader.greeting = ""
	trader.bill_buys.clear()
	trader.bill_sells.clear()
	trader.bargain = null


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


func _pick_line(talk_rng: RandomNumberGenerator, lines: Array) -> String:
	if lines.is_empty():
		return ""
	return str(lines[talk_rng.randi_range(0, lines.size() - 1)])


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


func _done_refused(message: String, extra: Dictionary) -> Dictionary:
	var out := _refuse(message)
	out.merge(extra)
	return out


func _done(extra: Dictionary = {}) -> Dictionary:
	var out := {"ok": true}
	out.merge(extra)
	return out
