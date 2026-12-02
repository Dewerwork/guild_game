extends GutTest
## Every piece of the game's state is in a snapshot. The replay test
## (test_behaviour.gd) compares snapshots, so anything left out of one could
## change, or come out differently on a replay, without any test noticing.
## Each class's script variables must be saved in its snapshot, or be listed
## in NOT_SAVED with the reason they need not be.

const H := preload("res://tests/helpers.gd")
const DIALOG_FIXTURE := "res://tests/fixtures/dialog_test.json"

## Why a variable may be left out of a snapshot.
const FROM_DATA := "set once from the data and never changed afterwards"
const SETTINGS := "content or settings loaded from the data"
const NOT_STATE := "not part of the game's state, as its own doc comment says"
const BETWEEN_STEPS := "set and cleared inside one step, so empty between actions"

## Class -> {variable: the snapshot key it is saved under}, for variables
## saved under another name, or inside another entry.
const SAVED_AS := {
	"Simulation": {
		"rng": "rng_state",
		"calendar": "day",
		"money": "desk_budget",
		"day_log": "log",
		"_last_trader_id": "last_trader",
		"hall_tables": "hall",
		"hall_standing": "hall",
		"hall_exchanges": "hall",
		"ward_state": "wards",
		"hester_purse": "wards",
		"ward_share": "wards",
		"ward_ledger": "wards",
		"living_paid_week": "living",
		"arrears": "living",
	},
	"Adventurer": {"adventurer_class": "class", "true_rank": "true_rank_value"},
	"Conversation": {"rng": "rng_state"},
	"TestRun": {"rng": "rng_state"},
	"WeekStats": {"earnings": "desk_earnings", "spending": "desk_spending"},
}

## Class -> {variable: why it is not in the snapshot}.
const NOT_SAVED := {
	"Simulation": {
		"data": SETTINGS,
		"tuning": SETTINGS,
		"line_bank": SETTINGS,
		"exchange_bank": SETTINGS,
		"rng_seed": "the seed the simulation was made with; a replay is made with the same seed",
		"action_log": "the actions a replay plays, not what they did",
		"talk_traces": NOT_STATE,
		"line_log": NOT_STATE,
		"forced_rolls": "a test hook",
		"_adventurer_index": "derived from adventurers, rebuilt when needed",
		"_party_index": "derived from parties, rebuilt when needed",
		"_run_index": "derived from runs, rebuilt when needed",
		"_trader_index": "derived from traders, rebuilt when needed",
		"cache_views": "a setting for the screen, not the game's state",
		"_view_revision": "a cache of view(), not the game's state",
		"_cached_view": "a cache of view(), not the game's state",
		"_cached_revision": "a cache of view(), not the game's state",
		"measuring": "measurement only, for tools/bench.gd",
		"step_times": "measurement only, for tools/bench.gd",
	},
	"Adventurer": {
		"name": FROM_DATA,
		"class_claimed": FROM_DATA,
		"people": FROM_DATA,
		"age": FROM_DATA,
		"claimed_rank": FROM_DATA,
		"greetings": FROM_DATA,
		"goodbyes": FROM_DATA,
		"facts": FROM_DATA,
		"hints": FROM_DATA,
		"arrives_day": FROM_DATA,
		"morale_base": FROM_DATA,
		"seeks": FROM_DATA,
		"avoids": FROM_DATA,
		"sheet": FROM_DATA,
		"holds_on": FROM_DATA,
		"potential": FROM_DATA,
		"growth_speed": FROM_DATA,
	},
	"Quest": {
		"title": FROM_DATA,
		"client_text": FROM_DATA,
		"claimed_rank": FROM_DATA,
		"true_rank": FROM_DATA,
		"visible_tags": FROM_DATA,
		"hidden_hazards": FROM_DATA,
		"party_size": FROM_DATA,
		"distance_days": FROM_DATA,
		"work_days": FROM_DATA,
		"reward": FROM_DATA,
		"deadline_days": FROM_DATA,
		"client_name": FROM_DATA,
		"client_about": FROM_DATA,
		"rumour_lines": FROM_DATA,
	},
	"Staff": {"name": FROM_DATA, "short_name": FROM_DATA, "room": FROM_DATA, "def": FROM_DATA},
	"Trader": {"name": FROM_DATA, "trade": FROM_DATA},
	"Conversation": {"graph": SETTINGS},
	"Relations": {
		"cap_key": BETWEEN_STEPS,
		"_cap": BETWEEN_STEPS,
		"liking_scale": BETWEEN_STEPS,
		"_cap_totals": BETWEEN_STEPS,
		"_worked_out": "derived: what each pair's kind was last worked out from",
		"_profiles": "derived: each person's part of that, kept to compare at once",
		"_lines": "derived: the tuning's relations lines, read once",
		"_lines_from": "derived: the tuning those lines were read from",
	},
	"Calendar": {
		"days_in_month": SETTINGS,
		"days_per_week": SETTINGS,
		"slots_per_day": SETTINGS,
		"months_in_campaign": SETTINGS,
	},
}

