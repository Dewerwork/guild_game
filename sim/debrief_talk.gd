class_name DebriefTalk
extends RefCounted
## The context for a returning party's debrief at the desk. Runs
## data/dialog/debrief.json.
##
## The party gives the gist: how it went, who is hurt or dead, the pay. Then
## the clerk can ask about the job (its true rank, the hands it needed, any
## hidden hazard, the client, what is left out there), about the party (how
## each one did, how they got on, how they are holding up, the kit), and about
## what they brought back, which they will sell to the guild after a haggle
## (see Bargain), and, once someone has hinted at something they saw off the
## road, what it was (regional map M7, RoadSights). Asking is free, and each
## question is asked once.
##
## The party are witnesses, not oracles. Someone who would lie about the job
## (tells_true, through Honesty) keeps quiet about a hidden hazard and calls
## worn goods sound, and shades what they say about the others by how they
## feel about them, and speaks up for themselves. Everything they could say is settled at the
## stamp (DebriefTalk.assess); asking only decides what they say.
##
## It holds no state between calls. What has been told lives on the Party and
## the Quest; the rest lives on the Conversation. Scratch fields such as the
## answerer last only through one choice, which is all a line needs.

const BANDS: Array[String] = ["froze", "struggled", "held", "carried"]
const JOB_QUESTIONS: Array[String] = ["ask_rank", "ask_hands", "ask_hazards", "ask_client", "ask_out_there"]
const MEMBER_QUESTIONS: Array[String] = ["ask_member_1", "ask_member_2", "ask_member_3", "ask_member_4"]
const LOOT_ARGUMENTS: Array[String] = ["worn", "guild", "pressure", "work", "halfway"]

const SPEC := {
	"public": ["has_loot", "solo", "members_at_least", "survivors_at_least", "carried_kit", "loot_open",
		"picked_any", "can_afford", "unasked_in", "price_named", "haggle_phase", "saw_work", "walked_road", "in_layers",
		"guild_work", "set_price"],
	"private": ["outcome", "result", "pressed_on", "hazard_choice", "anyone_dead", "rescued", "has_share", "rank_vs_slip",
		"never_got_there", "lost_on_return", "hard_way_home", "followed_home", "used_kit", "told_in_parts",
		"size_vs_form", "has_hazards", "owns_up", "shows_tell", "client_knew", "has_rumour", "back_on_board",
		"subject_dead", "answer_self", "told_band", "honest_answer", "file_gap", "strength", "strike",
		"walked_off", "plot_job", "told_in_beats"],
	"effects": ["voices", "spirits", "answer_by", "ask_about", "tell", "hear_rumour", "open_price", "argue",
		"accept_price", "decline_price", "parts", "answer_road", "answer_seen", "plot_observed", "plot_answer",
		"sight_hint", "answer_sight"],
	"lookups": ["first_member", "second_member", "third_member", "fourth_member", "price_words",
		"pressed_on_name", "pushed_on_name", "held_back_names", "dead_names", "rescued_names", "hurt_report", "payment", "guild_fee", "share",
		"loot_list", "asking", "true_job", "claimed", "true_size", "form_size", "hazard_report",
		"answerer_first", "subject_first", "get_on_report", "kit_report", "loot_report", "rumour",
		"rumour_title", "goodbyes", "road_name", "encounter_line", "kit_used_line", "answer_text", "plot_opening"],
	"public_lookups": ["first_member", "second_member", "third_member", "fourth_member", "price_words"],
	"speakers": ["clerk", "lead", "answerer", "seller", "voice", "narrator"],
	"end_reasons": ["filed", "day_over"],
	"required_choices": ["goodbye", "ask_rank", "ask_hands", "ask_hazards", "talk_price", "accept_price",
		"decline_price"],
	"notes": true,
	"patience_costs": "",
}

var data: GameData
var party: Party
var quest: Quest
## Everyone sent, in order, the dead included.
var members: Array = []
var conversation: Conversation
## The desk budget now, for whether the clerk can afford the price.
var budget: int = 0
## Pair key -> quests finished together, for how a pair gets on.
var quests_together: Dictionary = {}
## Other quests on the board or at the desk, for rumours.
var others: Array = []
## Seed for the haggle's bar.
var bargain_seed: String = ""
## The clerk's knowledge, for what is on file about the party.
var file: ClerkKnowledge = null
## Where what the clerk is told is kept when it is not how things were, the
## event of the party's return that it is told about, and today.
var beliefs: Beliefs = null
var back_event: Dictionary = {}
var day: int = 0

var _answerer: Adventurer = null
var _subject: Adventurer = null
var _voice: String = ""
var _rumour: String = ""
var _rumour_title: String = ""
var _answer_text: String = ""


## setting may hold "budget", "quests_together", "others", "bargain_seed"
## and "file", the clerk's knowledge.
func _init(game_data: GameData, who: Party, job: Quest, everyone: Array, talk: Conversation,
		setting: Dictionary = {}) -> void:
	data = game_data
	party = who
	quest = job
	members = everyone
	conversation = talk
	budget = int(setting.get("budget", 0))
	quests_together = setting.get("quests_together", {})
	others = setting.get("others", [])
	bargain_seed = str(setting.get("bargain_seed", ""))
	file = setting.get("file", ClerkKnowledge.new())
	beliefs = setting.get("beliefs", null)
	back_event = setting.get("back_event", {})
	day = int(setting.get("day", 0))


func spec() -> Dictionary:
	return SPEC


func speaker_name(role: String) -> String:
	match role:
		"clerk":
			return "You"
		"lead":
			return _name_of(_lead())
		"seller":
			return _name_of(_seller())
		"answerer":
			return _name_of(_answerer if _answerer != null else _lead())
		"voice":
			return _voice
	return ""


