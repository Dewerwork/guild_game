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
## The word the file shows for each fatigue band.
const FATIGUE_WORDS: Array[String] = ["Rested", "Tired", "Worn out", "Exhausted"]
const NUMBER_WORDS: Array[String] = ["none", "one", "two", "three", "four", "five", "six", "seven", "eight"]
## What anyone says when neither their sheet nor the default voice has a line.
const PLAIN_LINES := {
	"barred": "I can't go like this.",
	"refuses_room": "Not today.",
	"cannot_pay": "I can't pay for that.",
	"last_words": "Tell them I tried.",
}
const CAMPAIGN_OVER := "The campaign is over."
const ASK_FIRST := "Ask them first."
const BOOKED := "The room is booked for today."
## The phases whose fixtures work now; the rest wait for theirs (R3, R4).
const FIXTURE_PHASES_NOW: Array[String] = ["R3", "R4", "R7", "R8"]

## The clock: what each part of the day runs, in order. Each names a method
## here. The order is part of the game (each step can draw on what the ones
## before it did), so it is written out in full rather than left to whoever
## registers first. end_day() runs the night and, after a week's last day,
## the week's end; then the calendar turns and the morning runs.
const NIGHT_STEPS: Array[StringName] = [&"_play_out_runs", &"_count_yard_days", &"_count_complaints",
	&"_ignore_requests", &"_close_debriefs", &"_traders_pack_up"]
const WEEK_END_STEPS: Array[StringName] = [&"_living_week", &"_ward_week", &"_train_week", &"_drift_relations",
	&"_romance_week", &"_departures", &"_queue_week_summary"]
const MORNING_STEPS: Array[StringName] = [&"_update_resting", &"_free_the_busy", &"_examiner_morning",
	&"_deliver_test_reports", &"_arrive_parties", &"_heal_injuries", &"_run_out_promises", &"_settle_spirits",
	&"_run_infirmary", &"_open_bookings", &"_choose_rooms", &"_hall_life", &"_romance_day", &"_tire_clients",
	&"_tire_applicants", &"_receive_slips", &"_receive_applicants", &"_expire_quests", &"_receive_farewells",
	&"_receive_requests", &"_check_stories", &"_staff_stories", &"_trader_visit", &"_refill_patience"]

## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"data": "content", "tuning": "content", "rng": "meta", "rng_seed": "meta", "calendar": "holds", "money": "holds",
	"adventurers": "holds", "quests": "holds", "quest_pool": "now", "intake": "now", "applicants": "now",
	"requests": "now", "request_quests": "now", "stories": "now", "deaths_seen": "clerk", "board": "now",
	"desk_slips": "now", "parties": "holds", "weeks": "holds", "day_log": "temporary", "notices": "temporary",
	"campaign_over": "now", "conversations": "holds", "action_log": "meta", "armoury": "now", "traders": "holds",
	"quests_together": "derived", "sparring": "now", "spar_weeks": "derived", "events": "holds",
	"knowledge": "holds", "relations": "holds", "hall_tables": "temporary", "hall_standing": "temporary",
	"hall_exchanges": "temporary", "exchange_bank": "content", "overheard": "clerk",
	"request_kinds": "now", "request_people": "now", "farewells_pending": "now",
	"farewell_reasons": "now", "refusals_seen": "clerk", "offers": "temporary", "offer_answers": "temporary",
	"refusals_noted": "temporary", "observations": "temporary", "room_looks": "derived", "_looked_days": "then",
	"bookings_used": "temporary", "desk_bookings": "temporary", "fixtures_bought": "now", "line_bank": "content",
	"talk_traces": "meta", "line_log": "meta", "forced_rolls": "meta", "_adventurer_index": "derived",
	"_party_index": "derived", "_run_index": "derived", "_trader_index": "derived", "cache_views": "meta",
	"_view_revision": "derived", "_cached_view": "derived", "_cached_revision": "derived", "measuring": "meta",
	"step_times": "meta", "staff": "holds", "beds": "now", "inquiry_record": "then", "hidden_at_debrief": "then",
	"deaths_in_town": "derived", "grieved_in_town": "then", "bed_nights": "then", "runs": "holds", "clerk_rank": "now",
	"request_exams": "now", "visits": "now", "petitions": "now", "_next_run_id": "meta", "_next_nomination": "meta",
	"_next_party_id": "meta", "_carried_log": "temporary", "_next_uid": "meta", "_last_trader_id": "meta",
	"charters": "now", "_next_charter_id": "meta", "ward_state": "now", "warden_purse": "now", "ward_share": "now",
	"ward_ledger": "clerk", "staff_examined": "derived", "successors": "now", "staff_talk_days": "temporary",
	"living_paid_week": "now", "arrears": "now", "furnishings": "now",
}
## Variables whose records mix two kinds, and what they mix. They are split
## when knowledge is built (architecture, phase 5).
const MIXED := {
	"overheard": "what the clerk heard, and the id of the true event",
	"inquiry_record": "worked out from hidden truth, kept as words",
	"visits": "the visit now, and what happened on it",
	"armoury": "what is in store, and what the desk believes lost",
}
## The variables a save leaves out, and why (SaveState).
const SAVE_SKIP := {
	"data": SaveState.SETTINGS,
	"tuning": SaveState.SETTINGS,
	"line_bank": SaveState.SETTINGS,
	"exchange_bank": SaveState.SETTINGS,
	"talk_traces": SaveState.NOT_STATE,
	"line_log": SaveState.NOT_STATE,
	"forced_rolls": "a test hook",
	"_adventurer_index": SaveState.DERIVED,
	"_party_index": SaveState.DERIVED,
	"_run_index": SaveState.DERIVED,
	"_trader_index": SaveState.DERIVED,
	"cache_views": "a setting for the screen, not the game's state",
	"_view_revision": "a cache of view(), not the game's state",
	"_cached_view": "a cache of view(), not the game's state",
	"_cached_revision": "a cache of view(), not the game's state",
	"measuring": "measurement only, for tools/bench.gd",
	"step_times": "measurement only, for tools/bench.gd",
}
## The variables that hold other objects (SaveState).
const SAVE_OBJECTS := {
	"rng": "RandomNumberGenerator",
	"calendar": "Calendar",
	"money": "Money",
	"events": "EventLog",
	"knowledge": "ClerkKnowledge",
	"relations": "Relations",
	"adventurers": "[Adventurer]",
	"quests": "{Quest}",
	"parties": "[Party]",
	"weeks": "[WeekStats]",
	"conversations": "{Conversation}",
	"traders": "[Trader]",
	"staff": "{Staff}",
	"runs": "[TestRun]",
}

## What the screen may call besides the ACTIONS (tests/test_ui_allowlist.gd):
## what it may read,
const SCREEN_VIEWS: Array[String] = ["view", "conversation_view", "files_view", "file_view", "staff_view", "tests_for",
	"training_options", "training_rooms", "drill_options", "reading_options", "promise_warnings", "charter_split_cost",
	"take_notices", "recall"]
## the keys it may build for a conversation,
const SCREEN_KEYS: Array[String] = ["intake_key", "sign_up_key", "debrief_key", "trade_key", "story_key", "request_key",
	"staff_key"]
## and, for the F3 overlay only, the truth.
const SCREEN_DEBUG: Array[String] = ["debug_view", "debug_fit_preview"]

## The actions apply_action() will replay.
const ACTIONS: Array[String] = [
	"see_client", "set_form", "post_quest", "reject_quest", "dispatch", "debrief",
	"mark_missing", "mark_dead", "end_day", "talk", "choose", "set_notes",
	"see_applicant", "set_sign_up", "sign_up", "turn_away_applicant", "set_file",
	"buy_loot", "trade", "send_trader_away", "send_search",
	"assess", "treat", "sign_fit", "discharge", "fit_limb", "sit_with",
	"order_exam", "test_move", "nominate", "argue_result", "petition",
	"ask", "overhear", "pick_loot", "haggle_strike", "end_debrief", "set_bill",
	"pin_quest", "take_down", "offer", "move_item", "look_in", "send_to_room", "buy_fixture",
	"tell_reading", "order_drill", "watch_supper", "order_party_exam", "appraise", "set_ward_share",
	"talk_staff", "pay_living", "buy_furnishing",
]

## Where a thing the guild owns can lie (SIM-9). Only looks: no rule reads it
## yet (CAR-3, L6-3).
const ITEM_ROOMS: Array[String] = ["desk", "counter", "armoury", "cellar", "magic_room", "infirmary", "own_room"]
## The sources an injury taken in one of the guild's rooms is written with:
## each gets bed rest when they are carried to the infirmary.
const ROOM_INJURY_SOURCES: Array[String] = ["exam:", "test:", "training:", "drill:", "reading:"]

var data: GameData
## The numbers every rule reads. Setting it sets data.tuning too, so the
## classes that read the data's numbers (DebriefTalk, Loot, Growth and the
## like) see the same ones. Calendar and Money copy theirs when the
## simulation is made, so change those through the data before then.
var tuning: Tuning:
	set(value):
		tuning = value
		_view_revision += 1
		if data != null:
			data.tuning = value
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
## Every death the desk has learned of, when it took them off the roster:
## {"day", "id"}. Not in the Journal: it depends on who was on the roster then.
var deaths_seen: Array[Dictionary] = []
var board: Array[String] = []
## Quests posted but not pinned to the board (L4): their slips lie on the
## desk. Adventurers ask only for what is on the board; a slip on the desk
## can still be dispatched (L4-1).
var desk_slips: Array[String] = []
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
## Training (R5): Chemistry.pair_key -> a sparring pair the clerk set,
## {"a", "b", "until_week"}; pair_key -> weeks they have sparred; and Jory's
## yard log, oldest first: {"week", "day", "id", "name", "line"}.
var sparring: Dictionary = {}
var spar_weeks: Dictionary = {}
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
## Quest id -> today's offer of it (DSP-1): {"day", "members": sorted ids,
## "kit": sorted uids, "answers", "all_agree"}. dispatch() sends only a party
## whose offer today covers exactly them and that kit, with everyone agreed.
var offers: Dictionary = {}
## Every answer given today, by "day|quest|member|the others, sorted" (DSP-8):
## {"id", "agrees", "line", "reason", "person", "tag"}. Asked again in the same
## company, they say the same.
var offer_answers: Dictionary = {}
## "day|quest|member" for each refusal already taken to heart today (DSP-9).
var refusals_noted: Dictionary = {}
## What the clerk saw on looking in today (WAT-4), by "day|room|id": the
## same words all day.
var observations: Dictionary = {}
## Room -> how many mornings the clerk has looked in on it (for Sister
## Thole's arc, R8), and "room|day" for each look already counted.
var room_looks: Dictionary = {}
var _looked_days: Dictionary = {}
## Today's bookings (ECO-1): room -> taken by the clerk's runs, and room ->
## taken by the other desks (R3-5). The Cellar shares the Testing Room's.
var bookings_used: Dictionary = {}
var desk_bookings: Dictionary = {}
## The fixtures bought for the rooms (RM-7), by id.
var fixtures_bought: Array[String] = []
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
## Ids to the adventurer, party, run and trader they name, for the find_
## functions (see _indexed). Derived from the lists, so never saved.
var _adventurer_index: Dictionary = {}
var _party_index: Dictionary = {}
var _run_index: Dictionary = {}
var _trader_index: Dictionary = {}
## The screen asks for view() several times between actions, so it may keep
## the last one: cache_views is on only for the screen (Main). Tests and tools
## that change the state directly leave it off. Every action starts and ends
## by moving _view_revision on (_record, _done, _refuse), as do the tuning
## setter, take_notices() and changed(). Not the game's state.
var cache_views: bool = false
var _view_revision: int = 0
var _cached_view: Dictionary = {}
var _cached_revision: int = -1
## Measuring (tools/bench.gd): when on, _run_steps adds each clock step's
## time, in microseconds, to step_times by its name. Not the game's state.
var measuring: bool = false
var step_times: Dictionary = {}
## Staff id -> Staff: the people who run the guild's rooms.
var staff: Dictionary = {}
## The infirmary's beds: an adventurer id for each bed taken, in the order taken.
var beds: Array[String] = []
## Decisions an inquiry may one day read: overrules, exams far above rank and
## the like (5.6, D15): {"day", "kind", "who", "detail", "refs"}. No view
## shows it until inquiries exist.
var inquiry_record: Array[Dictionary] = []
## Counts for the random campaign's report: conditions kept quiet at a
## debrief, deaths in town, deaths in town (exams too) that someone grieved,
## and nights spent in the infirmary's beds.
var hidden_at_debrief: int = 0
var deaths_in_town: int = 0
var grieved_in_town: int = 0
var bed_nights: int = 0
## Every exam booked, in order. See TestRun.
var runs: Array[TestRun] = []
## The clerk's own rank, which sets what they may sign (D8). No promotions yet.
var clerk_rank: int = 0
## Adventurer id -> the rank of the exam they came to the desk asking to sit.
var request_exams: Dictionary = {}
## The visiting examiner's visits, by their first day, once announced:
## {"month", "start_day", "end_day", "close_day", "nominations": [...],
## "desk_nominees": [...], "seats": {day: [...]}, "waiting": [...],
## "seated": bool, "runs": [run ids], "over": bool}.
var visits: Dictionary = {}
## Ids of A-rank adventurers whose petition for the S exam waits for her next visit.
var petitions: Array[String] = []
var _next_run_id: int = 1
var _next_nomination: int = 1

var _next_party_id: int = 1
var _carried_log: Array[String] = []
var _next_uid: int = 1
var _last_trader_id: String = ""


## A new campaign on this content and seed. With begin false nothing is
## started: no roster, no stock, no first morning. That is for from_save(),
## which fills everything in from a save.
func _init(game_data: GameData, new_seed: int, begin: bool = true) -> void:
	data = game_data
	tuning = game_data.tuning
	rng_seed = new_seed
	rng.seed = new_seed
	calendar = Calendar.new(tuning)
	money = Money.new(tuning)
	line_bank = LineBank.new(data)
	exchange_bank = ExchangeBank.new(data)
	if not begin:
		return
	for def: Dictionary in data.adventurers:
		adventurers.append(Adventurer.from_def(def, data))
	for adventurer: Adventurer in adventurers:
		if adventurer.on_roster:
			_ensure_relations(adventurer)
	_refill_quest_pool()
	_ensure_week()
	# The starting stock: gear and consumables in the Armoury, loot in the Cellar (L6-1).
	for item_id: String in data.starting_armoury:
		_store(item_id, "sound", "cellar" if str(data.item_def(item_id).get("kind", "")) == "loot" else "armoury")
	for def: Dictionary in data.traders:
		var trader := Market.Trader.new()
		trader.id = str(def["id"])
		trader.name = str(def["name"])
		trader.trade = str(def["trade"])
		trader.standing = clampi(int(def["standing"]), 0, 100)
		traders.append(trader)
	for record: Dictionary in data.staff_defs:
		var member := Staff.from_def(record)
		staff[member.id] = member
	clerk_rank = tuning.get_int("clerk.start_rank")
	_run_morning()


## A campaign as it was saved (snapshot()), on this content. Everything that
## comes from content (sheets, staff records, quest slips, dialogue graphs,
## tuning) is taken from the content as it is now; SaveFile checks first that
## nothing the save uses has gone. Playing on from here goes exactly as
## playing on from the game that was saved (tests/test_save_load.gd).
static func from_save(game_data: GameData, saved: Dictionary) -> Simulation:
	var sim := Simulation.new(game_data, int(saved.get("rng_seed", 0)), false)
	SaveState.read(sim, saved, {
		"Adventurer": sim._load_adventurer, "Quest": sim._load_quest, "Staff": sim._load_staff,
		"Trader": sim._load_trader, "Conversation": sim._load_conversation,
		"Calendar": func(_record: Dictionary, _key: Variant) -> Object: return Calendar.new(game_data.tuning),
	})
	return sim


## The sheet a saved adventurer is built on: theirs among the adventurers,
## or the one on the record of the member of staff they came back to.
func _load_adventurer(record: Dictionary, _key: Variant) -> Object:
	var def := data.adventurer_def(str(record.get("id", "")))
	var from := str(record.get("sheet_from", ""))
	if not from.is_empty():
		def = GameData._complete_sheet(data.staff_def(from).get("returning", {}), data.classes)
	return Adventurer.from_def(def, data) if not def.is_empty() else null


func _load_quest(record: Dictionary, key: Variant) -> Object:
	var def := data.quest_def(str(record.get("def_id", "")))
	return Quest.from_def(def, data, int(record.get("arrived_day", 0)), str(key)) if not def.is_empty() else null


## A successor's record is in the save; anyone else's is content.
func _load_staff(record: Dictionary, key: Variant) -> Object:
	var def: Dictionary = record["record"] if record.has("record") else data.staff_def(str(key))
	return Staff.from_def(def) if not def.is_empty() else null


func _load_trader(record: Dictionary, _key: Variant) -> Object:
	var def := data.trader_def(str(record.get("id", "")))
	if def.is_empty():
		return null
	var trader := Market.Trader.new()
	trader.name = str(def["name"])
	trader.trade = str(def["trade"])
	return trader


func _load_conversation(record: Dictionary, key: Variant) -> Object:
	var graph: DialogScript = data.dialogs.get(str(record.get("graph_id", "")))
	return Conversation.new(graph, str(key), "") if graph != null else null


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


## Posts a client's quest with the form as it stands. Stamped. The form
## needs a rank, a recommended party size, and a fee shaken on. The posted
## slip lies on the desk until it is pinned to the board (pin_quest).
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
	desk_slips.append(quest_id)
	var key := intake_key(quest_id)
	(conversations[key] as Conversation).interject("posted", _context_for(key))
	_log("Posted \"%s\", rated %s, for a fee of %d copper." % [
		quest.title, data.rank_letter(quest.player_rating), quest.agreed_reward])
	return _done({"conversation": conversation_view(key)})