## Classes whose snapshot is a copy of their one variable, as a list.
const WHOLE_LIST := {"EventLog": "events", "ClerkKnowledge": "entries"}


## Each class, an instance of it, and its snapshot. Calendar and Money are
## checked against the keys the simulation saves them under.
func _cases() -> Array[Dictionary]:
	var sim := Simulation.new(H.content_data(), 1234)
	var whole := sim.snapshot()
	var adventurer: Adventurer = sim.adventurers[0]
	var staff: Staff = sim.staff.values()[0]
	var trader: Market.Trader = sim.traders[0]
	var quest := Quest.new()
	var party := Party.new()
	var run := TestRun.new()
	var bargain := Bargain.new()
	var week := WeekStats.new(1)
	var conversation := Conversation.new(DialogScript.from_file(DIALOG_FIXTURE), "test", "test")
	return [
		{"label": "Simulation", "object": sim, "snapshot": whole},
		{"label": "Calendar", "object": sim.calendar, "snapshot": whole},
		{"label": "Money", "object": sim.money, "snapshot": whole},
		{"label": "Adventurer", "object": adventurer, "snapshot": adventurer.snapshot()},
		{"label": "Staff", "object": staff, "snapshot": staff.snapshot()},
		{"label": "Trader", "object": trader, "snapshot": trader.snapshot()},
		{"label": "Quest", "object": quest, "snapshot": quest.snapshot()},
		{"label": "Party", "object": party, "snapshot": party.snapshot()},
		{"label": "TestRun", "object": run, "snapshot": run.snapshot()},
		{"label": "Bargain", "object": bargain, "snapshot": bargain.snapshot()},
		{"label": "WeekStats", "object": week, "snapshot": week.to_dict(0)},
		{"label": "Conversation", "object": conversation, "snapshot": conversation.snapshot()},
		{"label": "Relations", "object": sim.relations, "snapshot": sim.relations.snapshot()},
	]


## The names of an object's script variables.
static func _script_vars(object: Object) -> Array[String]:
	var out: Array[String] = []
	for property: Dictionary in object.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out.append(str(property["name"]))
	return out


## The variables an object holds that are neither in its snapshot (by name,
## by name without a leading "_", or as SAVED_AS says) nor listed in NOT_SAVED.
static func _unsaved(label: String, object: Object, snapshot: Dictionary) -> Array[String]:
	var saved_under: Dictionary = SAVED_AS.get(label, {})
	var reasons: Dictionary = NOT_SAVED.get(label, {})
	var missing: Array[String] = []
	for var_name: String in _script_vars(object):
		if reasons.has(var_name):
			continue
		var key := str(saved_under.get(var_name, var_name))
		if snapshot.has(key) or snapshot.has(key.trim_prefix("_")):
			continue
		missing.append(var_name)
	return missing


func test_every_variable_is_saved_or_excused() -> void:
	for case: Dictionary in _cases():
		var label := str(case["label"])
		var missing := _unsaved(label, case["object"], case["snapshot"])
		assert_eq(missing, [] as Array[String],
			"%s: save %s in its snapshot, or list it in NOT_SAVED in this test with the reason it need not be saved." % [
				label, ", ".join(missing)])


func test_a_snapshot_that_is_a_list_copies_the_only_variable() -> void:
	var sim := Simulation.new(H.content_data(), 1234)
	var objects := {"EventLog": sim.events, "ClerkKnowledge": sim.knowledge}
	for label: String in WHOLE_LIST:
		assert_eq(_script_vars(objects[label]), [str(WHOLE_LIST[label])] as Array[String],
			"%s's snapshot is a copy of %s alone; a new variable needs a place in it." % [label, WHOLE_LIST[label]])


func test_every_listed_variable_exists() -> void:
	var labels: Array[String] = []
	for case: Dictionary in _cases():
		var label := str(case["label"])
		labels.append(label)
		var held := _script_vars(case["object"])
		for table: Dictionary in [SAVED_AS, NOT_SAVED]:
			for var_name: String in table.get(label, {}):
				assert_true(held.has(var_name), "%s has no variable %s; take it off the lists in this test." % [label, var_name])
	for table: Dictionary in [SAVED_AS, NOT_SAVED]:
		for label: String in table:
			assert_true(labels.has(label), "%s is listed in this test but never checked." % label)