## Writes a line the party said onto the debrief's notes.
func note(text: String) -> void:
	party.debrief_notes.append(text)


# --- Settled at the stamp ----------------------------------------------------------


## How each survivor did, and how their true rank stands against the rank on
## file, worked out once when the debrief is stamped. survivors: Adventurers.
static func assess(who: Party, job: Quest, survivors: Array, game_data: GameData) -> void:
	var tuning := game_data.tuning
	var tags: Array = job.visible_tags + job.hidden_hazards
	for adventurer: Adventurer in survivors:
		var skill_points := 0
		for tag: Variant in tags:
			skill_points += adventurer.skill(str(tag))
		var score := tuning.get_float("debrief_talk.per_skill_point") * skill_points
		score += tuning.get_float("debrief_talk.per_rank") * (adventurer.true_rank - job.true_rank)
		if not job.hidden_hazards.is_empty():
			score += (adventurer.temperament("courage", tuning) - 50) * tuning.get_float("debrief_talk.courage_per_point")
		if who.pressed_on_by == adventurer.id:
			score += tuning.get_float("debrief_talk.pressed_on_bonus")
		var band := "froze"
		if score >= tuning.get_float("debrief_talk.carried_at"):
			band = "carried"
		elif score >= tuning.get_float("debrief_talk.held_at"):
			band = "held"
		elif score >= tuning.get_float("debrief_talk.struggled_at"):
			band = "struggled"
		who.member_bands[adventurer.id] = band
		var gap := "same"
		if adventurer.rank_on_file > 0 and adventurer.true_rank > adventurer.rank_on_file:
			gap = "above"
		elif adventurer.rank_on_file > 0 and adventurer.true_rank < adventurer.rank_on_file:
			gap = "below"
		who.file_gaps[adventurer.id] = gap


## The survivor who scores highest in a trait; the first sent, on a tie.
static func most(survivors: Array, trait_name: String, tuning: Tuning) -> Adventurer:
	var best: Adventurer = null
	for adventurer: Adventurer in survivors:
		if best == null or adventurer.temperament(trait_name, tuning) > best.temperament(trait_name, tuning):
			best = adventurer
	return best


## True if they tell the job as it was when asked at the debrief: Honesty's
## choice for a matter of kind quest, secret at honesty.stakes.quest and asked
## straight out, with no approach. Its numbers are set so that this is
## exactly whether they are honest (temperament.honest_at): concealment there
## is more than trust and loyalty can ever pull.
static func tells_true(who: Adventurer, tuning: Tuning) -> bool:
	return who != null and Honesty.choose(who, Honesty.matter("quest", "secret", tuning, true), "", {}, tuning, false) != "lie"


## What a seller says of each piece's state: the truth if they are honest;
## otherwise worn pieces are called sound.
static func claimed_wear(wear: Array[String], seller: Adventurer, tuning: Tuning) -> Array[String]:
	var honest := tells_true(seller, tuning)
	var out: Array[String] = []
	for state: String in wear:
		out.append("sound" if state == "worn" and not honest else state)
	return out


# --- The price of the loot ---------------------------------------------------------


## What the seller asks for these pieces: loot.asking_percent of what they say
## they are worth, plus a little for each point of ambition above 50; back
## from the guild's own work with missions on, what they are truly worth
## (Missions.appraised, CUS-3); with enchantments on, the armoury's set price
## for each, as it truly is (Enchant.price, brief 7), or a found piece as the
## glass shows it with reading on (Enchant.found_price, K3).
static func asking(who: Party, picks: Array, seller: Adventurer, game_data: GameData) -> int:
	var tuning := game_data.tuning
	if Enchant.on(tuning):
		var total := 0
		for index: Variant in picks:
			total += Enchant.found_price(game_data.item_def(who.loot[int(index)]),
				who.loot_wear[int(index)] if int(index) < who.loot_wear.size() else "sound", tuning, game_data)
		return total
	if Missions.appraised_only(who, tuning):
		return Missions.appraised(who, picks, game_data)
	var extra := 0.0
	if seller != null:
		extra = float(seller.temperament("ambition", tuning) - 50) * tuning.get_float("loot.ambition_percent_per_point")
	var total := 0
	for index: Variant in picks:
		var i := int(index)
		var said := who.loot_said[i] if i < who.loot_said.size() else "sound"
		total += Market.asking_price(game_data.item_def(who.loot[i]), tuning, Market.wear_value(said, tuning), extra)
	return total


## The least the seller will take for these pieces: loot_bargain.floor_percent
## of what they are truly worth, less for a loyal seller, more for one saving
## toward something at home. At least 1, and never above the opening.
static func lowest(who: Party, picks: Array, seller: Adventurer, opening: int, game_data: GameData) -> int:
	var tuning := game_data.tuning
	var percent := tuning.get_float("loot_bargain.floor_percent")
	if seller != null:
		percent += float(seller.loyalty - 50) * tuning.get_float("loot_bargain.floor_per_loyalty_point")
		if not seller.fund_def().is_empty():
			percent += tuning.get_float("loot_bargain.floor_fund_percent")
	var worth := 0.0
	for index: Variant in picks:
		var i := int(index)
		var wear := who.loot_wear[i] if i < who.loot_wear.size() else "sound"
		worth += float(game_data.item_def(who.loot[i])["value"]) * Market.wear_value(wear, tuning) / 100.0
	return clampi(SimMath.round_half_up(worth * maxf(0.0, percent) / 100.0), 1, maxi(1, opening))


## The price for the ticked pieces now: what they asked, less the terms won.
static func price_now(who: Party, seller: Adventurer, game_data: GameData) -> int:
	if who.bargain == null:
		return asking(who, who.loot_picks, seller, game_data)
	return maxi(1, SimMath.round_half_up(float(who.loot_opening) * float(100 - who.bargain.terms) / 100.0))