## Pins a posted slip from the desk to the board (BRD-4), where adventurers
## can see it and ask for it. Free. Where it goes on the board is looks
## only, and kept by the screen, never here (SIM-1).
func pin_quest(quest_id: String) -> Dictionary:
	_record("pin_quest", [quest_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if board.has(quest_id):
		return _refuse("That slip is already on the board.")
	if not desk_slips.has(quest_id):
		return _refuse("That slip is not on the desk.")
	desk_slips.erase(quest_id)
	board.append(quest_id)
	return _done()


## Takes a slip down from the board to the desk (BRD-10). Free. Nobody can
## ask for it while it is down, though it can still be dispatched.
func take_down(quest_id: String) -> Dictionary:
	_record("take_down", [quest_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not board.has(quest_id):
		return _refuse("That slip is not on the board.")
	board.erase(quest_id)
	desk_slips.append(quest_id)
	return _done()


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
	# The rating goes on file unexamined (EXM-4), unless The Mark certified
	# them at the very rank on the form.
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
			_refile(adventurer, cls)
			StaffStory.check(self)
		"rank":
			var letter := str(value)
			if not data.ranks.has(letter):
				return _refuse("Rate them from %s to %s." % [data.ranks[0], data.ranks[data.ranks.size() - 1]])
			var rating := data.rank_value(letter)
			if rating == adventurer.rank_on_file:
				return _done()
			if adventurer.is_examined():
				return _refuse("Only an exam changes a certified rank.")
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
## and stays hidden until the debrief. Nobody is asked here: the party must
## have been offered the job today, with this kit, and all agreed (offer());
## otherwise it is refused, for free.
##
## kit_uids are armoury items to send with them, at most one per member:
## gear is lent and comes back with the party, consumables are used up.
func dispatch(quest_id: String, member_ids: Array, kit_uids: Array = []) -> Dictionary:
	var ids := _unique_ids(member_ids)
	var uids := _unique_uids(kit_uids)
	_record("dispatch", [quest_id, ids.duplicate(), uids.duplicate()])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	# From the board or the desk (L4-1).
	if not board.has(quest_id) and not desk_slips.has(quest_id):
		return _refuse("That quest is not posted.")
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
		if str(data.item_def(str(entry["item"])).get("kind", "")) == "limb":
			return _refuse("A fitted limb is for the infirmary, not the road.")
		kit_items.append(str(entry["item"]))
	var quest: Quest = quests[quest_id]
	for adventurer: Adventurer in members:
		if adventurer.held and not adventurer.signed_fit:
			return _refuse("%s has not cleared %s. Sign them fit over her advice first, or wait." % [_name("infirmary_keeper"),
				adventurer.name])
	if not _offer_covers(quest_id, ids, uids):
		return _refuse(ASK_FIRST)
	if not _stamp("dispatch"):
		return _refuse(NO_SLOTS)
	offers.erase(quest_id)

	var party := _resolve_party(quest, members, kit_items)
	parties.append(party)
	_curse_carriers(members, uids)
	_hand_out_kit(party, uids)
	_note_clearances(party, members)
	_note_above_file(party, quest, members)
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
	_split_charters(ids)
	quest.status = Quest.Status.AWAY
	quest.attempts += 1
	board.erase(quest_id)
	desk_slips.erase(quest_id)
	_log("Sent %s to \"%s\"%s. Expected back on day %d." % [
		_join_names(_names_of(ids)), quest.title,
		" with %s" % _item_list(kit_items) if not kit_items.is_empty() else "", party.expected_return_day])
	return _done({"party_id": party.id})


## Moves a thing the guild owns to a room (SIM-5): carried there and put
## down. Free. Only looks: no rule reads where a thing is (CAR-3), though
## fitting a limb and appraising will (CAR-10). Something out with a party,
## or lost, cannot be moved.
func move_item(uid: int, room: String) -> Dictionary:
	_record("move_item", [uid, room])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var owned := _find_furnishing(uid)
	if not owned.is_empty():
		# The clerk's own furnishings go where the clerk carries them (L7).
		if not ITEM_ROOMS.has(room):
			return _refuse("There is no room called %s." % room)
		owned["room"] = room
		return _done()
	var entry := find_stored(uid)
	if entry.is_empty():
		return _refuse("The guild has no such thing.")
	if entry["lost"]:
		return _refuse("That was lost with its party.")
	if int(entry["lent"]) != 0:
		return _refuse("That is out with a party.")
	if not ITEM_ROOMS.has(room):
		return _refuse("There is no room called %s." % room)
	entry["room"] = room
	return _done()


## Offers a posted quest to a party at the counter (DSP-1, SIM-4). Free. The
## same checks as dispatch(), then each member says yes or no, and why, by the
## refusal rules dispatch() used to apply. Returns {"answers": [{"id",
## "agrees", "line", "reason", "person", "tag"}], "all_agree"}, and keeps it
## in offers, so dispatch() can send them. An answer holds all day for the
## same company (DSP-8); a refusal is taken to heart once a day (DSP-9).
## Someone who asked for this quest today agrees unasked (DSP-4).
func offer(quest_id: String, member_ids: Array, kit_uids: Array = []) -> Dictionary:
	var ids := _unique_ids(member_ids)
	var uids := _unique_uids(kit_uids)
	_record("offer", [quest_id, ids.duplicate(), uids.duplicate()])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not board.has(quest_id) and not desk_slips.has(quest_id):
		return _refuse("That quest is not posted.")
	var checked := _check_members(ids, tuning.get_int("party.min_size"), tuning.get_int("party.max_size"))
	if checked.has("error"):
		return _refuse(str(checked["error"]))
	var members: Array[Adventurer] = []
	members.assign(checked["members"])
	if uids.size() > members.size():
		return _refuse("Each adventurer can carry one thing from the armoury.")
	for uid: int in uids:
		var entry := find_stored(uid)
		if entry.is_empty() or int(entry["lent"]) != 0 or entry["lost"]:
			return _refuse("That is not in the armoury.")
		if str(data.item_def(str(entry["item"])).get("kind", "")) == "limb":
			return _refuse("A fitted limb is for the infirmary, not the road.")
	var quest: Quest = quests[quest_id]
	for adventurer: Adventurer in members:
		if adventurer.held and not adventurer.signed_fit:
			return _refuse("%s has not cleared %s. Sign them fit over her advice first, or wait." % [_name("infirmary_keeper"),
				adventurer.name])
	var answers: Array[Dictionary] = []
	var all_agree := true
	for adventurer: Adventurer in members:
		var answer := _answer_offer(adventurer, quest, members)
		answers.append(answer)
		all_agree = all_agree and bool(answer["agrees"])
	offers[quest_id] = {"day": calendar.day, "members": _sorted_ids(ids), "kit": _sorted_uids(uids),
		"answers": answers.duplicate(true), "all_agree": all_agree}
	return _done({"answers": answers.duplicate(true), "all_agree": all_agree})


## One member's answer to an offer: kept from earlier today in the same
## company, or asked now and kept.
func _answer_offer(adventurer: Adventurer, quest: Quest, members: Array[Adventurer]) -> Dictionary:
	var others: Array[String] = []
	for other: Adventurer in members:
		if other != adventurer:
			others.append(other.id)
	others.sort()
	var key := "%d|%s|%s|%s" % [calendar.day, quest.id, adventurer.id, ",".join(others)]
	if offer_answers.has(key):
		return (offer_answers[key] as Dictionary).duplicate(true)
	var answer := {"id": adventurer.id, "agrees": true, "line": "", "reason": "", "person": "", "tag": ""}
	var asked_for_it := str(request_quests.get(adventurer.id, "")) == quest.id and adventurer.last_request_day == calendar.day
	# A condition is not a choice: even someone who asked for the job cannot
	# go out with one that bars it, and says so (D27).
	var refusal := _refusal(adventurer, quest, members, key) if not asked_for_it \
		or (adventurer.is_barred(false) and not adventurer.is_barred(true)) else {}
	if refusal.is_empty():
		answer["reason"] = "asked_for_it" if asked_for_it else ""
		answer["line"] = "" if asked_for_it else _will_go_line(adventurer, key)
	else:
		answer["agrees"] = false
		answer["line"] = str(refusal["line"])
		answer["reason"] = str(refusal["reason"])
		answer["person"] = str(refusal.get("person", ""))
		answer["tag"] = str(refusal.get("tag", ""))
		var noted := "%d|%s|%s" % [calendar.day, quest.id, adventurer.id]
		if not refusals_noted.has(noted):
			refusals_noted[noted] = true
			_log("%s would not go on \"%s\"." % [adventurer.name, quest.title])
			refusals_seen[adventurer.id] = {"day": calendar.day, "reason": answer["reason"], "tag": answer["tag"],
				"person": answer["person"]}
	offer_answers[key] = answer
	return answer.duplicate(true)


## What someone says when they will go, from their sheet's voice or the
## default, picked by the ask (its day, quest and company).
func _will_go_line(adventurer: Adventurer, key: String) -> String:
	var lines := adventurer.voice_lines("will_go")
	if lines.is_empty():
		lines = data.default_voice.get("will_go", [])
	if lines.is_empty():
		return "I'll go."
	return str(lines[absi(("will_go:" + key).hash()) % lines.size()])


## True if today's offer of the quest covers exactly these members and this
## kit, and every one of them agreed.
func _offer_covers(quest_id: String, ids: Array[String], uids: Array[int]) -> bool:
	var offered: Dictionary = offers.get(quest_id, {})
	return not offered.is_empty() and int(offered["day"]) == calendar.day and bool(offered["all_agree"]) \
		and offered["members"] == _sorted_ids(ids) and offered["kit"] == _sorted_uids(uids)


static func _sorted_ids(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for value: Variant in ids:
		out.append(str(value))
	out.sort()
	return out


static func _sorted_uids(uids: Array) -> Array[int]:
	var out: Array[int] = []
	for value: Variant in uids:
		out.append(int(value))
	out.sort()
	return out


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
	if not completed or party.quest_settled:
		_note_warnings_ignored(party, quest)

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
			if party.cleared_ids.has(member_id):
				_tell(_infirmary_keeper(), "cleared_then_died")
			continue
		survivors.append(adventurer)
		adventurer.place = Adventurer.Place.IN_TOWN
		adventurer.history.append({
			"day": calendar.day,
			"quest": quest.title,
			"outcome": str(party.tier["name"]),
			"condition": _admit_injuries(adventurer, party, outcome),
		})
	outcome["rescued"] = _names_of(party.rescued_ids)
	_settle_overrules(party, outcome)
	_certified_in_field(party, quest, outcome)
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
		adventurer.history.append({
			"day": calendar.day,
			"quest": "%s \"%s\"" % [task, _quest_title(party)],
			"outcome": str(party.tier["name"]),
			"condition": _admit_injuries(adventurer, party, outcome),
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
			var sent := 0
			if not fund.is_empty():
				var fund_id := str(fund.get("id", "fund"))
				sent = floori(float(share) * float(adventurer.sends_home_percent()) / 100.0)
				adventurer.funds[fund_id] = int(adventurer.funds.get(fund_id, 0)) + sent
			adventurer.coin += share - sent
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
		if granted.begins_with("exam:"):
			extra["exam_run"] = int(granted.trim_prefix("exam:"))
		elif not granted.is_empty():
			extra["dispatch_quest"] = granted
	elif ctx is Farewell:
		_settle_request((ctx as Farewell).adventurer)
	elif ctx is HallTalk:
		_settle_chat((ctx as HallTalk).adventurer)
	elif ctx is Story:
		_settle_story((ctx as Story).adventurer)
	elif ctx is StaffTalk and conversation.ended:
		# Heard: the next beat of their story may come at once (R8).
		StaffStory.check(self)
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
		var pays := Market.pays(data.item_def(str(entry["item"])), def, trader.standing, tuning, _wear_percent(entry))
		if pays <= 0:
			return _refuse("%s does not buy %s." % [trader.name, data.item_name(str(entry["item"])).to_lower()])
		earn += pays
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
	_run_steps(NIGHT_STEPS)
	if calendar.is_week_end():
		_run_steps(WEEK_END_STEPS)
	if calendar.is_month_end():
		notices.append({"type": "month_summary", "summary": month_summary(calendar.month())})
	if calendar.is_campaign_end():
		_settle_away_runs(true)
		campaign_over = true
		if calendar.months_in_campaign > 1:
			notices.append({"type": "campaign_summary", "summary": campaign_summary()})
		_log("The campaign is over.")
		return _done()
	calendar.advance()
	observations.clear()
	offers.clear()
	offer_answers.clear()
	refusals_noted.clear()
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
	_view_revision += 1
	var out := notices.duplicate(true)
	notices.clear()
	return out


# --- Lookups ---------------------------------------------------------------


func find_adventurer(adventurer_id: String) -> Adventurer:
	return _indexed(_adventurer_index, adventurers, adventurer_id)


## Looks an id up in an index of a list that only ever grows: the first item
## in the list with that id, as a search of the list would find. The index is
## rebuilt when the list has grown since, or when what it holds no longer has
## that id. Derived, so never saved.
static func _indexed(index: Dictionary, list: Array, id: Variant) -> Variant:
	var found: Variant = index.get(id)
	if found != null and found.id == id:
		return found
	if found == null and index.size() == list.size():
		return null
	index.clear()
	for item: Variant in list:
		if not index.has(item.id):
			index[item.id] = item
	return index.get(id)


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


static func staff_key(staff_id: String) -> String:
	return "staff:" + staff_id


func find_party(party_id: int) -> Party:
	return _indexed(_party_index, parties, party_id)


# --- What the screen may see ----------------------------------------------


## Everything the player is allowed to know. Holds no true rank, no fit, no
## roll, no margin, no outcome before a
## debrief, and no hidden hazard before a debrief.
func view() -> Dictionary:
	if cache_views and _cached_revision == _view_revision:
		return _cached_view
	var out: Dictionary
	if measuring:
		var started := Time.get_ticks_usec()
		out = _build_view()
		_add_time(&"view: in all", started)
	else:
		out = _build_view()
	if cache_views:
		# Every caller gets this same view until the game changes, so in a
		# debug build it is frozen: code that edits a view it was given fails
		# loudly instead of changing the next caller's.
		if OS.is_debug_build():
			_freeze(out)
		_cached_view = out
		_cached_revision = _view_revision
	return out


## Tells the view cache the game has changed. Every action does; anything
## that changes the state directly while cache_views is on calls it too.
func changed() -> void:
	_view_revision += 1


## Makes a value read-only all the way down.
static func _freeze(value: Variant) -> void:
	if value is Dictionary:
		for key: Variant in value:
			_freeze(value[key])
		(value as Dictionary).make_read_only()
	elif value is Array:
		for item: Variant in value:
			_freeze(item)
		(value as Array).make_read_only()


func _build_view() -> Dictionary:
	var started := Time.get_ticks_usec() if measuring else 0
	var hall: Array[Dictionary] = []
	var index := _hall_index()
	for adventurer: Adventurer in adventurers:
		if adventurer.is_in_town():
			var row := adventurer_view(adventurer, index)
			# Something on their mind shows in the hall, as behaviour, until they have told it.
			row["has_word"] = not HallTalk.opener_memory(adventurer, calendar.day, tuning).is_empty()
			row["table"] = _table_of(adventurer.id)
			row["room"] = room_of(adventurer)
			hall.append(row)
	if measuring:
		_add_time(&"view: hall rows", started)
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
		# The quest they name, if any: they say it aloud, so it is no secret.
		request_rows.append({"id": adventurer_id, "name": asking.name, "class": asking.adventurer_class, "kind": kind, "about": about_name,
			"quest_id": str(request_quests.get(adventurer_id, ""))})
	var board_view: Array[Dictionary] = []
	for quest_id: String in board:
		board_view.append(quest_view(quests[quest_id]))
	var desk_slip_view: Array[Dictionary] = []
	for quest_id: String in desk_slips:
		desk_slip_view.append(quest_view(quests[quest_id]))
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
		"desk_slips": desk_slip_view,
		"offers": offers.duplicate(true),
		"rooms": rooms_view(),
		"fixtures": fixtures_view(),
		"training": training_view(),
		"charters": charters_view(),
		"wards": wards_view(),
		"living": living_view(),
		"furnishings": furnishings_view(),
		"drills_enabled": bool(tuning.value("drills.enabled")),
		"tracking": tracking,
		"waiting_debrief": waiting,
		"log": day_log.duplicate(),
		"traders": trader_rows,
		"armoury": armoury_view(),
		"loot_offers": loot_offers,
		"search_window_days": tuning.get_int("search.rescue_window_days"),
		"infirmary": infirmary_view(index),
		"examiner": examiner_view(),
		"exam_costs": tuning.value("exams.cost").duplicate(),
		"exam_authority": _clerk_authority(),
		"guild_exams": data.exams.filter(func(def: Dictionary) -> bool: return def["venue"] == "guild").map(
			func(def: Dictionary) -> String: return str(def["rank"])),
		"open_runs": _open_run_views(),
	}


## Exams in the guild still open today, for the screen to go back to.
func _open_run_views() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for run: TestRun in runs:
		if run.venue == "guild" and run.is_open():
			out.append(run_view(run))
	return out


## The infirmary: Sister Thole, her beds and who is in them, who she is
## keeping back, anyone else with something on file, and what each treatment
## costs. Known conditions only. index is _hall_index(), for view(), which has
## gathered it once; left out, it is gathered here.
func infirmary_view(index: Dictionary = {}) -> Dictionary:
	if index.is_empty():
		index = _hall_index()
	var nurse := _infirmary_keeper()
	var bed_rows: Array[Dictionary] = []
	for adventurer_id: String in beds:
		bed_rows.append(adventurer_view(find_adventurer(adventurer_id), index))
	var held_rows: Array[Dictionary] = []
	var other_rows: Array[Dictionary] = []
	for adventurer: Adventurer in adventurers:
		if not adventurer.is_in_town() or adventurer.in_bed:
			continue
		if adventurer.held:
			held_rows.append(adventurer_view(adventurer, index))
		elif not adventurer.known_conditions().is_empty():
			other_rows.append(adventurer_view(adventurer, index))
	var treatment_rows: Array[Dictionary] = []
	for id: String in data.treatments:
		var how: Dictionary = data.treatments[id]
		var cost := "free"
		var key := str(how.get("cost", "none"))
		if bool(how.get("by_severity", false)):
			var by: Array[String] = []
			for i: int in range(4):
				by.append(str(tuning.get_int("%s.%d" % [key, i])))
			cost = "%s copper by severity" % " / ".join(PackedStringArray(by))
		elif key != "none":
			cost = "%d copper" % tuning.get_int(key)
		treatment_rows.append({"id": id, "name": str(how["name"]), "cost": cost, "text": str(how.get("text", "")),
			"enabled": bool(how.get("enabled", true)) and not how.has("action")})
	return {
		"name": nurse.name if nurse != null else "",
		"short_name": nurse.short_name if nurse != null else "",
		"greeting": nurse.line("greeting", {"full": NUMBER_WORDS[mini(beds.size(), NUMBER_WORDS.size() - 1)]}) if nurse != null else "",
		"beds": bed_rows,
		"bed_count": _bed_count(),
		"held": held_rows,
		"on_file": other_rows,
		"treatments": treatment_rows,
		"assess_cost": tuning.get_int("money.assess_cost"),
		"bed_cost": tuning.get_int("money.bed_cost_per_day"),
	}


## The conditions on their file: known ones only, with what Sister Thole
## could put a name to.
func _conditions_view(adventurer: Adventurer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cond: Dictionary in adventurer.known_conditions():
		var def := data.condition_def(str(cond["id"]))
		var named := bool(cond["named"])
		var treatments: Array[String] = []
		for treatment_id: Variant in def.get("treatments", {}):
			treatments.append(str(treatment_id))
		out.append({
			"uid": int(cond["uid"]),
			"id": str(cond["id"]) if named else "",
			"name": Conditions.label(cond) if named else "Something cold to the touch (%s)" % cond["place"],
			"kind": str(cond["kind"]),
			"severity": Conditions.severity_word(int(cond["severity"])) if named else "",
			"lasting": not Conditions.heals(cond),
			"note": str(def.get("note", "")) if named else "Not hers to name.",
			"treated": (cond["treated"] as Array).duplicate(),
			"treatments": treatments if named else [] as Array[String],
			"fitted": str(cond["fitted"]),
			"bars": bool(cond["bars_dispatch"]),
		})
	return out


## How they look in the hall: the worst known condition that shows, or "".
func _look_of(adventurer: Adventurer) -> String:
	var look := ""
	var worst := 0
	for cond: Dictionary in adventurer.known_conditions():
		if bool(cond["visible"]) and not str(cond["look"]).is_empty() and int(cond["severity"]) > worst:
			worst = int(cond["severity"])
			look = str(cond["look"])
	return look


## What the adventurer's file shows: the class and rank on file, what they
## claimed, past quests, their pay, the clerk's notes, and whether an exam
## certified the rank on file. Never their true rank, best class, skills,
## loyalty or morale.
##
## index is view()'s _hall_index(), so a hall of files is built from one
## pass over what the clerk knows; left out, each file looks for itself.
func adventurer_view(adventurer: Adventurer, index: Dictionary = {}) -> Dictionary:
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
		"condition": adventurer.known_condition_name(),
		"available": adventurer.is_offered(),
		"conditions": _conditions_view(adventurer),
		"fatigue": FATIGUE_WORDS[adventurer.fatigue_band(tuning)],
		"held": adventurer.held,
		"clear_day": _clearance_estimate(adventurer),
		"signed_fit": adventurer.signed_fit,
		"in_bed": adventurer.in_bed,
		"resting": adventurer.resting,
		"look": _look_of(adventurer),
		"reports": adventurer.reports.duplicate(true),
		"waiting_debrief": adventurer.place == Adventurer.Place.WAITING_DEBRIEF,
		"history": adventurer.history.duplicate(true),
		"notes": adventurer.notes,
		"kit": _kit_view(adventurer),
		"company": _company_of(adventurer, index),
		"retired": adventurer.retired,
		"promises": adventurer.promises.map(func(promise: Dictionary) -> String: return "Promised %s." % promise["words"]),
	}
	out["examined"] = adventurer.is_examined()
	out["rank_line"] = rank_line(adventurer)
	var exams: Array[Dictionary] = []
	for exam: Dictionary in adventurer.exams:
		var row := exam.duplicate()
		# The band shows; the margin behind it does not.
		row.erase("margin")
		row["words"] = "Died" if bool(exam.get("died", false)) else _exam_words(exam)
		exams.append(row)
	out["exams"] = exams
	out["busy"] = adventurer.is_busy()
	out["open_run"] = _open_run_for(adventurer.id, index)
	out["certified"] = data.rank_letter(adventurer.certified_rank) if adventurer.is_examined() else ""
	out["petitioned"] = petitions.has(adventurer.id)
	out["seen"] = _seen_of(adventurer.id, index)
	out["readings"] = _readings_view(adventurer)
	out["font"] = adventurer.font_found.duplicate()
	var yard_log: Array[Dictionary] = []
	for row: Dictionary in yard_lines(adventurer.id):
		yard_log.push_front({"week": row["week"], "day": row["day"], "line": row["line"], "room": row["room"]})
	out["yard_log"] = yard_log
	out["training"] = {} if adventurer.training_focus.is_empty() else {
		"focus": _focus_words(str(adventurer.training_focus["focus"])), "until_week": int(adventurer.training_focus["until_week"])}
	out["warnings"] = adventurer.warnings.duplicate(true)
	out["cannot_read"] = _cannot_read_known(adventurer)
	out["untold_report"] = adventurer.untold_run != 0
	return out


## Every file the clerk holds, for the shelf under the desk (FIL-1, L2-1):
## {id, name, section, class_on_file, rank_on_file, examined}, sorted by
## name. `section` is "roster" for someone in town or back waiting for a
## debrief, "away" for someone out on a job (missing or not), and "closed"
## for anyone gone: left, retired, or known to be dead. Only what the file
## itself shows: someone dead whom nobody has reported is still away. An
## applicant has no file until signed. Everyone keeps their Adventurer, so a
## closed file still opens through adventurer_view().
func files_view() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for adventurer: Adventurer in adventurers:
		if adventurer.arrives_day > 0 and adventurer.signed_day <= 0:
			continue
		var section := "closed"
		if adventurer.on_roster:
			section = "away" if adventurer.place == Adventurer.Place.AWAY else "roster"
		out.append({
			"id": adventurer.id,
			"name": adventurer.name,
			"section": section,
			"class_on_file": adventurer.adventurer_class,
			"rank_on_file": data.rank_letter(adventurer.rank_on_file) if adventurer.rank_on_file > 0 else "",
			"examined": adventurer.is_examined(),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["name"]) < str(b["name"]))
	return out


## A result in words: "Clear pass" to "Clear fail", or "Stopped" if called.
func _exam_words(exam: Dictionary) -> String:
	if bool(exam.get("called", false)):
		return "Stopped"
	return str(Exams.BAND_WORDS.get(str(exam.get("band", "")), ""))


## The id of an exam in the guild they are sitting and is still open, or 0.
func _open_run_for(adventurer_id: String, index: Dictionary = {}) -> int:
	if index.has("open_runs"):
		return int((index["open_runs"] as Dictionary).get(adventurer_id, 0))
	for run: TestRun in runs:
		if run.venue == "guild" and run.is_open() and run.candidates.has(adventurer_id):
			return run.id
	return 0


## "D, unexamined", or "D, certified day 12, signed H. Tallis", or for the
## starting roster "D, certified".
func rank_line(adventurer: Adventurer) -> String:
	if adventurer.rank_on_file <= 0:
		return ""
	var letter := data.rank_letter(adventurer.rank_on_file)
	if not adventurer.is_examined():
		return "%s, unexamined" % letter
	if adventurer.certified_day <= 0:
		return "%s, certified" % letter
	return "%s, certified day %d, signed %s" % [letter, adventurer.certified_day, adventurer.certified_by]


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
		var pays := Market.pays(data.item_def(str(entry["item"])), def, trader.standing, tuning, _wear_percent(entry))
		if pays > 0:
			wants.append(_item_row(entry, {"offer": pays}))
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
		"furnishings": _trader_furnishings_view(trader),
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
		"room": str(entry.get("room", "armoury")),
	}
	if item.get("restores") is Dictionary:
		row["restores"] = ((item["restores"] as Dictionary).get("conditions", []) as Array).duplicate()
	# Magic (R7): what a thing does, and whether it is cursed, show only once
	# Hester has appraised it. A magical thing can be lent, like gear.
	row["magical"] = bool(item.get("magical", false))
	row["appraised"] = bool(entry.get("appraised", false))
	row["lendable"] = str(item.get("kind", "")) == "gear" or row["magical"]
	if row["magical"]:
		row["does"] = _appraisal_words(item) if row["appraised"] else "Unknown until appraised."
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
		# The Mark (D5): open today, or its result once sat.
		"mark_run": _open_run_for(applicant.id),
		"mark_result": _exam_words(applicant.exams.back()) if not applicant.exams.is_empty() else "",
		"mark_cost": tuning.get_int("exams.cost.F"),
	}
	if applicant.form_open:
		out.merge({
			"people": applicant.people,
			"age": applicant.age,
			"claimed_class": applicant.class_claimed,
			"claimed_rank": data.rank_letter(applicant.claimed_rank),
		})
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
			"condition": "Dead" if dead else adventurer.known_condition_name(),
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
			"conditions": _conditions_debug(adventurer),
			"fatigue": adventurer.fatigue,
			"coin": adventurer.coin,
			"held": adventurer.held,
			"clear_day": _clearance_estimate(adventurer),
			"signed_fit": adventurer.signed_fit,
			"in_bed": adventurer.in_bed,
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
	for quest_id: String in intake + board + desk_slips:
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
	var staff_rows: Array[Dictionary] = []
	for member: Staff in staff.values():
		var row := member.snapshot()
		row["name"] = member.name
		staff_rows.append(row)
	# Haggles under way, with what the screen never shows.
	var bargain_rows: Array[Dictionary] = []
	for party: Party in parties:
		if party.bargain != null and party.bargain.is_open():
			bargain_rows.append(_bargain_debug("Loot from \"%s\"" % _quest_title(party), party.bargain, party.loot_wear))
	for trader: Market.Trader in traders:
		if trader.bargain != null and trader.bargain.is_open():
			bargain_rows.append(_bargain_debug(trader.name, trader.bargain, []))
	return {"seed": rng_seed, "adventurers": adventurer_rows, "parties": party_rows, "quests": quest_rows,
		"traders": trader_rows, "staff": staff_rows, "beds": beds.duplicate(), "inquiry_record": inquiry_record.duplicate(true),
		"hidden_at_debrief": hidden_at_debrief, "deaths_in_town": deaths_in_town, "grieved_in_town": grieved_in_town,
		"bed_nights": bed_nights,
		"runs": _run_snapshots(), "visits": visits.duplicate(true), "petitions": petitions.duplicate(),
		"seniority": _seniority_debug(), "talk_trace": talk_traces.duplicate(true),
		"draft_lines": line_bank.draft_count(), "bargains": bargain_rows,
		"pairs": relations.pairs.duplicate(true), "hall_exchanges": hall_exchanges.duplicate(true),
		"wards": {"state": ward_state, "warden_purse": warden_purse, "share": ward_share, "accident_percent": _accident_percent(),
			"enabled": bool(tuning.value("magic.enabled"))}}


func _seniority_debug() -> Dictionary:
	var out := {}
	for adventurer: Adventurer in adventurers:
		if adventurer.on_roster and adventurer.alive:
			out[adventurer.id] = seniority(adventurer)
	return out


## Every condition, known or not, for F3 and tests.
func _conditions_debug(adventurer: Adventurer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cond: Dictionary in adventurer.conditions:
		out.append({
			"uid": cond["uid"], "id": cond["id"], "name": cond["name"], "place": cond["place"],
			"severity": cond["severity"], "heal_left": cond["heal_left"], "aware": cond["aware"],
			"hidden": cond["hidden"], "known": cond["known"], "treated": (cond["treated"] as Array).duplicate(),
		})
	return out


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
	return SaveState.write(self)


func _run_snapshots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for run: TestRun in runs:
		out.append(run.snapshot())
	return out


func _staff_snapshots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in staff:
		out.append((staff[id] as Staff).snapshot())
	return out


# --- The morning -----------------------------------------------------------


func _run_morning() -> void:
	_run_steps(MORNING_STEPS)


## Runs a part of the day's steps in order. While measuring (tools/bench.gd)
## it also adds up how long each step takes; that changes nothing in the game.
func _run_steps(steps: Array[StringName]) -> void:
	for step: StringName in steps:
		if not measuring:
			call(step)
			continue
		var start := Time.get_ticks_usec()
		call(step)
		_add_time(step, start)


## While measuring, adds the time since started to step_times under this
## name. Returns the time now, to start the next part from.
func _add_time(step: StringName, started: int) -> int:
	var now := Time.get_ticks_usec()
	step_times[step] = int(step_times.get(step, 0)) + now - started
	return now


## Anyone whose booked run or errand is over is free again.
func _free_the_busy() -> void:
	for adventurer: Adventurer in adventurers:
		if adventurer.busy_until > 0 and adventurer.busy_until <= calendar.day:
			adventurer.busy_until = 0


func _romance_day() -> void:
	Romance.daily(self)


func _romance_week() -> void:
	Romance.weekly(self)


func _staff_stories() -> void:
	StaffStory.check(self)


func _queue_week_summary() -> void:
	notices.append({"type": "week_summary", "summary": week_summary(calendar.week())})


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
	_stock_furnishings(trader)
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
		var trip: Quest = quests[party.quest_id]
		var days_out := calendar.day - party.depart_day
		for member_id: String in survivors:
			var adventurer := find_adventurer(member_id)
			adventurer.place = Adventurer.Place.WAITING_DEBRIEF
			adventurer.returned_day = calendar.day
			adventurer.fatigue = mini(100, adventurer.fatigue + days_out * tuning.get_int("fatigue.per_quest_day"))
			# A hardy constitution, and a medic in the party, each take a day off healing.
			var sooner := (1 if Attributes.is_hardy(adventurer, tuning) else 0) + (1 if medic else 0)
			for cond: Dictionary in _conditions_from_fate(adventurer, party.fates[member_id], trip, party):
				if Conditions.heals(cond):
					cond["heal_left"] = maxi(1, int(cond["heal_left"]) - sooner)
			_form_pending(adventurer)
		_minds_after(party)
		var names := _join_names(_names_of(survivors))
		for entry: Dictionary in armoury:
			if int(entry["lent"]) == party.id:
				entry["lent"] = 0
				entry["lost"] = false
				# The party leaves borrowed kit on the counter (CAR-6).
				entry["room"] = "counter"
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


## Each morning in town, except the day they come back: conditions heal and
## fatigue falls. Only a known recovery goes in the day log.
func _heal_injuries() -> void:
	for adventurer: Adventurer in adventurers:
		if not adventurer.is_in_town() or adventurer.returned_day == calendar.day:
			continue
		var recover := tuning.get_int("fatigue.recover_in_bed" if adventurer.in_bed else "fatigue.recover_per_day")
		adventurer.fatigue = maxi(0, adventurer.fatigue - recover)
		var was := adventurer.known_condition()
		adventurer.heal_one_day()
		if was != Adventurer.Condition.HEALTHY and adventurer.known_condition() == Adventurer.Condition.HEALTHY:
			_log("%s has recovered." % adventurer.name)
		# Temple healing and surgery that cure do it on the day they finish.
		for cond: Dictionary in adventurer.conditions.duplicate():
			if int(cond.get("cure_day", 0)) > 0 and int(cond["cure_day"]) <= calendar.day:
				adventurer.remove_condition(int(cond["uid"]))
	_worsen_conditions()
	_update_holds()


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


## Each morning, spirits drift back toward where they settle now (where they
## usually sit, moved by what they remember), except for anyone still
## exhausted after the night: their spirits sink instead.
func _settle_spirits() -> void:
	var step := tuning.get_int("morale.daily_drift")
	var sinking := tuning.get_int("fatigue.exhausted_morale")
	for adventurer: Adventurer in adventurers:
		if not adventurer.on_roster or not adventurer.alive:
			continue
		if sinking != 0 and adventurer.fatigue_band(tuning) == 3 and adventurer.is_in_town():
			adventurer.morale = clampi(adventurer.morale + sinking, 0, 100)
		else:
			Reactions.drift(adventurer, step, Memory.resting_point(adventurer, calendar.day, tuning))


func _expire_quests() -> void:
	# A slip on the desk lapses just as one on the board does.
	for quest_id: String in intake + board + desk_slips:
		var quest: Quest = quests[quest_id]
		if not quest.is_past_deadline(calendar.day):
			continue
		if intake.has(quest_id):
			(conversations[intake_key(quest_id)] as Conversation).finish("expired")
		intake.erase(quest_id)
		board.erase(quest_id)
		desk_slips.erase(quest_id)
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
		# The ambitious, with the coin for it, may ask to sit their next exam instead.
		var exam := _exam_to_ask_for(adventurer)
		if not exam.is_empty() and picker.randi_range(1, 100) <= tuning.get_int("exams.ask_percent"):
			_open_request(adventurer, "work", "", exam)
			continue
		_open_request(adventurer)


## Puts someone at the desk: asking for work (with the quest they would
## like, or the exam they would sit), asking to go out with someone or not
## to, or come to say goodbye.
func _open_request(adventurer: Adventurer, kind: String = "work", person_id: String = "", exam: String = "") -> void:
	adventurer.last_request_day = calendar.day
	if not adventurer.in_bed:
		# They come to the desk, so they spend the day in the hall.
		adventurer.room_today = "hall"
	adventurer.request_answer = ""
	var key := request_key(adventurer.id)
	request_kinds[adventurer.id] = kind
	request_people[adventurer.id] = person_id
	request_quests[adventurer.id] = _wanted_quest(adventurer) if kind == "work" and exam.is_empty() else ""
	if exam.is_empty():
		request_exams.erase(adventurer.id)
	else:
		request_exams[adventurer.id] = exam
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
			if exam.is_empty():
				_log("%s came to the desk asking for work." % adventurer.name)
			else:
				_log("%s came to the desk asking to sit the %s exam." % [adventurer.name, exam])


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


## The exam someone ambitious would ask to sit now, or "": the rank on file
## to have it certified, or the next rank once it is. Only exams in the guild,
## and only if they can pay for it themselves.
func _exam_to_ask_for(adventurer: Adventurer) -> String:
	if tuning.get_int("exams.ask_percent") <= 0 \
			or adventurer.temperament("ambition", tuning) < tuning.get_int("exams.ask_ambition_at"):
		return ""
	var rank := adventurer.rank_on_file + (1 if adventurer.is_examined() else 0)
	if rank < 1 or rank > data.ranks.size():
		return ""
	var letter := data.rank_letter(rank)
	if str(data.exam_for_rank(letter).get("venue", "")) == "away":
		# Above D, they ask to be put forward while nominations are open.
		if not _nominations_open() or letter == "S" or not _nomination_problem(adventurer, letter).is_empty():
			return ""
	elif not _exam_problem(adventurer, letter).is_empty():
		return ""
	return letter if adventurer.coin >= tuning.get_int("exams.cost.%s" % letter) else ""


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
			var exam := str(request_exams.get(adventurer.id, ""))
			if not exam.is_empty():
				request_exams.erase(adventurer.id)
				return _grant_exam(adventurer, exam)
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


## Books the exam someone asked to sit, at their own cost (EXM-7). Returns
## "exam:<run id>", or "" if it can no longer be booked.
func _grant_exam(adventurer: Adventurer, exam: String) -> String:
	var cost := tuning.get_int("exams.cost.%s" % exam)
	if str(data.exam_for_rank(exam).get("venue", "")) == "away":
		if not _nominations_open() or not _nomination_problem(adventurer, exam).is_empty():
			_log("%s could not be put forward for the %s exam after all." % [adventurer.name, exam])
			return ""
		_add_nomination(adventurer, exam, "self")
		_log("Put %s forward for the %s exam, at their own cost." % [adventurer.name, exam])
		return ""
	if not _exam_problem(adventurer, exam).is_empty() or adventurer.coin < cost \
			or bookings_left(str(data.exam_for_rank(exam).get("room", ""))) <= 0:
		_log("%s could not sit the %s exam after all." % [adventurer.name, exam])
		return ""
	adventurer.coin -= cost
	var run := _book_exam(adventurer, exam, "self", adventurer.id)
	_log("Told %s they could sit the %s exam, at their own cost." % [adventurer.name, exam])
	return "exam:%d" % run.id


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
		var asked := "about the %s exam" % request_exams[adventurer_id] if request_exams.has(adventurer_id) else "about work"
		request_exams.erase(adventurer_id)
		_carried_log.append("%s waited all day for an answer %s, and went home without one." % [adventurer.name, asked])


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
##
## ask_key, when given, seeds the line from the ask itself (DSP-8): its day,
## quest, the one asked and the company.
func _refusal(adventurer: Adventurer, quest: Quest, members: Array[Adventurer], ask_key: String = "") -> Dictionary:
	var reason := ""
	var person := ""
	var dreaded := ""
	# Someone whose story has them working alone will not go out with others,
	# even if they otherwise never refuse.
	if adventurer.story_flags.has("solo_only") and members.size() > 1:
		reason = "solo"
	elif adventurer.is_barred(false) and not adventurer.is_barred(true):
		# Something they cannot go out with, that the clerk did not know of: they
		# say so at the desk, and now the clerk knows (D27).
		for cond: Dictionary in adventurer.conditions:
			if cond["bars_dispatch"]:
				var was_known := bool(cond["known"])
				var hiding := _is_hiding(cond)
				cond["known"] = true
				cond["hidden"] = false
				cond["aware"] = true
				if not was_known:
					_write_found(adventurer, cond, "desk", "", false, hiding)
		return {"reason": "barred", "person": "", "tag": "", "line": _voice_line(adventurer, "barred")}
	elif bool(adventurer.sheet.get("never_refuses", false)):
		return {}
	else:
		var morale_at := tuning.get_int("refusal.morale_at")
		if adventurer.fatigue_band(tuning) == 3:
			morale_at += tuning.get_int("fatigue.exhausted_refusal_morale")
		if adventurer.morale <= morale_at:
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
	return {"reason": reason, "person": person, "tag": dreaded, "line": _wont_go_line(adventurer, reason, person, ask_key)}


## What they say when they will not go. A refusal that names someone (a
## grudge, a spouse, grief) comes from the line bank's wont_go lines, in
## their voice where the sheet has one; the rest from the sheet's voice.
func _wont_go_line(adventurer: Adventurer, reason: String = "", person_id: String = "", ask_key: String = "") -> String:
	if LineBank.BANK_REASONS.has(reason):
		var other := find_adventurer(person_id)
		var facts := {"reason": reason, "person": person_id, "condition": adventurer.condition_name().to_lower().replace(" ", "_"),
			"morale_band": Reactions.morale_band(adventurer.morale, tuning), "trust": adventurer.trust, "liking": adventurer.liking}
		var query := {"speaker": adventurer.id, "kind": "wont_go", "topic": "", "approach": "", "facts": facts, "need_condition": false}
		var rng := RandomNumberGenerator.new()
		rng.seed = ("%d|wont_go:%d:%s" % [rng_seed, calendar.day, adventurer.id]).hash() if ask_key.is_empty() \
			else ("%d|wont_go:%s" % [rng_seed, ask_key]).hash()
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
	adventurer.left_reason = reason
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
			var letter := data.rank_letter(quest.true_rank)
			adventurer.completed_at_rank[letter] = int(adventurer.completed_at_rank.get(letter, 0)) + 1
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
## together is _time_together(), for a caller that works through many pairs
## and has worked it out once; left out, it is worked out here.
func _update_kind(a: Adventurer, b: Adventurer, together: Variant = null, profiles: Dictionary = {}) -> void:
	var changed := relations.update_kind(a, b, tuning, together if together != null else _time_together(), calendar.day,
		profiles)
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
	var started := Time.get_ticks_usec() if measuring else 0
	relations.drift_week(adventurers, tuning)
	if measuring:
		started = _add_time(&"_drift_relations: feelings", started)
	var together := _time_together()
	var profiles := {}
	for adventurer: Adventurer in adventurers:
		profiles[adventurer.id] = relations.profile_of(adventurer, tuning)
	for i: int in range(adventurers.size()):
		for j: int in range(i + 1, adventurers.size()):
			if adventurers[i].relations.has(adventurers[j].id):
				_update_kind(adventurers[i], adventurers[j], together, profiles)
	if measuring:
		_add_time(&"_drift_relations: kinds", started)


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


# --- The rooms (R3) ----------------------------------------------------------------


## Each morning everyone in town is somewhere for the day (RM-3, R3-1): in a
## bed, in the Infirmary; at an exam booked from an earlier day, in its room;
## everyone else in the hall, the yard or the Magic Room, by their own choice
## (Rooms.choose). With rooms.daily_places off, everyone out of bed is in the
## hall. Runs before hall life, which seats only those in the hall.
func _choose_rooms() -> void:
	var daily := bool(tuning.value("rooms.daily_places"))
	var keepers := {"yard": _keeper_id("yard"), "magic": _keeper_id("magic")}
	for adventurer: Adventurer in adventurers:
		if not adventurer.is_in_town() or adventurer.place != Adventurer.Place.IN_TOWN:
			adventurer.room_today = ""
		elif adventurer.in_bed:
			adventurer.room_today = "infirmary"
		elif not _exam_room_of(adventurer.id).is_empty():
			adventurer.room_today = _exam_room_of(adventurer.id)
		elif _trains_today(adventurer):
			adventurer.room_today = _training_room(adventurer)
		elif daily:
			adventurer.room_today = Rooms.choose(adventurer, rng_seed, calendar.day, tuning, keepers)
		else:
			adventurer.room_today = "hall"


## Where someone in town is now: their bed, an exam they are sitting, or the
## room they chose or were sent to; "hall" if nothing else.
func room_of(adventurer: Adventurer) -> String:
	if adventurer.in_bed:
		return "infirmary"
	var exam := _exam_room_of(adventurer.id)
	if not exam.is_empty():
		return exam
	return adventurer.room_today if not adventurer.room_today.is_empty() else "hall"


## The room of an exam in the guild they are sitting today, or "".
func _exam_room_of(adventurer_id: String) -> String:
	for run: TestRun in runs:
		if run.venue == "guild" and run.is_open() and run.candidates.has(adventurer_id) and not applicants.has(adventurer_id):
			return _run_room(run)
	return ""


## The room a run is held in: an exam's, or a test format's.
func _run_room(run: TestRun) -> String:
	if run.kind == "test":
		return str(data.test_format(run.format_id).get("room", ""))
	if run.kind == "drill":
		return str(data.drill_def(run.def_id).get("room", ""))
	if run.kind == "party_exam":
		return "yard"
	if run.kind == "reading":
		return "magic"
	return str(data.exam_def(run.def_id).get("room", ""))


## Who keeps a room today: Sister Thole, Jory Brask, Hugh Tallis or Hester
## Lune; Thava Sorn in the Testing Room during her visit; Hugh in the Cellar
## while an exam is held there. {} for nobody.
func _keeper_of(room: String) -> Dictionary:
	var keeper := _keeper_id(room)
	if room == "testing" and _examiner_here():
		keeper = _post_id("visiting_examiner")
	if room == "cellar" and _open_runs_in("cellar").is_empty():
		keeper = ""
	var member := _staff(keeper)
	if member == null:
		return {}
	return {"id": member.id, "name": member.name, "scene": not member.scene.is_empty(),
		"scene_title": str(member.scene.get("title", ""))}


## True while the visiting examiner is in the guild.
func _examiner_here() -> bool:
	var visit := _current_visit()
	return not visit.is_empty() and int(visit["start_day"]) <= calendar.day and calendar.day <= int(visit["end_day"])


func _open_runs_in(room: String) -> Array[int]:
	var out: Array[int] = []
	for run: TestRun in runs:
		if run.venue == "guild" and run.is_open() and _run_room(run) == room:
			out.append(run.id)
	return out


## A word for what someone is doing in a room: sitting a test they are
## booked for, sparring or training in the yard (R5), or what the room's own
## day gives them.
func _doing(adventurer: Adventurer, room: String) -> String:
	var run := find_run(_open_run_for(adventurer.id))
	if run != null and run.kind == "test":
		return "sitting %s" % data.test_format(run.format_id)["name"]
	if run != null and run.kind == "drill":
		return "drilling: %s" % data.drill_def(run.def_id)["name"]
	if run != null and run.kind == "party_exam":
		return "sitting the party exam"
	if run != null and run.kind == "reading":
		return {"font": "at the basin", "circle": "in the circle", "lantern": "before the mirror"}.get(run.def_id, "being read")
	if room == "yard" and bool(tuning.value("training.enabled")):
		for key: String in sparring:
			var pair: Dictionary = sparring[key]
			var other := str(pair["b"]) if str(pair["a"]) == adventurer.id else (str(pair["a"]) if str(pair["b"]) == adventurer.id else "")
			if not other.is_empty() and find_adventurer(other) != null and room_of(find_adventurer(other)) == "yard":
				return "sparring with %s" % HallTalk.short_name(find_adventurer(other).name)
		if not adventurer.training_focus.is_empty():
			return "training: %s" % _focus_words(str(adventurer.training_focus["focus"]))
	return Rooms.doing(adventurer, room, rng_seed, calendar.day)


## Every room as anyone walking in would see it (R3): who is there and a
## word for what they are doing, the member of staff on duty, any exam under
## way, and what its door shows (HAL-7). What the clerk saw on looking in
## today is there too, as "seen". Nothing hidden.
func rooms_view() -> Dictionary:
	var out := {}
	for room: String in Rooms.LOOKABLE:
		out[room] = {"people": [] as Array[Dictionary], "staff": _keeper_of(room), "runs": _open_runs_in(room), "door": {},
			"looked": _looked_days.has("%s|%d" % [room, calendar.day]), "helpers": [] as Array[Dictionary]}
	# The retired taken on as staff stand in their room, as they looked (RM-8).
	for row: Dictionary in successors:
		var member := _staff(str(row["id"]))
		var was := find_adventurer(str(row["of"]))
		if member == null or was == null or not out.has(member.room):
			continue
		(out[member.room]["helpers"] as Array).append({"id": member.id, "of": was.id, "name": member.name,
			"class": was.adventurer_class, "look": _look_of(was), "post": str(member.def.get("post", "")),
			"scene": not member.scene.is_empty()})
	for adventurer: Adventurer in adventurers:
		if not adventurer.is_in_town() or adventurer.place != Adventurer.Place.IN_TOWN:
			continue
		var room := room_of(adventurer)
		if not out.has(room):
			continue
		(out[room]["people"] as Array).append({"id": adventurer.id, "name": adventurer.name, "class": adventurer.adventurer_class,
			"condition": adventurer.known_condition_name(), "look": _look_of(adventurer),
			"doing": _doing(adventurer, room),
			"seen": str(observations.get("%d|%s|%s" % [calendar.day, room, adventurer.id], ""))})
	for room: String in out:
		out[room]["door"] = _door_words(room, out[room])
	return out


## What a door shows anyone passing (HAL-7).
func _door_words(room: String, seen: Dictionary) -> Dictionary:
	var words := _room_door_words(room, seen)
	# A scene of the keeper's story waiting is said too (R8).
	var keeper: Dictionary = seen.get("staff", {})
	if bool(keeper.get("scene", false)):
		var word := "%s would like a word" % keeper["name"]
		if words.is_empty():
			return {"text": word, "sign": "word"}
		words["text"] = "%s. %s" % [words["text"], word]
	return words


## What a door shows of the room itself: a run under way, the examiner, the
## lamp, the yard's noise.
func _room_door_words(room: String, seen: Dictionary) -> Dictionary:
	# Any exam under way shows on its door, the yard's D exam included; a
	# test, if that is all.
	if not (seen["runs"] as Array).is_empty():
		var kinds := (seen["runs"] as Array).map(func(run_id: int) -> String: return find_run(run_id).kind)
		if kinds.all(func(kind: String) -> bool: return kind == "reading"):
			return {"text": "A glow under the door", "sign": "glow"}
		var text := "Test in progress"
		if kinds.has("exam") or kinds.has("party_exam"):
			text = "Exam in progress"
		elif kinds.has("drill"):
			text = "Drill in progress"
		return {"text": text, "sign": "exam"}
	match room:
		"testing":
			if _examiner_here():
				return {"text": "The visiting examiner is in", "sign": "examiner"}
		"infirmary":
			if not beds.is_empty():
				return {"text": "A lamp is lit outside", "sign": "lamp"}
		"yard":
			if not (seen["people"] as Array).is_empty():
				return {"text": "Sounds from the yard", "sign": "sounds"}
	return {}


## Looks in on a room (WAT-1, WAT-4). Free. Returns what each person there is
## doing, in words built from the truth, the same all day; what is seen goes
## into their files as something the clerk saw, never as a band. Counts the
## mornings each room was looked in on.
func look_in(room: String) -> Dictionary:
	_record("look_in", [room])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var where := Rooms.canonical(room)
	if not Rooms.LOOKABLE.has(where):
		return _refuse("There is no such room to look in on.")
	var day_key := "%s|%d" % [where, calendar.day]
	if not _looked_days.has(day_key):
		_looked_days[day_key] = true
		room_looks[where] = int(room_looks.get(where, 0)) + 1
	var seen: Array[Dictionary] = []
	for adventurer: Adventurer in adventurers:
		if not adventurer.is_in_town() or adventurer.place != Adventurer.Place.IN_TOWN or room_of(adventurer) != where:
			continue
		var key := "%d|%s|%s" % [calendar.day, where, adventurer.id]
		if not observations.has(key):
			observations[key] = Rooms.observe(adventurer, where, rng_seed, calendar.day, tuning, _name("yard_master", "called"))
			knowledge.add_watched(calendar.day, where, str(observations[key]), [adventurer.id])
		seen.append({"id": adventurer.id, "name": adventurer.name, "doing": _doing(adventurer, where),
			"words": str(observations[key])})
	StaffStory.check(self)
	return _done({"room": where, "seen": seen})


## What the clerk has seen of someone on looking in, newest first:
## [{"day", "room", "words"}].
func _seen_of(adventurer_id: String, index: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if index.has("seen"):
		out.assign((index["seen"] as Dictionary).get(adventurer_id, []))
		return out
	for i: int in range(knowledge.entries.size() - 1, -1, -1):
		var entry: Dictionary = knowledge.entries[i]
		if str(entry["how"]) == "watched" and (entry["about"] as Array).has(adventurer_id):
			out.append({"day": int(entry["day"]), "room": str(entry["from"]), "words": str(entry["words"])})
	return out


## Sends someone to a room (WAT-2, WAT-3, WAT-5). Stamped. Purpose "day":
## spend today in the yard or the Magic Room (R3-6). Purpose "test": sit the
## attribute test format arg, in its room (R4-1; see _send_to_test).
## Purpose "train": train in the yard with a focus, and perhaps a sparring
## partner, for training.focus_weeks weeks (R5; see _send_to_train). They may refuse, by trust, discipline and their regard
## for the room's staff; a refusal costs the slot and nothing else, and is
## filed with their reason in their own voice. Someone sent is busy for the
## day, as a booked candidate is.
func send_to_room(adventurer_id: String, room: String, purpose: String, arg: String) -> Dictionary:
	_record("send_to_room", [adventurer_id, room, purpose, arg])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var where := Rooms.canonical(room)
	if purpose == "test":
		return _send_to_test(adventurer_id, where, arg)
	if purpose == "train":
		return _send_to_train(adventurer_id, where, arg)
	if purpose == "reading":
		return _send_to_reading(adventurer_id, where, arg)
	if purpose != "day":
		return _refuse("Nobody can be sent for that yet.")
	if not ["yard", "magic"].has(where):
		return _refuse("Send someone to the yard or the Magic Room for the day.")
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.is_offered():
		return _refuse("%s is not free today." % (adventurer.name if adventurer != null else adventurer_id))
	if room_of(adventurer) == where:
		return _refuse("%s is there already." % adventurer.name)
	if not _stamp("send_to_room"):
		return _refuse(NO_SLOTS)
	var answer := Requests.follows(adventurer, where, purpose, rng_seed, calendar.day, tuning, _keeper_id(where))
	if not answer["follows"]:
		var reason := _refusal_reason(adventurer, where)
		_write_event("refused_room", 1, {adventurer.id: "refused", EventLog.CLERK: "was_refused"},
			{"room": where, "purpose": purpose, "reason": reason, "words": str(Rooms.NAMES[where]), "title": str(Rooms.NAMES[where])})
		var refused := _refused_room(adventurer, "spend the day in %s" % Rooms.NAMES[where])
		refused["reason"] = reason
		return refused
	adventurer.room_today = where
	adventurer.busy_until = maxi(adventurer.busy_until, calendar.day + 1)
	_write_event("sent_to_room", 1, {adventurer.id: "sent", EventLog.CLERK: "sent_them"},
		{"room": where, "purpose": purpose, "words": str(Rooms.NAMES[where]), "title": str(Rooms.NAMES[where])})
	_log("Sent %s to %s for the day." % [adventurer.name, Rooms.NAMES[where]])
	return _done({"room": where})


## Why someone would not go where they were sent: what weighed most against
## it, of their trust in the clerk, their discipline, and their regard for
## the room's staff.
func _refusal_reason(adventurer: Adventurer, room: String) -> String:
	var against := {"trust": adventurer.trust - 50, "discipline": adventurer.temperament("discipline", tuning) - 50,
		"regard": adventurer.regard_for(_keeper_id(room)) - 50}
	var worst := "trust"
	for key: String in ["discipline", "regard"]:
		if int(against[key]) < int(against[worst]):
			worst = key
	return worst


## How someone takes being sent to the infirmary without asking (WAT-6,
## SOC-4): 1 as care (the disciplined), -1 as distrust (the ambitious and
## wayward), 0 for anyone else.
func _unasked_factor(adventurer: Adventurer) -> int:
	var discipline := adventurer.temperament("discipline", tuning)
	if discipline >= tuning.get_int("watch.care_discipline_at"):
		return 1
	if adventurer.temperament("ambition", tuning) >= tuning.get_int("watch.distrust_ambition_at") \
			and discipline < tuning.get_int("watch.distrust_discipline_below"):
		return -1
	return 0


## A room's bookings for the day, and the other desks' share (ECO-1, R3-5),
## drawn on the day's own generator.
func _open_bookings() -> void:
	bookings_used.clear()
	desk_bookings.clear()
	var range_of: Array = tuning.value("desks.bookings_per_day")
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|desk_bookings:%d" % [rng_seed, calendar.day]).hash()
	for room: String in ["testing", "yard", "magic"]:
		desk_bookings[room] = picker.randi_range(int(range_of[0]), int(range_of[1]))


## Bookings left today in a room (the Cellar's are the Testing Room's).
func bookings_left(room: String) -> int:
	var where := _booking_room(room)
	if not ["testing", "yard", "magic"].has(where):
		return 99
	var per_day := tuning.get_int("rooms.%s.bookings_per_day" % where) + _fixture_bookings(where)
	return maxi(0, per_day - int(desk_bookings.get(where, 0)) - int(bookings_used.get(where, 0)))


func _take_booking(room: String) -> void:
	var where := _booking_room(room)
	bookings_used[where] = int(bookings_used.get(where, 0)) + 1


func _booking_room(room: String) -> String:
	var where := Rooms.canonical(room)
	return "testing" if where == "cellar" else where


## Buys a fixture for a room (RM-7). Stamped, paid from the desk budget.
## One whose effect belongs to a later phase does nothing until then.
func buy_fixture(fixture_id: String) -> Dictionary:
	_record("buy_fixture", [fixture_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var fixture: Dictionary = data.fixtures.get(fixture_id, {})
	if fixture.is_empty():
		return _refuse("There is no such fixture.")
	if bool(fixture.get("story", false)):
		return _refuse("That comes with a story, not an order.")
	if fixtures_bought.has(fixture_id):
		return _refuse("The guild has %s already." % str(fixture["name"]).to_lower())
	var cost := int(fixture["cost"])
	if not money.can_afford(cost):
		return _refuse("The desk budget cannot cover %s." % str(fixture["name"]).to_lower())
	if not _stamp("buy_fixture"):
		return _refuse(NO_SLOTS)
	money.spend(cost)
	_current_week().spending += cost
	fixtures_bought.append(fixture_id)
	_log("Bought %s for %s, for %d copper." % [str(fixture["name"]).to_lower(), Rooms.NAMES.get(str(fixture["room"]), fixture["room"]), cost])
	for member: Staff in staff.values():
		if member.room == str(fixture["room"]) and not member.gone:
			_tell(member, "room_fitted")
	return _done({"fixture": fixture_id})


## Every fixture, for the rooms' empty spots: {id, name, room, cost, does,
## bought, works, phase}. "works" is false for one whose phase has not come.
func fixtures_view() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for fixture_id: String in data.fixture_order:
		var fixture: Dictionary = data.fixtures[fixture_id]
		if bool(fixture.get("story", false)) and not fixtures_bought.has(fixture_id):
			continue
		var effect: Dictionary = fixture["effect"]
		out.append({"id": fixture_id, "name": str(fixture["name"]), "room": str(fixture["room"]), "cost": int(fixture["cost"]),
			"does": str(fixture["does"]), "bought": fixtures_bought.has(fixture_id),
			"works": FIXTURE_PHASES_NOW.has(str(fixture.get("phase", ""))) or effect.has("bookings"),
			"phase": str(fixture.get("phase", ""))})
	return out


## The beds in the Infirmary: infirmary.beds, and any added by fixtures.
func _bed_count() -> int:
	var count := tuning.get_int("infirmary.beds")
	for fixture_id: String in fixtures_bought:
		var effect: Dictionary = (data.fixtures.get(fixture_id, {}) as Dictionary).get("effect", {})
		if str(effect.get("kind", "")) == "beds":
			count += int(effect.get("beds", 0))
	return count


## Bookings a day added to a room by fixtures.
func _fixture_bookings(room: String) -> int:
	var extra := 0
	for fixture_id: String in fixtures_bought:
		var fixture: Dictionary = data.fixtures.get(fixture_id, {})
		if str(fixture.get("room", "")) == room:
			extra += int((fixture.get("effect", {}) as Dictionary).get("bookings", 0))
	return extra


## Where a thing lies, in words, for a refusal.
func _room_words(room: String) -> String:
	return str({"desk": "on the desk", "counter": "on the counter", "armoury": "in the Armoury", "cellar": "in the Cellar",
		"magic_room": "in the Magic Room", "own_room": "in your room"}.get(room, "elsewhere"))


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
	var heard := heard_exchange_days()
	for index: int in HallLife.audible(hall_exchanges, exchange_bank, roster, tuning.get_int("hall.overheard_per_day")):
		var exchange := hall_exchanges[index]
		var a := find_adventurer(str(exchange["a"]))
		var b := find_adventurer(str(exchange["b"]))
		var picked := exchange_bank.choose(str(exchange["interaction"]), a, b, _exchange_facts(a, b), heard,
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


## What view() needs to know about everyone it shows, gathered in one pass
## over what the clerk knows and one over the runs, instead of one pass per
## person: who each has been seen sitting with lately (for _company_of), what
## the clerk has seen of each on looking in, newest first (for _seen_of), and
## the open run in the guild each is sitting (for _open_run_for). Each answer
## is the one those give asking alone: someone named twice in one entry is
## counted once, as asking alone counts them.
func _hall_index() -> Dictionary:
	var company := {}
	var seen := {}
	var since := calendar.day - tuning.get_int("hall.company_days")
	# Newest first, for the seen rows; the company counts do not mind the order.
	for i: int in range(knowledge.entries.size() - 1, -1, -1):
		var entry: Dictionary = knowledge.entries[i]
		var how := str(entry["how"])
		if how == "saw":
			if not (entry["events"] as Array).is_empty() or int(entry["day"]) < since:
				continue
			var about: Array = entry["about"]
			var counted := {}
			for id: Variant in about:
				if counted.has(str(id)):
					continue
				counted[str(id)] = true
				var counts: Dictionary = company.get(str(id), {})
				for other_id: Variant in about:
					if other_id != id:
						counts[other_id] = int(counts.get(other_id, 0)) + 1
				company[str(id)] = counts
		elif how == "watched":
			var counted := {}
			for id: Variant in entry["about"]:
				if counted.has(str(id)):
					continue
				counted[str(id)] = true
				var rows: Array = seen.get(str(id), [])
				rows.append({"day": int(entry["day"]), "room": str(entry["from"]), "words": str(entry["words"])})
				seen[str(id)] = rows
	var open_runs := {}
	for run: TestRun in runs:
		if run.venue == "guild" and run.is_open():
			for candidate: String in run.candidates:
				if not open_runs.has(candidate):
					open_runs[candidate] = run.id
	return {"company": company, "seen": seen, "open_runs": open_runs}


## The two or three people the clerk has seen them sit with most over the
## last hall.company_days days, by name. Never a number.
func _company_of(adventurer: Adventurer, index: Dictionary = {}) -> Array[String]:
	var counts := {}
	if index.has("company"):
		counts = (index["company"] as Dictionary).get(adventurer.id, {})
	else:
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
	if key.begins_with("staff:"):
		var member := _staff(key.trim_prefix("staff:"))
		if member == null:
			return null
		return StaffTalk.new(self, member, conversation)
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
	for quest_id: String in board + desk_slips + intake:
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
		var promise := Farewell.promise_kind(reason)
		return Farewell.new(data, asking, conversation, tuning, reason, str(pending.get("follows", "")),
			promise_clerk_words(asking, promise, "") if not promise.is_empty() else "")
	var wanted: Quest = null
	var quest_id := str(request_quests.get(asking.id, ""))
	if board.has(quest_id):
		wanted = quests[quest_id]
	var person := find_adventurer(str(request_people.get(asking.id, "")))
	var promise_kind := "send_with" if kind == "with" else ("keep_apart" if kind == "not_with" else "")
	return WorkRequest.new(data, asking, conversation, wanted, kind, person,
		promise_clerk_words(asking, promise_kind, person.id) if person != null else "", str(request_exams.get(asking.id, "")))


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
		"ambition": adventurer.temperament("ambition", tuning),
		"welcome_reason_at": tuning.get_int("bond.welcome_reason_at"),
		"welcome_reason_morale": tuning.get_int("bond.welcome_reason_morale"),
	}
	if event == "sent_to_infirmary_unasked" or event == "tested_often":
		all["unasked_factor"] = _unasked_factor(adventurer)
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
	party.fates = Outcome.roll_harm(party.member_ids, party.tier, rng, _harm_weights(members))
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
		"bonus": float(_rival_pairs(members)) * tuning.get_float("rivals.fit") + _drilled_fit(members, quest),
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
			"skills": adventurer.effective_skills(),
			"rank": adventurer.true_rank,
			"condition_fit": adventurer.condition_fit(tuning),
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
		var item := data.item_def(str(entry["item"]))
		if str(item["kind"]) == "gear" or bool(item.get("magical", false)):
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
		if adventurer == null or not adventurer.is_offered():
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
## the piece is worth against a sound one when it is sold on. It lands on the
## desk (CAR-5), unless it is starting stock.
func _store(item_id: String, wear: String = "sound", room: String = "desk") -> void:
	armoury.append({"uid": _new_uid(), "item": item_id, "lent": 0, "lost": false, "wear": wear, "room": room})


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
	return _indexed(_trader_index, traders, trader_id)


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
	_view_revision += 1
	action_log.append({"action": action_name, "args": args.duplicate(true)})


func _refuse(message: String) -> Dictionary:
	_view_revision += 1
	return {"ok": false, "error": message}


func _done_refused(message: String, extra: Dictionary) -> Dictionary:
	var out := _refuse(message)
	out.merge(extra)
	return out


func _done(extra: Dictionary = {}) -> Dictionary:
	_view_revision += 1
	var out := {"ok": true}
	out.merge(extra)
	return out


# --- Conditions ----------------------------------------------------------------


## What a fate does to someone coming home: named conditions, admitted or
## kept quiet. Each is drawn on a generator of the party's own for that
## person (house rule 3). With conditions.named at 0, as in the tests'
## fixture, a fate gives the general Hurt or Badly hurt, as before conditions
## had names. Returns the conditions gained.
func _conditions_from_fate(adventurer: Adventurer, fate: String, quest: Quest, party: Party) -> Array[Dictionary]:
	var gained: Array[Dictionary] = []
	var source := "quest:%d" % party.id
	var named := tuning.get_int("conditions.named") != 0
	var badly := fate == Outcome.FATE_BADLY_HURT
	if fate == Outcome.FATE_HURT or badly:
		if not named:
			return _harm_conditions(adventurer, fate, [], source, null)
		var picker := RandomNumberGenerator.new()
		picker.seed = ("%d|conditions:%d:%s" % [rng_seed, party.id, adventurer.id]).hash()
		gained = _harm_conditions(adventurer, fate, quest.visible_tags + quest.hidden_hazards, source, picker)
	if named and adventurer.fatigue >= 100 and not data.condition_def("exhaustion").is_empty():
		gained.append(adventurer.add_condition(data.condition_def("exhaustion"), "body", calendar.day, source))
	for cond: Dictionary in gained:
		cond["hidden"] = Conditions.hides(adventurer, cond, tuning)
		cond["known"] = bool(cond["aware"]) and not bool(cond["hidden"])
	return gained


## After a death, or a partner badly hurt, each survivor may carry it home as
## a hurt of the mind: likelier for the tender-hearted, less for the brave.
## Nobody admits one at a debrief, so it is not known; those who mask their
## spirits hide it.
func _minds_after(party: Party) -> void:
	var base := tuning.get_int("conditions.mind_after_death_percent")
	if base <= 0:
		return
	var dead: Array[String] = []
	var badly: Array[String] = []
	for member_id: String in party.member_ids:
		if party.fates[member_id] == Outcome.FATE_DEAD:
			dead.append(member_id)
		elif party.fates[member_id] == Outcome.FATE_BADLY_HURT:
			badly.append(member_id)
	for member_id: String in party.survivor_ids():
		if dead.is_empty() and badly.filter(func(id: String) -> bool: return id != member_id).is_empty():
			continue
		var adventurer := find_adventurer(member_id)
		var picker := RandomNumberGenerator.new()
		picker.seed = ("%d|mind:%d:%s" % [rng_seed, party.id, member_id]).hash()
		var chance := base + floori(float(adventurer.temperament("empathy", tuning) - 50) / 2.0) \
			- floori(float(adventurer.temperament("courage", tuning) - 50) / 2.0)
		if picker.randi_range(1, 100) > chance:
			continue
		var id := "shaken"
		if not dead.is_empty():
			id = "battle_shock" if adventurer.temperament("courage", tuning) < 40 else "nightmares"
			for dead_id: String in dead:
				if Chemistry.feeling(adventurer, find_adventurer(dead_id), tuning) >= tuning.get_float("infirmary.visit_feeling_at"):
					id = "grief"
		var def := data.condition_def(id)
		if def.is_empty():
			continue
		var cond := adventurer.add_condition(def, "mind", calendar.day, "quest:%d" % party.id)
		cond["hidden"] = adventurer.masks_morale
		cond["known"] = false


## The conditions a hurt or badly hurt fate brings, by the tags of the work:
## named ones drawn on `picker`, a loss now and then on a bad hurt, and
## grave-cold on undead work. With conditions.named at 0 (or no picker), the
## general Hurt or Badly hurt. Nothing here decides whether they hide it.
func _harm_conditions(adventurer: Adventurer, fate: String, tags: Array, source: String,
		picker: RandomNumberGenerator) -> Array[Dictionary]:
	var gained: Array[Dictionary] = []
	var badly := fate == Outcome.FATE_BADLY_HURT
	if picker == null or tuning.get_int("conditions.named") == 0:
		var general := adventurer.injure(Adventurer.Condition.BADLY_HURT if badly else Adventurer.Condition.HURT,
			tuning, source, calendar.day)
		if not general.is_empty():
			gained.append(general)
		return gained
	var def := Conditions.pick_for_fate(fate, tags, data, picker, ["wound", "sickness", "magical"])
	if def.is_empty():
		def = data.condition_def(fate)
	gained.append(adventurer.add_condition(def, Conditions.place_for(def, picker), calendar.day, source))
	if badly and picker.randi_range(1, 100) <= tuning.get_int("conditions.loss_percent"):
		var loss := Conditions.pick_for_fate(fate, tags, data, picker, ["loss"])
		if not loss.is_empty():
			gained.append(adventurer.add_condition(loss, Conditions.place_for(loss, picker), calendar.day, source))
	if tags.has("undead") and picker.randi_range(1, 100) <= tuning.get_int("conditions.grave_cold_percent"):
		gained.append(adventurer.add_condition(data.condition_def("grave_cold"), "body", calendar.day, source))
	return gained


## How likely each member is to be the one hurt when a tier hurts one: more
## for anyone worn out.
func _harm_weights(members: Array[Adventurer]) -> Dictionary:
	var out := {}
	var extra := tuning.get_int("fatigue.worn_out_harm_percent")
	for adventurer: Adventurer in members:
		out[adventurer.id] = 100 + (extra if adventurer.fatigue_band(tuning) >= 2 else 0)
	return out


## Each night, a condition left untreated past its time may get worse, on a
## generator of its own; a grave one left untreated can kill. Only a known
## condition's worsening goes in the day log, unless it can no longer be hidden.
func _worsen_conditions() -> void:
	for adventurer: Adventurer in adventurers.duplicate():
		if not adventurer.is_in_town() or adventurer.returned_day == calendar.day:
			continue
		for cond: Dictionary in adventurer.conditions.duplicate():
			var untreated: Variant = data.condition_def(str(cond["id"])).get("untreated")
			if not untreated is Dictionary or not (cond["treated"] as Array).is_empty():
				continue
			if calendar.day - int(cond["since_day"]) < int((untreated as Dictionary)["after_days"]):
				continue
			var picker := RandomNumberGenerator.new()
			picker.seed = ("%d|worsen:%s:%d:%d" % [rng_seed, adventurer.id, int(cond["uid"]), calendar.day]).hash()
			if int(cond["severity"]) >= 4 \
					and picker.randi_range(1, 100) <= tuning.get_int("conditions.grave_untreated_death_percent"):
				_die_in_town(adventurer, cond)
				break
			var becomes := str(untreated["becomes"])
			if becomes == str(cond["id"]) or picker.randi_range(1, 100) > int(untreated["chance_percent"]):
				continue
			var was := Conditions.label(cond).to_lower()
			var was_words := _condition_words(cond)
			var was_known := bool(cond["known"])
			var hiding := _is_hiding(cond)
			Conditions.become(cond, data.condition_def(becomes), calendar.day)
			var revealed := false
			if was_known:
				_log("%s's %s has got worse: %s." % [adventurer.name, was, Conditions.label(cond).to_lower()])
			elif not Conditions.can_hide(cond):
				_reveal(cond)
				revealed = true
				_log("%s can no longer hide it: %s." % [adventurer.name, Conditions.label(cond).to_lower()])
			_write_worsened(adventurer, cond, was_words, "untreated")
			if revealed:
				_write_found(adventurer, cond, "town", "", false, hiding)


func _reveal(cond: Dictionary) -> void:
	cond["known"] = true
	cond["hidden"] = false
	cond["aware"] = true


## How a condition is written in an event, so that it reads in a line such as
## "They had me in a bed for {condition}": its name, or, for one Sister Thole
## found but could not name, something cold to the touch. Where it is goes in
## the event's "place" fact.
func _condition_words(cond: Dictionary) -> String:
	if not bool(cond.get("named", true)):
		return "something cold to the touch"
	return str(cond["name"]).to_lower()


## True if they knew of this condition and were keeping it from the guild:
## found now, they are caught out rather than helped.
func _is_hiding(cond: Dictionary) -> bool:
	return bool(cond["hidden"]) and bool(cond["aware"])


## A condition has just become known, the first time, whatever made it known
## (A8). where is "infirmary" for an assessment, "desk" for a refusal at
## dispatch (rooms D27) or "town" for one that got too bad to hide; from rooms
## stage 4, "test". by is the staff member who found it, or "" (A9). ordered
## is true when the clerk sent them to be seen. hiding: see _is_hiding().
func _write_found(adventurer: Adventurer, cond: Dictionary, where: String, by: String, ordered: bool,
		hiding: bool) -> void:
	var people := {adventurer.id: "found"}
	if ordered:
		people[EventLog.CLERK] = "had_them_seen"
	var severity := int(cond["severity"])
	_write_event("condition_found", 3 if severity >= 4 else (2 if severity == 3 else 1), people,
		{"condition": _condition_words(cond), "condition_id": str(cond["id"]), "severity": severity, "where": where,
			"hiding": hiding, "by": by, "place": str(cond["place"]), "uid": int(cond["uid"])})


## A condition has just got worse. was_words is what it was; where is
## "untreated" (left too long) or "trip" (taken out on a job). The person
## feels it either way; the clerk learns of it only if the condition is known
## by now.
func _write_worsened(adventurer: Adventurer, cond: Dictionary, was_words: String, where: String,
		reopened: bool = false) -> void:
	var severity := int(cond["severity"])
	var now := _condition_words(cond)
	_write_event("condition_worsened", 3 if severity >= 4 else 2, {adventurer.id: "worsened"},
		{"condition": "%s, opened again" % now if reopened else now, "words": was_words, "severity": severity,
			"where": where, "condition_id": str(cond["id"]), "place": str(cond["place"]), "uid": int(cond["uid"])},
		[], "", bool(cond["known"]))


## A treatment the clerk ordered has begun, accepted and paid for (A7): going
## along with it is what is remembered, not the day it ends. words names the
## treatment; paid_by is "guild" or "self".
func _write_treated(adventurer: Adventurer, cond: Dictionary, treatment_id: String, payer: String,
		at_home: bool) -> void:
	var how: Dictionary = data.treatments.get(treatment_id, {})
	_write_event("treated", 1, {adventurer.id: "treated", EventLog.CLERK: "had_them_treated"},
		{"condition": _condition_words(cond), "words": str(how.get("name", treatment_id)).to_lower(),
			"paid_by": "guild" if payer == "desk" else "self", "at_home": at_home, "treatment": treatment_id,
			"uid": int(cond["uid"])})


## The worst known condition that heals gets worse by a step: into what it
## becomes untreated, or reopened if it has nothing worse to become.
func _worsen_one(adventurer: Adventurer) -> void:
	var worst: Dictionary = {}
	for cond: Dictionary in adventurer.conditions:
		if cond["known"] and Conditions.heals(cond) and (worst.is_empty() or int(cond["severity"]) > int(worst["severity"])):
			worst = cond
	if worst.is_empty():
		return
	var was := Conditions.label(worst).to_lower()
	var was_words := _condition_words(worst)
	var untreated: Variant = data.condition_def(str(worst["id"])).get("untreated")
	var reopened := false
	if untreated is Dictionary and str(untreated["becomes"]) != str(worst["id"]):
		Conditions.become(worst, data.condition_def(str(untreated["becomes"])), calendar.day)
	else:
		var def := data.condition_def(str(worst["id"]))
		var days: Variant = def.get("heal_days")
		worst["heal_left"] = int(worst["heal_left"]) + (int(days) if days != null else 3)
		reopened = true
	_reveal(worst)
	_write_worsened(adventurer, worst, was_words, "trip", reopened)
	_log("%s's %s is worse for the trip: %s." % [adventurer.name, was, Conditions.label(worst).to_lower()])


## Someone dies in town, of a condition: in a bed or at home, or in an exam
## (`exam` names it for the notice and the log, `title` is the exam's name,
## and `others` are who sat it with them). As a death at a debrief does: off
## the roster, counted, a notice, a died event, grief (widowing a spouse,
## ending promises about them), and their friends take it hard.
func _die_in_town(adventurer: Adventurer, cause: Dictionary, exam: String = "", others: Array[String] = [],
		title: String = "") -> void:
	var nurse := _infirmary_keeper()
	var was_in_bed := adventurer.in_bed
	adventurer.alive = false
	_leave_bed(adventurer)
	if adventurer.on_roster:
		adventurer.on_roster = false
		_current_week().deaths += 1
		deaths_seen.append({"day": calendar.day, "id": adventurer.id})
	if exam.is_empty():
		deaths_in_town += 1
	requests.erase(adventurer.id)
	stories.erase(adventurer.id)
	_reveal(cause)
	var words: Array = adventurer.sheet.get("last_words", [])
	var last := str(words[0]) if not words.is_empty() else _voice_line(adventurer, "last_words")
	if was_in_bed:
		_tell(nurse, "died_in_bed")
	notices.append({
		"type": "died_in_town",
		"id": adventurer.id,
		"name": adventurer.name,
		"cause": Conditions.label(cause).to_lower(),
		"in_bed": was_in_bed,
		"exam": exam,
		"last_words": last if was_in_bed else "",
		"staff_line": nurse.line("death") if was_in_bed and nurse != null else "",
	})
	if not exam.is_empty():
		_log("%s died in %s." % [adventurer.name, exam])
	else:
		_log("%s died %s, of %s." % [adventurer.name, "in the infirmary" if was_in_bed else "in town",
			Conditions.label(cause).to_lower()])
	for other: Adventurer in adventurers:
		if other != adventurer and other.on_roster and other.alive \
				and Chemistry.feeling(other, adventurer, tuning) >= tuning.get_float("infirmary.visit_feeling_at"):
			_react(other, "friend_died_in_town")
	# The same event as a death on a quest, with where it happened (N3): whoever
	# else was in a bed, or sat the exam with them, saw it; the hall hears.
	var people := {adventurer.id: "died"}
	var saw: Array[String] = []
	for id: Variant in (beds if was_in_bed else others):
		if str(id) != adventurer.id and not saw.has(str(id)):
			saw.append(str(id))
			people[str(id)] = "saw"
	var hall := _in_hall(people)
	for id: String in hall:
		people[id] = "in_hall"
	var where := "exam" if not exam.is_empty() else ("infirmary" if was_in_bed else "town")
	var facts := {"where": where, "condition": _condition_words(cause)}
	if where == "exam":
		facts["title"] = title
	_write_event("died", 5, people, facts, saw + hall)
	if Grief.on_deaths(self, [adventurer.id]) > 0:
		grieved_in_town += 1


## A line in their own voice for this key, the default voice's, or a plain
## one, so that a refusal is never silent.
func _voice_line(adventurer: Adventurer, key: String) -> String:
	var lines := adventurer.voice_lines(key)
	if lines.is_empty():
		lines = data.default_voice.get(key, [])
	if lines.is_empty():
		return str(PLAIN_LINES.get(key, "No."))
	return str(lines[(calendar.day + adventurer.id.length()) % lines.size()])


# --- The infirmary -------------------------------------------------------------


func _infirmary_keeper() -> Staff:
	return _post("infirmary_keeper", true)


## Sister Thole examines them. Stamped; the desk pays. look_for may name a
## kind, such as "mind", or a condition id, such as "battle_shock": that is
## how the clerk gets past her low-spirits bias (INF-6). They may refuse.
## Returns her report.
func assess(adventurer_id: String, look_for: String = "") -> Dictionary:
	_record("assess", [adventurer_id, look_for])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.is_in_town():
		return _refuse("Only someone in town can be assessed.")
	var nurse := _infirmary_keeper()
	if nurse == null:
		return _refuse("Nobody is running the infirmary.")
	if not look_for.is_empty() and look_for != "mind" and data.condition_def(look_for).is_empty():
		return _refuse("%s has never heard of %s." % [_name("infirmary_keeper"), look_for])
	var cost := tuning.get_int("money.assess_cost")
	if not money.can_afford(cost):
		return _refuse("The desk budget cannot cover an assessment.")
	if not _stamp("assess"):
		return _refuse(NO_SLOTS)
	if not Requests.follows(adventurer, "infirmary", "assess", rng_seed, calendar.day, tuning, _keeper_id("infirmary"))["follows"]:
		return _refused_room(adventurer, "be assessed")
	_react(adventurer, "sent_to_infirmary_unasked")
	money.spend(cost)
	_current_week().spending += cost
	var report := _assess(adventurer, nurse, look_for, true)
	_log("%s assessed %s." % [_name("infirmary_keeper"), adventurer.name])
	return _done({"report": report.duplicate(true), "adventurer": adventurer_view(adventurer)})


## Admits them for a treatment of a known condition. Stamped. Needs a bed,
## except rest, which happens at home at infirmary.home_rest_percent of the
## speed when no bed is free. They may refuse, and refuse to pay what is
## theirs to pay (INF-17).
func treat(adventurer_id: String, condition_uid: int, treatment_id: String) -> Dictionary:
	_record("treat", [adventurer_id, condition_uid, treatment_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.is_in_town():
		return _refuse("Only someone in town can be treated.")
	var cond := adventurer.find_condition(condition_uid)
	if cond.is_empty() or not cond["known"]:
		return _refuse("The file shows no such condition.")
	var options: Dictionary = data.condition_def(str(cond["id"])).get("treatments", {})
	var how: Dictionary = data.treatments.get(treatment_id, {})
	if how.is_empty() or not options.has(treatment_id):
		return _refuse("%s does nothing for %s." % [str(how.get("name", treatment_id)), str(cond["name"]).to_lower()])
	if how.has("action"):
		return _refuse(str(how.get("text", "That is done another way.")))
	if not bool(how.get("enabled", true)):
		return _refuse(str(how.get("text", "Nobody here can do that yet.")))
	if (cond["treated"] as Array).has(treatment_id):
		return _refuse("They have had that already.")
	var bed_rule := str(how.get("bed", "none"))
	var at_home := false
	if bed_rule != "none" and not adventurer.in_bed and beds.size() >= _bed_count():
		if bed_rule == "needed":
			return _refuse("No bed is free.")
		at_home = true
	var payer := _payer_for(adventurer, cond)
	var cost := _treatment_cost(how, cond)
	if payer == "desk" and not money.can_afford(cost):
		return _refuse("The desk budget cannot cover it.")
	if not _stamp("treat"):
		return _refuse(NO_SLOTS)
	if not Requests.follows(adventurer, "infirmary", "treat", rng_seed, calendar.day, tuning, _keeper_id("infirmary"))["follows"]:
		return _refused_room(adventurer, "be treated")
	_react(adventurer, "sent_to_infirmary_unasked")
	if payer != "desk" and adventurer.coin < cost:
		return _refused_room(adventurer, "pay for it", "cannot_pay")
	_pay(payer, adventurer, cost)
	var effect: Dictionary = options[treatment_id]
	(cond["treated"] as Array).append(treatment_id)
	if bool(effect.get("cures", false)):
		cond["cure_day"] = calendar.day + maxi(1, int(effect.get("bed_days", how.get("bed_days", 1))))
	elif effect.has("days_saved"):
		var saved := int(effect["days_saved"])
		if at_home:
			saved = floori(float(saved) * float(tuning.get_int("infirmary.home_rest_percent")) / 100.0)
		cond["bonus_left"] = int(cond["bonus_left"]) + saved
	if bed_rule != "none" and not at_home and not adventurer.in_bed:
		_admit(adventurer, payer)
	adventurer.held = true
	# How the Infirmary's keeper and the Warden take the order (R8).
	var ordered := {"treatment": treatment_id, "condition": str(cond["id"]), "found_where": str(cond.get("found_where", ""))}
	_tell(_infirmary_keeper(), "treatment_ordered", ordered)
	_tell(_post("warden"), "treatment_ordered", ordered)
	if payer == "desk":
		_react(adventurer, "cared_for")
	_write_treated(adventurer, cond, treatment_id, payer, at_home)
	_log("%s is having %s for %s%s." % [adventurer.name, str(how["name"]).to_lower(), str(cond["name"]).to_lower(),
		", at home, with no bed free" if at_home else ""])
	return _done({"cost": cost, "paid_by": payer, "at_home": at_home, "adventurer": adventurer_view(adventurer)})


## The clerk signs them fit for duty over Sister Thole's advice (INF-14).
## Stamped. It holds until they next leave town, and goes in the inquiry
## record. Nobody can be signed fit with a known condition that bars going out.
func sign_fit(adventurer_id: String) -> Dictionary:
	_record("sign_fit", [adventurer_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.is_in_town():
		return _refuse("Only someone in town can be signed fit.")
	if not adventurer.held:
		return _refuse("%s is not keeping %s back." % [_name("infirmary_keeper"), adventurer.name])
	if adventurer.signed_fit:
		return _refuse("You have already signed %s fit." % adventurer.name)
	if adventurer.is_barred(true):
		return _refuse("Nobody can sign %s fit for duty like that." % adventurer.name)
	if not _stamp("sign_fit"):
		return _refuse(NO_SLOTS)
	adventurer.signed_fit = true
	_leave_bed(adventurer)
	var nurse := _infirmary_keeper()
	var labels: Array[String] = []
	for cond: Dictionary in adventurer.known_conditions():
		labels.append(Conditions.label(cond).to_lower())
	var with_words := ", ".join(PackedStringArray(labels)) if not labels.is_empty() else "nothing on file"
	inquiry_record.append({
		"day": calendar.day,
		"kind": "overrule",
		"who": [adventurer.id],
		"detail": "Signed fit over %s's advice, with %s." % [_name("infirmary_keeper"), with_words],
		"refs": {"clear_day": _clearance_estimate(adventurer)},
	})
	_write_event("overruled_infirmary", 2, {adventurer.id: "signed_fit", EventLog.CLERK: "signed_them_fit"},
		{"words": with_words, "by": nurse.id if nurse != null else ""})
	_log("You signed %s fit for duty over %s's advice." % [adventurer.name, _name("infirmary_keeper")])
	return _done({"line": nurse.line("overruled") if nurse != null else "", "adventurer": adventurer_view(adventurer)})


## Frees a bed: they go home to rest. Free.
func discharge(adventurer_id: String) -> Dictionary:
	_record("discharge", [adventurer_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.in_bed:
		return _refuse("They are not in a bed.")
	_leave_bed(adventurer)
	_log("Sent %s home from the infirmary to rest." % adventurer.name)
	return _done({"adventurer": adventurer_view(adventurer)})


## Fits a limb from the armoury, bought from the blacksmith, to someone who
## has lost a hand, a foot or a leg. Free. It gives back part of what the
## loss took (INF-15).
func fit_limb(adventurer_id: String, item_uid: int) -> Dictionary:
	_record("fit_limb", [adventurer_id, item_uid])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.is_in_town():
		return _refuse("Only someone in town can be fitted.")
	var entry := find_stored(item_uid)
	if entry.is_empty() or int(entry["lent"]) != 0 or entry["lost"]:
		return _refuse("That is not in the armoury.")
	var item := data.item_def(str(entry["item"]))
	var restores: Variant = item.get("restores")
	if str(item.get("kind", "")) != "limb" or not restores is Dictionary:
		return _refuse("That is not something to fit.")
	# It must lie on Sister Thole's table to be fitted (CAR-10, L6-3).
	if str(entry.get("room", "")) != "infirmary":
		return _refuse("The %s is %s. Carry it to %s's table in the Infirmary first." % [
			str(item["name"]).to_lower(), _room_words(str(entry.get("room", ""))), _name("infirmary_keeper")])
	for cond: Dictionary in adventurer.conditions:
		if not cond["known"] or not str(cond["fitted"]).is_empty():
			continue
		if not ((restores as Dictionary).get("conditions", []) as Array).has(str(cond["id"])):
			continue
		cond["fitted"] = str(entry["item"])
		cond["restore_percent"] = int(restores.get("percent", 0))
		armoury.remove_at(_stored_index(item_uid))
		_log("Fitted %s with %s." % [adventurer.name, str(item["name"]).to_lower()])
		return _done({"adventurer": adventurer_view(adventurer)})
	return _refuse("%s has nothing that %s would help." % [adventurer.name, str(item["name"]).to_lower()])


## Sits with them and lets them talk: eases a known hurt of the mind by one
## step. Free, once a day each (D4). In Sister Thole's infirmary it counts
## toward her story.
func sit_with(adventurer_id: String) -> Dictionary:
	_record("sit_with", [adventurer_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.is_in_town():
		return _refuse("Only someone in town can be sat with.")
	if adventurer.sat_with_day == calendar.day:
		return _refuse("You have already sat with %s today." % adventurer.name)
	var worst: Dictionary = {}
	for cond: Dictionary in adventurer.conditions:
		if cond["known"] and str(cond["kind"]) == "mind" and (worst.is_empty() or int(cond["severity"]) > int(worst["severity"])):
			worst = cond
	if worst.is_empty():
		return _refuse("Nothing on the file to talk through.")
	adventurer.sat_with_day = calendar.day
	var was := str(worst["name"]).to_lower()
	var eases := str(data.condition_def(str(worst["id"])).get("eases_to", ""))
	if eases.is_empty() or data.condition_def(eases).is_empty():
		adventurer.remove_condition(int(worst["uid"]))
		_log("You sat with %s a while. The %s has lifted." % [adventurer.name, was])
	else:
		Conditions.become(worst, data.condition_def(eases), calendar.day)
		_log("You sat with %s a while. Less %s now; %s." % [adventurer.name, was, str(worst["name"]).to_lower()])
	_tell(_infirmary_keeper(), "mind_eased", {"in_bed": adventurer.in_bed})
	return _done({"adventurer": adventurer_view(adventurer)})


## Sister Thole's examination and her written report, which goes in their file.
## Each condition she finds that was not known before writes condition_found;
## ordered is true when the clerk sent them.
func _assess(adventurer: Adventurer, nurse: Staff, look_for: String, ordered: bool = false) -> Dictionary:
	var words := data.report_lines("assessment", nurse.id)
	var lines: Array[String] = [nurse.line("report")]
	var found_any := false
	var low_spirits := false
	var hidden_found := false
	var deception := FieldSkills.rating(adventurer, "deception")
	var names_mind := look_for == "mind" or str(data.condition_def(look_for).get("kind", "")) == "mind"
	if names_mind:
		_tell(nurse, "mind_named")
	for cond: Dictionary in adventurer.conditions:
		var kind := str(cond["kind"])
		var skill := nurse.skill(str(Conditions.SKILL_FOR_KIND[kind]))
		if kind == "mind":
			if Bias.hides_mind(nurse, cond, look_for):
				low_spirits = true
				continue
			if look_for == "mind" or look_for == str(cond["id"]):
				skill = maxi(skill, 2)
		if skill <= 0:
			continue
		if bool(cond["hidden"]) and not bool(cond["known"]):
			# A practised liar who is not in pain gets past her once.
			var concealed := (deception >= 3 and int(cond["pain"]) == 0) if skill >= 3 \
				else (deception >= 2 and int(cond["pain"]) <= 1)
			if concealed and int(cond["looked"]) == 0:
				cond["looked"] = 1
				continue
			hidden_found = true
		var was_known := bool(cond["known"])
		var hiding := _is_hiding(cond)
		if not was_known or not bool(cond["named"]) or skill >= 2:
			cond["named"] = skill >= 2
		_reveal(cond)
		if not was_known:
			_write_found(adventurer, cond, "infirmary", nurse.id, ordered, hiding)
		found_any = true
		lines.append(_report_line(words, cond, kind == "mind" and names_mind))
	if low_spirits:
		lines.append(str(words.get("low_spirits", "")))
	if hidden_found:
		lines.append(str(words.get("hidden_found", "")))
	if not found_any and not low_spirits:
		lines.append(str(words.get("nothing", "")))
	var keeps := false
	for cond: Dictionary in adventurer.known_conditions():
		if Conditions.heals(cond):
			keeps = true
			if int(cond["severity"]) >= 3:
				adventurer.hold_bad = true
	if keeps:
		adventurer.held = true
		adventurer.clear_day = 0
		lines.append(str(words.get("hold", "")).format({"day": _clearance_estimate(adventurer)}))
	elif not adventurer.held:
		lines.append(str(words.get("fit", "")))
	lines.append(nurse.line("signature"))
	var report := {
		"day": calendar.day,
		"kind": "assessment",
		"by": nurse.short_name,
		"title": str(words.get("title", "Assessment: {name}")).format({"name": adventurer.name}),
		"lines": lines.filter(func(text: String) -> bool: return not text.is_empty()),
	}
	adventurer.reports.push_front(report)
	return report


func _report_line(words: Dictionary, cond: Dictionary, named_mind: bool) -> String:
	var def := data.condition_def(str(cond["id"]))
	var fill := {"condition": str(cond["name"]), "place": str(cond["place"]), "note": str(def.get("note", "")),
		"severity": Conditions.severity_word(int(cond["severity"]))}
	if not bool(cond["named"]):
		return str(words.get("found_unnamed", "")).format(fill)
	if named_mind:
		return str(words.get("named_mind", "")).format(fill)
	match str(cond["kind"]):
		"lasting":
			return str(words.get("lasting", "")).format(fill)
		"loss":
			return str(words.get("loss", "")).format(fill)
	return str(words.get("found", "")).format(fill)


## Who pays to treat this: the desk for anything a guild quest did (INF-17),
## and for an exam whoever paid for it (D29); the adventurer for the rest.
## That includes an attribute test, drill, Magic Room reading or training the
## desk ordered: a decision, not an oversight (README, "Rules the brief left
## open"), so only quests and exams ever bill the desk.
func _payer_for(adventurer: Adventurer, cond: Dictionary) -> String:
	var source := str(cond["source"])
	if source.begins_with("quest:"):
		return "desk"
	if source.begins_with("exam:"):
		var run := find_run(int(source.trim_prefix("exam:")))
		if run != null:
			return run.paid_by
	return adventurer.id


func _treatment_cost(how: Dictionary, cond: Dictionary) -> int:
	var key := str(how.get("cost", "none"))
	if key == "none":
		return 0
	if bool(how.get("by_severity", false)):
		return tuning.get_int("%s.%d" % [key, clampi(int(cond["severity"]), 1, 4) - 1])
	return tuning.get_int(key)


func _pay(payer: String, adventurer: Adventurer, cost: int) -> void:
	if cost <= 0:
		return
	if payer == "desk":
		money.spend(cost)
		_current_week().spending += cost
	else:
		adventurer.coin = maxi(0, adventurer.coin - cost)


func _admit(adventurer: Adventurer, payer: String) -> void:
	beds.append(adventurer.id)
	adventurer.in_bed = true
	adventurer.bed_payer = payer


func _leave_bed(adventurer: Adventurer) -> void:
	beds.erase(adventurer.id)
	adventurer.in_bed = false


## Refused a request to go to a room: costs the slot already spent and nothing
## else. The refusal is filed, in their own words.
func _refused_room(adventurer: Adventurer, what: String, key: String = "refuses_room") -> Dictionary:
	var line := _voice_line(adventurer, key)
	adventurer.reports.push_front({"day": calendar.day, "kind": "refusal", "by": adventurer.name,
		"title": "Would not %s" % what, "lines": [line]})
	_log("%s would not %s." % [adventurer.name, what])
	return _done_refused("%s won't %s: “%s”" % [adventurer.name, what, line], {"refused_by": adventurer.id, "line": line})


## The day Sister Thole expects to sign them fit, from the conditions the
## clerk knows of, or 0 if she is not keeping them back.
func _clearance_estimate(adventurer: Adventurer) -> int:
	if not adventurer.held:
		return 0
	if adventurer.clear_day > 0:
		return adventurer.clear_day
	var most := 0
	for cond: Dictionary in adventurer.known_conditions():
		if not Conditions.heals(cond):
			continue
		var left := int(cond["heal_left"])
		var days := maxi(left - int(cond["bonus_left"]), ceili(float(left) / 2.0))
		if int(cond.get("cure_day", 0)) > 0:
			days = int(cond["cure_day"]) - calendar.day
		most = maxi(most, days)
	return calendar.day + most + Bias.clearing_days(_infirmary_keeper(), adventurer.hold_bad, tuning)


## Each morning: Sister Thole signs fit anyone whose known conditions have
## all healed, her clearing days later. Unknown conditions never move the
## date (D27).
func _update_holds() -> void:
	var nurse := _infirmary_keeper()
	for adventurer: Adventurer in adventurers:
		if not adventurer.held or not adventurer.alive:
			continue
		var waiting := false
		for cond: Dictionary in adventurer.known_conditions():
			if Conditions.heals(cond) or int(cond.get("cure_day", 0)) > 0:
				waiting = true
		if waiting:
			adventurer.clear_day = 0
			continue
		if adventurer.clear_day == 0:
			adventurer.clear_day = calendar.day + Bias.clearing_days(nurse, adventurer.hold_bad, tuning)
		if calendar.day < adventurer.clear_day:
			continue
		adventurer.held = false
		adventurer.clear_day = 0
		adventurer.hold_bad = false
		if adventurer.signed_fit:
			continue
		adventurer.cleared_by_staff = true
		_tell(nurse, "clearing_date_kept")
		_log("%s signed %s fit for duty." % [_name("infirmary_keeper"), adventurer.name])


## The infirmary's morning round: beds paid for and freed, anyone who walks
## out, anyone who walks in, and visitors.
func _run_infirmary() -> void:
	var nurse := _infirmary_keeper()
	if nurse == null:
		return
	_tend_beds()
	_walk_outs(nurse)
	_walk_ins(nurse)
	_visits()


## Each night in a bed is paid for by whoever pays for the treatment. Anyone
## with nothing left being treated goes home.
func _tend_beds() -> void:
	for adventurer_id: String in beds.duplicate():
		var adventurer := find_adventurer(adventurer_id)
		if adventurer == null or not adventurer.alive:
			beds.erase(adventurer_id)
			continue
		var staying := false
		for cond: Dictionary in adventurer.conditions:
			if not (cond["treated"] as Array).is_empty() and (Conditions.heals(cond) or int(cond.get("cure_day", 0)) > 0):
				staying = true
		if not staying:
			_leave_bed(adventurer)
			_log("%s left the infirmary." % adventurer.name)
			continue
		bed_nights += 1
		_pay(adventurer.bed_payer, adventurer, tuning.get_int("money.bed_cost_per_day"))


## Someone ambitious and restless may walk out of a bed against her advice.
## She reports it the same day, by name.
func _walk_outs(nurse: Staff) -> void:
	var chance := tuning.get_int("infirmary.walkout_percent")
	if chance <= 0:
		return
	for adventurer_id: String in beds.duplicate():
		var adventurer := find_adventurer(adventurer_id)
		if adventurer.temperament("ambition", tuning) < 60 or adventurer.temperament("discipline", tuning) >= 50:
			continue
		var picker := RandomNumberGenerator.new()
		picker.seed = ("%d|walkout:%s:%d" % [rng_seed, adventurer_id, calendar.day]).hash()
		if picker.randi_range(1, 100) > chance:
			continue
		_leave_bed(adventurer)
		if Bias.has(nurse, "walkout_report"):
			_log("%s reports that %s walked out of a bed this morning, against her advice." % [_name("infirmary_keeper"),
				adventurer.name])
			adventurer.reports.push_front({"day": calendar.day, "kind": "walkout", "by": nurse.short_name,
				"title": "Walked out", "lines": [nurse.line("walkout"), nurse.line("signature")]})


## Anyone in town with something they know hurts may come in on their own:
## likelier the more it hurts, less for the brave, the proud and the short of
## coin. They are assessed without a stamp, and put to bed if one is free.
func _walk_ins(nurse: Staff) -> void:
	var base := tuning.get_int("infirmary.walk_in_percent")
	if base <= 0:
		return
	for adventurer: Adventurer in adventurers:
		if not adventurer.on_roster or not adventurer.alive or adventurer.place != Adventurer.Place.IN_TOWN or adventurer.in_bed:
			continue
		var worst: Dictionary = {}
		for cond: Dictionary in adventurer.conditions:
			if cond["aware"] and Conditions.heals(cond) and int(cond["severity"]) >= 2 and (cond["treated"] as Array).is_empty() \
					and (worst.is_empty() or int(cond["pain"]) > int(worst["pain"])):
				worst = cond
		if worst.is_empty():
			continue
		var chance := base + int(worst["pain"]) * 10 \
			- floori(float(adventurer.temperament("courage", tuning) - 50) / 2.0) \
			- floori(float(adventurer.temperament("ambition", tuning) - 50) / 2.0)
		if _payer_for(adventurer, worst) != "desk" and adventurer.coin < tuning.get_int("money.care_cost"):
			chance -= 30
		var picker := RandomNumberGenerator.new()
		picker.seed = ("%d|walk_in:%s:%d" % [rng_seed, adventurer.id, calendar.day]).hash()
		if picker.randi_range(1, 100) > chance:
			continue
		_assess(adventurer, nurse, "")
		_log("%s came into the infirmary on their own, and %s had a look at them." % [adventurer.name, _name("infirmary_keeper")])
		if beds.size() < _bed_count() and (data.condition_def(str(worst["id"])).get("treatments", {}) as Dictionary).has("rest"):
			var rest: Dictionary = data.condition_def(str(worst["id"]))["treatments"]["rest"]
			(worst["treated"] as Array).append("rest")
			worst["bonus_left"] = int(worst["bonus_left"]) + int(rest.get("days_saved", 0))
			_admit(adventurer, _payer_for(adventurer, worst))


## Anyone in a bed may be visited by someone in town who is fond of them,
## which lifts their spirits.
func _visits() -> void:
	for adventurer_id: String in beds:
		var patient := find_adventurer(adventurer_id)
		for visitor: Adventurer in adventurers:
			if visitor == patient or not visitor.is_in_town() or visitor.in_bed:
				continue
			if Chemistry.feeling(visitor, patient, tuning) < tuning.get_float("infirmary.visit_feeling_at"):
				continue
			patient.morale = clampi(patient.morale + tuning.get_int("infirmary.visit_morale"), 0, 100)
			_log("%s visited %s in the infirmary." % [visitor.name, patient.name])
			break


## What a survivor owns up to at the debrief: the conditions they came home
## with that they did not hide (INF-8). Adds them to the outcome's injuries,
## counts them for the week, and counts what was kept quiet. Returns the words
## for their file: "unhurt", "hurt" or "badly hurt".
func _admit_injuries(adventurer: Adventurer, party: Party, outcome: Dictionary) -> String:
	var source := "quest:%d" % party.id
	var admitted: Array[Dictionary] = []
	for cond: Dictionary in adventurer.conditions:
		if str(cond["source"]) != source:
			continue
		if cond["known"]:
			admitted.append(cond)
		elif cond["hidden"]:
			hidden_at_debrief += 1
	if admitted.is_empty():
		return "unhurt"
	var worst := 0
	var general := true
	var labels: Array[String] = []
	for cond: Dictionary in admitted:
		worst = maxi(worst, int(cond["severity"]))
		labels.append(Conditions.label(cond).to_lower())
		if not ["hurt", "badly_hurt"].has(str(cond["id"])):
			general = false
	var word := "Badly hurt" if worst >= 3 else "Hurt"
	(outcome["injuries"] as Array).append({
		"name": adventurer.name,
		"condition": word,
		"conditions": labels,
		"words": "is %s" % word.to_lower() if general else "came back with %s" % Debrief._join_names(labels),
	})
	_current_week().injuries += 1
	return word.to_lower()


## Who set out under the clerk's signature, and who Sister Thole had cleared:
## kept on the party for the debrief. A signature ends when they leave town.
func _note_clearances(party: Party, members: Array[Adventurer]) -> void:
	for adventurer: Adventurer in members:
		if adventurer.held and adventurer.signed_fit:
			party.overruled_ids.append(adventurer.id)
			var taken := 0.0
			for cond: Dictionary in adventurer.conditions:
				taken += Conditions.fit_of(cond)
			party.overrule_fit[adventurer.id] = taken
		if adventurer.cleared_by_staff:
			party.cleared_ids.append(adventurer.id)
		adventurer.signed_fit = false
		adventurer.cleared_by_staff = false


## After a quest someone went on under the clerk's signature (INF-19): if it
## failed, they take it hard, so do the rest if what they carried cost the
## party 5 or more, their condition gets worse, and Sister Thole loses faith.
## If it went well, the ambitious take it as trust.
func _settle_overrules(party: Party, outcome: Dictionary) -> void:
	if party.overruled_ids.is_empty():
		return
	var nurse := _infirmary_keeper()
	if outcome["result"] == "completed":
		_tell(nurse, "signed_fit_over_advice", {"went_well": true})
		for member_id: String in party.overruled_ids:
			var adventurer := find_adventurer(member_id)
			if adventurer.alive and adventurer.temperament("ambition", tuning) >= 60:
				_react(adventurer, "overrule_trusted")
		return
	var costly := false
	for member_id: String in party.overruled_ids:
		if float(party.overrule_fit.get(member_id, 0.0)) <= -5.0:
			costly = true
	for member_id: String in party.survivor_ids():
		var adventurer := find_adventurer(member_id)
		if party.overruled_ids.has(member_id):
			_react(adventurer, "overrule_failed")
			_worsen_one(adventurer)
		elif costly:
			_react(adventurer, "overrule_failed_party")
	_tell(nurse, "signed_fit_over_advice", {"went_well": false})


## How far above each member's file the quest was rated (EXM-18). Sending
## anyone two or more ranks above their file goes in the inquiry record.
func _note_above_file(party: Party, quest: Quest, members: Array[Adventurer]) -> void:
	var far: Array[String] = []
	for adventurer: Adventurer in members:
		var gap := quest.player_rating - adventurer.rank_on_file
		party.above_file_by[adventurer.id] = gap
		if gap >= 2:
			far.append(adventurer.id)
	if far.is_empty():
		return
	inquiry_record.append({
		"day": calendar.day,
		"kind": "above_file",
		"who": far,
		"detail": "Sent on \"%s\", rated %s, %s above the file." % [quest.title, data.rank_letter(quest.player_rating),
			_join_names(_names_of(far))],
		"refs": {"party": party.id, "quest": quest.id},
	})



# --- Exams ---------------------------------------------------------------------


func find_run(run_id: int) -> TestRun:
	return _indexed(_run_index, runs, run_id)


func _staff(staff_id: String) -> Staff:
	var member: Staff = staff.get(staff_id)
	return member if member != null and not member.gone else null


## The member of staff holding a post (StaffPosts); include_gone keeps
## someone who has left, as their record does.
func _post(post: String, include_gone: bool = false) -> Staff:
	return StaffPosts.holder(staff, post, include_gone)


## The id of the record holding a post, whether or not they have left, or "".
func _post_id(post: String) -> String:
	return StaffPosts.id_of(staff, post)


## A post holder's name, as text writes it: their short name by default
## ("Sister Thole", "Hester Lune"), "name" for the full one ("Magister Hester
## Lune"), or "called" for the one used in passing ("Hester"). Someone who
## has left still has a name; a post nobody holds gives its title.
func _name(post: String, form: String = "short_name") -> String:
	var member := _post(post, true)
	if member == null:
		return str(StaffPosts.TITLES.get(post, "the staff"))
	match form:
		"name":
			return member.name
		"called":
			return str(member.def.get("called", member.short_name))
	return member.short_name


## Someone's file by their id, for the screen: adventurer_view() of them, or
## {} if there is nobody of that id.
func file_view(adventurer_id: String) -> Dictionary:
	var adventurer := find_adventurer(adventurer_id)
	return adventurer_view(adventurer) if adventurer != null else {}


## The staff for the screen (ui/staff_names.gd): everyone's names and the
## figure they are drawn as, and who holds each post. Names and posts are
## plain to anyone in the guild.
func staff_view() -> Dictionary:
	var members: Array[Dictionary] = []
	for member: Staff in staff.values():
		members.append({"id": member.id, "name": member.name, "short_name": member.short_name,
			"called": str(member.def.get("called", member.short_name)), "signs_as": str(member.def.get("signs_as", member.name)),
			"figure": str(member.def.get("figure", "")), "post": str(member.def.get("post", "")), "room": member.room,
			"gone": member.gone})
	var posts := {}
	for post: String in StaffPosts.POSTS:
		posts[post] = _post_id(post)
	return {"members": members, "posts": posts}


## The member of staff who signs their name this way (_signer_name), on the
## staff today, or null: the clerk's own name, or anyone else, finds nobody.
func _signed_by(signature: String) -> Staff:
	for member: Staff in staff.values():
		if not member.gone and _signer_name(member.id) == signature:
			return member
	return null


## A member of staff's record by id, whether or not they have left, or {}.
func _record_of(staff_id: String) -> Dictionary:
	var member: Staff = staff.get(staff_id)
	return member.def if member != null else {}


## Tells a member of staff what happened, for their record's reactions to
## take as it says (StaffReactions). Nobody, nothing.
func _tell(member: Staff, event: String, details: Dictionary = {}) -> void:
	StaffReactions.tell(member, event, details)


## Tells everyone on the staff who has not left what happened.
func _tell_all(event: String, details: Dictionary = {}) -> void:
	StaffReactions.tell_all(staff, event, details)


## The id of whoever keeps a room (Rooms.KEEPER_POSTS), whether or not they
## have left, or "" for a room nobody keeps.
func _keeper_id(room: String) -> String:
	return _post_id(str(Rooms.KEEPER_POSTS.get(room, "")))


## Books an exam for someone today. Stamped; the desk pays (EXM-7). The clerk
## runs and signs it if their rank allows (EXM-15); otherwise Hugh Tallis runs
## and signs it (EXM-16). An applicant at the desk may sit The Mark, the F
## exam, before signing (D5). Exams above D are given by the visiting
## examiner. Returns the run's view; the exam is then played with test_move.
func order_exam(adventurer_id: String, rank_letter: String) -> Dictionary:
	_record("order_exam", [adventurer_id, rank_letter])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or (not applicants.has(adventurer_id) and not adventurer.is_in_town()):
		return _refuse("Only someone in town, or an applicant at the desk, can sit an exam.")
	var problem := _exam_problem(adventurer, rank_letter)
	if not problem.is_empty():
		return _refuse(problem)
	var cost := tuning.get_int("exams.cost.%s" % rank_letter)
	if not money.can_afford(cost):
		return _refuse("The desk budget cannot cover the %s exam." % rank_letter)
	if bookings_left(str(data.exam_for_rank(rank_letter).get("room", ""))) <= 0:
		return _refuse(BOOKED)
	if not _stamp("order_exam"):
		return _refuse(NO_SLOTS)
	money.spend(cost)
	_current_week().spending += cost
	if not adventurer.is_examined() and not applicants.has(adventurer_id):
		_tell(_post("examiner"), "exam_ordered_before_rating")
	var run := _book_exam(adventurer, rank_letter, "clerk", "desk")
	return _done({"run": run_view(run)})


## A move in an exam held in the guild (PLY-2, PLY-3). Free.
##   "hold": carry on as set. The next round, or at the end of a part, on to
##           the next part (or the result). Watching an exam someone else
##           runs, "hold" lets them decide whether to ask for another round.
##   "push": at the end of a part, one more round of it (D24). Only in an
##           exam the clerk runs.
##   "call": stop it now (DNG-3). The clerk may call any exam in the guild.
func test_move(run_id: int, move: String, arg: String = "") -> Dictionary:
	_record("test_move", [run_id, move, arg])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var run := find_run(run_id)
	if run != null and run.kind == "test" and run.is_open():
		return _test_move(run, move, arg)
	if run != null and (run.kind == "drill" or run.kind == "party_exam") and run.is_open():
		return _drill_move(run, move, arg)
	if run != null and run.kind == "reading" and run.is_open():
		return _reading_move(run, move)
	if run == null or run.venue != "guild" or not run.is_open():
		return _refuse("That exam is not running.")
	var def := data.exam_def(run.def_id)
	if not (def.get("moves", []) as Array).has(move):
		return _refuse("That is not a move in this exam.")
	match move:
		"call":
			_call_run(run, "clerk")
		"push":
			if not run.clerk_may_play:
				return _refuse("%s is running this exam. You may watch, or call it." % _signer_name(run.proctor))
			if not _at_part_end(run):
				return _refuse("Push at the end of a part, for one more round.")
			if run.extra_used >= tuning.get_int("exams.extra_rounds"):
				return _refuse("No more rounds may be added.")
			_push(run, "clerk")
		"hold":
			_step(run, run.clerk_may_play)
	var out := {"run": run_view(run)}
	if not run.is_open():
		out["report"] = run.report.duplicate(true)
	return _done(out)


## Why they cannot sit this exam now, or "".
func _exam_problem(adventurer: Adventurer, rank_letter: String) -> String:
	var def := data.exam_for_rank(rank_letter)
	if def.is_empty():
		return "There is no %s exam." % rank_letter
	if str(def["venue"]) == "away":
		return "The %s exam is given by the visiting examiner. Nominate them when she comes." % rank_letter
	if applicants.has(adventurer.id):
		if rank_letter != "F":
			return "At the desk they can sit only The Mark, the F exam."
		if not adventurer.exams.is_empty():
			return "%s has already sat The Mark." % adventurer.name
		return ""
	if not adventurer.is_offered():
		return "%s is not free to sit an exam today." % adventurer.name
	var from := int(adventurer.exam_wait.get(rank_letter, 0))
	if from > calendar.day:
		return "%s may sit the %s exam again from day %d." % [adventurer.name, rank_letter, from]
	return ""


## Sets up a run of the exam for this rank, and makes them busy until the
## morning after it (D22).
func _book_exam(adventurer: Adventurer, rank_letter: String, ordered_by: String, paid_by: String) -> TestRun:
	var def := data.exam_for_rank(rank_letter)
	var run := TestRun.new()
	run.id = _next_run_id
	_next_run_id += 1
	run.def_id = str(def["id"])
	run.rank = data.rank_value(rank_letter)
	run.venue = str(def["venue"])
	run.day_booked = calendar.day
	run.candidates.append(adventurer.id)
	run.ordered_by = ordered_by
	run.paid_by = paid_by
	if run.venue == "away":
		run.proctor = _post_id("visiting_examiner")
	elif run.rank <= data.rank_value(_clerk_authority()):
		run.proctor = "clerk"
		run.clerk_may_play = true
	else:
		run.proctor = _post_id("examiner")
	run.signer = run.proctor
	for i: int in range((def["parts"] as Array).size()):
		run.set_won.append(0)
		run.extra_won.append(0)
		run.extra_played.append(0)
	run.rng.seed = ("%d|run:%d" % [rng_seed, run.id]).hash()
	runs.append(run)
	if run.venue == "guild":
		_take_booking(str(def.get("room", "")))
	if run.venue == "guild" and not applicants.has(adventurer.id):
		adventurer.busy_until = calendar.day + 1 + int(def.get("days", 0))
		adventurer.room_today = str(def.get("room", ""))
	_log("Booked %s for %s, the %s exam, run by %s." % [adventurer.name, def["name"], rank_letter,
		"you" if run.proctor == "clerk" else _signer_name(run.proctor)])
	return run


## The highest rank the clerk may sign at their rank (D8).
func _clerk_authority() -> String:
	var authority: Array = tuning.value("exams.clerk_authority")
	return str(authority[clampi(clerk_rank, 0, authority.size() - 1)])


## How someone signs: "you" for the clerk, else their record's signs_as.
func _signer_name(signer: String) -> String:
	if signer == "clerk":
		return "you"
	var member := _staff(signer)
	return str(member.def.get("signs_as", member.name)) if member != null else signer


func _exam_parts(run: TestRun) -> Array:
	return data.exam_def(run.def_id)["parts"]


## True at the end of the current part's set rounds: where a push may add one.
func _at_part_end(run: TestRun) -> bool:
	return run.in_part >= ((_exam_parts(run)[run.part] as Dictionary)["rounds"] as Array).size()


## The margin of a part so far: set rounds won less those needed, plus extra
## rounds won.
func _part_margin(run: TestRun, part_index: int) -> int:
	var set_rounds := ((_exam_parts(run)[part_index] as Dictionary)["rounds"] as Array).size()
	return run.set_won[part_index] - Exams.needed(set_rounds) + run.extra_won[part_index]


## Who decides for this part: its opponent if it has one (in the bout),
## else whoever runs the exam, or nobody when the clerk does.
func _part_staff(run: TestRun, part_def: Dictionary) -> Staff:
	if not str(part_def.get("opponent", "")).is_empty():
		return _staff(_opponent_of(part_def))
	return _staff(run.proctor) if run.proctor != "clerk" else null


## One step of a run: the next set round, or at a part's end, a push if the
## one deciding wants one, else on to the next part or the result.
func _step(run: TestRun, clerk_decides: bool) -> void:
	run.state = "running"
	var part_def: Dictionary = _exam_parts(run)[run.part]
	if not _at_part_end(run):
		_play_round(run, false)
		return
	if not clerk_decides:
		var decider := _part_staff(run, part_def)
		var adventurer := find_adventurer(run.candidate())
		if run.extra_used < tuning.get_int("exams.extra_rounds") \
				and Bias.pushes(decider, adventurer, _part_margin(run, run.part), run.extra_played[run.part], tuning):
			_push(run, decider.id)
			return
	if run.part < _exam_parts(run).size() - 1:
		run.part += 1
		run.in_part = 0
		_play_round(run, false)
	else:
		_finish_run(run)


## One more round of the part just ended (D24). The candidate has their say:
## someone with little courage will not go on.
func _push(run: TestRun, by: String) -> void:
	run.state = "running"
	var adventurer := find_adventurer(run.candidate())
	var member := _staff(by)
	if member != null:
		run.log.append({"speaker": member.short_name, "line": member.line("push")})
	else:
		run.log.append({"speaker": "You", "line": "One more round."})
	if adventurer.temperament("courage", tuning) < 40:
		run.log.append({"speaker": adventurer.name, "line": "Not another round. I've nothing left."})
		run.asked_to_stop = true
		return
	_play_round(run, true)


## Plays one round, rolls for harm if it was lost, lets the candidate ask to
## stop, and lets whoever decides for the part call it.
func _play_round(run: TestRun, extra: bool) -> void:
	var adventurer := find_adventurer(run.candidate())
	var part_def: Dictionary = _exam_parts(run)[run.part]
	var spec: Dictionary = part_def["extra"] if extra else (part_def["rounds"] as Array)[run.in_part]
	var round_no := run.in_part + 1
	var entry := {"part": str(part_def["name"]), "round": round_no, "label": str(spec["label"]), "extra": extra,
		"won": false, "harm": "", "note": ""}
	var won := false
	var unpulled := false
	# An opponent whose record has a weakness may falter past a round (Jory's shoulder).
	var weakness: Dictionary = _record_of(_opponent_of(part_def)).get("bout_weakness", {})
	var after_round := int(weakness.get("after_round", 0))
	if not weakness.is_empty() and round_no > after_round:
		var lock := tuning.get_int("exams.shoulder_lock_percent") \
			+ tuning.get_int("exams.shoulder_lock_rise") * (round_no - after_round - 1)
		if run.rng.randi_range(1, 100) <= lock:
			if run.rng.randi_range(1, 2) == 1:
				won = true
				entry["note"] = str(weakness["gives_up"])
			else:
				unpulled = true
				entry["note"] = str(weakness["cannot_pull"])
	var chance := Exams.round_chance(adventurer, run.rank, spec, data)
	var roll := run.rng.randi_range(1, 100)
	won = won or roll <= chance
	entry["chance"] = chance
	entry["roll"] = roll
	entry["won"] = won
	run.in_part += 1
	if extra:
		run.extra_used += 1
		run.extra_played[run.part] += 1
		if won:
			run.extra_won[run.part] += 1
	elif won:
		run.set_won[run.part] += 1
	var harm := 0
	if not won and bool(spec.get("harm", true)):
		var harm_roll := run.rng.randi_range(1, 100)
		entry["harm_roll"] = harm_roll
		harm = Exams.harm_for_roll(Exams.harm_row(run.rank, adventurer.true_rank, run.venue, tuning), harm_roll)
		if unpulled:
			harm = mini(3, harm + 1)
	run.log.append(entry)
	if harm > 0:
		entry["harm"] = Exams.HARM_WORDS[harm]
		_exam_harm(run, adventurer, harm, part_def)
	if harm >= 3:
		_finish_run(run)
		return
	var lost := run.in_part - run.set_won[run.part] - run.extra_won[run.part]
	if not won and not run.asked_to_stop and adventurer.temperament("courage", tuning) < 40 and lost >= 2:
		run.asked_to_stop = true
		run.log.append({"speaker": adventurer.name, "line": "Can we stop? Please. I'd like to stop."})
	var caller := _part_staff(run, part_def)
	if caller != null and Bias.calls(caller, adventurer, run.rank, run.worst_harm, not won, run.asked_to_stop, data):
		_call_run(run, caller.id)


## Harm from a lost round: conditions everyone saw, so known at once, drawn on
## the run's own generator. Paid for by whoever paid for the exam (D29).
func _exam_harm(run: TestRun, adventurer: Adventurer, harm: int, part_def: Dictionary) -> void:
	run.worst_harm = maxi(run.worst_harm, harm)
	if harm >= 3:
		return
	var fate := Outcome.FATE_HURT if harm == 1 else Outcome.FATE_BADLY_HURT
	for cond: Dictionary in _harm_conditions(adventurer, fate, part_def.get("tags", []), "exam:%d" % run.id, run.rng):
		_reveal(cond)
		run.harm_uids.append(int(cond["uid"]))


## Stops a run before the end (DNG-3). A candidate who wanted to go on takes
## it hard. Jory minds the clerk calling a bout he would have let run.
func _call_run(run: TestRun, by: String) -> void:
	var adventurer := find_adventurer(run.candidate())
	var part_def: Dictionary = _exam_parts(run)[run.part]
	var member := _staff(by)
	if member != null:
		run.log.append({"speaker": member.short_name, "line": member.line("stop")})
	else:
		run.log.append({"speaker": "You", "line": "That's enough. We stop here."})
	var wanted_more := not run.asked_to_stop and (adventurer.temperament("courage", tuning) >= 60
		or adventurer.temperament("ambition", tuning) >= 60)
	if wanted_more:
		run.log.append({"speaker": adventurer.name, "line": "I can finish this!"})
		_react(adventurer, "exam_called_against_wish")
	# The bout's opponent, if the clerk called it: whether they would have,
	# and whether the clerk was proved right, losing or hurt already (R8).
	var opponent := _staff(_opponent_of(part_def))
	if by == "clerk" and opponent != null:
		var lost_now := false
		for i: int in range(run.log.size() - 1, -1, -1):
			if run.log[i].has("won"):
				lost_now = not bool(run.log[i]["won"])
				break
		var would := Bias.calls(opponent, adventurer, run.rank, run.worst_harm, lost_now, run.asked_to_stop, data)
		if StaffReactions.tell(opponent, "bout_called_by_clerk",
				{"would_have_called": would, "proved_right": lost_now or run.worst_harm > 0}):
			run.log.append({"speaker": opponent.short_name, "line": opponent.line("overruled")})
	run.called_by = by
	run.state = "called"
	_finish_run(run)


## The result: each part's margin, the exam's (the lowest, D26), the signer's
## bias steps with their reasons, and what follows from it. An exam at the
## quarry is scored when it ends, but nothing follows until they come home
## with the examiner's report.
func _finish_run(run: TestRun) -> void:
	if run.venue == "away" and not run.settled:
		_score_run(run)
		if run.state != "called":
			run.state = "done"
		return
	if run.result.is_empty():
		_score_run(run)
	_apply_run(run)


## Each part's margin, the exam's, and the signer's bias steps (CON-1: each
## with its reason). Writes run.result.
func _score_run(run: TestRun) -> void:
	var adventurer := find_adventurer(run.candidate())
	var parts := _exam_parts(run)
	var reasons: Array[String] = []
	var part_margins: Array[int] = []
	for i: int in range(parts.size()):
		var margin := _part_margin(run, i)
		var opponent := _staff(_opponent_of(parts[i]))
		if margin == -1 and Bias.has(opponent, "generous_bout") and Bias.is_brave_fighter(adventurer, opponent, tuning) \
				and run.state != "called":
			margin = 0
			reasons.append("The Yardmaster called a brave fighter's narrow fail in the bout a narrow pass.")
		part_margins.append(margin)
	var margin: int = part_margins.min() if not part_margins.is_empty() else 0
	var signer := _staff(run.signer)
	if Bias.has(signer, "claim_on_file") and margin == 0:
		var against := adventurer.first_certified_rank if adventurer.first_certified_rank > 0 else adventurer.rank_on_file
		if against > 0 and adventurer.claimed_rank > against:
			margin = -1
			reasons.append("Claimed %s at sign-up; %s %s. A narrow pass, made a narrow fail." % [
				data.rank_letter(adventurer.claimed_rank),
				"first certified" if adventurer.first_certified_rank > 0 else "on file at", data.rank_letter(against)])
	if Bias.has(signer, "nerve") and adventurer.temperament("courage", tuning) >= Bias.NERVE_AT:
		margin += 1
		reasons.append("Nerve.")
	if Bias.has(signer, "no_excuses") and bool(adventurer.sheet.get("explains", false)):
		margin -= 1
		reasons.append("Explained, when nobody asked.")
	var died := run.worst_harm >= 3
	var called := run.state == "called"
	var reexam := adventurer.certified_rank > 0 and run.rank <= adventurer.certified_rank
	var band := Exams.band(margin)
	run.result = {"margin": margin, "band": band, "passed": Exams.passed(margin) and not called and not died,
		"reexam": reexam, "reasons": reasons, "part_margins": part_margins, "called": called, "died": died}


## What a result does: certification or a wait, reactions, the report, the
## infirmary for the hurt, and a death.
func _apply_run(run: TestRun) -> void:
	var adventurer := find_adventurer(run.candidate())
	var def := data.exam_def(run.def_id)
	var parts := _exam_parts(run)
	var letter := data.rank_letter(run.rank)
	var margin := int(run.result["margin"])
	var band := str(run.result["band"])
	var died := bool(run.result["died"])
	var called := bool(run.result["called"])
	var reexam := bool(run.result["reexam"])
	var part_margins: Array[int] = []
	part_margins.assign(run.result["part_margins"])
	if not called:
		run.state = "done"
	var wait_day := calendar.day + tuning.get_int("exams.wait_days")
	if died:
		_exam_death(run, adventurer, def)
	elif called or not Exams.passed(margin):
		adventurer.exam_wait[letter] = wait_day
		if reexam and not called:
			adventurer.certified_rank = maxi(1, adventurer.certified_rank - 1)
			if adventurer.on_roster:
				adventurer.rank_on_file = adventurer.certified_rank
		if not called:
			_react(adventurer, "exam_failed")
			_log("%s failed the %s exam." % [adventurer.name, letter])
		else:
			_log("%s's %s exam was called before the end." % [adventurer.name, letter])
	else:
		adventurer.certified_rank = run.rank
		if adventurer.first_certified_rank == 0:
			adventurer.first_certified_rank = run.rank
		adventurer.certified_day = calendar.day
		adventurer.certified_by = _signer_name(run.signer)
		adventurer.certified_signer = run.signer
		if adventurer.on_roster:
			adventurer.rank_on_file = run.rank
		_react(adventurer, "exam_passed")
		_log("%s passed the %s exam." % [adventurer.name, letter])
		_tell_all("passed_exam", {"who": adventurer.id, "rank": letter})
	for i: int in range(parts.size()):
		_note_examined(_opponent_of(parts[i]), adventurer.id, "exam:%s" % letter)
	_note_examined(run.proctor, adventurer.id, "exam:%s" % letter)
	adventurer.exams.append({"run": run.id, "day": calendar.day, "rank": letter, "margin": margin, "band": band,
		"signed_by": _signer_name(run.signer), "reexam": reexam, "called": called, "died": died})
	var people := {adventurer.id: "sat"}
	if run.ordered_by == "clerk":
		people[EventLog.CLERK] = "ordered_exam"
	_write_event("sat_exam", 2, people, {"rank": letter, "result": _exam_words(adventurer.exams.back()).to_lower()})
	# Hurt in it, once for the run, as a quest writes it (A4); a death wrote died.
	if adventurer.alive and run.worst_harm >= 1 and run.worst_harm <= 2:
		var badly := run.worst_harm == 2
		_write_event("hurt", 3 if badly else 2, {adventurer.id: "hurt"}, {"where": "exam",
			"condition": Adventurer.CONDITION_NAMES[Adventurer.Condition.BADLY_HURT if badly else Adventurer.Condition.HURT],
			"title": str(def["name"])})
	_after_bout(run, adventurer, parts, part_margins)
	run.report = _exam_report(run, adventurer, def, wait_day)
	if adventurer.alive:
		adventurer.reports.push_front(run.report)
		if run.worst_harm > 0 and run.venue == "guild":
			_exam_to_infirmary(adventurer, _last_injury(run, adventurer))
	if applicants.has(adventurer.id):
		var key := sign_up_key(adventurer.id)
		(conversations[key] as Conversation).interject("sat_mark", _sign_up_context(adventurer, key))
	StaffStory.check(self)


## What each bout's opponent takes from it: a death in the bout, a brave
## fighter let finish (and whether they lost or were hurt), or being beaten.
func _after_bout(run: TestRun, adventurer: Adventurer, parts: Array, part_margins: Array[int]) -> void:
	for i: int in range(parts.size()):
		var opponent := _staff(_opponent_of(parts[i]))
		if opponent == null or run.part < i:
			continue
		if run.worst_harm >= 3:
			_tell(opponent, "died_in_bout")
		elif run.state != "called" and Bias.is_brave_fighter(adventurer, opponent, tuning):
			_tell(opponent, "brave_fighter_let_finish", {"lost_or_hurt": part_margins[i] < 0 or run.worst_harm > 0})
		if part_margins[i] >= 2:
			_tell(opponent, "beaten_in_bout")


## A death in an exam (DNG-5): as any death in town. Two ranks or more above
## them, on an exam the clerk ordered or approved, goes in the inquiry record.
func _exam_death(run: TestRun, adventurer: Adventurer, def: Dictionary) -> void:
	var examiner: Staff = _post("visiting_examiner", true)
	if examiner != null and (run.proctor == _post_id("visiting_examiner") or run.signer == _post_id("visiting_examiner")):
		examiner.notes["died_on_visit"] = visit_number()
		examiner.notes["dead_name"] = adventurer.name
	var cause := {"name": "Injuries in %s" % def["name"], "place": "body", "known": true, "hidden": false, "aware": true}
	_die_in_town(adventurer, cause, "%s, the %s exam" % [def["name"], data.rank_letter(run.rank)], run.candidates,
		str(def["name"]))
	if run.rank - adventurer.true_rank >= 2:
		inquiry_record.append({
			"day": calendar.day,
			"kind": "exam_far_above",
			"who": [adventurer.id],
			"detail": "Died in %s, the %s exam, %d ranks above what they were." % [def["name"],
				data.rank_letter(run.rank), run.rank - adventurer.true_rank],
			"refs": {"run": run.id, "ordered_by": run.ordered_by},
		})
	var member := _staff(run.signer)
	if member != null:
		run.log.append({"speaker": member.short_name, "line": member.line("death")})


## Anyone hurt in one of the guild's rooms goes straight to the infirmary:
## into a free bed if there is one, and assessed there without a stamp
## (DNG-6). Every room's injuries get bed rest, and the bed is billed by the
## injury just taken, never by an older one.
func _exam_to_infirmary(adventurer: Adventurer, injury: Dictionary) -> void:
	var nurse := _infirmary_keeper()
	if nurse == null:
		return
	_assess(adventurer, nurse, "")
	if beds.size() >= _bed_count() or adventurer.in_bed:
		return
	for cond: Dictionary in adventurer.conditions:
		if _from_a_room(cond) and Conditions.heals(cond) \
				and (data.condition_def(str(cond["id"])).get("treatments", {}) as Dictionary).has("rest") \
				and not (cond["treated"] as Array).has("rest"):
			(cond["treated"] as Array).append("rest")
			cond["bonus_left"] = int(cond["bonus_left"]) + int(data.condition_def(str(cond["id"]))["treatments"]["rest"].get("days_saved", 0))
	if adventurer.conditions.any(func(cond: Dictionary) -> bool: return not (cond["treated"] as Array).is_empty()):
		_admit(adventurer, _payer_for(adventurer, injury) if not injury.is_empty() else adventurer.id)
	_log("%s was taken to the infirmary." % adventurer.name)


## The latest injury a run gave them that they still carry, or {} if none.
func _last_injury(run: TestRun, adventurer: Adventurer) -> Dictionary:
	for i: int in range(run.harm_uids.size() - 1, -1, -1):
		var cond := adventurer.find_condition(int(run.harm_uids[i]))
		if not cond.is_empty():
			return cond
	return {}


## True for an injury taken in one of the guild's rooms, by its source.
static func _from_a_room(cond: Dictionary) -> bool:
	var source := str(cond["source"])
	return ROOM_INJURY_SOURCES.any(func(prefix: String) -> bool: return source.begins_with(prefix))


## The report on an exam, in the signer's words (data/reports/exam.json).
func _exam_report(run: TestRun, adventurer: Adventurer, def: Dictionary, wait_day: int) -> Dictionary:
	var words := data.report_lines("exam", run.signer)
	var member := _staff(run.signer)
	var fill := {"exam": str(def["name"]), "name": adventurer.name, "rank": data.rank_letter(
		adventurer.certified_rank if adventurer.certified_rank > 0 else run.rank), "wait": wait_day,
		"by": "you" if run.called_by == "clerk" else _signer_name(run.called_by)}
	var lines: Array[String] = [_report_text(words, "opening", fill, member)]
	var parts := _exam_parts(run)
	for i: int in range(parts.size()):
		var part_name := str((parts[i] as Dictionary)["name"])
		var played := run.log.filter(func(entry: Dictionary) -> bool:
			return entry.has("won") and str(entry["part"]) == part_name).size()
		if played <= 0:
			continue
		var line_fill := fill.duplicate()
		line_fill.merge({"part": str((parts[i] as Dictionary)["name"]), "won": run.set_won[i] + run.extra_won[i],
			"rounds": played}, true)
		lines.append(_report_text(words, "part" if parts.size() > 1 else "rounds", line_fill, member))
	if bool(run.result["died"]):
		lines.append(_report_text(words, "died", fill, member))
	elif bool(run.result["called"]):
		lines.append(_report_text(words, "called", fill, member))
	elif not bool(run.result["passed"]) and bool(run.result["reexam"]):
		lines.append(_report_text(words, "reexam_fail", fill, member))
	else:
		lines.append(_report_text(words, str(run.result["band"]), fill, member))
	for reason: String in run.result["reasons"]:
		var reason_fill := fill.duplicate()
		reason_fill["reason"] = reason
		lines.append(_report_text(words, "reason", reason_fill, member))
	if run.worst_harm in [1, 2]:
		var labels: Array[String] = []
		for uid: int in run.harm_uids:
			var cond := adventurer.find_condition(uid)
			if not cond.is_empty():
				labels.append(Conditions.label(cond).to_lower())
		var harm_fill := fill.duplicate()
		harm_fill["harm"] = _join_names(labels) if not labels.is_empty() else "hurt"
		lines.append(_report_text(words, "hurt", harm_fill, member))
	lines.append(_report_text(words, "signature", fill, member))
	return {
		"day": calendar.day,
		"kind": "exam",
		"by": "You" if run.signer == "clerk" else (member.short_name if member != null else run.signer),
		"title": str(words.get("title", "{exam}: {name}")).format(fill),
		"lines": lines.filter(func(text: String) -> bool: return not text.is_empty()),
	}


## A report line: "@key" means that member of staff's own voice line.
func _report_text(words: Dictionary, key: String, fill: Dictionary, member: Staff) -> String:
	var text := str(words.get(key, ""))
	if text.begins_with("@"):
		return member.line(text.substr(1)) if member != null else ""
	return text.format(fill)


## Any exam still open at the end of the day is played out by whoever runs
## it (D10); one the clerk was running, by Hugh Tallis, who signs it (D30).
## A test is played out by its proctor (R4).
func _play_out_runs() -> void:
	for run: TestRun in runs:
		if run.kind == "test" and run.is_open():
			_play_out_test(run)
			continue
		if run.kind == "drill" and run.is_open():
			_play_out_drill(run)
			continue
		if run.kind == "reading" and run.is_open():
			_play_out_reading(run)
			continue
		if run.kind == "party_exam":
			if run.is_open() and calendar.day >= run.day_booked + 1:
				_play_party_exam(run)
			continue
		if run.venue != "guild" or not run.is_open():
			continue
		if run.proctor == "clerk":
			run.proctor = _post_id("examiner")
			run.signer = _post_id("examiner")
			run.clerk_may_play = false
		var guard := 0
		while run.is_open() and guard < 40:
			_step(run, false)
			guard += 1


## What the screen may show of a run: the exam, the candidate, the rounds as
## they went (won or lost, and any harm, never the numbers), what may be done
## now, and the result once there is one.
func run_view(run: TestRun) -> Dictionary:
	if run.kind == "test":
		return _test_view(run)
	if run.kind == "drill" or run.kind == "party_exam":
		return _drill_view(run)
	if run.kind == "reading":
		return _reading_view(run)
	var def := data.exam_def(run.def_id)
	var adventurer := find_adventurer(run.candidate())
	var parts := _exam_parts(run)
	var part_def: Dictionary = parts[mini(run.part, parts.size() - 1)]
	var set_rounds := (part_def["rounds"] as Array).size()
	var log_rows: Array[Dictionary] = []
	for entry: Dictionary in run.log:
		var row := entry.duplicate()
		row.erase("chance")
		row.erase("roll")
		row.erase("harm_roll")
		log_rows.append(row)
	var moves: Array[Dictionary] = []
	var advice := ""
	if run.is_open():
		var at_end := _at_part_end(run)
		var last_part := run.part >= parts.size() - 1
		if run.clerk_may_play:
			var hold_label := "Next round"
			if at_end:
				hold_label = "Finish and sign" if last_part else "On to %s" % str((parts[run.part + 1] as Dictionary)["name"]).to_lower()
			if run.state == "booked":
				hold_label = "Begin"
			moves.append({"id": "hold", "label": hold_label})
			if at_end and run.extra_used < tuning.get_int("exams.extra_rounds") and run.state != "booked":
				moves.append({"id": "push", "label": "One more round"})
		else:
			moves.append({"id": "hold", "label": "Begin" if run.state == "booked" else "Watch"})
		moves.append({"id": "call", "label": "Call it"})
		var decider := _part_staff(run, part_def)
		if at_end and decider != null and run.state != "booked" \
				and Bias.pushes(decider, adventurer, _part_margin(run, run.part), run.extra_played[run.part], tuning):
			advice = "%s: %s" % [decider.short_name, decider.line("push")]
	var position := ""
	if run.state == "booked":
		position = "Not begun"
	elif run.is_open():
		position = "%s: %d of %d rounds played%s" % [part_def["name"], mini(run.in_part, set_rounds), set_rounds,
			", and %d more" % run.extra_played[run.part] if run.extra_played[run.part] > 0 else ""]
	var out := {
		"id": run.id,
		"exam": str(def["name"]),
		"rank": data.rank_letter(run.rank),
		"text": str(def.get("text", "")),
		"venue": run.venue,
		"room": str(def.get("room", "")),
		"candidate": {"id": adventurer.id, "name": adventurer.name, "class": adventurer.adventurer_class,
			"condition": adventurer.known_condition_name(), "look": _look_of(adventurer)},
		"proctor": "You" if run.proctor == "clerk" else (_staff(run.proctor).name if _staff(run.proctor) != null else run.proctor),
		"clerk_may_play": run.clerk_may_play,
		"state": run.state,
		"position": position,
		"log": log_rows,
		"moves": moves,
		"advice": advice,
		"asked_to_stop": run.asked_to_stop,
	}
	if not run.is_open() and not run.result.is_empty() and (run.venue == "guild" or run.settled):
		out["result"] = {"band": str(run.result["band"]), "words": Exams.BAND_WORDS.get(str(run.result["band"]), ""),
			"passed": bool(run.result["passed"]), "called": bool(run.result["called"]), "died": bool(run.result["died"])}
		out["report"] = run.report.duplicate(true)
	return out


# --- The visiting examiner -----------------------------------------------------


## The visit falling in this month, worked out from the calendar: the last
## examiner.visit_days days of every examiner.months_between-th month
## (EXM-19). Returns {} if this month has none.
func _visit_in_month(month: int) -> Dictionary:
	var between := tuning.get_int("examiner.months_between")
	if between <= 0 or month % between != 0:
		return {}
	var end_day := month * calendar.days_in_month
	var start_day := end_day - tuning.get_int("examiner.visit_days") + 1
	return {"month": month, "start_day": start_day, "end_day": end_day, "close_day": start_day - 1,
		"notice_day": maxi(1, start_day - tuning.get_int("examiner.notice_days"))}


## The visit announced and not yet over, or {}.
func _current_visit() -> Dictionary:
	for start_day: Variant in visits:
		var visit: Dictionary = visits[start_day]
		if not bool(visit["over"]):
			return visit
	return {}


## True while nominations are open: from the notice until the day before she comes.
func _nominations_open() -> bool:
	var visit := _current_visit()
	return not visit.is_empty() and not bool(visit["seated"]) and calendar.day <= int(visit["close_day"])


## Each morning: a visit announced, nominations closed and the seats filled,
## today's candidates off to the quarry, and anyone due back home.
func _examiner_morning() -> void:
	_settle_away_runs(false)
	for month: int in [calendar.month(), calendar.month() + 1, calendar.month() + 2]:
		var due := _visit_in_month(month)
		if due.is_empty() or visits.has(int(due["start_day"])):
			continue
		if calendar.day >= int(due["notice_day"]) and calendar.day <= int(due["end_day"]):
			due.merge({"nominations": [], "desk_nominees": [], "seats": {}, "waiting": [], "seated": false,
				"runs": [], "over": false}, true)
			visits[int(due["start_day"])] = due
			notices.append({"type": "examiner_visit", "month": month, "start_day": int(due["start_day"]),
				"end_day": int(due["end_day"]), "close_day": int(due["close_day"]),
				"name": _post("visiting_examiner").name if _post("visiting_examiner") != null else "The visiting examiner",
				"days_in_month": calendar.days_in_month})
			_log("The visiting examiner will come on day %d. Nominations close on day %d." % [due["start_day"], due["close_day"]])
	var visit := _current_visit()
	if visit.is_empty():
		return
	if not bool(visit["seated"]) and calendar.day >= int(visit["start_day"]):
		_fill_seats(visit)
		# Exam week, as the staff take it (R8).
		_tell_all("examiner_visit_began")
	if bool(visit["seated"]) and calendar.day <= int(visit["end_day"]):
		_sit_today(visit)
	if calendar.day >= int(visit["end_day"]) and _visit_runs_settled(visit):
		_end_visit(visit)


## Puts someone forward for the visiting examiner (EXM-19). Stamped. C, B or
## A, while nominations are open, one each per visit. The desk pays when they
## sit it.
func nominate(adventurer_id: String, rank_letter: String) -> Dictionary:
	_record("nominate", [adventurer_id, rank_letter])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not _nominations_open():
		return _refuse("Nominations are not open. The examiner's visit is announced a month ahead.")
	if not ["C", "B", "A"].has(rank_letter):
		return _refuse("Nominate for C, B or A. S is by petition.")
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.on_roster or not adventurer.alive:
		return _refuse("Only someone on the roster can be nominated.")
	var problem := _nomination_problem(adventurer, rank_letter)
	if not problem.is_empty():
		return _refuse(problem)
	if not _stamp("nominate"):
		return _refuse(NO_SLOTS)
	_add_nomination(adventurer, rank_letter, "clerk")
	_log("Nominated %s for the %s exam." % [adventurer.name, rank_letter])
	# The examiner's reports go with the nomination, if the file has one (R8).
	var examiner := _post("examiner")
	if examiner != null \
			and adventurer.reports.any(func(report: Dictionary) -> bool: return str(report.get("by", "")) == examiner.short_name):
		_tell(_post("visiting_examiner"), "nominated_with_reports")
	return _done({"seniority": seniority(adventurer)})


## Puts an A-rank petition for the S exam before the examiner's next visit
## (EXM-12). Stamped. Until the threats exist, it needs an A certification
## and exams.s_petition_quests quests completed at A or above (D14).
func petition(adventurer_id: String) -> Dictionary:
	_record("petition", [adventurer_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.on_roster or not adventurer.alive:
		return _refuse("Only someone on the roster can be petitioned for.")
	if petitions.has(adventurer_id):
		return _refuse("Their petition is already with the examiner.")
	if not adventurer.is_examined() or data.rank_letter(adventurer.certified_rank) != "A":
		return _refuse("Only someone certified A can be petitioned for the S exam.")
	if not _stamp("petition"):
		return _refuse(NO_SLOTS)
	petitions.append(adventurer_id)
	_log("Sent a petition for %s to sit the S exam." % adventurer.name)
	return _done()


## Argues an examiner's result (Thava's rule: it costs her trust and never
## changes the result). Free, once a result.
func argue_result(run_id: int) -> Dictionary:
	_record("argue_result", [run_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var run := find_run(run_id)
	if run == null or run.venue != "away" or not run.settled:
		return _refuse("There is no examiner's result to argue.")
	if run.argued:
		return _refuse("You have argued that one already.")
	run.argued = true
	var examiner := _post("visiting_examiner")
	_tell(examiner, "result_argued")
	_log("You argued %s's result with the examiner. It stands." % find_adventurer(run.candidate()).name)
	return _done({"line": examiner.line("overruled") if examiner != null else ""})


## Why they cannot be nominated for this rank, or "".
func _nomination_problem(adventurer: Adventurer, rank_letter: String) -> String:
	var visit := _current_visit()
	for entry: Dictionary in visit.get("nominations", []):
		if str(entry["id"]) == adventurer.id:
			return "%s is already nominated for this visit." % adventurer.name
	var from := int(adventurer.exam_wait.get(rank_letter, 0))
	if from > int(visit.get("start_day", 0)):
		return "%s may sit the %s exam again from day %d." % [adventurer.name, rank_letter, from]
	return ""


func _add_nomination(adventurer: Adventurer, rank_letter: String, by: String) -> void:
	var visit := _current_visit()
	(visit["nominations"] as Array).append({"id": adventurer.id, "name": adventurer.name, "rank": rank_letter,
		"day": calendar.day, "by": by, "order": _next_nomination})
	_next_nomination += 1


## Seniority for the seat list (EXM-20): quests completed, weeks in the guild,
## and years adventuring before joining (from their sheet, or 0).
func seniority(adventurer: Adventurer) -> int:
	var weights: Dictionary = tuning.value("examiner.seniority")
	var since := adventurer.signed_day if adventurer.signed_day > 0 else 1
	var weeks := floori(float(calendar.day - since) / float(calendar.days_per_week))
	return adventurer.completed_quests * int(weights["per_quest"]) + weeks * int(weights["per_week"]) \
		+ int(adventurer.sheet.get("years_adventuring", 0)) * int(weights["per_year_before"])


## When nominations close: the other desks' nominees, drawn on the visit's own
## generator (D9), and the seats (EXM-20, D13). A and S exams take the first
## days, one a day; C and B fill the rest, seats_per_day a day, by seniority,
## ties to the earliest nomination. The seat list is posted.
func _fill_seats(visit: Dictionary) -> void:
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|visit:%d" % [rng_seed, int(visit["start_day"])]).hash()
	var candidates: Array[Dictionary] = []
	var used_names := {}
	for desk: Dictionary in data.desks.get("desks", []):
		var count := picker.randi_range(tuning.get_int("desks.nominees_min"), tuning.get_int("desks.nominees_max"))
		for i: int in range(count):
			var nominee := _desk_nominee(desk, picker, used_names)
			(visit["desk_nominees"] as Array).append(nominee)
			candidates.append(nominee)
	for entry: Dictionary in visit["nominations"]:
		var adventurer := find_adventurer(str(entry["id"]))
		var row := entry.duplicate()
		row["desk"] = "you"
		row["seniority"] = seniority(adventurer)
		candidates.append(row)
	for adventurer_id: String in petitions.duplicate():
		var adventurer := find_adventurer(adventurer_id)
		petitions.erase(adventurer_id)
		var at_a := int(adventurer.completed_at_rank.get("A", 0)) + int(adventurer.completed_at_rank.get("S", 0))
		if adventurer.alive and adventurer.on_roster and at_a >= tuning.get_int("exams.s_petition_quests"):
			candidates.append({"id": adventurer_id, "name": adventurer.name, "rank": "S", "day": calendar.day,
				"by": "clerk", "order": _next_nomination, "desk": "you", "seniority": seniority(adventurer)})
			_next_nomination += 1
		else:
			_log("The examiner read %s's petition for the S exam, and set it aside." % adventurer.name)
	var by_seniority := func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["seniority"]) != int(b["seniority"]):
			return int(a["seniority"]) > int(b["seniority"])
		return int(a["order"]) < int(b["order"])
	var top := candidates.filter(func(row: Dictionary) -> bool: return row["rank"] == "A" or row["rank"] == "S")
	var rest := candidates.filter(func(row: Dictionary) -> bool: return row["rank"] == "C" or row["rank"] == "B")
	top.sort_custom(by_seniority)
	rest.sort_custom(by_seniority)
	var day := int(visit["start_day"])
	var seats := {}
	for row: Dictionary in top:
		if day > int(visit["end_day"]):
			(visit["waiting"] as Array).append(row)
			continue
		seats[day] = [row]
		day += 1
	while day <= int(visit["end_day"]):
		var today: Array = []
		while today.size() < tuning.get_int("examiner.seats_per_day") and not rest.is_empty():
			today.append(rest.pop_front())
		seats[day] = today
		day += 1
	for row: Dictionary in rest:
		(visit["waiting"] as Array).append(row)
	visit["seats"] = seats
	visit["seated"] = true
	var listed: Array[Dictionary] = []
	for seat_day: int in seats:
		listed.append({"day": seat_day, "names": (seats[seat_day] as Array).map(func(row: Dictionary) -> String:
			return "%s (%s, %s)" % [row["name"], row["rank"], "your desk" if row["desk"] == "you" else "%s's desk" % row["desk"]])})
	notices.append({"type": "seat_list", "start_day": int(visit["start_day"]), "days": listed,
		"waiting": (visit["waiting"] as Array).map(func(row: Dictionary) -> String:
			return "%s (%s, %s)" % [row["name"], row["rank"], "your desk" if row["desk"] == "you" else "%s's desk" % row["desk"]])})
	_log("The examiner has posted her seat list.")


## One of another desk's nominees: a name on the seat list, with a rank to
## sit and a seniority, drawn on the visit's generator.
func _desk_nominee(desk: Dictionary, picker: RandomNumberGenerator, used: Dictionary) -> Dictionary:
	var firsts: Array = data.desks.get("first_names", ["Ash"])
	var families: Array = data.desks.get("family_names", ["Row"])
	var who := ""
	for attempt: int in range(10):
		who = "%s %s" % [firsts[picker.randi_range(0, firsts.size() - 1)], families[picker.randi_range(0, families.size() - 1)]]
		if not used.has(who):
			break
	used[who] = true
	var roll := picker.randi_range(1, 100)
	var letter := "C" if roll <= 60 else ("B" if roll <= 90 else "A")
	return {"id": "", "name": who, "rank": letter, "day": 0, "by": "desk", "order": 0, "desk": str(desk["name"]),
		"seniority": picker.randi_range(10, 60)}


## Sends today's seated candidates from the clerk's desk to the quarry: they
## pay or the desk does, sit it under the examiner, and are away until it is
## done. Anyone not here for their seat misses it (EXM-19, PLY-7).
func _sit_today(visit: Dictionary) -> void:
	for row: Dictionary in (visit["seats"] as Dictionary).get(calendar.day, []):
		if row["desk"] != "you":
			continue
		var adventurer := find_adventurer(str(row["id"]))
		if not adventurer.on_roster or not adventurer.alive or adventurer.place != Adventurer.Place.IN_TOWN \
				or adventurer.in_bed or adventurer.busy_until > calendar.day:
			_log("%s was not here for their seat with the examiner, and must wait for her next visit." % adventurer.name)
			continue
		var by_clerk := str(row["by"]) == "clerk"
		var cost := tuning.get_int("exams.cost.%s" % row["rank"])
		if by_clerk:
			money.spend(cost)
			_current_week().spending += cost
		else:
			adventurer.coin = maxi(0, adventurer.coin - cost)
		var run := _book_exam(adventurer, str(row["rank"]), "clerk" if by_clerk else "self",
			"desk" if by_clerk else adventurer.id)
		run.seat_day = calendar.day
		run.return_day = calendar.day + maxi(1, int(data.exam_def(run.def_id).get("days", 1)))
		adventurer.place = Adventurer.Place.AWAY
		adventurer.busy_until = run.return_day
		(visit["runs"] as Array).append(run.id)
		var guard := 0
		while run.is_open() and guard < 40:
			_step(run, false)
			guard += 1
		_log("%s went to the quarry to sit the %s exam. Back on day %d." % [adventurer.name, row["rank"], run.return_day])


## Brings home anyone whose exam at the quarry is done and due back (or, at
## the campaign's end, everyone still away: D32), with the examiner's report.
func _settle_away_runs(everyone: bool) -> void:
	for run: TestRun in runs:
		if run.venue != "away" or run.settled or run.is_open() or run.return_day <= 0:
			continue
		if not everyone and run.return_day > calendar.day:
			continue
		run.settled = true
		var adventurer := find_adventurer(run.candidate())
		if adventurer.alive and run.worst_harm < 3:
			adventurer.place = Adventurer.Place.IN_TOWN
			adventurer.returned_day = calendar.day
			adventurer.busy_until = 0
		_apply_run(run)
		var examiner := _post("visiting_examiner")
		if run.ordered_by == "clerk" and not bool(run.result["called"]):
			_tell(examiner, "nominee_sat", {"band": str(run.result["band"])})
		notices.append({"type": "exam_report", "name": adventurer.name, "run_id": run.id, "report": run.report.duplicate(true)})


func _visit_runs_settled(visit: Dictionary) -> bool:
	for run_id: Variant in visit["runs"]:
		if not find_run(int(run_id)).settled:
			return false
	return true


## After her last day, with everyone home: a visit with no name added to
## either of her lists lifts her spirits.
func _end_visit(visit: Dictionary) -> void:
	visit["over"] = true
	var deaths := 0
	for run_id: Variant in visit["runs"]:
		if find_run(int(run_id)).worst_harm >= 3:
			deaths += 1
	# A visit where nobody argued a result, she takes as accepted.
	_tell(_post("visiting_examiner"), "visit_ended", {"any_died": deaths > 0,
		"any_argued": (visit["runs"] as Array).any(func(run_id: Variant) -> bool: return find_run(int(run_id)).argued)})


## How certification fares in the field, at a debrief: deaths at a rank the
## clerk certified go on record (EXM-17), and each examiner takes it as their
## sheet says.
func _certified_in_field(party: Party, quest: Quest, outcome: Dictionary) -> void:
	for member_id: String in party.member_ids:
		var adventurer := find_adventurer(member_id)
		var dead: bool = party.fates[member_id] == Outcome.FATE_DEAD
		var at_rank := adventurer.is_examined() and quest.player_rating >= adventurer.certified_rank
		if dead and at_rank:
			if adventurer.certified_signer == "clerk":
				inquiry_record.append({"day": calendar.day, "kind": "certified_death", "who": [adventurer.id],
					"detail": "Died on \"%s\" at the %s rank you certified." % [quest.title, data.rank_letter(adventurer.certified_rank)],
					"refs": {"party": party.id, "run": _last_exam_run(adventurer)}})
			else:
				_tell(_staff(adventurer.certified_signer), "died_at_certified_rank")
		if dead and not adventurer.exams.is_empty():
			var last: Dictionary = adventurer.exams.back()
			if not Exams.passed(int(last.get("margin", 0))):
				_tell(_signed_by(str(last.get("signed_by", ""))), "died_after_failing_exam")
		if dead and quest.player_rating > 0:
			var letter := data.rank_letter(quest.player_rating)
			if adventurer.exams.any(func(exam: Dictionary) -> bool: return exam.get("rank") == letter and Exams.passed(int(exam.get("margin", -1)))):
				_tell_all("died_on_work_at_passed_rank", {"rank": letter})
		if not dead and outcome["result"] != "completed" and at_rank:
			_tell(_staff(adventurer.certified_signer), "certified_failed_in_field")
		# Someone a member of staff wrote down as a charmer comes home with the
		# work done (R8).
		if not dead and outcome["result"] == "completed":
			for member: Staff in staff.values():
				if not member.gone and Bias.is_charmer(member, adventurer) and staff_examined_any(member.id, [adventurer.id], "charisma") \
						and not member.flags.has("sound:" + adventurer.id):
					member.flags.append("sound:" + adventurer.id)
					_tell(member, "charmer_proved_sound")


func _last_exam_run(adventurer: Adventurer) -> int:
	return int(adventurer.exams.back().get("run", 0)) if not adventurer.exams.is_empty() else 0


## What the screen may show of the examiner: her next visit, whether
## nominations are open, your nominations, who is at the quarry, and the
## results she has sent home, which may be argued.
func examiner_view() -> Dictionary:
	var visit := _current_visit()
	var away: Array[Dictionary] = []
	var results: Array[Dictionary] = []
	for run: TestRun in runs:
		if run.venue != "away" or run.return_day <= 0:
			continue
		var adventurer := find_adventurer(run.candidate())
		if not run.settled:
			away.append({"id": adventurer.id, "name": adventurer.name, "exam": str(data.exam_def(run.def_id)["name"]),
				"rank": data.rank_letter(run.rank), "return_day": run.return_day})
		else:
			results.append({"run_id": run.id, "name": adventurer.name, "rank": data.rank_letter(run.rank),
				"words": Exams.BAND_WORDS.get(str(run.result["band"]), "") if not bool(run.result["called"]) else "Stopped",
				"argued": run.argued})
	var who := _post("visiting_examiner").name if _post("visiting_examiner") != null else "The visiting examiner"
	if visit.is_empty():
		return {"announced": false, "name": who, "open": false, "nominations": [], "away": away, "results": results}
	var mine: Array[Dictionary] = []
	for entry: Dictionary in visit["nominations"]:
		mine.append({"id": entry["id"], "name": entry["name"], "rank": entry["rank"], "by": entry["by"]})
	return {
		"announced": true,
		"name": who,
		"start_day": int(visit["start_day"]),
		"end_day": int(visit["end_day"]),
		"start_day_of_month": (int(visit["start_day"]) - 1) % calendar.days_in_month + 1,
		"end_day_of_month": (int(visit["end_day"]) - 1) % calendar.days_in_month + 1,
		"close_day": int(visit["close_day"]),
		"open": _nominations_open(),
		"nominations": mine,
		"away": away,
		"results": results,
	}


# --- Attribute tests (R4) ------------------------------------------------------


## Ways of telling someone what their last test report said (SOC-2).
const TELLINGS: Array[String] = ["straight", "soften", "keep"]


## Sends someone to sit an attribute test (R4-1): the format's room, booked
## for the day, the desk paying the format's cost. They may refuse, as for
## any room. Called by send_to_room with purpose "test".
func _send_to_test(adventurer_id: String, where: String, format_id: String) -> Dictionary:
	if not bool(tuning.value("tests.enabled")):
		return _refuse("Nobody can be sent for that yet.")
	var def := data.test_format(format_id)
	if def.is_empty():
		return _refuse("There is no such test.")
	if str(def["room"]) != where:
		return _refuse("%s is held in %s." % [def["name"], _test_room_words(def)])
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.is_offered():
		return _refuse("%s is not free today." % (adventurer.name if adventurer != null else adventurer_id))
	if _open_run_for(adventurer.id) != 0:
		return _refuse("%s is sitting something already today." % adventurer.name)
	var unsuited := AttributeTests.unsuited_reason(adventurer, def, _cannot_read_known(adventurer))
	if not unsuited.is_empty():
		return _refuse(unsuited)
	var cost := int(def["cost"])
	if not money.can_afford(cost):
		return _refuse("The desk budget cannot cover %s." % def["name"])
	var booking := _test_booking_room(def)
	if bookings_left(booking) <= 0:
		return _refuse(BOOKED)
	if not _stamp("send_to_room"):
		return _refuse(NO_SLOTS)
	var answer := Requests.follows(adventurer, booking, "test", rng_seed, calendar.day, tuning, _keeper_id(booking))
	if not answer["follows"]:
		var reason := _refusal_reason(adventurer, booking)
		_write_event("refused_room", 1, {adventurer.id: "refused", EventLog.CLERK: "was_refused"},
			{"room": where, "purpose": "test", "reason": reason, "words": _test_room_words(def), "title": str(def["name"])})
		var refused := _refused_room(adventurer, "sit %s" % def["name"])
		refused["reason"] = reason
		return refused
	money.spend(cost)
	_current_week().spending += cost
	var run := _book_test(adventurer, def)
	var window := tuning.get_int("tests.often_days")
	var recent := test_days_of(adventurer.id).filter(func(day: int) -> bool: return calendar.day - day < window).size()
	if recent == tuning.get_int("tests.often_count"):
		_react(adventurer, "tested_often")
	_log("Sent %s to %s for %s, run by %s." % [adventurer.name, _test_room_words(def), def["name"], _signer_name(run.proctor)])
	return _done({"room": where, "run": run_view(run)})


## Sets up a run of a test format for them today, and makes them busy until
## the morning after it.
func _book_test(adventurer: Adventurer, def: Dictionary) -> TestRun:
	var run := TestRun.new()
	run.id = _next_run_id
	_next_run_id += 1
	run.kind = "test"
	run.def_id = str(def["id"])
	run.format_id = run.def_id
	run.formats_used.append(run.def_id)
	run.attribute = str(def["attribute"])
	run.venue = "market" if str(def["room"]) == "market" else "guild"
	run.day_booked = calendar.day
	run.candidates.append(adventurer.id)
	run.proctor = _post_id(str(def["proctor"]))
	run.signer = run.proctor
	run.clerk_may_play = run.venue == "guild"
	run.rng.seed = ("%d|run:%d" % [rng_seed, run.id]).hash()
	runs.append(run)
	_take_booking(_test_booking_room(def))
	adventurer.busy_until = maxi(adventurer.busy_until, calendar.day + 1)
	adventurer.room_today = str(def["room"])
	return run


## The room whose booking a format takes: the Market Errand takes Hugh's,
## the Testing Room's.
func _test_booking_room(def: Dictionary) -> String:
	return "testing" if str(def["room"]) == "market" else str(def["room"])


func _test_room_words(def: Dictionary) -> String:
	return "the market" if str(def["room"]) == "market" else str(Rooms.NAMES.get(str(def["room"]), def["room"]))


## True if the file knows they cannot read (ATT-3).
func _cannot_read_known(adventurer: Adventurer) -> bool:
	return adventurer.reads_known and not AttributeTests.reads(adventurer)


func _test_ladder(def: Dictionary) -> Array:
	return def.get("steps", tuning.value("tests.steps"))


## The proctor's skill for a format, 0 to 3: their record's skill for the
## format, else for its attribute, raised by any fixture bought for it (RM-7).
func _test_skill(staff_id: String, def: Dictionary) -> int:
	var member := _staff(staff_id)
	if member == null:
		return 0
	var skills := member.skills()
	var skill := int(skills.get(str(def["id"]), skills.get(str(def["attribute"]), 0)))
	for fixture_id: String in fixtures_bought:
		var effect: Dictionary = (data.fixtures.get(fixture_id, {}) as Dictionary).get("effect", {})
		if str(effect.get("kind", "")) == "proctor_skill" and _post_id(str(effect.get("post", ""))) == staff_id \
				and (effect.get("formats", []) as Array).has(str(def["id"])):
			skill = maxi(skill, int(effect.get("skill", 0)))
	return clampi(skill, 0, 3)


## A move in an attribute test (PLY-1 to PLY-6, R4). Free.
##   "push":        the next step up the ladder.
##   "hold":        the last step again, to narrow the reading.
##   "change_tack": arg is another format for the same attribute in the
##                  same room. The reading widens by a band.
##   "ask":         arg is a question's id, in a format with questions (R4-2).
##   "call":        stop now. The reading so far is written up.
func _test_move(run: TestRun, move: String, arg: String) -> Dictionary:
	var def := data.test_format(run.format_id)
	if run.venue != "guild":
		return _refuse("%s plays %s out in the market. The report will come to the desk." % [
			_signer_name(run.proctor), def["name"]])
	match move:
		"call":
			_end_test(run, "clerk")
		"push":
			if run.step >= _test_ladder(def).size():
				return _refuse("That is the top of the ladder. Hold, or stop here.")
			_test_attempt(run, run.step, false)
		"hold":
			if run.step <= 0:
				return _refuse("Nothing has been tried yet. Push for the first step.")
			_test_attempt(run, run.step - 1, true)
		"change_tack":
			var problem := _tack_problem(run, arg)
			if not problem.is_empty():
				return _refuse(problem)
			_change_tack(run, arg)
		"ask":
			var problem := _ask_problem(run, def, arg)
			if not problem.is_empty():
				return _refuse(problem)
			_test_ask(run, def, arg)
		_:
			return _refuse("That is not a move in this test.")
	var out := {"run": run_view(run)}
	if not run.is_open():
		out["report"] = run.report.duplicate(true)
	return _done(out)


## One step of a test (ATT-1, ATT-4): the score the format sees (the
## attribute, its fit, nerves, and noise by the proctor's skill) against the
## step's threshold. A step past the true score risks harm: a condition on a
## body test, distress on a mind test, which ends it. Then the candidate has
## their say, and the proctor may call it by their rules.
func _test_attempt(run: TestRun, index: int, hold: bool) -> void:
	run.state = "running"
	var adventurer := find_adventurer(run.candidate())
	var def := data.test_format(run.format_id)
	if (def.get("needs", []) as Array).has("reads") and not AttributeTests.reads(adventurer):
		_cannot_read(run, adventurer)
		return
	if run.asked_to_stop:
		run.log.append({"speaker": adventurer.name, "line": "No more. I've nothing left."})
		return
	var threshold := int(_test_ladder(def)[index])
	var noise_row: Array = tuning.value("tests.noise_by_skill")
	var spread := int(noise_row[clampi(_test_skill(run.proctor, def), 0, noise_row.size() - 1)])
	var noise := run.rng.randi_range(-spread, spread) if spread > 0 else 0
	var true_score := adventurer.attribute(run.attribute, tuning)
	var score := true_score + int(AttributeTests.score_mods(adventurer, def, tuning)["total"]) + noise
	var won := score >= threshold
	var entry := {"part": str(def["name"]), "round": index + 1, "won": won, "harm": "", "note": "", "extra": hold,
		"label": "Step %d%s: %s or better" % [index + 1, " again" if hold else "",
			AttributeTests.band_name(AttributeTests.band_index(threshold))],
		"threshold": threshold, "format": run.format_id, "hold": hold, "score": score, "noise": noise}
	if not hold:
		run.step = index + 1
	var body := str(def["kind"]) == "body"
	var harm_list: Array = def.get("harm", [])
	var hurt := false
	var distress := false
	if threshold > true_score and (not body or not harm_list.is_empty()):
		var risk := ((threshold - true_score + 1) / 2) * tuning.get_int("tests.risk_per_step_over")
		var roll := run.rng.randi_range(1, 100)
		entry["risk"] = risk
		entry["harm_roll"] = roll
		if roll <= risk:
			hurt = body
			distress = not body
	run.log.append(entry)
	if hurt:
		_test_harm(run, adventurer, harm_list, entry)
	if distress:
		entry["note"] = "Distressed rather than challenged."
		run.asked_to_stop = true
		run.log.append({"speaker": adventurer.name, "line": "Stop. Please. I can't think."})
		_end_test(run, run.proctor, "distress")
		return
	var failed := run.log.filter(func(row: Dictionary) -> bool: return row.has("threshold") and not bool(row["won"])).size()
	if not won and not run.asked_to_stop and adventurer.temperament("courage", tuning) < 40 and failed >= 2:
		run.asked_to_stop = true
		run.log.append({"speaker": adventurer.name, "line": "Can we stop? Please. I'd like to stop."})
	var proctor := _staff(run.proctor)
	if proctor != null and Bias.calls(proctor, adventurer, 0, run.worst_harm, not won, run.asked_to_stop, data):
		_end_test(run, proctor.id)


## Harm from a step pushed too far on a body test (ATT-4): a condition from
## the format's list, which everyone saw. Tests hurt; they never kill.
func _test_harm(run: TestRun, adventurer: Adventurer, harm_list: Array, entry: Dictionary) -> void:
	run.worst_harm = maxi(run.worst_harm, 1)
	var cond_def := data.condition_def(str(harm_list[run.rng.randi_range(0, harm_list.size() - 1)]))
	var cond := adventurer.add_condition(cond_def, Conditions.place_for(cond_def, run.rng), calendar.day, "test:%d" % run.id)
	_reveal(cond)
	run.harm_uids.append(int(cond["uid"]))
	entry["harm"] = Conditions.label(cond).to_lower()


## The Paper for someone who cannot read ends at once (ATT-3), and the file
## knows it from now on.
func _cannot_read(run: TestRun, adventurer: Adventurer) -> void:
	adventurer.reads_known = true
	run.log.append({"speaker": adventurer.name, "line": "I... is there another way to do this?"})
	_end_test(run, run.proctor, "cannot_read")


## Why the test cannot change to this format, or "".
func _tack_problem(run: TestRun, format_id: String) -> String:
	var def := data.test_format(format_id)
	if def.is_empty():
		return "There is no such test."
	if format_id == run.format_id:
		return "That is the test already under way."
	if str(def["attribute"]) != run.attribute:
		return "%s tests %s, not %s." % [def["name"], def["attribute"], run.attribute]
	if str(def["room"]) != str(data.test_format(run.format_id)["room"]):
		return "%s is not held here." % def["name"]
	return AttributeTests.unsuited_reason(find_adventurer(run.candidate()), def,
		_cannot_read_known(find_adventurer(run.candidate())))


## Another format for the same attribute, carrying on from the same step;
## the reading widens by a band (R4).
func _change_tack(run: TestRun, format_id: String) -> void:
	run.state = "running"
	run.format_id = format_id
	run.tacks += 1
	if not run.formats_used.has(format_id):
		run.formats_used.append(format_id)
	run.log.append({"speaker": "You", "line": "Try %s instead." % data.test_format(format_id)["name"]})


func _question(def: Dictionary, question_id: String) -> Dictionary:
	for question: Dictionary in def.get("questions", []):
		if str(question["id"]) == question_id:
			return question
	return {}


func _ask_problem(run: TestRun, def: Dictionary, question_id: String) -> String:
	if (def.get("questions", []) as Array).is_empty():
		return "There is nothing to ask in %s." % def["name"]
	if _question(def, question_id).is_empty():
		return "That is not one of the questions."
	if run.asked.has(question_id):
		return "That has been asked."
	return ""


## Puts one of the format's fixed questions (PLY-3, R4-2): the answer shows
## the field skill it probes. Someone dishonest who knows little bluffs, and
## claims the rank they claimed at sign-up.
func _test_ask(run: TestRun, def: Dictionary, question_id: String) -> void:
	run.state = "running"
	var adventurer := find_adventurer(run.candidate())
	var question := _question(def, question_id)
	run.asked.append(question_id)
	var rating := FieldSkills.rating(adventurer, str(question["skill"]))
	var bluff := rating < 2 and adventurer.temperament("honesty", tuning) < tuning.get_int("tests.lie_honesty_under")
	var answer := "Answered well."
	var line := "That I know. I've done it more than once."
	if bluff:
		line = "Oh, plenty of times. At %s, mind." % data.rank_letter(adventurer.claimed_rank)
	elif rating == 1:
		answer = "Answered, after a fashion."
		line = "I know a bit. Not as much as I'd like."
	elif rating <= 0:
		answer = "Had no answer."
		line = "I couldn't tell you."
	run.log.append({"speaker": "You", "line": str(question["text"])})
	run.log.append({"speaker": adventurer.name, "line": line})
	run.log.append({"asked": question_id, "question": str(question["text"]), "answer": answer, "bluff": bluff,
		"claimed": data.rank_letter(adventurer.claimed_rank)})


## What the proctor would do next, and says (PLY-4), by their rules:
## {"move": "push" | "hold" | "call", "line": their words, or ""}. Jory lets
## a brave fighter go one more after a fail (pushes_brave) and stops a
## caster who only just made a step (glass); Hugh asks again when the
## answer spans two bands (pushes_incomplete).
func _test_advice(run: TestRun) -> Dictionary:
	var member := _staff(run.proctor)
	var adventurer := find_adventurer(run.candidate())
	var def := data.test_format(run.format_id)
	var ladder := _test_ladder(def)
	var steps := run.log.filter(func(row: Dictionary) -> bool: return row.has("threshold"))
	var say := func(key: String) -> String: return member.line(key) if member != null else ""
	if steps.is_empty():
		return {"move": "push", "line": ""}
	if run.asked_to_stop:
		return {"move": "call", "line": say.call("stop")}
	var last: Dictionary = steps.back()
	if Bias.has(member, "pushes_brave") and Bias.is_brave_fighter(adventurer, member, tuning) and run.step < ladder.size():
		var two_down := steps.size() >= 2 and not bool(last["won"]) and not bool((steps[steps.size() - 2] as Dictionary)["won"])
		if not two_down:
			return {"move": "push", "line": say.call("push")}
	if bool(last["won"]):
		var scraped := int(last["score"]) - int(last["threshold"]) <= 1
		if Bias.stops_glass_early(member, adventurer, str(def["kind"]), scraped) or run.step >= ladder.size():
			return {"move": "call", "line": say.call("stop")}
		return {"move": "push", "line": say.call("push")}
	var bands := AttributeTests.bands_of(AttributeTests.bounds(steps))
	var tries_here := steps.filter(func(row: Dictionary) -> bool: return int(row["threshold"]) == int(last["threshold"])).size()
	if Bias.has(member, "pushes_incomplete") and int(bands["high_band"]) != int(bands["low_band"]) and tries_here < 2:
		return {"move": "hold", "line": say.call("push")}
	return {"move": "call", "line": say.call("stop")}


## A test still open at the end of the day is played out by its proctor
## (D10), by their own advice; the Market Errand always is (R4-4).
func _play_out_test(run: TestRun) -> void:
	var guard := 0
	while run.is_open() and guard < 40:
		guard += 1
		var advice := _test_advice(run)
		match str(advice["move"]):
			"push":
				if run.step >= _test_ladder(data.test_format(run.format_id)).size():
					_end_test(run, run.proctor)
				else:
					_test_attempt(run, run.step, false)
			"hold":
				_test_attempt(run, maxi(0, run.step - 1), true)
			_:
				_end_test(run, run.proctor)


## Ends a test and writes it up (RPT-1 to RPT-8). why is "" for a test
## stopped by whoever stopped it, "distress" or "cannot_read".
func _end_test(run: TestRun, by: String, why: String = "") -> void:
	if not run.is_open():
		return
	var member := _staff(by)
	if why.is_empty():
		if member != null:
			run.log.append({"speaker": member.short_name, "line": member.line("stop")})
		elif by == "clerk":
			run.log.append({"speaker": "You", "line": "That will do. Thank you."})
	run.called_by = by
	run.state = "done"
	_score_test(run, why)
	_apply_test(run)


## The reading (RPT-2 to RPT-4), with every reason that pulled it (CON-1):
## each format's fit and nerves, the proctor's rules, and any change of
## tack; what the test caught (RPT-5); rawness (RPT-6); and any lie the
## file can prove (file_lies). Writes run.result.
func _score_test(run: TestRun, why: String) -> void:
	var adventurer := find_adventurer(run.candidate())
	var member := _staff(run.proctor)
	var steps := run.log.filter(func(row: Dictionary) -> bool: return row.has("threshold"))
	var tried := not steps.is_empty() and why != "cannot_read"
	var reasons: Array[String] = []
	var shift := 0
	if tried:
		for format_id: String in run.formats_used:
			if not steps.any(func(row: Dictionary) -> bool: return str(row["format"]) == format_id):
				continue
			for reason: String in AttributeTests.score_mods(adventurer, data.test_format(format_id), tuning)["reasons"]:
				if not reasons.has(reason):
					reasons.append(reason)
		var pulled := Bias.test_shift(member, adventurer, run.formats_used, run.attribute,
			str(data.test_format(run.def_id)["kind"]), tuning)
		shift = int(pulled["shift"])
		reasons.append_array(pulled["reasons"])
		if run.tacks > 0:
			reasons.append("Changed tack part way. The reading is wider for it.")
	var bands := AttributeTests.bands_of(AttributeTests.bounds(steps), shift, run.tacks)
	var lies: Array[String] = []
	for row: Dictionary in run.log:
		if bool(row.get("bluff", false)) and Bias.has(member, "file_lies") and adventurer.rank_on_file > 0 \
				and adventurer.claimed_rank > adventurer.rank_on_file:
			lies.append("they had done it at %s" % row["claimed"])
	run.result = {
		"tried": tried,
		"reading": AttributeTests.words(bands) if tried else "not read",
		"low_band": int(bands["low_band"]) if tried else -1,
		"high_band": int(bands["high_band"]) if tried else -1,
		"floor": bool(bands["floor"]) and tried,
		"reasons": reasons,
		"found": _test_catches(run, adventurer) if why != "cannot_read" else [],
		"raw": tried and AttributeTests.is_raw(adventurer, run.attribute, tuning),
		"lies": lies,
		"ended": why,
		"called": false,
		"died": false,
	}


## What the formats played caught (RPT-5), each on its chance by the
## proctor's skill: hidden conditions (made known, and written as found in a
## test, R4-3), dreads, a misfiled class, a brave face over low spirits, and
## talents that show under pressure. Conditions, dreads and weaknesses go
## on file as warnings (RPT-7).
func _test_catches(run: TestRun, adventurer: Adventurer) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var defaults: Array = data.tests_meta.get("catch_by_skill", [0, 0, 0, 0])
	var steps := run.log.filter(func(row: Dictionary) -> bool: return row.has("threshold"))
	for format_id: String in run.formats_used:
		if not steps.any(func(row: Dictionary) -> bool: return str(row["format"]) == format_id):
			continue
		var def := data.test_format(format_id)
		var skill := _test_skill(run.proctor, def)
		for entry: Dictionary in def.get("catches", []):
			var targets := _catch_targets(adventurer, entry)
			if targets.is_empty() or run.rng.randi_range(1, 100) > AttributeTests.catch_chance(entry, skill, defaults):
				continue
			for target: Dictionary in targets:
				if found.any(func(seen: Dictionary) -> bool: return str(seen["words"]) == str(target["words"])):
					continue
				if target.has("uid"):
					var cond := adventurer.find_condition(int(target["uid"]))
					var hiding := _is_hiding(cond)
					_reveal(cond)
					_write_found(adventurer, cond, "test", run.proctor, true, hiding)
				found.append(target)
	return found


## What a catch could find in someone, if it is there to find.
func _catch_targets(adventurer: Adventurer, entry: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match str(entry["find"]):
		"condition":
			var kinds: Array = entry.get("kinds", [])
			var places: Array = entry.get("places", [])
			for cond: Dictionary in adventurer.conditions:
				if bool(cond["known"]) or (not kinds.is_empty() and not kinds.has(str(cond["kind"]))) \
						or (not places.is_empty() and not places.has(str(cond["place"]))):
					continue
				out.append({"find": "condition", "uid": int(cond["uid"]), "words": _condition_words(cond),
					"warn": true, "tags": ["*"]})
		"dread":
			for tag: Variant in entry.get("dreads", []):
				if adventurer.dreads.has(str(tag)):
					out.append({"find": "dread", "words": str(entry.get("words", "a dread of %s" % data.tag_label(str(tag)).to_lower())),
						"warn": true, "tags": [str(tag)]})
		"class":
			if adventurer.is_misfiled() and (entry.get("classes", []) as Array).has(adventurer.class_best):
				out.append({"find": "class", "words": "more %s than %s, by the look of it" % [adventurer.class_best,
					adventurer.adventurer_class], "warn": false, "tags": []})
		"talent":
			for talent_id: Variant in entry.get("talents", []):
				if adventurer.talent_ids().has(str(talent_id)):
					out.append({"find": "talent", "words": str((data.talents.get(str(talent_id), {}) as Dictionary).get(
						"label", talent_id)).to_lower(), "warn": false, "tags": []})
		"masks_morale":
			if adventurer.masks_morale:
				out.append({"find": "masks_morale", "words": str(entry.get("words", "a brave face over low spirits")),
					"warn": false, "tags": []})
	return out


## What a finished test does: the reading on file (with a note for a
## stale one, later), warnings, the event, harm to the Infirmary, and the
## report, laid on the desk the next morning.
func _apply_test(run: TestRun) -> void:
	var adventurer := find_adventurer(run.candidate())
	var def := data.test_format(run.def_id)
	var result := run.result
	var member := _staff(run.proctor)
	_note_examined(run.proctor, adventurer.id, run.attribute)
	_note_examined(run.proctor, adventurer.id, run.def_id)
	var signs := _signer_name(run.proctor)
	if bool(result["tried"]):
		adventurer.readings.push_front({"attribute": run.attribute, "reading": str(result["reading"]),
			"low_band": int(result["low_band"]), "high_band": int(result["high_band"]), "floor": bool(result["floor"]),
			"day": calendar.day, "format": str(def["name"]), "proctor": signs, "reasons": (result["reasons"] as Array).duplicate(),
			"rank_at": adventurer.true_rank, "run": run.id})
	for target: Dictionary in result["found"]:
		if bool(target["warn"]):
			adventurer.warnings.append({"day": calendar.day, "run": run.id, "kind": str(target["find"]),
				"words": str(target["words"]), "tags": (target["tags"] as Array).duplicate(), "by": signs})
	if bool(result["tried"]) and not bool(result["floor"]) \
			and int(result["high_band"]) <= tuning.get_int("tests.weakness_band_at_most"):
		var weak_tags: Array = (data.tests_meta.get("weakness_tags", {}) as Dictionary).get(run.attribute, [])
		adventurer.warnings.append({"day": calendar.day, "run": run.id, "kind": "weakness",
			"words": "%s read %s" % [run.attribute.capitalize(), str(result["reading"]).to_lower()],
			"tags": weak_tags.duplicate(), "by": signs})
	_write_event("attribute_tested", 1, {adventurer.id: "tested", EventLog.CLERK: "ordered_test"},
		{"attribute": run.attribute, "band": str(result["reading"]), "reasons": (result["reasons"] as Array).duplicate(),
			"format": str(def["name"]), "title": str(def["name"]), "words": run.attribute})
	if run.worst_harm > 0:
		var labels: Array[String] = []
		for uid: int in run.harm_uids:
			var cond := adventurer.find_condition(uid)
			if not cond.is_empty():
				labels.append(Conditions.label(cond).to_lower())
		_write_event("hurt", 2, {adventurer.id: "hurt"}, {"where": "test", "condition": _join_names(labels),
			"title": str(def["name"])})
		if run.venue == "guild":
			_exam_to_infirmary(adventurer, _last_injury(run, adventurer))
	run.report = _test_report(run, adventurer, member)
	adventurer.reports.push_front(run.report)
	adventurer.untold_run = run.id
	run.report_day = calendar.day + 1
	_log("%s sat %s: %s, %s." % [adventurer.name, def["name"], run.attribute.capitalize(), str(result["reading"]).to_lower()])
	# A caster's body held in a test of it, for whoever ran it to take as
	# they will (Jory had them down as glass; R8).
	if Rooms.CASTERS.has(adventurer.adventurer_class) and ["strength", "constitution"].has(run.attribute) \
			and bool(result["tried"]) and int(result["low_band"]) >= AttributeTests.BANDS.find("Average"):
		_tell(_staff(run.proctor), "caster_body_held")
	StaffStory.check(self)


## The report on a test, in the proctor's voice (data/reports/test.json):
## the reading, every reason, what was caught, the answers, any lie the file
## proves, and any harm; signed, not sealed.
func _test_report(run: TestRun, adventurer: Adventurer, member: Staff) -> Dictionary:
	var words := data.report_lines("test", run.signer)
	var def := data.test_format(run.def_id)
	var result := run.result
	var fill := {"format": str(def["name"]), "name": adventurer.name, "attribute": run.attribute.capitalize(),
		"reading": str(result["reading"])}
	var lines: Array[String] = [_report_text(words, "opening", fill, member)]
	match str(result["ended"]):
		"cannot_read":
			lines.append(_report_text(words, "cannot_read", fill, member))
		"distress":
			lines.append(_report_text(words, "distress", fill, member))
	if bool(result["tried"]):
		lines.append(_report_text(words, "reading", fill, member))
	for reason: String in result["reasons"]:
		lines.append(_report_text(words, "reason", fill.merged({"reason": reason}, true), member))
	if Bias.is_charmer(member, adventurer) and run.attribute != "charisma":
		lines.append(_report_text(words, "charm", fill, member))
	for target: Dictionary in result["found"]:
		lines.append(_report_text(words, "found", fill.merged({"found": str(target["words"])}, true), member))
	if bool(result["raw"]):
		lines.append(_report_text(words, "raw", fill, member))
	for row: Dictionary in run.log:
		if row.has("asked"):
			lines.append(_report_text(words, "asked", fill.merged({"question": row["question"], "answer": row["answer"]}, true), member))
	for said: String in result["lies"]:
		lines.append(_report_text(words, "lie", fill.merged({"said": said}, true), member))
	if run.worst_harm > 0:
		var labels: Array[String] = []
		for uid: int in run.harm_uids:
			var cond := adventurer.find_condition(uid)
			if not cond.is_empty():
				labels.append(Conditions.label(cond).to_lower())
		lines.append(_report_text(words, "hurt", fill.merged({"harm": _join_names(labels)}, true), member))
	var low := bool(result["tried"]) and not bool(result["floor"]) and int(result["high_band"]) <= 2
	lines.append(_report_text(words, "signature_low" if low and words.has("signature_low") else "signature", fill, member))
	return {
		"day": calendar.day,
		"kind": "test",
		"by": member.short_name if member != null else run.signer,
		"title": str(words.get("title", "{format}: {name}")).format(fill),
		"lines": lines.filter(func(text: String) -> bool: return not text.is_empty()),
		"run": run.id,
	}


## Each morning, yesterday's test reports are laid on the desk, signed by
## their proctor (R4.4).
func _deliver_test_reports() -> void:
	for run: TestRun in runs:
		if not ["test", "drill", "party_exam", "reading"].has(run.kind) or run.report_sent or run.report_day <= 0 \
				or run.report_day > calendar.day:
			continue
		run.report_sent = true
		var adventurer := find_adventurer(run.candidate())
		notices.append({"type": "test_report", "name": adventurer.name if run.kind == "test" else _join_names(_names_of_ids(run.candidates)),
			"adventurer_id": adventurer.id, "run_id": run.id, "report": run.report.duplicate(true)})


## A quest that failed, for anyone a test report had warned about on work
## it bears on (RPT-7): the inquiry record names the report.
func _note_warnings_ignored(party: Party, quest: Quest) -> void:
	var tags: Array[String] = []
	tags.append_array(quest.visible_tags)
	tags.append_array(quest.hidden_hazards)
	for member_id: String in party.member_ids:
		var adventurer := find_adventurer(member_id)
		for warning: Dictionary in adventurer.warnings:
			if int(warning["day"]) > party.depart_day:
				continue
			var on: Array = warning["tags"]
			if not on.has("*") and not on.any(func(tag: Variant) -> bool: return tags.has(str(tag))):
				continue
			var run := find_run(int(warning["run"]))
			inquiry_record.append({
				"day": calendar.day,
				"kind": "warning_ignored",
				"who": [member_id],
				"detail": "Sent on \"%s\" after %s's report of day %d: %s." % [quest.title, warning["by"], warning["day"],
					warning["words"]],
				"refs": {"run": int(warning["run"]), "party": party.id, "quest": quest.id,
					"report": str(run.report.get("title", "")) if run != null else ""},
			})
			break


## Tells someone what their last test report said (SOC-2): "straight",
## "soften", or "keep" it on file unsaid. Free. Offered on the notepad in
## their next talk.
func tell_reading(adventurer_id: String, how: String) -> Dictionary:
	_record("tell_reading", [adventurer_id, how])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or adventurer.untold_run == 0:
		return _refuse("There is no report to tell them about.")
	if not TELLINGS.has(how):
		return _refuse("Tell them straight, soften it, or keep it on file.")
	var run := find_run(adventurer.untold_run)
	adventurer.untold_run = 0
	var fill := {"attribute": run.attribute.capitalize() if run != null else "", "reading": str(run.result.get("reading", "")).to_lower() if run != null else ""}
	var said := ""
	var reply := ""
	match how:
		"straight":
			_react(adventurer, "rating_explained")
			said = "The report has your %s at %s. Here is what it says, and why." % [fill["attribute"].to_lower(), fill["reading"]]
			reply = "Fair enough. I'd rather know."
		"soften":
			_react(adventurer, "reading_softened")
			said = "The report on your %s is fair. Nothing that work won't mend." % fill["attribute"].to_lower()
			reply = "Thank you. I think."
		"keep":
			_react(adventurer, "reading_kept")
	return _done({"said": said, "reply": reply})


## What the screen may show of a test: the format, the candidate, the steps
## as they went (passed or failed, and any harm; never the scores), what
## may be done now with the proctor's advice, and the reading once over.
func _test_view(run: TestRun) -> Dictionary:
	var def := data.test_format(run.format_id)
	var adventurer := find_adventurer(run.candidate())
	var member := _staff(run.proctor)
	var ladder := _test_ladder(def)
	var log_rows: Array[Dictionary] = []
	for entry: Dictionary in run.log:
		var row := entry.duplicate()
		for hidden: String in ["score", "noise", "risk", "harm_roll", "bluff", "threshold", "claimed"]:
			row.erase(hidden)
		log_rows.append(row)
	var moves: Array[Dictionary] = []
	var advice := ""
	var advised := ""
	var advice_line := ""
	if run.is_open() and run.clerk_may_play:
		if run.step < ladder.size():
			moves.append({"id": "push", "label": "Begin" if run.step == 0 else "Push: the next step", "arg": ""})
		if run.step > 0:
			moves.append({"id": "hold", "label": "Hold: the same step again", "arg": ""})
		for other_id: String in _tack_options(run):
			moves.append({"id": "change_tack", "label": "Change tack: %s" % data.test_format(other_id)["name"], "arg": other_id})
		for question: Dictionary in def.get("questions", []):
			if not run.asked.has(str(question["id"])):
				moves.append({"id": "ask", "label": "Ask: %s" % question["text"], "arg": str(question["id"])})
		moves.append({"id": "call", "label": "Stop here", "arg": ""})
		var next := _test_advice(run)
		advised = str(next["move"])
		if not str(next["line"]).is_empty() and member != null:
			advice = "%s: %s" % [member.short_name, next["line"]]
			advice_line = str(next["line"])
	var position := ""
	if run.venue != "guild" and run.is_open():
		position = "Played out in the market"
	elif run.state == "booked":
		position = "Not begun"
	elif run.is_open():
		position = "Step %d of %d" % [mini(run.step, ladder.size()), ladder.size()]
	var out := {
		"id": run.id,
		"kind": "test",
		"exam": str(def["name"]),
		"format": run.format_id,
		"booked": str(data.test_format(run.def_id)["name"]),
		"attribute": run.attribute.capitalize(),
		"rank": "",
		"text": str(def.get("text", "")),
		"venue": run.venue,
		"room": str(def["room"]),
		"candidate": {"id": adventurer.id, "name": adventurer.name, "class": adventurer.adventurer_class,
			"condition": adventurer.known_condition_name(), "look": _look_of(adventurer)},
		"proctor": member.name if member != null else run.proctor,
		"clerk_may_play": run.clerk_may_play,
		"state": run.state,
		"position": position,
		"log": log_rows,
		"moves": moves,
		"advice": advice,
		"advised": advised,
		"advice_line": advice_line,
		"advice_by": member.name if member != null else "",
		"asked_to_stop": run.asked_to_stop,
	}
	if not run.is_open() and not run.result.is_empty():
		out["result"] = {"reading": str(run.result["reading"]), "words": str(run.result["reading"]), "passed": false,
			"called": false, "died": false, "band": "", "reasons": (run.result["reasons"] as Array).duplicate(),
			"found": (run.result["found"] as Array).map(func(target: Dictionary) -> String: return str(target["words"]))}
		out["report"] = run.report.duplicate(true)
	return out


## The formats the test could change to: the same attribute, the same room,
## suiting them.
func _tack_options(run: TestRun) -> Array[String]:
	var out: Array[String] = []
	for format_id: String in data.test_order:
		if _tack_problem(run, format_id).is_empty():
			out.append(format_id)
	return out


## Every test format that suits someone, for the Send to chit (R4.4):
## {id, name, attribute, room, cost, time, proctor, text}.
func tests_for(adventurer_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not bool(tuning.value("tests.enabled")):
		return out
	for format_id: String in data.test_order:
		var def := data.test_format(format_id)
		if not AttributeTests.unsuited_reason(adventurer, def, _cannot_read_known(adventurer)).is_empty():
			continue
		out.append({"id": format_id, "name": str(def["name"]), "attribute": str(def["attribute"]).capitalize(),
			"room": str(def["room"]), "room_words": _test_room_words(def), "cost": int(def["cost"]),
			"time": str(AttributeTests.TIMES.get(str(def["time"]), def["time"])), "proctor": _signer_name(_post_id(str(def["proctor"]))),
			"text": str(def["text"])})
	return out


## The readings on someone's file (R4), newest first, each with a note once
## an exam passed since may have made it stale.
func _readings_view(adventurer: Adventurer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for reading: Dictionary in adventurer.readings:
		var row := reading.duplicate(true)
		row.erase("rank_at")
		row.erase("run")
		# By what the file knows: an exam passed since the reading. Their true
		# rank is not the screen's to tell.
		row["stale"] = adventurer.certified_day > int(reading["day"])
		row["note"] = "They have been certified since; this may be out of date." if row["stale"] else ""
		out.append(row)
	return out


# --- Training (R5) -------------------------------------------------------------


## What a training focus can be: an attribute, a field skill, a tag skill
## (the quest skills), or a class to retrain toward.
const FOCUS_KINDS: Array[String] = ["attribute", "field", "skill", "class"]
## What overwork in the yard can strain (TRN-5).
const STRAINS: Array[String] = ["bruised_ribs", "sprained_ankle", "twisted_knee"]


## Sends someone to train in the yard (R5; TRN-1, TRN-6): arg is the focus,
## such as "attribute:dexterity", "field:athletics", "skill:beasts" or
## "class:Barbarian" (the class on file, to retrain toward), and may add
## "|" and a sparring partner's id. The focus holds for training.focus_weeks
## weeks, the desk paying for Jory. They, and the partner, may refuse.
func _send_to_train(adventurer_id: String, where: String, arg: String) -> Dictionary:
	if not bool(tuning.value("training.enabled")):
		return _refuse("Nobody can be sent for that yet.")
	if where != "yard" and not (where == "magic" and bool(tuning.value("magic.enabled"))):
		return _refuse("Training is in the yard, with %s." % _name("yard_master"))
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.is_offered():
		return _refuse("%s is not free today." % (adventurer.name if adventurer != null else adventurer_id))
	var focus := arg.get_slice("|", 0)
	if where == "magic":
		# Caster training (MAG-6): Hester teaches casters, by the file, and no
		# class focus; a sparring partner belongs in the yard.
		if not Rooms.CASTERS.has(adventurer.adventurer_class):
			return _refuse("%s trains casters. %s is on file as a %s." % [_name("warden"), adventurer.name, adventurer.adventurer_class])
		if focus.begins_with("class:") or arg.contains("|"):
			return _refuse("In the Magic Room they train an attribute or a skill, alone with %s." % _name("warden", "called"))
	var partner_id := arg.get_slice("|", 1) if arg.contains("|") else ""
	var problem := _focus_problem(adventurer, focus)
	if not problem.is_empty():
		return _refuse(problem)
	var partner := find_adventurer(partner_id) if not partner_id.is_empty() else null
	if not partner_id.is_empty() and (partner == null or partner == adventurer or not partner.on_roster or not partner.alive
			or not partner.is_in_town() or partner.place != Adventurer.Place.IN_TOWN or partner.in_bed):
		return _refuse("Spar with someone else in town.")
	if not _stamp("send_to_room"):
		return _refuse(NO_SLOTS)
	var answer := Requests.follows(adventurer, where, "train", rng_seed, calendar.day, tuning, _keeper_id(where))
	if not answer["follows"]:
		var reason := _refusal_reason(adventurer, where)
		_write_event("refused_room", 1, {adventurer.id: "refused", EventLog.CLERK: "was_refused"},
			{"room": where, "purpose": "train", "reason": reason, "words": str(Rooms.NAMES[where]), "title": str(Rooms.NAMES[where])})
		var refused := _refused_room(adventurer, "train in %s" % Rooms.NAMES[where])
		refused["reason"] = reason
		return refused
	var until := calendar.week() + tuning.get_int("training.focus_weeks") - 1
	adventurer.training_focus = {"focus": focus, "until_week": until, "by": "clerk", "room": where}
	adventurer.room_today = where
	if where == "magic" and Bias.is_warlock(adventurer):
		_tell(_post("warden"), "warlock_sent_to_train")
	var out := {"room": where, "focus": focus, "partner": ""}
	if partner != null:
		var partner_answer := Requests.follows(partner, "yard", "spar", rng_seed, calendar.day, tuning, _keeper_id("yard"))
		if partner_answer["follows"]:
			sparring[Chemistry.pair_key(adventurer.id, partner.id)] = {"a": adventurer.id, "b": partner.id, "until_week": until}
			if partner.is_offered():
				partner.room_today = "yard"
			out["partner"] = partner.id
		else:
			out["partner_refused"] = _refused_room(partner, "spar in the yard").get("line", "")
	_log("Sent %s to %s to train at %s%s, with %s, for %s." % [adventurer.name, Rooms.NAMES[where], _focus_words(focus),
		" and spar with %s" % partner.name if str(out["partner"]) != "" else "", _name("warden") if where == "magic" else _name("yard_master"),
		_week_words(tuning.get_int("training.focus_weeks"))])
	return _done(out)


func _week_words(weeks: int) -> String:
	return "a week" if weeks == 1 else "%s weeks" % (NUMBER_WORDS[weeks] if weeks < NUMBER_WORDS.size() else str(weeks))


## Why this cannot be their focus, or "".
func _focus_problem(adventurer: Adventurer, focus: String) -> String:
	var kind := focus.get_slice(":", 0)
	var id := focus.get_slice(":", 1)
	match kind:
		"attribute":
			if Attributes.NAMES.has(id):
				return ""
		"field":
			if FieldSkills.ALL.has(id):
				return ""
		"skill":
			if data.tags.has(id):
				return ""
		"class":
			if not data.classes.has(id):
				return "There is no such class."
			if id != adventurer.adventurer_class:
				return "Retraining is toward the class on file: %s." % adventurer.adventurer_class
			return ""
	return "Train at an attribute, a skill, or the class on file."


## A focus in words: "dexterity", "athletics", "beasts", "fighting as a Barbarian".
func _focus_words(focus: String) -> String:
	var kind := focus.get_slice(":", 0)
	var id := focus.get_slice(":", 1)
	match kind:
		"field":
			return id.replace("_", " ")
		"skill":
			return data.tag_label(id).to_lower()
		"class":
			return "fighting as a %s" % id
	return id


## True if their focus, or a sparring partner, puts them in the yard today:
## a focus still running, and fewer than training.days_for_week days there
## this week.
func _trains_today(adventurer: Adventurer) -> bool:
	if not bool(tuning.value("training.enabled")) or adventurer.yard_days >= tuning.get_int("training.days_for_week"):
		return false
	if not adventurer.training_focus.is_empty() and int(adventurer.training_focus["until_week"]) >= calendar.week():
		return true
	for key: String in sparring:
		var pair: Dictionary = sparring[key]
		if (str(pair["a"]) == adventurer.id or str(pair["b"]) == adventurer.id) and int(pair["until_week"]) >= calendar.week():
			return true
	return false


## The room someone trains in: their focus's, the Magic Room for a caster
## sent to Hester (R7), else the yard.
func _training_room(adventurer: Adventurer) -> String:
	return str(adventurer.training_focus.get("room", "yard")) if not adventurer.training_focus.is_empty() else "yard"


## Each evening: everyone in town who spent the day where they train (the
## yard, or the Magic Room for Hester's casters) counts it, and it tires
## them (TRN-5).
func _count_yard_days() -> void:
	if not bool(tuning.value("training.enabled")):
		return
	for adventurer: Adventurer in adventurers:
		if adventurer.alive and adventurer.is_in_town() and adventurer.place == Adventurer.Place.IN_TOWN \
				and room_of(adventurer) == _training_room(adventurer):
			adventurer.yard_days += 1
			adventurer.fatigue = mini(100, adventurer.fatigue + tuning.get_int("fatigue.per_training_day"))


## At each week's end (TRN-1 to TRN-6): everyone with training.days_for_week
## days in the yard trains their focus once, each on the week's own
## generator; sparring partners who both trained move each other; Jory
## writes his yard log; foci and pairs whose weeks are up end.
func _train_week() -> void:
	if not bool(tuning.value("training.enabled")):
		return
	var week := calendar.week()
	var trained := {}
	for adventurer: Adventurer in adventurers:
		if adventurer.alive and adventurer.is_in_town() and adventurer.yard_days >= tuning.get_int("training.days_for_week"):
			trained[adventurer.id] = _train_one(adventurer, week)
	var keys := sparring.keys()
	keys.sort()
	for key: Variant in keys:
		var pair: Dictionary = sparring[key]
		var a := find_adventurer(str(pair["a"]))
		var b := find_adventurer(str(pair["b"]))
		if trained.has(a.id) and trained.has(b.id) and a.alive and b.alive:
			_spar_week(a, b, trained)
		if int(pair["until_week"]) <= week:
			sparring.erase(key)
	for adventurer_id: String in trained:
		_log_training(find_adventurer(adventurer_id), trained[adventurer_id], week)
	for adventurer: Adventurer in adventurers:
		adventurer.yard_days = 0
		if not adventurer.training_focus.is_empty() and int(adventurer.training_focus["until_week"]) <= week:
			adventurer.training_focus = {}


## One week's training for someone (TRN-2, TRN-3, TRN-5, R5-1, R5-2): their
## focus (the clerk's, or what they enjoy), Jory if someone pays for him,
## and a gain: an attribute by their growth times the factor (the
## instructed one with Jory), a skill by points a week plus Jory's skill
## with them; or, worn out, a strain. Never experience.
## Returns what happened, for the yard log.
func _train_one(adventurer: Adventurer, week: int) -> Dictionary:
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|train:%s:%d" % [rng_seed, adventurer.id, week]).hash()
	var by_clerk := not adventurer.training_focus.is_empty() and str(adventurer.training_focus.get("by", "")) == "clerk"
	var focus := str(adventurer.training_focus["focus"]) if not adventurer.training_focus.is_empty() \
		else _enjoyed_focus(adventurer, picker)
	var room := _training_room(adventurer)
	var teacher := _instructor_for(adventurer, by_clerk, room)
	var out := {"focus": focus, "instructor": str(teacher["id"]), "skill": int(teacher["skill"]), "result": "", "partner": "",
		"room": room}
	# The Magic Room's slower road (MAG-6), at training.magic_factor.
	var slow := tuning.get_float("training.magic_factor") if room == "magic" else 1.0
	if adventurer.fatigue_band(tuning) >= 2 and picker.randi_range(1, 100) <= tuning.get_int("training.strain_percent"):
		var cond_def := data.condition_def(STRAINS[picker.randi_range(0, STRAINS.size() - 1)])
		var cond := adventurer.add_condition(cond_def, Conditions.place_for(cond_def, picker), calendar.day, "training:%d" % week)
		_reveal(cond)
		out["result"] = "strained"
		out["condition"] = Conditions.label(cond).to_lower()
		_write_event("hurt", 2, {adventurer.id: "hurt"}, {"where": "training", "condition": _condition_words(cond),
			"title": "the yard"})
		_exam_to_infirmary(adventurer, cond)
		return out
	var kind := focus.get_slice(":", 0)
	var id := focus.get_slice(":", 1)
	var skill := int(teacher["skill"])
	match kind:
		"attribute":
			var score := int(adventurer.attributes.get(id, tuning.get_int("attributes.baseline")))
			if score >= 20:
				out["result"] = "capped"
			else:
				var factor := tuning.get_float("training.attribute_factor_instructed" if not str(teacher["id"]).is_empty() \
					else "training.attribute_factor")
				var chance := roundi(float(_growth_of(adventurer, id)) * factor * slow)
				out["chance"] = chance
				if picker.randi_range(1, 100) <= chance:
					adventurer.attributes[id] = score + 1
					out["result"] = "up"
				else:
					out["result"] = "same"
		"field", "skill":
			var rating := FieldSkills.rating(adventurer, id) if kind == "field" else int(adventurer.skills.get(id, 0))
			if rating >= 3:
				out["result"] = "capped"
			else:
				var points := int(adventurer.training_progress.get(focus, 0)) \
					+ roundi(float(tuning.get_int("training.skill_points_per_week") + skill) * slow)
				if points >= tuning.get_int("training.skill_points_to_rise"):
					points -= tuning.get_int("training.skill_points_to_rise")
					if kind == "field":
						adventurer.trained_skills[id] = int(adventurer.trained_skills.get(id, 0)) + 1
					else:
						adventurer.skills[id] = rating + 1
					out["result"] = "skill_up"
				else:
					out["result"] = "skill_progress"
				adventurer.training_progress[focus] = points
		"class":
			var weeks := int(adventurer.training_progress.get(focus, 0)) + 1
			adventurer.training_progress[focus] = weeks
			out["weeks"] = weeks
			if weeks >= tuning.get_int("training.retrain_weeks") and adventurer.adventurer_class == id:
				adventurer.class_best = id
				out["result"] = "retrained"
			else:
				out["result"] = "class_progress"
	if room == "magic":
		if str(out["result"]) in ["up", "skill_up"]:
			_tell(_staff(str(teacher["id"])), "trainee_improved")
		var accident := _magic_accident(adventurer, picker, 0, "training:%d" % week)
		if not accident.is_empty():
			out["result"] = "accident_death" if bool(accident["died"]) else "accident"
			out["condition"] = str(accident.get("condition", ""))
	return out


## The growth percent on their sheet for an attribute, or 0.
func _growth_of(adventurer: Adventurer, attribute_name: String) -> int:
	var scores: Variant = adventurer.sheet.get("attributes", {})
	var entry: Variant = (scores as Dictionary).get(attribute_name, {}) if scores is Dictionary else {}
	return int((entry as Dictionary).get("growth", 0)) if entry is Dictionary else 0


## What someone trains, left to themselves (TRN-2): usually their best
## attribute short of 20, now and then their best field skill short of 3.
func _enjoyed_focus(adventurer: Adventurer, picker: RandomNumberGenerator) -> String:
	if picker.randi_range(1, 100) <= tuning.get_int("training.enjoy_skill_percent"):
		var best_skill := ""
		for skill_name: String in FieldSkills.ALL:
			var rating := FieldSkills.rating(adventurer, skill_name)
			if rating < 3 and (best_skill.is_empty() or rating > FieldSkills.rating(adventurer, best_skill)):
				best_skill = skill_name
		if not best_skill.is_empty():
			return "field:%s" % best_skill
	var best := ""
	for attribute_name: String in Attributes.NAMES:
		var score := adventurer.attribute(attribute_name, tuning)
		if int(adventurer.attributes.get(attribute_name, 0)) < 20 and (best.is_empty() or score > adventurer.attribute(best, tuning)):
			best = attribute_name
	return "attribute:%s" % (best if not best.is_empty() else "constitution")


## Jory, if someone pays for him this week (TRN-3): the desk, when the clerk
## set the focus; otherwise their own coin, if they have it and the
## ambition to spend it. His skill goes by the class on file: martial at
## training_martial, anyone else at training_other.
## {"id": staff id or "", "skill": 0 to 3, "paid_by": "desk", their id, or ""}.
func _instructor_for(adventurer: Adventurer, by_clerk: bool, room: String = "yard") -> Dictionary:
	var yard_master := _post("yard_master" if room != "magic" else "warden")
	var none := {"id": "", "skill": 0, "paid_by": ""}
	if yard_master == null:
		return none
	# borrowed_power: Hester trains a warlock only on a stamped request.
	if room == "magic" and Bias.has_for(yard_master, "borrowed_power", adventurer) and Bias.is_warlock(adventurer) and not by_clerk:
		return none
	var cost := tuning.get_int("training.instructor_cost")
	var paid_by := ""
	if by_clerk:
		if money.can_afford(cost):
			money.spend(cost)
			_current_week().spending += cost
			paid_by = "desk"
	elif adventurer.coin >= cost and adventurer.temperament("ambition", tuning) >= tuning.get_int("training.pay_ambition_at"):
		adventurer.coin -= cost
		paid_by = adventurer.id
	if paid_by.is_empty():
		return none
	var skill := yard_master.skill("training_martial" if Bias.is_martial(adventurer, yard_master) else "training_other")
	if room == "magic":
		skill = yard_master.skill("training_wizards" if adventurer.adventurer_class == "Wizard" else "training_other_casters")
		if Bias.has_for(yard_master, "borrowed_power", adventurer) and Bias.is_warlock(adventurer):
			skill = 1
	return {"id": yard_master.id, "skill": clampi(skill, 0, 3), "paid_by": paid_by}


## A week of sparring (TRN-6): each moves the other's liking, up for a
## pair suited to each other and down for one that is not, and respect up;
## the week counts toward the time they have spent together, and what they
## are to each other is looked at again (a mentorship, a rivalry).
func _spar_week(a: Adventurer, b: Adventurer, trained: Dictionary) -> void:
	_ensure_relations(a)
	_ensure_relations(b)
	for pair: Array in [[a, b], [b, a]]:
		var from: Adventurer = pair[0]
		var to: Adventurer = pair[1]
		var suited := Relations.compatibility(from, to, tuning) >= tuning.get_int("training.spar_compatible_at")
		var liking := tuning.get_int("training.spar_liking") * (1 if suited else -1)
		relations.change(from, to, {"liking": liking, "respect": tuning.get_int("training.spar_respect")}, tuning)
	var key := Chemistry.pair_key(a.id, b.id)
	spar_weeks[key] = int(spar_weeks.get(key, 0)) + 1
	(trained[a.id] as Dictionary)["partner"] = b.id
	(trained[b.id] as Dictionary)["partner"] = a.id
	_update_kind(a, b)


## Time a pair has spent together, for what they are to each other: quests
## completed together, and weeks sparring.
func _time_together() -> Dictionary:
	if spar_weeks.is_empty():
		return quests_together
	var out := quests_together.duplicate()
	for key: Variant in spar_weeks:
		out[key] = int(out.get(key, 0)) + int(spar_weeks[key])
	return out


## Jory's yard log line for someone's week (TRN-4), in his words, from what
## really happened (CON-1); kept on their file and on the board, and written
## as trained_week.
func _log_training(adventurer: Adventurer, week_out: Dictionary, week: int) -> void:
	var magic := str(week_out.get("room", "yard")) == "magic"
	var words := data.report_lines("yard_log", _post_id("warden") if magic else _post_id("yard_master"))
	var focus := str(week_out["focus"])
	var id := focus.get_slice(":", 1)
	var fill := {"name": HallTalk.short_name(adventurer.name), "focus": _focus_words(focus), "class": id,
		"weeks": int(week_out.get("weeks", 0)), "needed": tuning.get_int("training.retrain_weeks"),
		"condition": str(week_out.get("condition", ""))}
	var key := str(week_out["result"])
	if key == "up":
		key = "%s_up" % id
	elif key == "same":
		key = "attribute_same"
	var line := str(words.get(key, "")).format(fill)
	if str(week_out["instructor"]).is_empty() and not key in ["strained", "accident", "accident_death"]:
		line += str(words.get("alone", ""))
	var partner := find_adventurer(str(week_out.get("partner", "")))
	if partner != null:
		line += str(words.get("sparring", "")).format({"partner": HallTalk.short_name(partner.name)})
	var people := {adventurer.id: "trained"}
	if partner != null:
		people[partner.id] = "sparred"
	_write_event("trained_week", 1, people, {"instructor": str(week_out["instructor"]), "focus": _focus_words(focus),
		"result": str(week_out["result"]), "words": line, "room": "magic" if magic else "yard"})


## The yard log (TRN-4), from the Journal: a line for each week someone
## trained, oldest first: {"week", "day", "id", "name", "line", "room"}. For
## one person if given.
func yard_lines(adventurer_id: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for event: Dictionary in events.of_type("trained_week") if adventurer_id.is_empty() else events.with(adventurer_id, "trained_week"):
		for id: Variant in event["people"]:
			if str(event["people"][id]) != "trained" or (not adventurer_id.is_empty() and str(id) != adventurer_id):
				continue
			var trainee := find_adventurer(str(id))
			out.append({"week": calendar.week_on(int(event["day"])), "day": int(event["day"]), "id": str(id),
				"name": trainee.name if trainee != null else str(id), "line": str(event["facts"].get("words", "")),
				"room": str(event["facts"].get("room", "yard"))})
	return out


## The days someone was booked for an attribute test, from the runs.
func test_days_of(adventurer_id: String) -> Array[int]:
	var out: Array[int] = []
	for run: TestRun in runs:
		if run.kind == "test" and run.candidates.has(adventurer_id):
			out.append(run.day_booked)
	return out


## Exchange id -> the day the clerk last overheard it, from what was overheard.
func heard_exchange_days() -> Dictionary:
	var out := {}
	for key: Variant in overheard:
		var exchange_id := str((overheard[key] as Dictionary).get("exchange_id", ""))
		if not exchange_id.is_empty():
			out[exchange_id] = maxi(int(out.get(exchange_id, 0)), int(overheard[key]["day"]))
	return out


## Whether the clerk asked this person today to make it up with the other.
func mediated_today(adventurer_id: String, other_id: String) -> bool:
	for event: Dictionary in events.with(adventurer_id, "mediated"):
		if int(event["day"]) == calendar.day and str(event["people"].get(adventurer_id, "")) == "asked" \
				and str(event["people"].get(other_id, "")) == "about":
			return true
	return false


## What the screen may show of training: the foci and pairs set, and Jory's
## yard log for the latest week, a line per trainee (R5.3).
func training_view() -> Dictionary:
	var latest := 0
	var yard_log := yard_lines()
	for entry: Dictionary in yard_log:
		if str(entry.get("room", "yard")) == "yard":
			latest = maxi(latest, int(entry["week"]))
	var lines: Array[Dictionary] = []
	for entry: Dictionary in yard_log:
		if int(entry["week"]) == latest and str(entry.get("room", "yard")) == "yard":
			lines.append({"id": entry["id"], "name": entry["name"], "line": entry["line"]})
	var trainees: Array[Dictionary] = []
	for adventurer: Adventurer in adventurers:
		if not adventurer.training_focus.is_empty():
			trainees.append({"id": adventurer.id, "name": adventurer.name, "focus": _focus_words(str(adventurer.training_focus["focus"])),
				"until_week": int(adventurer.training_focus["until_week"]), "yard_days": adventurer.yard_days})
	var spars: Array[Dictionary] = []
	for key: Variant in sparring:
		var pair: Dictionary = sparring[key]
		spars.append({"a": pair["a"], "b": pair["b"], "until_week": pair["until_week"]})
	return {"enabled": bool(tuning.value("training.enabled")), "week": latest, "log": lines, "trainees": trainees,
		"sparring": spars}


## The foci the Send to chit can offer someone (R5.3): every attribute,
## every field and quest skill, and the class on file once the Font has shown
## another: [{"focus", "words", "group"}]. By what the clerk knows only: who
## is already at their best at something is for the yard to report.
func training_options(adventurer_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not bool(tuning.value("training.enabled")):
		return out
	for attribute_name: String in Attributes.NAMES:
		out.append({"focus": "attribute:%s" % attribute_name, "words": attribute_name.capitalize(), "group": "Attribute"})
	for skill_name: String in FieldSkills.ALL:
		out.append({"focus": "field:%s" % skill_name, "words": skill_name.replace("_", " ").capitalize(), "group": "Field skill"})
	for tag: String in data.tags:
		out.append({"focus": "skill:%s" % tag, "words": data.tag_label(tag), "group": "Quest skill"})
	var font_class := str(adventurer.font_found.get("class", ""))
	if not font_class.is_empty() and font_class != adventurer.adventurer_class:
		out.append({"focus": "class:%s" % adventurer.adventurer_class, "words": "Retrain as a %s" % adventurer.adventurer_class,
			"group": "Class"})
	return out


# --- Party drills, the party exam and charters (R6) -----------------------------


## The drills the party exam plays, in order (PTY-6).
const PARTY_EXAM_DRILLS: Array[String] = ["carry", "wrong_map", "long_watch"]
## Incidents that rub the others up the wrong way (PTY-5).
const FRICTION: Array[String] = ["complains", "opens_chest", "splits_greedy", "splits_debt", "sleeps", "follows"]
## Incidents that count for a party, and against it, in the party exam.
const GOOD_MARKS: Array[String] = ["carries", "notices", "trusted", "listens", "leads"]
const BAD_MARKS: Array[String] = ["complains", "sleeps", "opens_chest", "nobody_notices", "startles", "rubs"]

## Chartered parties (PTY-6): {"id", "name", "rank" (a value), "members", "day"}.
var charters: Array[Dictionary] = []
var _next_charter_id: int = 1


## Orders a drill for a party (PTY-1, PTY-2): stamped, a booking in its room
## (the Long Watch's in the Cellar is the Testing Room's), paid by the desk.
## Played in its room with test_move: "hold" for the next beat, "twist" to
## set one off, "call" to stop. Supper is watch_supper, free.
func order_drill(drill_id: String, member_ids: Array) -> Dictionary:
	_record("order_drill", [drill_id, member_ids])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not bool(tuning.value("drills.enabled")):
		return _refuse("Nobody can be sent for that yet.")
	var def := data.drill_def(drill_id)
	if def.is_empty():
		return _refuse("There is no such drill.")
	if drill_id == "supper":
		return _refuse("Supper is watched in the hall, for nothing.")
	var problem := _party_problem(member_ids)
	if not problem.is_empty():
		return _refuse(problem)
	var cost := int((tuning.value("drills.cost") as Dictionary).get(drill_id, 0))
	if not money.can_afford(cost):
		return _refuse("The desk budget cannot cover %s." % def["name"])
	if bookings_left(str(def["room"])) <= 0:
		return _refuse(BOOKED)
	if not _stamp("order_drill"):
		return _refuse(NO_SLOTS)
	money.spend(cost)
	_current_week().spending += cost
	var run := _book_party_run("drill", drill_id, member_ids, str(def["room"]), 1)
	_log("Ordered %s for %s, with %s." % [def["name"], _join_names(_names_of_ids(member_ids)), _name("yard_master")])
	return _done({"run": run_view(run)})


## Why these people cannot drill together now, or "".
func _party_problem(member_ids: Array) -> String:
	if member_ids.size() < 2 or member_ids.size() > tuning.get_int("party.max_size"):
		return "A drill takes two to %d people." % tuning.get_int("party.max_size")
	var seen := {}
	for member_id: Variant in member_ids:
		var adventurer := find_adventurer(str(member_id))
		if adventurer == null or seen.has(str(member_id)):
			return "Name each of them once."
		seen[str(member_id)] = true
		if not adventurer.is_offered() or _open_run_for(adventurer.id) != 0:
			return "%s is not free today." % adventurer.name
	return ""


## Sets up a drill or the party exam, makes everyone busy until it is over,
## and puts them in its room.
func _book_party_run(kind: String, def_id: String, member_ids: Array, room: String, days: int) -> TestRun:
	var run := TestRun.new()
	run.id = _next_run_id
	_next_run_id += 1
	run.kind = kind
	run.def_id = def_id
	run.venue = "guild"
	run.day_booked = calendar.day
	for member_id: Variant in member_ids:
		run.candidates.append(str(member_id))
	run.proctor = _post_id("yard_master")
	run.signer = _post_id("yard_master")
	run.clerk_may_play = kind == "drill"
	run.drill = {"present": run.candidates.duplicate(), "twists": [], "pulled": {}, "incidents": [], "rushed": false}
	run.rng.seed = ("%d|run:%d" % [rng_seed, run.id]).hash()
	runs.append(run)
	_take_booking(room)
	for member_id: String in run.candidates:
		var adventurer := find_adventurer(member_id)
		adventurer.busy_until = maxi(adventurer.busy_until, calendar.day + days)
		adventurer.room_today = room
	return run


func _members_of(ids: Array) -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	for id: Variant in ids:
		var adventurer := find_adventurer(str(id))
		if adventurer != null:
			out.append(adventurer)
	return out


## A move in a drill (PTY-3). Free.
##   "hold":  the next beat (or "Begin").
##   "twist": arg is a twist's id: set it off now.
##   "call":  stop here; the report is written from what has been seen.
func _drill_move(run: TestRun, move: String, arg: String) -> Dictionary:
	if run.kind == "party_exam":
		return _refuse("%s and %s judge the party exam. Their report will come to the desk." % [_name("yard_master"),
			_name("examiner")])
	match move:
		"hold":
			_drill_beat(run)
		"twist":
			var problem := _twist_problem(run, arg)
			if not problem.is_empty():
				return _refuse(problem)
			_drill_twist(run, arg, "clerk")
		"call":
			_finish_drill(run, "clerk")
		_:
			return _refuse("That is not a move in this drill.")
	var out := {"run": run_view(run)}
	if not run.is_open():
		out["report"] = run.report.duplicate(true)
	return _done(out)


func _twist_problem(run: TestRun, twist_id: String) -> String:
	if not data.drill_twists.has(twist_id):
		return "There is no such twist."
	if (run.drill["twists"] as Array).has(twist_id):
		return "That has been done already."
	if run.state == "booked":
		return "Begin the drill first."
	if twist_id in ["lose_leader", "pull_healer"] and (run.drill["present"] as Array).size() <= 1:
		return "There would be nobody left."
	return ""


## One beat of a drill: Jory's twist if it is his beat and the clerk has set
## none, then what the beat reads, said by Jory; the report after the last.
func _drill_beat(run: TestRun) -> void:
	run.state = "running"
	var def := data.drill_def(run.def_id)
	var beats: Array = def["beats"]
	if run.step >= beats.size():
		_finish_drill(run, _post_id("yard_master"))
		return
	var staff_twist: Dictionary = def.get("staff_twist", {})
	if not staff_twist.is_empty() and int(staff_twist["beat"]) == run.step and (run.drill["twists"] as Array).is_empty():
		_drill_twist(run, str(staff_twist["twist"]), _post_id("yard_master"))
	var beat: Dictionary = beats[run.step]
	var said := PackedStringArray()
	for read: Variant in beat["reads"]:
		for incident: Dictionary in _read(run, str(read)):
			incident["beat"] = str(beat["id"])
			(run.drill["incidents"] as Array).append(incident)
			said.append(str(incident["words"]))
	run.log.append({"part": str(def["name"]), "round": run.step + 1, "label": str(beat["label"]), "beat": str(beat["id"]),
		"incidents": Array(said)})
	var yard_master := _post("yard_master")
	run.log.append({"speaker": _name("yard_master"),
		"line": " ".join(said) if not said.is_empty() else "Nothing worth writing down."})
	run.step += 1
	if run.step >= beats.size():
		_finish_drill(run, _post_id("yard_master"))


## What one read finds among those still in the drill: incidents
## {"kind", "a", "b", "words"}.
func _read(run: TestRun, read: String) -> Array[Dictionary]:
	var present := _members_of(run.drill["present"])
	var words: Dictionary = data.drills_meta.get("words", {})
	var out: Array[Dictionary] = []
	var say := func(kind: String, a: Adventurer, b: Adventurer = null, key: String = "") -> void:
		out.append({"kind": kind, "a": a.id if a != null else "", "b": b.id if b != null else "",
			"words": str(words.get(key if not key.is_empty() else kind, "")).format({
				"a": HallTalk.short_name(a.name) if a != null else "", "b": HallTalk.short_name(b.name) if b != null else ""})})
	match read:
		"carries":
			var both := Drills.carriers(present, tuning)
			if both.size() >= 2:
				say.call("carries", both[0], both[1])
			elif both.size() == 1:
				say.call("carries", both[0], null, "carries_one")
		"complains":
			var who := Drills.complainer(present, tuning)
			if who != null:
				say.call("complains", who)
		"pace":
			var who := Drills.pace_setter(present, tuning)
			if who != null:
				say.call("pace", who)
		"leads":
			var who := Drills.leader(present, tuning)
			if who != null:
				say.call("leads", who)
		"trusted":
			var who := Drills.trusted(present)
			if who != null:
				say.call("trusted", who)
		"sleeps":
			var who := Drills.sleeper(present, tuning)
			if who != null:
				say.call("sleeps", who)
		"startles":
			var who := Drills.startler(present, tuning)
			if who != null:
				say.call("startles", who)
		"notices":
			var who := Drills.noticer(present, tuning)
			if who != null:
				say.call("notices", who)
			else:
				out.append({"kind": "nobody_notices", "a": "", "b": "", "words": str(words.get("nobody_notices", ""))})
		"follows":
			var spotted: Adventurer = null
			for incident: Dictionary in run.drill["incidents"]:
				if str(incident["kind"]) == "notices":
					spotted = find_adventurer(str(incident["a"]))
			for who: Adventurer in Drills.followers(present, spotted, tuning):
				say.call("follows", who)
		"opens_chest":
			var who := Drills.chest_opener(present, tuning)
			if who != null:
				say.call("opens_chest", who)
		"listens":
			var who := Drills.listened_to(present, tuning)
			if who != null:
				say.call("listens", who)
		"splits":
			var purse := int(data.drill_def(run.def_id).get("purse", 0))
			var shared := Drills.split(present, purse, tuning)
			for member_id: Variant in shared["shares"]:
				find_adventurer(str(member_id)).coin += int(shared["shares"][member_id])
			if str(shared["kind"]) == "even":
				out.append({"kind": "splits_even", "a": "", "b": "", "words": str(words.get("splits_even", ""))})
			else:
				say.call("splits_%s" % shared["kind"], find_adventurer(str(shared["who"])))
		"sits_with":
			var seats := Drills.seating(present)
			var best := {}
			for pair: Array in seats:
				best[(pair[0] as Adventurer).id] = pair[1]
			var told := {}
			for pair: Array in seats:
				var a: Adventurer = pair[0]
				var b: Adventurer = pair[1]
				if told.has(a.id):
					continue
				if b == null:
					say.call("eats_alone", a)
				elif best.get(b.id) == a:
					say.call("sits_with", a, b, "sits_together")
					told[b.id] = true
				else:
					say.call("sits_with", a, b)
		"talks":
			var loud := Drills.talker(present, tuning)
			var quiet := Drills.quietest(present, tuning)
			if loud != null and quiet != null and loud != quiet:
				say.call("talks", loud, quiet)
	return out


## Sets off a twist (PTY-3): by the clerk, or by Jory at his beat.
func _drill_twist(run: TestRun, twist_id: String, by: String) -> void:
	run.state = "running"
	(run.drill["twists"] as Array).append(twist_id)
	var present := _members_of(run.drill["present"])
	var words: Dictionary = data.drills_meta.get("words", {})
	var short := func(a: Adventurer) -> String: return HallTalk.short_name(a.name) if a != null else ""
	var text := ""
	var kind := "twist_%s" % twist_id
	var a: Adventurer = null
	var b: Adventurer = null
	match twist_id:
		"lose_leader", "pull_healer":
			a = Drills.leader(present, tuning) if twist_id == "lose_leader" else Drills.healer(present)
			if a == null:
				a = Drills._top(present, func(x: Adventurer) -> int: return Drills.lead_score(x, tuning))
			(run.drill["present"] as Array).erase(a.id)
			(run.drill["pulled"] as Dictionary)["leader" if twist_id == "lose_leader" else "healer"] = a.id
			if twist_id == "lose_leader":
				b = Drills.leader(_members_of(run.drill["present"]), tuning)
				if b == null:
					kind = "twist_lose_leader_none"
		"add_stranger":
			a = Drills.welcomer(present, tuning)
			b = Drills.distruster(present, tuning)
		"rush_it":
			run.drill["rushed"] = true
			a = Drills.cracker(present, tuning)
			if a == null:
				kind = "twist_rush_it_none"
		"lights_out":
			a = Drills.keeper(present, tuning)
			b = Drills.startler(present, tuning)
			if b == null or b == a:
				b = Drills._top(present, func(x: Adventurer) -> int: return -x.temperament("courage", tuning))
	text = str(words.get(kind, "")).format({"a": short.call(a), "b": short.call(b)})
	(run.drill["incidents"] as Array).append({"kind": kind, "a": a.id if a != null else "", "b": b.id if b != null else "",
		"words": text, "beat": "twist"})
	var speaker := "You" if by == "clerk" else (_staff(by).short_name if _staff(by) != null else by)
	run.log.append({"speaker": speaker, "line": str((data.drill_twists[twist_id] as Dictionary)["text"])})
	var yard_master := _post("yard_master")
	run.log.append({"speaker": _name("yard_master"), "line": text, "twist": twist_id})


## Ends a drill: the report under its headings (PTY-4), harm (never a
## death, PTY-7), what it does to the people in it (PTY-5), the event, and
## the paper on the desk the next morning.
func _finish_drill(run: TestRun, by: String) -> void:
	if not run.is_open():
		return
	if by == "clerk":
		run.log.append({"speaker": "You", "line": "That will do. Thank you."})
	run.called_by = by
	run.state = "done"
	var def := data.drill_def(run.def_id)
	var everyone := _members_of(run.candidates)
	_drill_harm(run, def)
	var report := _drill_report(run, everyone, run.drill["incidents"], _post("yard_master"), str(def["name"]))
	run.result = {"headings": report["headings"], "verdict_rank": report["verdict_rank"]}
	_drill_changes(run, everyone)
	if run.def_id == "wrong_map":
		for adventurer: Adventurer in everyone:
			adventurer.map_drilled_day = calendar.day
	run.report = report["paper"]
	run.report_day = calendar.day + 1
	var people := {}
	for adventurer: Adventurer in everyone:
		people[adventurer.id] = "drilled"
		adventurer.reports.push_front(run.report)
	_write_event("drill_run", 1, people, {"drill": str(def["name"]), "headings": (report["headings"] as Dictionary).duplicate(),
		"title": str(def["name"])})
	_log("%s drilled %s." % [_join_names(_names_of_ids(run.candidates)), def["name"]])


## Harm in a drill (PTY-7): on its chance (more when rushed), the one whose
## pace sets the march takes a condition from the drill's list. Never worse.
func _drill_harm(run: TestRun, def: Dictionary) -> void:
	var harm: Array = def.get("harm", [])
	if harm.is_empty():
		return
	var chance := tuning.get_int("drills.rush_harm_percent" if bool(run.drill.get("rushed", false)) else "drills.harm_percent")
	if run.rng.randi_range(1, 100) > chance:
		return
	var who := Drills.pace_setter(_members_of(run.drill["present"]), tuning)
	if who == null:
		return
	var cond_def := data.condition_def(str(harm[run.rng.randi_range(0, harm.size() - 1)]))
	var cond := who.add_condition(cond_def, Conditions.place_for(cond_def, run.rng), calendar.day, "drill:%d" % run.id)
	_reveal(cond)
	run.worst_harm = 1
	run.harm_uids.append(int(cond["uid"]))
	var words: Dictionary = data.drills_meta.get("words", {})
	(run.drill["incidents"] as Array).append({"kind": "hurt", "a": who.id, "b": "", "beat": "end",
		"words": str(words.get("hurt", "")).format({"a": HallTalk.short_name(who.name), "b": _condition_words(cond)})})
	_write_event("hurt", 2, {who.id: "hurt"}, {"where": "drill", "condition": _condition_words(cond), "title": str(def["name"])})
	_exam_to_infirmary(who, cond)


## The report on a drill, in words only, under its fixed headings (PTY-4):
## {"headings": {heading: words}, "verdict_rank", "paper"}.
func _drill_report(run: TestRun, everyone: Array[Adventurer], incidents: Array, judge: Staff, title: String) -> Dictionary:
	var words: Dictionary = data.drills_meta.get("report", {})
	var present := _members_of(run.drill["present"])
	var short := func(id: String) -> String:
		var who := find_adventurer(id)
		return HallTalk.short_name(who.name) if who != null else ""
	var first := func(kind: String) -> Dictionary:
		for incident: Dictionary in incidents:
			if str(incident["kind"]) == kind:
				return incident
		return {}
	var headings := {}
	# Who leads, in practice, against who they say leads.
	var practice := find_adventurer(str(first.call("leads").get("a", "")))
	if practice == null:
		practice = Drills.leader(everyone, tuning)
	var said := Drills.said_leader(everyone)
	if practice == null:
		headings["Who leads"] = str(words["leads_none"])
	elif said == practice:
		headings["Who leads"] = str(words["leads_same"]).format({"a": short.call(practice.id)})
	else:
		headings["Who leads"] = str(words["leads_differ"]).format({"a": short.call(practice.id), "b": short.call(said.id)})
	var heard := find_adventurer(str(first.call("listens").get("a", "")))
	if heard == null:
		heard = Drills.listened_to(everyone, tuning)
	headings["Who they listen to"] = str(words["listens"]).format({"a": short.call(heard.id)}) if heard != null \
		else str(words["listens_none"])
	var pair := Drills.rub(everyone, tuning)
	if pair.is_empty():
		# No pair dislike each other yet: where it rubs is whoever caused
		# friction, and whoever likes them least for it.
		for incident: Dictionary in incidents:
			var culprit := find_adventurer(str(incident["a"]))
			if not FRICTION.has(str(incident["kind"])) or culprit == null:
				continue
			var others := everyone.filter(func(x: Adventurer) -> bool: return x != culprit)
			var other: Adventurer = Drills._top(others, func(x: Adventurer) -> int:
				return -int((x.relations.get(culprit.id, {}) as Dictionary).get("liking", 0)))
			if other != null:
				pair = [culprit, other]
				break
	if pair.is_empty():
		headings["Where it rubs"] = str(words["rubs_none"])
	else:
		var because := ""
		for incident: Dictionary in incidents:
			if FRICTION.has(str(incident["kind"])) and (str(incident["a"]) == (pair[0] as Adventurer).id or str(incident["a"]) == (pair[1] as Adventurer).id):
				because = str(incident["words"])
		headings["Where it rubs"] = str(words["rubs"]).format({"a": short.call((pair[0] as Adventurer).id),
			"b": short.call((pair[1] as Adventurer).id), "incident": because}).strip_edges()
	headings["What is missing"] = _missing(run, everyone, incidents, words, short)
	var pace := find_adventurer(str(first.call("pace").get("a", "")))
	if pace == null:
		pace = Drills.pace_setter(present if not present.is_empty() else everyone, tuning)
	headings["Pace"] = str(words["pace"]).format({"a": short.call(pace.id)}) if pace != null else ""
	var judged := Drills.verdict(everyone, incidents, judge, practice, tuning, data.ranks.size())
	var rank := int(judged["rank"])
	if rank <= 0:
		headings["Verdict"] = str(words["verdict_none"])
	else:
		headings["Verdict"] = str(words["verdict_fighter" if bool(judged["fighter"]) else "verdict"]).format(
			{"rank": data.rank_letter(rank)})
	var lines: Array[String] = []
	var yard_master := _post("yard_master")
	lines.append(yard_master.line("report") if yard_master != null else "")
	for heading: String in data.drills_meta.get("headings", []):
		lines.append("%s: %s" % [heading, headings.get(heading, "")])
	for incident: Dictionary in incidents:
		if str(incident["kind"]) == "hurt":
			lines.append(str(incident["words"]))
	lines.append(yard_master.line("signature") if yard_master != null else "")
	var names: Array[String] = []
	for full: String in _names_of_ids(run.candidates):
		names.append(HallTalk.short_name(full))
	return {"headings": headings, "verdict_rank": rank, "fighter": bool(judged["fighter"]),
		"paper": {"day": calendar.day, "kind": "drill", "by": _name("yard_master"),
			"title": "%s: %s" % [title, _join_names(names)],
			"lines": lines.filter(func(text: String) -> bool: return not text.is_empty()), "headings": headings.duplicate(),
			"run": run.id}}


## What is missing (PTY-4): first what a twist took away, then what the
## party never had.
func _missing(run: TestRun, everyone: Array[Adventurer], incidents: Array, words: Dictionary, short: Callable) -> String:
	var pulled: Dictionary = run.drill["pulled"]
	var kinds := incidents.map(func(incident: Dictionary) -> String: return str(incident["kind"]))
	for role: String in ["leader", "healer"]:
		if not pulled.has(role):
			continue
		var who := find_adventurer(str(pulled[role]))
		if run.def_id == "wrong_map" and Drills.noticer(everyone, tuning) == who:
			return str(words["missing_map"]).format({"a": short.call(who.id)})
		if role == "healer":
			return str(words["missing_healer"]).format({"a": short.call(who.id)})
		if kinds.has("twist_lose_leader_none"):
			return str(words["missing_leader"]).format({"a": short.call(who.id)})
	if kinds.has("nobody_notices"):
		return str(words["missing_noticer"])
	if not everyone.any(func(a: Adventurer) -> bool: return FieldSkills.rating(a, "medicine") >= 2):
		return str(words["missing_medic"])
	if not everyone.any(func(a: Adventurer) -> bool: return a.attribute("strength", tuning) >= 12):
		return str(words["missing_strength"])
	return str(words["missing_none"])


## What a drill does to the people in it (PTY-5): carrying together warms
## both; friction cools everyone else toward whoever caused it; then what
## each pair is to each other is looked at again (a grudge may start).
func _drill_changes(run: TestRun, everyone: Array[Adventurer]) -> void:
	for adventurer: Adventurer in everyone:
		_ensure_relations(adventurer)
	for incident: Dictionary in run.drill["incidents"]:
		var a := find_adventurer(str(incident["a"]))
		var b := find_adventurer(str(incident["b"]))
		if str(incident["kind"]) == "carries" and a != null and b != null:
			var warm := {"liking": tuning.get_int("drills.carry_liking"), "respect": tuning.get_int("drills.carry_respect")}
			relations.change(a, b, warm, tuning)
			relations.change(b, a, warm, tuning)
		elif FRICTION.has(str(incident["kind"])) and a != null:
			for other: Adventurer in everyone:
				if other != a:
					relations.change(other, a, {"liking": tuning.get_int("drills.friction_liking")}, tuning)
	for i: int in range(everyone.size()):
		for j: int in range(i + 1, everyone.size()):
			_update_kind(everyone[i], everyone[j])


## A drill left open at the end of the day is played out by Jory (D10).
func _play_out_drill(run: TestRun) -> void:
	var guard := 0
	while run.is_open() and guard < 20:
		guard += 1
		_drill_beat(run)


## Watches a party at supper in the hall (PTY-2, WAT-1): free, and not
## stamped. Who sits with whom and who talks to whom, written up as a drill
## and said in bubbles. Returns {"report", "lines": [{"speaker", "name", "text"}]}.
func watch_supper(member_ids: Array) -> Dictionary:
	_record("watch_supper", [member_ids])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not bool(tuning.value("drills.enabled")):
		return _refuse("Nobody can be watched like that yet.")
	if member_ids.size() < 2:
		return _refuse("Supper takes two or more.")
	var members := _members_of(member_ids)
	for adventurer: Adventurer in members:
		if not adventurer.is_in_town() or adventurer.place != Adventurer.Place.IN_TOWN or room_of(adventurer) != "hall":
			return _refuse("%s is not at supper in the hall." % adventurer.name)
	if members.size() != member_ids.size():
		return _refuse("Name everyone at the table.")
	var run := TestRun.new()
	run.id = 0
	run.kind = "drill"
	run.def_id = "supper"
	for adventurer: Adventurer in members:
		run.candidates.append(adventurer.id)
		_ensure_relations(adventurer)
	run.drill = {"present": run.candidates.duplicate(), "twists": [], "pulled": {}, "incidents": [], "rushed": false}
	var supper_words: Dictionary = data.drills_meta.get("words", {})
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|supper:%d:%s" % [rng_seed, calendar.day, ",".join(PackedStringArray(run.candidates))]).hash()
	var incidents: Array[Dictionary] = []
	for read: String in ["sits_with", "talks"]:
		incidents.append_array(_read(run, read))
	var said := PackedStringArray(incidents.map(func(incident: Dictionary) -> String: return str(incident["words"])))
	var seats := PackedStringArray()
	var talk := PackedStringArray()
	for incident: Dictionary in incidents:
		(talk if str(incident["kind"]) == "talks" else seats).append(str(incident["words"]))
	var report := {"day": calendar.day, "kind": "supper", "by": "You", "title": "Supper: %s" % _join_names(_names_of_ids(run.candidates)),
		"lines": Array(said), "headings": {"Who sits with whom": " ".join(seats),
			"Who talks to whom": " ".join(talk) if not talk.is_empty() else "Nobody said much."}}
	var lines: Array[Dictionary] = []
	var pool: Array = data.drills_meta.get("supper_lines", [])
	var loud := Drills.talker(members, tuning)
	for adventurer: Adventurer in [loud] + members.filter(func(a: Adventurer) -> bool: return a != loud):
		if pool.is_empty() or (adventurer != loud and adventurer.temperament("sociability", tuning) < 40):
			continue
		lines.append({"speaker": adventurer.id, "name": adventurer.name, "text": str(pool[picker.randi_range(0, pool.size() - 1)])})
	var people := {}
	for adventurer: Adventurer in members:
		people[adventurer.id] = "drilled"
	_write_event("drill_run", 1, people, {"drill": "Supper", "headings": (report["headings"] as Dictionary).duplicate(),
		"title": "supper"})
	return _done({"report": report, "lines": lines})


## Orders the party exam (PTY-6): stamped, the Carry, the Wrong Map and the
## Long Watch over two days, judged by Jory Brask and Hugh Tallis, for
## drills.party_exam_cost. They are busy both days; the result comes the
## morning after. A pass charters them.
func order_party_exam(member_ids: Array) -> Dictionary:
	_record("order_party_exam", [member_ids])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not bool(tuning.value("drills.enabled")):
		return _refuse("Nobody can be sent for that yet.")
	var problem := _party_problem(member_ids)
	if not problem.is_empty():
		return _refuse(problem)
	for charter: Dictionary in charters:
		if member_ids.all(func(id: Variant) -> bool: return (charter["members"] as Array).has(str(id))) \
				and (charter["members"] as Array).size() == member_ids.size():
			return _refuse("They are chartered already, as %s." % charter["name"])
	var cost := tuning.get_int("drills.party_exam_cost")
	if not money.can_afford(cost):
		return _refuse("The desk budget cannot cover the party exam.")
	if bookings_left("yard") <= 0:
		return _refuse(BOOKED)
	if not _stamp("order_party_exam"):
		return _refuse(NO_SLOTS)
	money.spend(cost)
	_current_week().spending += cost
	var run := _book_party_run("party_exam", "party_exam", member_ids, "yard", 2)
	run.signer = _post_id("examiner")
	_log("Ordered the party exam for %s, judged by %s and %s." % [_join_names(_names_of_ids(member_ids)), _name("yard_master"),
		_name("examiner")])
	return _done({"run": run_view(run)})


## The party exam, played out at the end of its second day: three drills,
## each with Jory's twist, marked for what counts for a party and against
## it. A pass at drills.party_exam_pass_marks charters them at the lower of
## Jory's verdict and Hugh's, who has no time for a fighter's lean.
func _play_party_exam(run: TestRun) -> void:
	run.state = "running"
	var everyone := _members_of(run.candidates)
	var all_incidents: Array[Dictionary] = []
	for drill_id: String in PARTY_EXAM_DRILLS:
		var def := data.drill_def(drill_id)
		run.drill["present"] = run.candidates.duplicate()
		run.drill["pulled"] = {}
		run.drill["twists"] = []
		run.drill["incidents"] = []
		var saved_def := run.def_id
		run.def_id = drill_id
		for i: int in range((def["beats"] as Array).size()):
			run.step = i
			var staff_twist: Dictionary = def.get("staff_twist", {})
			if not staff_twist.is_empty() and int(staff_twist["beat"]) == i:
				_drill_twist(run, str(staff_twist["twist"]), _post_id("yard_master"))
			for read: Variant in (def["beats"] as Array)[i]["reads"]:
				for incident: Dictionary in _read(run, str(read)):
					incident["beat"] = "%s:%s" % [drill_id, (def["beats"] as Array)[i]["id"]]
					(run.drill["incidents"] as Array).append(incident)
		_drill_harm(run, def)
		all_incidents.append_array(run.drill["incidents"])
		run.def_id = saved_def
	run.drill["incidents"] = all_incidents
	run.drill["present"] = run.candidates.duplicate()
	var marks := 0
	for incident: Dictionary in all_incidents:
		if GOOD_MARKS.has(str(incident["kind"])):
			marks += 1
		elif BAD_MARKS.has(str(incident["kind"])):
			marks -= 1
	if not Drills.rub(everyone, tuning).is_empty():
		marks -= 1
	var master_report := _drill_report(run, everyone, all_incidents, _post("yard_master"), "The party exam")
	var judge_rank := int(Drills.verdict(everyone, all_incidents, _post("examiner"),
		Drills.leader(everyone, tuning), tuning, data.ranks.size())["rank"])
	var rank := mini(int(master_report["verdict_rank"]), judge_rank)
	var passed := marks >= tuning.get_int("drills.party_exam_pass_marks") and rank > 0
	run.state = "done"
	run.called_by = _post_id("yard_master")
	run.result = {"headings": master_report["headings"], "marks": marks, "passed": passed, "rank": rank}
	_drill_changes(run, everyone)
	for adventurer: Adventurer in everyone:
		adventurer.map_drilled_day = calendar.day
	var paper: Dictionary = master_report["paper"]
	var lines: Array = (paper["lines"] as Array).duplicate()
	var judge := _post("examiner")
	lines.insert(lines.size() - 1, "Passed, at %s. Chartered." % data.rank_letter(rank) if passed else "Not passed. They may sit it again.")
	if judge != null:
		lines.append(judge.line("signature"))
	paper["lines"] = lines
	run.report = paper
	run.report_day = calendar.day + 1
	var people := {}
	for adventurer: Adventurer in everyone:
		people[adventurer.id] = "drilled"
		adventurer.reports.push_front(run.report)
	_write_event("drill_run", 1, people, {"drill": "The party exam", "headings": (master_report["headings"] as Dictionary).duplicate(),
		"title": "the party exam"})
	if passed:
		_charter(run, everyone, rank)
	_log("%s %s the party exam." % [_join_names(_names_of_ids(run.candidates)), "passed" if passed else "did not pass"])


## Charters a party that passed (PTY-6, R6-2): a name from the list, on the
## run's own generator, and a notice for the board's corner.
func _charter(run: TestRun, everyone: Array[Adventurer], rank: int) -> void:
	var taken := charters.map(func(charter: Dictionary) -> String: return str(charter["name"]))
	var free := data.charter_names.filter(func(name: String) -> bool: return not taken.has(name))
	var name := str(free[run.rng.randi_range(0, free.size() - 1)]) if not free.is_empty() else "Company %d" % _next_charter_id
	var charter := {"id": _next_charter_id, "name": name, "rank": rank, "members": run.candidates.duplicate(), "day": calendar.day}
	_next_charter_id += 1
	charters.append(charter)
	run.result["charter"] = name
	var people := {}
	for adventurer: Adventurer in everyone:
		people[adventurer.id] = "chartered"
	_write_event("chartered", 3, people, {"name": name, "rank": data.rank_letter(rank), "title": name})
	notices.append({"type": "chartered", "charter_id": int(charter["id"]), "name": name, "rank": data.rank_letter(rank),
		"members": _names_of_ids(run.candidates)})


## What the screen may show of the chartered parties: name, rank, members,
## and whether all of them could be called over today.
func charters_view() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for charter: Dictionary in charters:
		var members: Array[Dictionary] = []
		var all_free := true
		for member_id: String in charter["members"]:
			var adventurer := find_adventurer(member_id)
			members.append({"id": member_id, "name": adventurer.name, "available": adventurer.is_offered()})
			all_free = all_free and adventurer.is_offered()
		out.append({"id": int(charter["id"]), "name": str(charter["name"]), "rank": data.rank_letter(int(charter["rank"])),
			"members": members, "all_free": all_free})
	return out


## The morale a dispatch of these people would cost, by charter (R6-1):
## [{"charter", "morale", "called": [ids], "left": [ids]}] for each charter
## they split, unless those left out are hurt or dead. As the clerk knows
## it, for the dispatch form: someone dead whom nobody has reported still
## counts as left out. by_truth is for the rule itself.
func charter_split_cost(member_ids: Array, by_truth: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for charter: Dictionary in charters:
		var called: Array[String] = []
		var left: Array[String] = []
		for member_id: String in charter["members"]:
			if member_ids.has(member_id):
				called.append(member_id)
			else:
				left.append(member_id)
		if called.is_empty() or left.is_empty():
			continue
		var excused := left.all(func(id: String) -> bool:
			var adventurer := find_adventurer(id)
			return (adventurer == null or not (adventurer.alive if by_truth else adventurer.on_roster)
				or adventurer.known_condition() != Adventurer.Condition.HEALTHY
				or adventurer.in_bed))
		if excused:
			continue
		out.append({"charter": str(charter["name"]), "morale": tuning.get_int("charters.split_morale"), "called": called, "left": left})
	return out


## Sending part of a chartered party costs those sent morale (R6-1).
func _split_charters(member_ids: Array) -> void:
	for split: Dictionary in charter_split_cost(member_ids, true):
		for member_id: String in split["called"]:
			var adventurer := find_adventurer(member_id)
			adventurer.morale = clampi(adventurer.morale + int(split["morale"]), 0, 100)
		_log("Sent part of %s without the rest." % split["charter"])


## The fit a recent Wrong Map adds on a long job (PTY-5, R6-3): for each
## member who drilled it in the last drills.map_days days, fit.per_drilled_member
## on a quest of drills.long_job_days work days or more.
func _drilled_fit(members: Array[Adventurer], quest: Quest) -> float:
	if quest.work_days < tuning.get_int("drills.long_job_days"):
		return 0.0
	var drilled := 0
	for adventurer: Adventurer in members:
		if adventurer.map_drilled_day > 0 and calendar.day - adventurer.map_drilled_day <= tuning.get_int("drills.map_days"):
			drilled += 1
	return float(drilled) * tuning.get_float("fit.per_drilled_member")


## What the screen may show of a drill or the party exam: the drill, the
## party, the beats as they went (what was seen, in words), the twists that
## may be set off, and the report once it is over.
func _drill_view(run: TestRun) -> Dictionary:
	var def := data.drill_def(run.def_id) if run.kind == "drill" else {"name": "The party exam", "room": "yard",
		"text": "The Carry, the Wrong Map and the Long Watch, over two days.", "beats": []}
	var members: Array[Dictionary] = []
	for member_id: String in run.candidates:
		var adventurer := find_adventurer(member_id)
		members.append({"id": adventurer.id, "name": adventurer.name, "class": adventurer.adventurer_class,
			"condition": adventurer.known_condition_name(), "look": _look_of(adventurer),
			"present": (run.drill.get("present", []) as Array).has(member_id)})
	var moves: Array[Dictionary] = []
	if run.is_open() and run.clerk_may_play:
		moves.append({"id": "hold", "label": "Begin" if run.state == "booked" else "Next", "arg": ""})
		if run.state != "booked":
			for twist_id: String in data.drill_twists:
				if _twist_problem(run, twist_id).is_empty():
					moves.append({"id": "twist", "label": "Twist: %s" % (data.drill_twists[twist_id] as Dictionary)["name"],
						"arg": twist_id})
		moves.append({"id": "call", "label": "Stop here", "arg": ""})
	var beats: Array = def.get("beats", [])
	var out := {
		"id": run.id,
		"kind": run.kind,
		"exam": str(def["name"]),
		"attribute": "a drill" if run.kind == "drill" else "judged by %s and %s" % [_name("yard_master"), _name("examiner")],
		"rank": "",
		"text": str(def.get("text", "")),
		"venue": run.venue,
		"room": str(def["room"]),
		"candidate": members[0] if not members.is_empty() else {},
		"members": members,
		"proctor": _name("yard_master"),
		"clerk_may_play": run.clerk_may_play,
		"state": run.state,
		"position": "Not begun" if run.state == "booked" else ("Beat %d of %d" % [mini(run.step + 1, beats.size()), beats.size()]
			if run.is_open() and not beats.is_empty() else ""),
		"log": run.log.duplicate(true),
		"moves": moves,
		"advice": "",
		"asked_to_stop": false,
	}
	if not run.is_open() and not run.result.is_empty():
		out["result"] = {"words": "Report written" if run.kind == "drill" else ("Chartered" if bool(run.result.get("passed", false))
			else "Not passed"), "passed": bool(run.result.get("passed", false)), "called": false, "died": false, "band": "",
			"headings": (run.result["headings"] as Dictionary).duplicate()}
		out["report"] = run.report.duplicate(true)
	return out


## The drills the Send to chit can order (R6.4): each drill but supper, and
## the party exam: [{"id", "name", "room_words", "cost", "text"}]. Empty
## while drills are off.
func drill_options() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not bool(tuning.value("drills.enabled")):
		return out
	for drill_id: String in data.drill_order:
		if drill_id == "supper":
			continue
		var def := data.drill_def(drill_id)
		out.append({"id": drill_id, "name": str(def["name"]), "room_words": str(Rooms.NAMES.get(str(def["room"]), def["room"])),
			"cost": int((tuning.value("drills.cost") as Dictionary).get(drill_id, 0)), "text": str(def["text"])})
	out.append({"id": "party_exam", "name": "The party exam", "room_words": "the yard", "cost": tuning.get_int("drills.party_exam_cost"),
		"text": "Three drills over two days, judged by %s and %s. A pass charters them." % [_name("yard_master"),
			_name("examiner")]})
	return out


# --- The Magic Room (R7) ---------------------------------------------------------


## The readings (MAG-1, MAG-2): the Font, the Circle and the Lantern.
const READINGS: Array[String] = ["font", "circle", "lantern"]
const READING_NAMES := {"font": "The Font", "circle": "The Circle", "lantern": "The Lantern"}
## What each reading is, as the chit and the slate say it.
const READING_TEXT := {"font": "A hand in the basin.", "circle": "Cast until spent, while the Warden breaks their concentration.",
	"lantern": "The mirror under the cloth."}
## The source the Font names for each caster class (MAG-1).
const FONT_SOURCES := {"Wizard": "study", "Cleric": "devotion", "Druid": "nature", "Sorcerer": "blood", "Bard": "song",
	"Warlock": "bargain"}

## The wards (MAG-4, MAG-5): "held" or "lapsed", what Hester has left of her
## own purse, the desk's weekly share, and each week's payments, oldest
## first: {"week", "desk", "warden", "held"}.
var ward_state: String = "held"
var warden_purse: int = -1
var ward_share: int = -1
var ward_ledger: Array[Dictionary] = []


## Sends someone for a reading (MAG-1 to MAG-3): stamped, the Magic Room's
## booking, paid by the desk. The Font and the Lantern need their consent,
## by trust and what they keep to themselves (refuses_font on a sheet).
## Played in the room with test_move: "hold" to read (on the Circle, the
## next cast, stopping when the chalk warms); "push" on the Circle, another
## cast regardless; "call" to stop.
func _send_to_reading(adventurer_id: String, where: String, which: String) -> Dictionary:
	if not bool(tuning.value("magic.enabled")):
		return _refuse("Nobody can be sent for that yet.")
	if where != "magic":
		return _refuse("Readings are taken in the Magic Room, by %s." % _name("warden"))
	if _post("warden") == null:
		return _refuse("The Magic Room has no Warden to read anyone.")
	if not READINGS.has(which):
		return _refuse("%s reads the Font, the Circle or the Lantern." % _name("warden", "called"))
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.is_offered():
		return _refuse("%s is not free today." % (adventurer.name if adventurer != null else adventurer_id))
	if _open_run_for(adventurer.id) != 0:
		return _refuse("%s is sitting something already today." % adventurer.name)
	var cost := tuning.get_int("money.%s_cost" % which)
	if not money.can_afford(cost):
		return _refuse("The desk budget cannot cover %s." % READING_NAMES[which])
	if bookings_left("magic") <= 0:
		return _refuse(BOOKED)
	if not _stamp("send_to_room"):
		return _refuse(NO_SLOTS)
	var refused_why := ""
	if not Requests.follows(adventurer, "magic", "reading", rng_seed, calendar.day, tuning, _keeper_id("magic"))["follows"]:
		refused_why = _refusal_reason(adventurer, "magic")
	elif which != "circle":
		refused_why = _consent_problem(adventurer, which)
	if not refused_why.is_empty():
		_write_event("refused_room", 1, {adventurer.id: "refused", EventLog.CLERK: "was_refused"},
			{"room": "magic", "purpose": "reading", "reason": refused_why, "words": "the Magic Room", "title": READING_NAMES[which]})
		var own: Dictionary = adventurer.sheet.get("refuses_font", {}) if adventurer.sheet.get("refuses_font") is Dictionary else {}
		var refused := _refused_room(adventurer, "sit for %s" % READING_NAMES[which])
		if refused_why == "secrets" and not str(own.get("words", "")).is_empty():
			refused["line"] = str(own["words"])
			refused["error"] = "%s won't sit for %s: “%s”" % [adventurer.name, READING_NAMES[which], own["words"]]
		refused["reason"] = refused_why
		return refused
	money.spend(cost)
	_current_week().spending += cost
	var run := _book_party_run("reading", which, [adventurer.id], "magic", 1)
	run.proctor = _post_id("warden")
	run.signer = _post_id("warden")
	run.drill = {}
	_log("Sent %s to %s for %s." % [adventurer.name, _name("warden"), READING_NAMES[which]])
	return _done({"room": "magic", "run": run_view(run)})


## Why they will not sit for the Font or the Lantern (MAG-3), or "": their
## sheet's refuses_font below the trust it names, or little trust in the
## clerk with something they keep to themselves.
func _consent_problem(adventurer: Adventurer, which: String) -> String:
	var own: Variant = adventurer.sheet.get("refuses_font")
	if which == "font" and own is Dictionary and adventurer.trust < int((own as Dictionary).get("unless_trust_at", 101)):
		return "secrets"
	var hiding := adventurer.conditions.any(func(cond: Dictionary) -> bool: return _is_hiding(cond))
	if hiding and adventurer.trust < tuning.get_int("magic.consent_trust_under"):
		return "secrets"
	return ""


## A move in a reading. The Font and the Lantern are read at once; the
## Circle cast by cast.
func _reading_move(run: TestRun, move: String) -> Dictionary:
	match move:
		"hold":
			if run.def_id == "circle":
				_circle_cast(run, false)
			else:
				_finish_reading(run, _post_id("warden"))
		"push":
			if run.def_id != "circle":
				return _refuse("Only the Circle is cast again.")
			_circle_cast(run, true)
		"call":
			_finish_reading(run, "clerk")
		_:
			return _refuse("That is not a move in this reading.")
	var out := {"run": run_view(run)}
	if not run.is_open():
		out["report"] = run.report.duplicate(true)
	return _done(out)


## Circle scores, before Hester's rules: {"reserve", "control", "warm"}:
## reserve from Constitution, Wisdom and arcane work, control from
## Intelligence, discipline and arcane work, and the cast at which the
## chalk warms (a cast later with the wards lapsed: she stops too late).
func _circle_scores(adventurer: Adventurer) -> Dictionary:
	var arcane := adventurer.skill("arcane")
	var reserve := (adventurer.attribute("constitution", tuning) + adventurer.attribute("wisdom", tuning)) / 2 + arcane * 2
	var control := (adventurer.attribute("intelligence", tuning) + adventurer.temperament("discipline", tuning) / 10) / 2 + arcane * 2
	var warm := clampi(reserve / 4, 2, 6) + (1 if ward_state == "lapsed" else 0)
	return {"reserve": reserve, "control": control, "warm": warm, "arcane": arcane}


## One cast in the Circle: another round in the chalk. Hester stops it the
## moment the chalk warms, unless the clerk pushed.
func _circle_cast(run: TestRun, pushed: bool) -> void:
	run.state = "running"
	var adventurer := find_adventurer(run.candidate())
	var scores := _circle_scores(adventurer)
	var warden := _post("warden")
	if not pushed and run.step >= int(scores["warm"]):
		_finish_reading(run, _post_id("warden"))
		return
	run.step += 1
	var past := run.step > int(scores["warm"])
	var entry := {"part": "The Circle", "round": run.step, "label": "Cast %d" % run.step, "won": not past, "harm": "",
		"verdict": "Past the warm chalk" if past else "Held",
		"note": "The chalk is warm." if run.step >= int(scores["warm"]) else ""}
	if run.step == 2 and bool(adventurer.sheet.get("wild_magic", false)):
		entry["note"] = "The circle flared on its own."
	run.log.append(entry)
	if warden != null:
		run.log.append({"speaker": warden.short_name, "line": warden.line("stop" if run.step >= int(scores["warm"]) else "push")})


## Ends a reading and writes it up, in Hester's words with her margin
## (MAG-1, MAG-2): the Font's source and class, the Circle's bands, what the
## Lantern finds. Then the accident roll (MAG-5), the event, and the paper on
## the desk the next morning.
func _finish_reading(run: TestRun, by: String) -> void:
	if not run.is_open():
		return
	run.called_by = by
	run.state = "done"
	var adventurer := find_adventurer(run.candidate())
	var warden := _post("warden")
	var words := data.report_lines("reading", _post_id("warden"))
	var doc: Dictionary = data.reports.get("reading", {})
	var fill := {"reading": READING_NAMES[run.def_id], "name": adventurer.name}
	var lines: Array[String] = [_report_text(words, "opening", fill, warden)]
	var shown := PackedStringArray()
	var reasons: Array[String] = []
	match run.def_id:
		"font":
			var source := str(FONT_SOURCES.get(adventurer.class_best, ""))
			var spark: Variant = adventurer.sheet.get("latent_spark")
			if spark is Dictionary and not Rooms.CASTERS.has(adventurer.adventurer_class):
				# A spark in someone who has never cast (Bram): what it answers
				# to, and what they could be.
				var spark_source := str(spark.get("source", source))
				shown.append(str(words["font_spark"]).format({"source": str((doc.get("sources", {}) as Dictionary).get(spark_source, spark_source))}))
				if not source.is_empty():
					shown.append(str(words["font_misfiled"]).format({"class": adventurer.class_best}))
				adventurer.font_found = {"source": spark_source, "class": adventurer.class_best if not source.is_empty() else "", "spark": true}
			elif not source.is_empty():
				var source_words := str((doc.get("sources", {}) as Dictionary).get(source, source))
				shown.append(str(words["font_source"]).format({"source": source_words}))
				shown.append(str(words["font_misfiled" if adventurer.is_misfiled() else "font_class"]).format({"class": adventurer.class_best}))
				adventurer.font_found = {"source": source, "class": adventurer.class_best}
			else:
				shown.append(str(words["font_nothing"]))
				adventurer.font_found = {"source": "", "class": ""}
		"circle":
			var scores := _circle_scores(adventurer)
			var shift := Bias.circle_shift(warden, adventurer)
			var arcane_words: Array = doc.get("arcane", [])
			shown.append(str(words["circle_arcane"]).format({"arcane": arcane_words[clampi(int(scores["arcane"]), 0, arcane_words.size() - 1)]}))
			if run.step >= 2:
				shown.append(str(words["circle_reserve"]).format({"reserve": AttributeTests.band_name(
					AttributeTests.band_index(int(scores["reserve"])) + int(shift["reserve"]))}))
			if run.step >= tuning.get_int("magic.circle_read_rounds"):
				shown.append(str(words["circle_control"]).format({"control": AttributeTests.band_name(
					AttributeTests.band_index(int(scores["control"])) + int(shift["control"]))}))
			else:
				shown.append(str(words["circle_short"]))
			if run.step >= 2 and bool(adventurer.sheet.get("wild_magic", false)):
				shown.append(str(words["circle_wild"]))
			for reason: String in shift["reasons"]:
				if (reason.contains("Reserve") and run.step >= 2) or (reason.contains("Control") and run.step >= tuning.get_int("magic.circle_read_rounds")):
					reasons.append(reason)
		"lantern":
			shown.append_array(_lantern(run, adventurer, words, doc))
	for line: String in shown:
		lines.append(line)
	# What she says as she finishes, in a bubble over her head.
	if warden != null and not shown.is_empty():
		run.log.append({"speaker": warden.short_name, "line": shown[0]})
	for reason: String in reasons:
		lines.append(str(words["reason"]).format({"reason": reason}))
	for margin: String in Bias.reading_margins(warden, adventurer, run.def_id == "font"):
		lines.append(str(words["margin"]).format({"margin": margin}))
	var pushed_past := maxi(0, run.step - int(_circle_scores(adventurer)["warm"])) if run.def_id == "circle" else 0
	var accident := _magic_accident(adventurer, run.rng, pushed_past, "reading:%d" % run.id)
	if not accident.is_empty():
		lines.append(str(words["accident_death" if bool(accident["died"]) else "accident"]).format(
			{"condition": str(accident.get("condition", "")), "name": adventurer.name}))
	lines.append(_report_text(words, "signature", fill, warden))
	run.result = {"shown": Array(shown), "reasons": reasons, "accident": accident}
	run.report = {"day": calendar.day, "kind": "reading", "by": _name("warden"),
		"title": str(words.get("title", "{reading}: {name}")).format(fill), "run": run.id,
		"lines": lines.filter(func(text: String) -> bool: return not text.is_empty())}
	run.report_day = calendar.day + 1
	if adventurer.alive:
		adventurer.reports.push_front(run.report)
	_write_event("reading_taken", 2, {adventurer.id: "read", EventLog.CLERK: "ordered_reading"},
		{"reading": READING_NAMES[run.def_id], "words": " ".join(shown), "title": READING_NAMES[run.def_id]})
	_log("%s read %s at %s." % [_name("warden"), adventurer.name, str(READING_NAMES[run.def_id]).to_lower()])
	_note_examined(_post_id("warden"), adventurer.id, run.def_id)
	StaffStory.check(self)


## What the Lantern finds (MAG-2): hidden magical conditions, each on its
## chance by Hester's skill (bargain-marks at her lesser skill), made known
## and written as found at the Lantern; and signs from the hazards of the
## quests they have been on (R7-1).
func _lantern(run: TestRun, adventurer: Adventurer, words: Dictionary, doc: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var warden := _post("warden")
	var chances: Array = tuning.value("magic.lantern_by_skill")
	for cond: Dictionary in adventurer.conditions.duplicate():
		if bool(cond["known"]) or str(cond["kind"]) != "magical":
			continue
		var bargain := str(cond["id"]) == "bargain_mark"
		# Her skill at it, the scrying mirror raising bargain-marks (RM-7).
		var skill := _test_skill(_post_id("warden"), {"id": "lantern_bargain_marks" if bargain else "lantern", "attribute": ""})
		if run.rng.randi_range(1, 100) > int(chances[clampi(skill, 0, chances.size() - 1)]):
			continue
		var hiding := _is_hiding(cond)
		_reveal(cond)
		cond["found_where"] = "lantern"
		_write_found(adventurer, cond, "lantern", _post_id("warden"), true, hiding)
		if bargain and Bias.has_for(warden, "borrowed_power", adventurer):
			out.append(str(words["lantern_danger"]))
		else:
			out.append(str(words["lantern_found"]).format({"found": _condition_words(cond)}))
	if out.is_empty():
		out.append(str(words["lantern_clear"]))
	var signs: Dictionary = doc.get("signs", {})
	var seen := {}
	for party: Party in parties:
		if not party.member_ids.has(adventurer.id) or party.state == Party.State.AWAY:
			continue
		var quest: Quest = quests.get(party.quest_id)
		if quest == null:
			continue
		for tag: String in quest.visible_tags + quest.hidden_hazards:
			if signs.has(tag) and not seen.has(tag):
				seen[tag] = true
				out.append(str(words["lantern_sign"]).format({"sign": signs[tag]}))
	return out


## The chance of an accident in the Magic Room (MAG-5): wards.accident_percent,
## doubled with the wards lapsed, halved with the new chalk lines.
func _accident_percent() -> float:
	var percent := float(tuning.get_int("wards.accident_percent"))
	if ward_state == "lapsed":
		percent *= 2.0
	for fixture_id: String in fixtures_bought:
		var effect: Dictionary = (data.fixtures.get(fixture_id, {}) as Dictionary).get("effect", {})
		if str(effect.get("kind", "")) == "accidents":
			percent = percent * float(effect.get("percent", 100)) / 100.0
	return percent


## An accident in the Magic Room, on the generator given: wild-magic burns,
## and with the wards lapsed it can kill (wards.lapsed_death_percent).
## Pushing a cast past the warm chalk adds to the chance. Returns {} or
## {"condition", "died"}.
func _magic_accident(adventurer: Adventurer, picker: RandomNumberGenerator, pushed_past: int, source: String) -> Dictionary:
	var chance := _accident_percent() + 10.0 * float(pushed_past)
	if float(picker.randi_range(1, 100)) > chance:
		return {}
	_tell(_post("warden"), "magic_room_accident")
	if ward_state == "lapsed" and picker.randi_range(1, 100) <= tuning.get_int("wards.lapsed_death_percent"):
		var cause := {"name": "An accident in the Magic Room", "place": "body", "known": true, "hidden": false, "aware": true}
		_die_in_town(adventurer, cause)
		return {"died": true}
	var cond_def := data.condition_def("wild_magic_burns")
	var cond := adventurer.add_condition(cond_def, Conditions.place_for(cond_def, picker), calendar.day, source)
	_reveal(cond)
	_write_event("hurt", 2, {adventurer.id: "hurt"}, {"where": "magic", "condition": _condition_words(cond), "title": "the Magic Room"})
	_exam_to_infirmary(adventurer, cond)
	return {"condition": _condition_words(cond), "died": false}


## A reading left open at the end of the day is finished by Hester: the
## Circle cast until the chalk warms.
func _play_out_reading(run: TestRun) -> void:
	var guard := 0
	while run.is_open() and guard < 12:
		guard += 1
		if run.def_id == "circle":
			_circle_cast(run, false)
		else:
			_finish_reading(run, _post_id("warden"))


## Appraises a thing laid in the circle (CAR-10): stamped, paid by the desk,
## and refused unless it lies in the Magic Room. What it does, and whether
## it is cursed, are known from then on.
func appraise(item_uid: int) -> Dictionary:
	_record("appraise", [item_uid])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not bool(tuning.value("magic.enabled")):
		return _refuse("Nobody can appraise that yet.")
	var entry := find_stored(item_uid)
	if entry.is_empty() or int(entry["lent"]) != 0 or bool(entry["lost"]):
		return _refuse("That is not in the guild's stores.")
	if str(entry.get("room", "")) != "magic_room":
		return _refuse("Lay it in the circle in the Magic Room first.")
	if bool(entry.get("appraised", false)):
		return _refuse("%s has appraised that already." % _name("warden", "called"))
	var cost := tuning.get_int("money.appraise_cost")
	if not money.can_afford(cost):
		return _refuse("The desk budget cannot cover an appraisal.")
	if not _stamp("appraise"):
		return _refuse(NO_SLOTS)
	money.spend(cost)
	_current_week().spending += cost
	entry["appraised"] = true
	var item := data.item_def(str(entry["item"]))
	var words := _appraisal_words(item)
	_log("%s appraised %s: %s" % [_name("warden"), str(item.get("name", "")).to_lower(), words])
	return _done({"uid": item_uid, "words": words, "cursed": bool(item.get("cursed", false))})


func _appraisal_words(item: Dictionary) -> String:
	if not bool(item.get("magical", false)):
		return "Nothing in it but what you see."
	var out := str(item.get("does", "It holds a working."))
	if bool(item.get("cursed", false)):
		out += " Cursed. Do not lend it."
	return out


## Anyone carrying a cursed thing out takes a curse with them, unknown to
## all (R7.3).
func _curse_carriers(members: Array[Adventurer], uids: Array[int]) -> void:
	for i: int in range(uids.size()):
		var entry := find_stored(uids[i])
		var item := data.item_def(str(entry.get("item", "")))
		if not bool(item.get("cursed", false)) or members.is_empty():
			continue
		var carrier: Adventurer = members[mini(i, members.size() - 1)]
		var cond := carrier.add_condition(data.condition_def("curse"), "body", calendar.day, "item:%d" % uids[i])
		cond["known"] = false
		cond["hidden"] = true
		cond["aware"] = false


## Each week the wards are paid for (MAG-4, R7-2, R7-3): the desk its share,
## Hester the rest from her own purse while it lasts. Paid in full, they
## hold; short, they lapse. Hester minds both.
func _ward_week() -> void:
	if not bool(tuning.value("magic.enabled")):
		return
	_ensure_wards()
	var weekly := tuning.get_int("wards.weekly_cost")
	var desk := mini(ward_share, weekly)
	if not money.can_afford(desk):
		desk = maxi(0, money.desk_budget)
	money.spend(desk)
	_current_week().spending += desk
	var hers := mini(weekly - desk, warden_purse)
	warden_purse -= hers
	var held := desk + hers >= weekly
	var warden := _post("warden")
	var was := ward_state
	ward_state = "held" if held else "lapsed"
	var full_before := not ward_ledger.is_empty() and int(ward_ledger.back()["desk"]) >= weekly
	ward_ledger.append({"week": calendar.week(), "desk": desk, "warden": hers, "held": held})
	if desk >= weekly and not full_before:
		_tell(warden, "desk_paid_wards")
	if was == "held" and not held:
		_tell(warden, "wards_lapsed")
	if was == "held" and not held:
		_log("The Magic Room's wards have lapsed: the chalk was not paid for.")


func _ensure_wards() -> void:
	if warden_purse < 0:
		warden_purse = tuning.get_int("wards.warden_purse")
	if ward_share < 0:
		ward_share = tuning.get_int("wards.desk_share")


## Sets the desk's weekly share of the wards (R7-4): free, recorded.
func set_ward_share(copper: int) -> Dictionary:
	_record("set_ward_share", [copper])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not bool(tuning.value("magic.enabled")):
		return _refuse("The wards are not yours to pay for yet.")
	_ensure_wards()
	ward_share = clampi(copper, 0, tuning.get_int("wards.weekly_cost"))
	_log("The desk will pay %d copper a week toward the wards." % ward_share)
	return _done({"share": ward_share})


## What the screen may show of the wards (Hester's chalk ledger): their
## state as the chalk shows it, the weekly cost, the desk's share, and every
## week's payments. Hester's own purse shows only in what she has paid.
func wards_view() -> Dictionary:
	var share := ward_share if ward_share >= 0 else tuning.get_int("wards.desk_share")
	var chalk := "fresh"
	if ward_state == "lapsed":
		chalk = "broken"
	elif not ward_ledger.is_empty() and int(ward_ledger.back()["warden"]) > 0:
		chalk = "worn"
	return {"enabled": bool(tuning.value("magic.enabled")), "state": ward_state, "chalk": chalk,
		"weekly": tuning.get_int("wards.weekly_cost"), "share": share, "ledger": ward_ledger.duplicate(true),
		"appraise_cost": tuning.get_int("money.appraise_cost")}


## The readings that suit someone, for the Send to chit:
## [{"id", "name", "cost", "text", "consent"}]; consent is whether they must
## agree to it (MAG-3).
func reading_options(adventurer_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if find_adventurer(adventurer_id) == null or not bool(tuning.value("magic.enabled")):
		return out
	for which: String in READINGS:
		out.append({"id": which, "name": str(READING_NAMES[which]), "cost": tuning.get_int("money.%s_cost" % which),
			"text": str(READING_TEXT[which]), "consent": which != "circle"})
	return out


## Where someone may be sent to train (MAG-6): the yard, and for a caster
## by file, the Magic Room with Hester Lune once magic is on.
func training_rooms(adventurer_id: String) -> Array[String]:
	var out: Array[String] = []
	var adventurer := find_adventurer(adventurer_id)
	if adventurer == null or not bool(tuning.value("training.enabled")):
		return out
	out.append("yard")
	if bool(tuning.value("magic.enabled")) and Rooms.CASTERS.has(adventurer.adventurer_class):
		out.append("magic")
	return out


## What the screen may show of a reading.
func _reading_view(run: TestRun) -> Dictionary:
	var adventurer := find_adventurer(run.candidate())
	var warden := _post("warden")
	var moves: Array[Dictionary] = []
	if run.is_open():
		if run.def_id == "circle":
			moves.append({"id": "hold", "label": "Begin" if run.state == "booked" else "Again, as %s judges" % _name("warden", "called"), "arg": ""})
			if run.state != "booked":
				moves.append({"id": "push", "label": "Push: another cast", "arg": ""})
		else:
			moves.append({"id": "hold", "label": "Begin the reading", "arg": ""})
		moves.append({"id": "call", "label": "Stop here", "arg": ""})
	var out := {
		"id": run.id,
		"kind": "reading",
		"exam": str(READING_NAMES[run.def_id]),
		"attribute": "a reading",
		"rank": "",
		"text": str(READING_TEXT[run.def_id]),
		"venue": run.venue,
		"room": "magic",
		"candidate": {"id": adventurer.id, "name": adventurer.name, "class": adventurer.adventurer_class,
			"condition": adventurer.known_condition_name(), "look": _look_of(adventurer)},
		"proctor": _name("warden", "name"),
		"clerk_may_play": true,
		"state": run.state,
		"position": "Not begun" if run.state == "booked" else ("Cast %d" % run.step if run.is_open() else ""),
		"log": run.log.duplicate(true),
		"moves": moves,
		"advice": "",
		"asked_to_stop": false,
	}
	if not run.is_open() and not run.result.is_empty():
		out["result"] = {"words": "Read", "passed": false, "called": false, "died": false, "band": "",
			"shown": (run.result["shown"] as Array).duplicate()}
		out["report"] = run.report.duplicate(true)
	return out


# --- The staff as characters (R8) ----------------------------------------------


## Whom each member of staff has examined, and at what: staff id ->
## {adventurer id: ["exam:D", "charisma", "panel", "font", ...]}.
var staff_examined: Dictionary = {}
## The retired taken on as staff (RM-8): [{"id": staff id, "of": adventurer
## id, "kind"}], in the order taken on.
var successors: Array[Dictionary] = []
## The day each member of staff's talk began, so a talk left open is put
## down the next day.
var staff_talk_days: Dictionary = {}


## Talks to a member of staff where they work (R8; RM-5, R8-2). Free. Any
## scene of their story waiting in their room is played first. The visiting
## examiner can be talked to only while she is here. Answers go through
## choose() with the key staff_key(staff_id).
func talk_staff(staff_id: String) -> Dictionary:
	_record("talk_staff", [staff_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var member := _staff(staff_id)
	if member == null:
		return _refuse("There is nobody of that name on the staff.")
	if member.room == "away" and not _examiner_here():
		return _refuse("%s is not in %s until her next visit." % [member.short_name, str(data.home_place().get("name", "town"))])
	var key := staff_key(staff_id)
	var conversation: Conversation = conversations.get(key)
	if conversation == null or not conversation.is_open() or int(staff_talk_days.get(staff_id, 0)) != calendar.day:
		# A fresh talk each day; one left open on another day is put down.
		conversation = Conversation.new(data.dialogs["staff_talk"], key, "%d|%s|%d" % [rng_seed, key, calendar.day])
		conversations[key] = conversation
		staff_talk_days[staff_id] = calendar.day
		conversation.start(_context_for(key))
	elif not member.scene.is_empty() and not bool(member.scene.get("played", false)):
		# A scene that came while they were talking is played now.
		conversation.interject("open", _context_for(key))
	return _done({"conversation": conversation_view(key)})


## What their greeting fills in: the Infirmary's beds in use.
func staff_greeting_fill(_member: Staff) -> Dictionary:
	var full := 0
	for adventurer: Adventurer in adventurers:
		if adventurer.alive and adventurer.in_bed:
			full += 1
	return {"full": full, "days": 2}


## Notes that this member of staff examined someone, at what.
func _note_examined(staff_id: String, adventurer_id: String, what: String) -> void:
	if staff_id.is_empty() or staff_id == "clerk" or what.is_empty():
		return
	var by: Dictionary = staff_examined.get(staff_id, {})
	var whats: Array = by.get(adventurer_id, [])
	if not whats.has(what):
		whats.append(what)
	by[adventurer_id] = whats
	staff_examined[staff_id] = by


## True if this member of staff has examined any of ids (anyone, if empty)
## at what (anything, if empty).
func staff_examined_any(staff_id: String, ids: Array, what: String) -> bool:
	var by: Dictionary = staff_examined.get(staff_id, {})
	for adventurer_id: Variant in by:
		if not ids.is_empty() and not ids.has(adventurer_id):
			continue
		if what.is_empty() or (by[adventurer_id] as Array).has(what):
			return true
	return false


## How many of the examiner's visits have begun.
func visit_number() -> int:
	var count := 0
	for start: Variant in visits:
		if int(start) <= calendar.day:
			count += 1
	return count


## True if this adventurer is in this member of staff's room today, and
## nobody else from the hall is.
func alone_with(member: Staff, adventurer_id: String) -> bool:
	var there: Array[String] = []
	for adventurer: Adventurer in adventurers:
		if adventurer.is_in_town() and adventurer.place == Adventurer.Place.IN_TOWN and room_of(adventurer) == member.room:
			there.append(adventurer.id)
	return there.size() == 1 and there[0] == adventurer_id


## Who fights the bout in a part with an opponent: whoever holds the post
## the part names, or a successor standing in for them while they carry the
## flag their record names (once Jory's shoulder has gone, the veteran;
## RM-8). "" for no opponent.
func _opponent_of(part_def: Variant) -> String:
	var post := str((part_def as Dictionary).get("opponent", ""))
	if post.is_empty():
		return ""
	var holder := _post(post, true)
	if holder != null:
		for stand_in: Array in StaffPosts.stand_ins_for(holder, post):
			if not holder.flags.has(str(stand_in[1])):
				continue
			for row: Dictionary in successors:
				if str(row["kind"]) == str(stand_in[0]) and _staff(str(row["id"])) != null:
					return str(row["id"])
	return _post_id(post)


## The staff id of the successor this adventurer became, or "".
func successor_of(adventurer_id: String) -> String:
	for row: Dictionary in successors:
		if str(row["of"]) == adventurer_id:
			return str(row["id"])
	return ""


## Takes a retired adventurer on as staff (RM-8), as a kind of successor
## some member of staff's record offers (StaffPosts): an orderly in the
## Infirmary, say, or a veteran for the D bout. Their staff record is built
## from their adventurer data.
func take_on_successor(adventurer_id: String, kind: String) -> void:
	var adventurer := find_adventurer(adventurer_id)
	var post := data.successor_kind(kind)
	if adventurer == null or not adventurer.alive or not successor_of(adventurer_id).is_empty() or post.is_empty():
		return
	var record := successor_record(adventurer, kind)
	var member := Staff.from_def(record)
	staff[member.id] = member
	successors.append({"id": member.id, "of": adventurer.id, "kind": kind})
	_log("%s has joined the staff: %s, in %s." % [adventurer.name, str(post["post"]).to_lower(),
		Rooms.NAMES.get(str(post["room"]), post["room"])])
	notices.append({"type": "successor", "id": member.id, "name": adventurer.name, "post": str(post["post"]),
		"room": str(post["room"])})


## The staff record for an adventurer taken on as this kind of successor
## (StaffPosts.successor_record).
func successor_record(adventurer: Adventurer, kind: String) -> Dictionary:
	return StaffPosts.successor_record(adventurer, kind, data.successor_kind(kind))


## Someone else's dead walks back in (R8; Lark Penhallow): marked dead by
## another desk long ago, she was never on this clerk's caseload. She joins
## the roster with no back pay from this desk, the hall hears of it, and the
## member of staff whose paperwork she is examines her at once.
func someone_elses_dead_returns(member: Staff, adventurer_id: String) -> void:
	if find_adventurer(adventurer_id) != null:
		return
	var def: Dictionary = member.def.get("returning", {})
	if str(def.get("id", "")) != adventurer_id:
		return
	var adventurer := Adventurer.from_def(GameData._complete_sheet(def, data.classes), data)
	adventurer.sheet_from = member.id
	adventurer.arrives_day = calendar.day
	adventurer.signed_day = calendar.day
	adventurer.on_roster = true
	adventurer.place = Adventurer.Place.IN_TOWN
	adventurer.rank_on_file = adventurer.claimed_rank
	adventurers.append(adventurer)
	_ensure_relations(adventurer)
	var people := {adventurer.id: "came_back", EventLog.CLERK: "took_them_back"}
	var hall := _in_hall(people)
	for adventurer_id_there: String in hall:
		people[adventurer_id_there] = "in_hall"
	_write_event("came_back", 5, people, {"back_pay": 0, "desk": "another"}, hall)
	notices.append({"type": "back_from_dead", "party_id": 0, "quest_title": "", "names": [adventurer.name], "back_pay": 0,
		"theirs": true})
	_log("%s walked into the hall. Marked dead by another desk years ago, she was never on your caseload; no back pay is owed." % adventurer.name)
	# Their paperwork is this member's, and so is their exam, as the record
	# says (the Panel, with Hugh).
	var test_id := str(member.def.get("returning_test", ""))
	var panel := data.test_format(test_id) if not test_id.is_empty() else {}
	if not panel.is_empty():
		var run := _book_test(adventurer, panel)
		run.proctor = member.id
		run.signer = member.id
		run.ordered_by = "self"
		run.paid_by = "desk"


## Re-files someone's class (from the file, or a story): their reaction, the
## filed event, and what the staff make of it (R8).
func _refile(adventurer: Adventurer, cls: String) -> void:
	var was_their_own := adventurer.adventurer_class == adventurer.class_claimed
	adventurer.adventurer_class = cls
	if was_their_own and cls != adventurer.class_claimed:
		_react(adventurer, "filed_other_class")
	_write_filed(adventurer, "class", cls, false)
	_log("Re-filed %s as %s %s." % [adventurer.name, SignUp._article_for_word(cls), cls])
	_tell_all("refiled", {"who": adventurer.id, "class": cls})


# --- Your room: living costs and furnishings (L7) -------------------------------


## The last week the clerk's rent and food were paid for, and what is owed
## from weeks that went unpaid (L7-1, L7-2).
var living_paid_week: int = 0
var arrears: int = 0
## The furnishings the clerk owns (L7-3): [{"uid", "id", "room"}], each
## carried like any item, starting on the desk.
var furnishings: Array[Dictionary] = []


## What a week's rent and food cost (L7-1).
func _living_weekly() -> int:
	return tuning.get_int("living.rent_per_week") + tuning.get_int("living.food_per_week")


## What is due now: this week's rent and food if not yet paid, and arrears.
func living_due() -> int:
	if not bool(tuning.value("living.enabled")):
		return 0
	return arrears + (_living_weekly() if living_paid_week < calendar.week() else 0)


## Pays what is due from the purse: this week's rent and food, early if
## wished, and any arrears (L7-1). Free, recorded. Refused if nothing is due
## or the purse cannot cover it.
func pay_living() -> Dictionary:
	_record("pay_living", [])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	if not bool(tuning.value("living.enabled")):
		return _refuse("Nothing is owed for your room.")
	var due := living_due()
	if due <= 0:
		return _refuse("Nothing is due. The week is paid for.")
	if money.purse < due:
		return _refuse("Your purse holds %d copper; %d is due." % [money.purse, due])
	money.purse -= due
	living_paid_week = calendar.week()
	arrears = 0
	_log("Paid %d copper for your room and board." % due)
	return _done({"paid": due, "purse": money.purse})


## At the end of the due day: anything unpaid is taken from the purse if it
## covers it; if not, the purse goes to nothing and the rest is owed (L7-1).
func _living_week() -> void:
	if not bool(tuning.value("living.enabled")) or living_paid_week >= calendar.week():
		return
	var due := _living_weekly()
	living_paid_week = calendar.week()
	if money.purse >= due:
		money.purse -= due
		_log("Your landlady took %d copper for the week's room and board." % due)
		return
	var short := due - money.purse
	money.purse = 0
	arrears += short
	notices.append({"type": "arrears", "short": short, "arrears": arrears, "week": calendar.week()})
	_log("Your purse could not cover the week's room and board: %d copper owed." % arrears)


## What the screen may show of the clerk's living costs: what is due, the
## day it is due, and arrears.
func living_view() -> Dictionary:
	var month_end := calendar.month() * calendar.days_in_month
	var week_end := mini(calendar.day + calendar.days_per_week - calendar.day_of_week(), month_end)
	return {"enabled": bool(tuning.value("living.enabled")), "due": living_due(), "due_day": week_end,
		"weekly": _living_weekly(), "rent": tuning.get_int("living.rent_per_week"),
		"food": tuning.get_int("living.food_per_week"), "arrears": arrears,
		"paid": living_paid_week >= calendar.week(), "purse": money.purse}


## A visiting tradesperson's furnishings: up to living.furnishings_per_visit
## of the pieces they sell that the clerk does not own, on a generator of the
## visit's own.
func _stock_furnishings(trader: Market.Trader) -> void:
	trader.furnishings.clear()
	if not bool(tuning.value("living.enabled")):
		return
	var theirs: Array[String] = []
	for id: String in data.furnishing_order:
		var def: Dictionary = data.furnishings[id]
		if str(def["sold_by"]) == trader.id and not furnishings.any(func(owned: Dictionary) -> bool: return owned["id"] == id):
			theirs.append(id)
	var draw := RandomNumberGenerator.new()
	draw.seed = ("%d|furnishings:%s:%d" % [rng_seed, trader.id, calendar.day]).hash()
	for i: int in range(mini(tuning.get_int("living.furnishings_per_visit"), theirs.size())):
		trader.furnishings.append(theirs.pop_at(draw.randi_range(0, theirs.size() - 1)))


func _trader_furnishings_view(trader: Market.Trader) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in trader.furnishings:
		var def: Dictionary = data.furnishings[id]
		out.append({"id": id, "name": str(def["name"]), "price": int(def["price"]), "size": str(def["size"]),
			"description": str(def["description"]), "affordable": money.purse >= int(def["price"])})
	return out


## Buys a furnishing from a visiting tradesperson, from the purse (L7-3). It
## is the clerk's own shopping: recorded, and it uses no time slot. It lands
## on the desk.
func buy_furnishing(trader_id: String, furnishing_id: String) -> Dictionary:
	_record("buy_furnishing", [trader_id, furnishing_id])
	if campaign_over:
		return _refuse(CAMPAIGN_OVER)
	var trader := find_trader(trader_id)
	if trader == null or not trader.visiting:
		return _refuse("Nobody is selling that today.")
	if not trader.furnishings.has(furnishing_id):
		return _refuse("%s has no such thing to sell." % trader.name)
	var def: Dictionary = data.furnishings[furnishing_id]
	var price := int(def["price"])
	if money.purse < price:
		return _refuse("Your purse holds %d copper; %s costs %d." % [money.purse, str(def["name"]).to_lower(), price])
	money.purse -= price
	trader.furnishings.erase(furnishing_id)
	var owned := {"uid": _new_uid(), "id": furnishing_id, "room": "desk"}
	furnishings.append(owned)
	_log("Bought %s from %s for %d copper, from your own purse." % [str(def["name"]).to_lower(), trader.name, price])
	return _done({"uid": int(owned["uid"]), "purse": money.purse})


func _find_furnishing(uid: int) -> Dictionary:
	for owned: Dictionary in furnishings:
		if int(owned["uid"]) == uid:
			return owned
	return {}


## The clerk's furnishings, for the screen: {"uid", "id", "name", "size",
## "description", "room"}.
func furnishings_view() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for owned: Dictionary in furnishings:
		var def: Dictionary = data.furnishings.get(str(owned["id"]), {})
		out.append({"uid": int(owned["uid"]), "id": str(owned["id"]), "name": str(def.get("name", "")),
			"size": str(def.get("size", "small")), "description": str(def.get("description", "")), "room": str(owned["room"])})
	return out