## How a case lands with the seller: "strong", "fair", "weak" or "backfire".
static func strength_of(argument: String, who: Party, seller: Adventurer, tuning: Tuning) -> String:
	if seller == null:
		return "fair"
	match argument:
		"worn":
			var hidden_wear := false
			var owned_wear := false
			for index: int in who.loot_picks:
				if who.loot_wear[index] == "worn":
					if who.loot_said[index] == "worn":
						owned_wear = true
					else:
						hidden_wear = true
			if hidden_wear:
				return "strong"
			return "weak" if owned_wear else "backfire"
		"guild":
			if seller.loyalty >= tuning.get_int("loot_bargain.guild_strong_loyalty"):
				return "strong"
			if seller.loyalty < tuning.get_int("loot_bargain.guild_backfire_loyalty"):
				return "backfire"
			return "fair"
		"pressure":
			if seller.temperament("ambition", tuning) >= tuning.get_int("loot_bargain.pressure_backfire_ambition"):
				return "backfire"
			if seller.temperament("courage", tuning) <= tuning.get_int("loot_bargain.pressure_strong_courage") \
					or seller.morale <= tuning.get_int("morale.low_at"):
				return "strong"
			return "weak"
		"work":
			var ambition := seller.temperament("ambition", tuning)
			if ambition >= tuning.get_int("loot_bargain.work_strong_ambition"):
				return "strong"
			if ambition < tuning.get_int("loot_bargain.work_weak_ambition"):
				return "weak"
			return "fair"
	return "fair"


# --- Conditions the clerk's choices may use ----------------------------------------


func pred_has_loot(arg: Variant) -> bool:
	return (not party.loot.is_empty()) == bool(arg)


## True for a party of one.
func pred_solo(arg: Variant) -> bool:
	return (party.member_ids.size() == 1) == bool(arg)


func pred_members_at_least(arg: Variant) -> bool:
	return party.member_ids.size() >= int(arg)


func pred_survivors_at_least(arg: Variant) -> bool:
	return party.survivor_ids().size() >= int(arg)


## True if the guild sent kit with them.
func pred_carried_kit(arg: Variant) -> bool:
	return (not party.kit.is_empty()) == bool(arg)


## True while their loot is still on offer.
func pred_loot_open(arg: Variant) -> bool:
	return loot_open(party) == bool(arg)


static func loot_open(who: Party) -> bool:
	if who.loot.is_empty() or who.loot_bought or who.loot_declined:
		return false
	return who.bargain == null or who.bargain.is_open()


func pred_picked_any(arg: Variant) -> bool:
	return (not party.loot_picks.is_empty()) == bool(arg)


func pred_can_afford(arg: Variant) -> bool:
	return (budget >= price_now(party, _seller(), data)) == bool(arg)


## {"unasked_in": "job" | "party"}: true if a question about it is still to ask.
func pred_unasked_in(arg: Variant) -> bool:
	var questions: Array[String] = JOB_QUESTIONS if str(arg) == "job" else party_questions()
	for question: String in questions:
		if not conversation.asked.has(question):
			return true
	return false


## The questions about the party that apply to this one.
func party_questions() -> Array[String]:
	var out: Array[String] = []
	if party.member_ids.size() == 1:
		out.append("ask_self")
	else:
		for i: int in range(mini(party.member_ids.size(), MEMBER_QUESTIONS.size())):
			out.append(MEMBER_QUESTIONS[i])
	if party.survivor_ids().size() >= 2:
		out.append("ask_get_on")
	out.append("ask_spirits")
	if not party.kit.is_empty():
		out.append("ask_kit")
	return out


func pred_price_named(arg: Variant) -> bool:
	return (party.bargain != null) == bool(arg)


## Whether their loot goes at its appraised value, with no haggling: they
## were on the guild's own work, with missions on (regional map M9, CUS-3).
func pred_guild_work(arg: Variant) -> bool:
	return Missions.appraised_only(party, data.tuning) == bool(arg)


## Whether the armoury pays a set price, with no haggling (K2, brief 7):
## the clerk keeps the pieces for it or lets the party sell them.
func pred_set_price(arg: Variant) -> bool:
	return Enchant.on(data.tuning) == bool(arg)


## {"haggle_phase": "argue" | "strike" | "final"}
func pred_haggle_phase(arg: Variant) -> bool:
	return party.bargain != null and party.bargain.phase == str(arg)


## Whether they reached the job at all. A party the road turned back can
## tell nothing of it (B47), and has said so in its opening.
func pred_saw_work(arg: Variant) -> bool:
	return party.reached_work == bool(arg)


## The trip went by a road, in layers: they can say how the road was (Q9).
func pred_walked_road(arg: Variant) -> bool:
	return (not party.road_id.is_empty() and not party.layers.is_empty()) == bool(arg)


## The trip went in layers, with the rules of quest resolution (Q9).
func pred_in_layers(arg: Variant) -> bool:
	return (not party.layers.is_empty()) == bool(arg)


# --- Conditions only their words may use ---------------------------------------------


## The opening told the trip in parts (Q9), so what the parts tell is not
## said again.
func pred_told_in_parts(arg: Variant) -> bool:
	return (not (party.report.get("parts", []) as Array).is_empty()) == bool(arg)


## The trip told in beats (dispatch puzzle K4, Beats): a death is said
## first, before the ending, and not again after the parts.
func pred_told_in_beats(arg: Variant) -> bool:
	return (not (party.report.get("beats", []) as Array).is_empty()) == bool(arg)


## The road turned them back before the work (quest resolution 7.5).
## A plot job told in its own parts (plot P3 brief, 8.4): its opening
## stands in for the gist, and says a death first.
func pred_plot_job(arg: Variant) -> bool:
	return (not str(party.report.get("plot_opening", "")).is_empty()) == bool(arg)


func pred_never_got_there(arg: Variant) -> bool:
	return (not party.reached_work) == bool(arg)


## A retrieval job done, and the thing lost again on the way home (LAY-8).
func pred_lost_on_return(arg: Variant) -> bool:
	return bool(party.tier.get("lost_on_return", false)) == bool(arg)


## The way home went worse than a costly success.
func pred_hard_way_home(arg: Variant) -> bool:
	var home := {}
	for layer: Dictionary in party.layers:
		if str(layer["layer"]) == LayerFit.RETURN:
			home = layer["tier"]
	return (not home.is_empty() and not bool(home.get("completed", true))) == bool(arg)


## Something followed the party home (ReturnTrouble).
func pred_followed_home(arg: Variant) -> bool:
	return (not _encounter().is_empty()) == bool(arg)


## Healing items used on the trip (Q6, MED-9).
func pred_used_kit(arg: Variant) -> bool:
	return (not _kit_used().is_empty()) == bool(arg)


## {"outcome": tier id}
func pred_outcome(arg: Variant) -> bool:
	return str(party.tier.get("id", "")) == str(arg)


## {"result": "completed" | "late" | "back_on_board" | "failed" | "written_off"}
func pred_result(arg: Variant) -> bool:
	return str(party.report.get("result", "")) == str(arg)


func pred_pressed_on(arg: Variant) -> bool:
	return (not party.pressed_on_by.is_empty()) == bool(arg)


## {"hazard_choice": "split" | "turned_back" | "pushed_on" | ""}: what the
## party chose when it saw a hazard it could not deal with (Hazards).
func pred_hazard_choice(arg: Variant) -> bool:
	return str(Hazards.what_happened(party.layers).get("choice", "")) == str(arg)


func pred_anyone_dead(arg: Variant) -> bool:
	return (party.survivor_ids().size() < party.member_ids.size()) == bool(arg)


func pred_rescued(arg: Variant) -> bool:
	return (not party.rescued_ids.is_empty()) == bool(arg)


func pred_has_share(arg: Variant) -> bool:
	return (int(party.report.get("share", 0)) > 0) == bool(arg)


## {"rank_vs_slip": "same" | "harder" | "easier"}
func pred_rank_vs_slip(arg: Variant) -> bool:
	var how := "same"
	if quest.true_rank > quest.claimed_rank:
		how = "harder"
	elif quest.true_rank < quest.claimed_rank:
		how = "easier"
	return how == str(arg)


## {"size_vs_form": "right" | "wrong" | "unrated"}: the party size it needed
## against the size on the posting form.
func pred_size_vs_form(arg: Variant) -> bool:
	var how := "wrong"
	if quest.recommended_party_size <= 0:
		how = "unrated"
	elif quest.recommended_party_size == quest.party_size:
		how = "right"
	return how == str(arg)


func pred_has_hazards(arg: Variant) -> bool:
	return (not quest.hidden_hazards.is_empty()) == bool(arg)


## True if whoever is answering is honest enough to own up.
func pred_owns_up(arg: Variant) -> bool:
	return tells_true(_answerer_or_lead(), data.tuning) == bool(arg)


## True if the answerer is keeping a hidden hazard quiet, and is no good at it.
func pred_shows_tell(arg: Variant) -> bool:
	var who := _answerer_or_lead()
	var shows := not quest.hidden_hazards.is_empty() and not tells_true(who, data.tuning) \
		and who != null and FieldSkills.rating(who, "deception") < data.tuning.get_int("debrief_talk.smooth_liar_at")
	return shows == bool(arg)


## {"client_knew": "hazard" | "false_alarm" | "harder" | "easier" | "unknown" | "straight"}:
## what the party picked up about the client, from what the client believed.
func pred_client_knew(arg: Variant) -> bool:
	var how := "straight"
	if not quest.belief_rumour_tag.is_empty() and quest.hidden_hazards.has(quest.belief_rumour_tag):
		how = "hazard"
	elif not quest.belief_rumour_tag.is_empty():
		how = "false_alarm"
	elif quest.true_rank > quest.claimed_rank and quest.belief_difficulty == "harder":
		how = "harder"
	elif quest.true_rank < quest.claimed_rank and quest.belief_difficulty == "easier":
		how = "easier"
	elif quest.true_rank != quest.claimed_rank:
		how = "unknown"
	return how == str(arg)


func pred_has_rumour(arg: Variant) -> bool:
	return (not _rumour.is_empty()) == bool(arg)


func pred_back_on_board(arg: Variant) -> bool:
	return (str(party.report.get("result", "")) == "back_on_board") == bool(arg)


func pred_subject_dead(arg: Variant) -> bool:
	var dead: bool = _subject != null and party.fates.get(_subject.id, "") == Outcome.FATE_DEAD
	return dead == bool(arg)


func pred_answer_self(arg: Variant) -> bool:
	return (_subject != null and _subject == _answerer) == bool(arg)


## {"told_band": band}: how the answerer says the one asked about did.
func pred_told_band(arg: Variant) -> bool:
	return _subject != null and str(party.said_bands.get(_subject.id, "")) == str(arg)


func pred_honest_answer(arg: Variant) -> bool:
	return tells_true(_answerer_or_lead(), data.tuning) == bool(arg)


## {"file_gap": "above" | "below" | "same"}: the true rank of the one asked
## about against the rank on file.
func pred_file_gap(arg: Variant) -> bool:
	return _subject != null and str(party.file_gaps.get(_subject.id, "same")) == str(arg)


## {"strength": how}: how the clerk's last case landed with the seller.
func pred_strength(arg: Variant) -> bool:
	return party.bargain != null and party.bargain.strength == str(arg)


## {"strike": how}: how the last strike on the bar went.
func pred_strike(arg: Variant) -> bool:
	return party.bargain != null and party.bargain.last == str(arg)


func pred_walked_off(arg: Variant) -> bool:
	return (party.bargain != null and party.bargain.walked) == bool(arg)


# --- Effects -------------------------------------------------------------------------


## Each member with a line of their own about how it went says it.
func eff_voices(_arg: Variant) -> void:
	for voice: Variant in party.report.get("voices", []):
		_voice = str((voice as Dictionary)["name"])
		conversation.say("voice", str(voice["text"]), self)
	_voice = ""


## Each survivor says how they are holding up, in their own words.
func eff_spirits(_arg: Variant) -> void:
	for member_id: String in party.survivor_ids():
		var who := _member(member_id)
		var pool := spirits_pool(who, data, file)
		var text := "I'll live." if pool.is_empty() else str(pool[conversation.rng.randi_range(0, pool.size() - 1)])
		_voice = who.name
		conversation.say("voice", text, self)
	_voice = ""


## What someone says when asked how they are holding up: a line about a wound
## if they carry one, else one that shows their spirits, unless they hide low
## spirits (then they sound well). Their sheet's own voice first.
static func spirits_pool(who: Adventurer, game_data: GameData, file: ClerkKnowledge) -> Array:
	match who.known_condition(file):
		Adventurer.Condition.BADLY_HURT:
			return _own_or(who.voice_lines("badly_hurt"), game_data.injury_lines.get("badly_hurt", []))
		Adventurer.Condition.HURT:
			return _own_or(who.voice_lines("hurt"), game_data.injury_lines.get("hurt", []))
	var band := Reactions.morale_band(who.morale, game_data.tuning)
	if band == "low" and not who.masks_morale:
		return _own_or(who.voice_lines("keeping_low"), game_data.default_voice.get("keeping_low", []))
	return _own_or(who.voice_lines("keeping"), game_data.default_voice.get("keeping", []))


static func _own_or(own: Array, fallback: Variant) -> Array:
	if not own.is_empty():
		return own
	return fallback if fallback is Array else []


## {"answer_by": "lead" | "seller" | "most_honest" | "most_sociable"}
func eff_answer_by(arg: Variant) -> void:
	match str(arg):
		"seller":
			_answerer = _seller()
		"most_honest":
			_answerer = most(_survivors(), "honesty", data.tuning)
		"most_sociable":
			_answerer = most(_survivors(), "sociability", data.tuning)
		_:
			_answerer = _lead()


## {"ask_about": n}: the clerk asks how the nth member sent did. Someone else
## answers if anyone else came back; they say how it looked to them.
func eff_ask_about(arg: Variant) -> void:
	var index := int(arg) - 1
	if index < 0 or index >= party.member_ids.size():
		return
	_subject = _member(party.member_ids[index])
	var others_back: Array = _survivors().filter(func(who: Adventurer) -> bool: return who != _subject)
	if not others_back.is_empty():
		_answerer = most(others_back, "sociability", data.tuning)
	elif party.fates.get(_subject.id, "") != Outcome.FATE_DEAD:
		_answerer = _subject
	else:
		_answerer = _lead()
	if party.fates.get(_subject.id, "") == Outcome.FATE_DEAD:
		return
	var band := str(party.member_bands.get(_subject.id, "held"))
	var said := shade(band, _answerer, _subject, data.tuning)
	party.said_bands[_subject.id] = said
	if said != band:
		_told_otherwise(_answerer, {"member_bands": {_subject.id: said}}, {"member_bands": {_subject.id: band}})


## The clerk was told something of the party's return that is not how it
## was: a lie, kept (Honesty.keep_lie) as the teller's own story of the return
## standing for the truth, which the clerk now holds from them (HON-4).
func _told_otherwise(teller: Adventurer, changes: Dictionary, truth: Dictionary) -> void:
	if beliefs != null and not back_event.is_empty() and teller != null:
		Honesty.keep_lie(beliefs, teller.id, EventLog.CLERK, back_event, changes, day,
			{"kind": "quest", "privacy": "secret"}, truth)


## How someone says another did. An honest teller says it as it was. Anyone
## else speaks up for themselves, and colours what they say of the others by
## how they feel about them.
static func shade(band: String, teller: Adventurer, subject: Adventurer, tuning: Tuning) -> String:
	if tells_true(teller, tuning) or teller == null:
		return band
	var step := 0
	if teller == subject:
		step = 1
	else:
		var feeling := Chemistry.feeling(teller, subject, tuning)
		if feeling >= tuning.get_float("debrief_talk.friends_at"):
			step = 1
		elif feeling <= tuning.get_float("debrief_talk.grudge_at"):
			step = -1
	return BANDS[clampi(BANDS.find(band) + step, 0, BANDS.size() - 1)]


## {"tell": "rank" | "size" | "hazards" | "loot"}: what the party has now told the clerk.
func eff_tell(arg: Variant) -> void:
	var what := str(arg)
	match what:
		"rank", "size":
			if not quest.told.has(what):
				quest.told.append(what)
		"hazards":
			if not quest.told.has(what):
				quest.told.append(what)
			if tells_true(_answerer_or_lead(), data.tuning):
				quest.hazards_reported = true
			elif not quest.hidden_hazards.is_empty():
				_told_otherwise(_answerer_or_lead(), {"hazards": []}, {"hazards": quest.hidden_hazards.duplicate()})
		"loot":
			party.loot_told = true
			if party.loot_said != party.loot_wear:
				_told_otherwise(_member(party.seller_id), {"loot_wear": party.loot_said.duplicate()},
					{"loot_wear": party.loot_wear.duplicate()})


## Asked what it is like out there, they may pass on talk from the road about
## another job on the board or at the desk: a real hidden hazard on a kind of
## work they have just seen. The clerk notes it on that job's slip.
func eff_hear_rumour(_arg: Variant) -> void:
	_rumour = ""
	_rumour_title = ""
	if conversation.rng.randi_range(1, 100) > data.tuning.get_int("debrief_talk.rumour_percent"):
		return
	var seen: Array = quest.visible_tags + quest.hidden_hazards
	for other: Variant in others:
		var job: Quest = other
		if job == quest:
			continue
		for hazard: String in job.hidden_hazards:
			if not seen.has(hazard):
				continue
			var lines: Array = data.rumour_lines.get(hazard, [])
			if lines.is_empty():
				continue
			_rumour = str(lines[conversation.rng.randi_range(0, lines.size() - 1)])
			_rumour_title = job.title
			var written := "Heard from the party back from \"%s\": %s" % [quest.title, _rumour]
			if not job.notes.has(written):
				job.notes.append(written)
			return


## The debrief's parts (quest resolution Q9), one for each layer reached:
## its heading, then what the lead tells of it, and whoever went on or held
## back speaks for themselves. A part with nothing to tell is passed over. A
## part that told a hidden hazard of the job has told the clerk of it, as an
## honest answer to "Anything the slip didn't tell you?" would.
func eff_parts(_arg: Variant) -> void:
	for part: Variant in party.report.get("parts", []):
		var lines: Array = (part as Dictionary).get("lines", [])
		if lines.is_empty():
			continue
		conversation.say("narrator", str(part["heading"]), self)
		for line: Dictionary in lines:
			var who := str(line["who"])
			if who.is_empty():
				conversation.say("lead", str(line["text"]), self)
			else:
				_voice = _name_of(_member(who))
				conversation.say("voice", str(line["text"]), self)
			_voice = ""
		if bool(part.get("told_hazard", false)) and not quest.hidden_hazards.is_empty():
			if not quest.told.has("hazards"):
				quest.told.append("hazards")
			quest.hazards_reported = true


## What the party noticed and tells unasked, at the end of a plot job's
## opening (plot P3 brief, 8.5): each said by whoever noticed it, or the
## lead's vaguer words when nobody did.
func eff_plot_observed(_arg: Variant) -> void:
	for said: Dictionary in party.report.get("plot_observations", []):
		if bool(said["asked"]):
			continue
		_voice = _name_of(_member(str(said["who"])))
		conversation.say("voice", str(said["text"]), self)
		said["told"] = true
	_voice = ""


## The clerk asks about one of the things the party noticed (8.5): whoever
## noticed it answers; nobody did, the lead says what little they saw.
func eff_plot_answer(arg: Variant) -> void:
	var said: Dictionary = (party.report.get("plot_observations", []) as Array)[int(arg)]
	_answerer = _member(str(said["who"]))
	if _answerer == null:
		_answerer = _lead()
	_answer_text = str(said["text"])
	said["told"] = true


## What the party saw off the road (regional map M7, ROD-3): the one who saw
## each thing hints at it. {"sight_hint": "unasked"} in the opening, for those
## who would say it unasked; {"sight_hint": "road"} once the clerk asks how
## the road was, for the rest.
func eff_sight_hint(arg: Variant) -> void:
	for sight: Dictionary in party.report.get("road_sights", []):
		if bool(sight["hinted"]) or (str(arg) == "unasked" and not bool(sight["volunteered"])):
			continue
		_voice = _name_of(_member(str(sight["who"])))
		conversation.say("voice", str(sight["hint"]), self)
		sight["hinted"] = true
	_voice = ""


## The clerk asks what one of them was: whoever saw it answers, as clearly as
## they saw it, and it goes on the map (RoadSights.heard).
func eff_answer_sight(arg: Variant) -> void:
	var sight: Dictionary = (party.report.get("road_sights", []) as Array)[int(arg)]
	_answerer = _member(str(sight["who"]))
	if _answerer == null:
		_answerer = _lead()
	_answer_text = str(sight["detail"])
	sight["told"] = true


## The questions about the job a plot slip adds (8.5; DEB-3): one for each
## thing the party noticed that waits to be asked, each once. At the hub, a
## question for each thing hinted at off the road (M7), each once.
func more_choices(node_id: String) -> Array:
	var out: Array = []
	if node_id == "hub":
		var sights: Array = party.report.get("road_sights", [])
		for i: int in range(sights.size()):
			if bool(sights[i]["hinted"]):
				out.append({"id": "sight_ask_%d" % i, "text": str(sights[i]["question"]), "once": true,
					"effects": [{"answer_sight": i}], "next": "sight_talk"})
		return out
	if node_id != "job":
		return out
	var observations: Array = party.report.get("plot_observations", [])
	for i: int in range(observations.size()):
		var said: Dictionary = observations[i]
		if bool(said["asked"]):
			out.append({"id": "plot_ask_%d" % i, "text": str(said["question"]), "once": true,
				"effects": [{"plot_answer": i}], "next": "plot_answer"})
	return out


## "How was the road?": the lead answers, stretch by stretch (Q9).
func eff_answer_road(_arg: Variant) -> void:
	_answerer = _lead()
	_answer_text = DebriefLayers.road_answer(party, quest, members, data, conversation.rng, _answerer)


## "Did anyone see it coming?": whoever saw it answers, or the most honest
## of them (Q9). About a hidden hazard of the job, the answer tells it or
## lies, as "Anything the slip didn't tell you?" does.
func eff_answer_seen(_arg: Variant) -> void:
	var said := DebriefLayers.seen_answer(party, members, data, conversation.rng, _survivors())
	_answerer = _member(str(said["answerer"]))
	_answer_text = str(said["text"])
	if bool(said["of_the_job"]):
		eff_tell("hazards")


## They name their price for the ticked pieces, and the haggle opens.
func eff_open_price(_arg: Variant) -> void:
	if party.bargain != null or party.loot_picks.is_empty():
		return
	var seller := _seller()
	var tuning := data.tuning
	var opening := asking(party, party.loot_picks, seller, data)
	var floor_price := lowest(party, party.loot_picks, seller, opening, data)
	var limit := floori(100.0 * float(opening - floor_price) / float(maxi(1, opening)))
	var temper := tuning.get_int("loot_bargain.temper_start")
	var shrink := 0.0
	if seller != null:
		if seller.loyalty >= tuning.get_int("loot_bargain.loyal_at"):
			temper += tuning.get_int("loot_bargain.temper_loyal_bonus")
		shrink = FieldSkills.rating(seller, "persuasion") * tuning.get_float("loot_bargain.persuasion_shrink_percent")
	party.loot_opening = opening
	party.bargain = Bargain.new(conversation.key if conversation != null else "", limit, temper, shrink,
		bargain_seed, tuning)
	party.loot_price = opening
	# The guild's own work goes at what it is worth, with no haggling (CUS-3),
	# and with enchantments on everything goes at the armoury's set price.
	if Missions.appraised_only(party, tuning) or Enchant.on(tuning):
		party.bargain.phase = Bargain.FINAL


## {"argue": argument}: the clerk makes a case for a lower price.
func eff_argue(arg: Variant) -> void:
	if party.bargain == null:
		return
	var argument := str(arg)
	party.bargain.argue(argument, strength_of(argument, party, _seller(), data.tuning), data.tuning)
	party.loot_price = price_now(party, _seller(), data)


## The clerk agrees to the price. The Simulation pays and stores the loot once
## the choice has been said.
func eff_accept_price(_arg: Variant) -> void:
	if party.bargain == null:
		return
	party.bargain.accept()


## The clerk lets the loot go. They will sell it elsewhere.
func eff_decline_price(_arg: Variant) -> void:
	if party.bargain != null:
		party.bargain.decline()
	party.loot_declined = true


# --- Values and lists ------------------------------------------------------------------


func lookup_first_member() -> String:
	return _member_name(0)


func lookup_second_member() -> String:
	return _member_name(1)


func lookup_third_member() -> String:
	return _member_name(2)


func lookup_fourth_member() -> String:
	return _member_name(3)


func lookup_price_words() -> String:
	return "%d copper" % price_now(party, _seller(), data)


## The road they took, as a sentence starts it: "The Fenn road".
## A plot job's own opening, in the party's words (plot P3 brief, 8.4), or "".
func lookup_plot_opening() -> String:
	return str(party.report.get("plot_opening", ""))


func lookup_road_name() -> String:
	var road := data.road_def(party.road_id)
	var words := str(road.get("name", "the road"))
	return words.substr(0, 1).to_upper() + words.substr(1)


func lookup_pressed_on_name() -> String:
	var who := _member(party.pressed_on_by)
	return who.name if who != null else ""


## Who went on first into a hazard the party had seen.
func lookup_pushed_on_name() -> String:
	var who := _member(str(Hazards.what_happened(party.layers).get("led", "")))
	return who.name if who != null else ""


## Who held back when the rest went on.
func lookup_held_back_names() -> String:
	var names: Array = []
	for member_id: Variant in Hazards.what_happened(party.layers).get("held_back", []):
		var who := _member(str(member_id))
		if who != null:
			names.append(who.name)
	return Debrief._join_names(names)


func lookup_dead_names() -> String:
	var names: Array = []
	for member_id: String in party.member_ids:
		if party.fates.get(member_id, "") == Outcome.FATE_DEAD:
			names.append(_member(member_id).name)
	return Debrief._join_names(names)


func lookup_rescued_names() -> String:
	var names: Array = []
	for member_id: String in party.rescued_ids:
		names.append(_member(member_id).name)
	return Debrief._join_names(names)


## Who came back hurt, in a sentence each, or "".
func lookup_hurt_report() -> String:
	var lines: Array[String] = []
	for injury: Variant in party.report.get("injuries", []):
		lines.append(Debrief.injury_line(injury))
	return " ".join(PackedStringArray(lines))


func lookup_payment() -> String:
	return str(party.report.get("payment", 0))


func lookup_guild_fee() -> String:
	return str(party.report.get("guild_fee", 0))


func lookup_share() -> String:
	return str(party.report.get("share", 0))


func lookup_loot_list() -> String:
	return Debrief._join_names(Debrief.loot_words(party.loot, data))


## What they first ask for the whole haul.
func lookup_asking() -> String:
	var everything: Array = range(party.loot.size())
	return str(asking(party, everything, _seller(), data))


func lookup_true_job() -> String:
	return Debrief.true_job(quest, data)


func lookup_claimed() -> String:
	return data.rank_letter(quest.claimed_rank)


func lookup_true_size() -> String:
	return str(quest.party_size)


func lookup_form_size() -> String:
	return str(quest.recommended_party_size)


func lookup_hazard_report() -> String:
	return " ".join(PackedStringArray(Debrief.hazard_lines(quest, data)))


## What followed the party home, in the party's words.
func lookup_encounter_line() -> String:
	return str(_encounter().get("line", ""))


## One line for each healing item used: "We used the last draught on Tamsin
## at the job." (Medicine.used_lines).
func lookup_kit_used_line() -> String:
	return " ".join(PackedStringArray(_kit_used()))


## The answer to the last of Q9's questions.
func lookup_answer_text() -> String:
	return _answer_text


func lookup_answerer_first() -> String:
	return _first_name(_answerer_or_lead())


func lookup_subject_first() -> String:
	return _first_name(_subject)


## Who got on and who did not. A dishonest teller keeps quarrels in the family.
func lookup_get_on_report() -> String:
	var back := _survivors()
	var combined: Dictionary = party.talents if party.talents.has("cohesion_by_trait") else Talents.empty()
	var friends: Array[String] = []
	var grudges: Array[String] = []
	for i: int in range(back.size()):
		for j: int in range(i + 1, back.size()):
			var a: Adventurer = back[i]
			var b: Adventurer = back[j]
			var how := Chemistry.pair(a, b, combined, data.tuning)
			if how >= data.tuning.get_float("debrief_talk.friends_at"):
				friends.append("%s and %s got on like a house on fire." % [_first_name(a), _first_name(b)])
			elif how <= data.tuning.get_float("debrief_talk.grudge_at"):
				grudges.append("%s and %s were at each other's throats." % [_first_name(a), _first_name(b)])
	if not tells_true(_answerer_or_lead(), data.tuning):
		grudges.clear()
	var lines: Array[String] = friends + grudges
	if lines.is_empty():
		return "Well enough. Nobody fell out."
	return " ".join(PackedStringArray(lines))


func lookup_kit_report() -> String:
	var lines := Debrief.kit_lines(quest, party, data)
	if lines.is_empty():
		return "It came back in one piece."
	return " ".join(PackedStringArray(lines))


## Where each kind of thing came from, and what state it is in, as the seller
## tells it. A dishonest seller is vague about anything from a hidden hazard.
func lookup_loot_report() -> String:
	var lines: Array[String] = []
	var honest := tells_true(_seller(), data.tuning)
	var kinds: Array[String] = []
	for item_id: String in party.loot:
		if not kinds.has(item_id):
			kinds.append(item_id)
	for item_id: String in kinds:
		var name := data.item_name(item_id).to_lower()
		var tag := Loot.source_tag(item_id, quest, data)
		var from := str(data.loot_from.get(tag, ""))
		if from.is_empty() or (not honest and quest.hidden_hazards.has(tag)):
			lines.append("The %s? Picked it up along the way." % name)
		else:
			lines.append("The %s came %s." % [name, from])
		var count := 0
		var worn := 0
		var fine := 0
		for i: int in range(party.loot.size()):
			if party.loot[i] != item_id:
				continue
			count += 1
			var said := party.loot_said[i] if i < party.loot_said.size() else "sound"
			worn += 1 if said == "worn" else 0
			fine += 1 if said == "fine" else 0
		var state := _state_words(count, worn, "seen better days", "has", "have")
		if not state.is_empty():
			lines.append(state)
		state = _state_words(count, fine, "as fine as you'll see", "is", "are")
		if not state.is_empty():
			lines.append(state)
	return " ".join(PackedStringArray(lines))


## "It's seen better days.", "Both lots have seen better days.", "One of the
## lots is as fine as you'll see.", or "" when none are.
static func _state_words(count: int, matching: int, words: String, one_verb: String, many_verb: String) -> String:
	if matching <= 0:
		return ""
	if count == 1:
		return "It's %s." % words
	if matching == count:
		return "%s %s %s." % ["Both lots" if count == 2 else "Every lot", many_verb if count == 2 else one_verb, words]
	var number: String = Debrief.COUNT_WORDS[matching].capitalize() if matching < Debrief.COUNT_WORDS.size() else str(matching)
	return "%s of the lots %s %s." % [number, one_verb if matching == 1 else many_verb, words]


func lookup_rumour() -> String:
	return _rumour


func lookup_rumour_title() -> String:
	return _rumour_title


func lookup_goodbyes() -> Array:
	var lead := _lead()
	return lead.goodbyes if lead != null else []


# --- Helpers ---------------------------------------------------------------------------


func _member(member_id: String) -> Adventurer:
	for who: Variant in members:
		if who != null and (who as Adventurer).id == member_id:
			return who
	return null


func _survivors() -> Array:
	var out: Array = []
	for member_id: String in party.survivor_ids():
		var who := _member(member_id)
		if who != null:
			out.append(who)
	return out


func _lead() -> Adventurer:
	var who := _member(party.lead_id)
	if who == null and not _survivors().is_empty():
		who = _survivors()[0]
	return who


func _seller() -> Adventurer:
	var who := _member(party.seller_id)
	return who if who != null else _lead()


func _answerer_or_lead() -> Adventurer:
	return _answerer if _answerer != null else _lead()


func _member_name(index: int) -> String:
	if index >= party.member_ids.size():
		return ""
	var who := _member(party.member_ids[index])
	return who.name if who != null else ""


static func _name_of(who: Adventurer) -> String:
	return who.name if who != null else ""


## Words that go with the name after them: "Sister Maelis" is never just "Sister".
const TITLES: Array[String] = ["Sister", "Brother", "Father", "Mother", "Sir", "Dame", "Lady", "Lord", "Master", "Old"]


## How the party would call someone: their first name, or a title and name.
static func _first_name(who: Adventurer) -> String:
	if who == null:
		return ""
	var words := who.name.split(" ", false)
	if words.size() >= 2 and TITLES.has(words[0]):
		return "%s %s" % [words[0], words[1]]
	return words[0] if not words.is_empty() else who.name


## What followed the party home: the road home's encounter, or {}.
func _kit_used() -> Array[String]:
	return Medicine.used_lines(party, data, func(member_id: String) -> String:
		var who := _member(member_id)
		return _first_name(who) if who != null else "")


func _encounter() -> Dictionary:
	for layer: Dictionary in party.layers:
		if str(layer["layer"]) == LayerFit.RETURN:
			return layer.get("encounter", {})
	return {}
