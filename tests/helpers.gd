extends RefCounted
## Shared set-up for the tests. Not a test script itself (no "test_" prefix).
##
## Tests read the brief's starting numbers from tests/fixtures/tuning_brief.json
## rather than data/tuning.json, so tuning the game never breaks them.
## test_data.gd checks that both files have the same keys.

const FIXTURE_TUNING := "res://tests/fixtures/tuning_brief.json"
const CLASSES := "res://data/classes.json"

## Overrides that make exactly one slip arrive each morning.
const ONE_SLIP_A_DAY := {"intake.min_slips_per_day": 1, "intake.max_slips_per_day": 1}


static func brief_tuning(overrides: Dictionary = {}) -> Tuning:
	return Tuning.from_file(FIXTURE_TUNING).with_overrides(overrides)


## The real classes, quests, and adventurers, with the brief's tuning.
static func content_data(overrides: Dictionary = {}) -> GameData:
	var data := GameData.load_files(
		CLASSES,
		"res://data/quests.json",
		"res://data/adventurers.json",
		FIXTURE_TUNING)
	data.tuning = data.tuning.with_overrides(overrides)
	return data


## The real classes and talents with quests and adventurers made for one test.
static func custom_data(quest_list: Array, adventurer_list: Array, overrides: Dictionary = {}) -> GameData:
	var classes_doc: Dictionary = GameData.read_json(CLASSES)
	var data := GameData.from_parts(classes_doc, quest_list, adventurer_list, brief_tuning(overrides))
	data.talents = GameData.read_talents("res://data/talents.json")
	return data


static func quest(id: String, fields: Dictionary = {}) -> Dictionary:
	var out := {
		"id": id,
		"title": "Test quest " + id,
		"client_text": "A quest made for a test.",
		"claimed_rank": "D",
		"true_rank": "D",
		"visible_tags": ["undead"],
		"hidden_hazards": [],
		"party_size": 1,
		"distance_days": 1,
		"work_days": 1,
		"reward": 400,
		"deadline_days": null,
	}
	out.merge(fields, true)
	return out


static func adventurer(id: String, cls: String, rank: String, fields: Dictionary = {}) -> Dictionary:
	var out := {
		"id": id,
		"name": "Adventurer " + id,
		"class": cls,
		"true_rank": rank,
		"claimed_rank": rank,
		"greetings": ["Hello."],
		"goodbyes": ["Goodbye."],
		"hints": ["Hm."],
	}
	out.merge(fields, true)
	return out


## Someone who walks in to sign up on the given day, with just enough of a
## character sheet for the sign-up desk.
static func applicant(id: String, cls: String, rank: String, day: int = 1, fields: Dictionary = {}) -> Dictionary:
	var out := adventurer(id, cls, rank, {
		"class_claimed": cls,
		"class_best": cls,
		"arrives_day": day,
		"people": "Human",
		"age": 25,
		"loyalty": 50,
		"morale": 50,
		"about": {"description": "An applicant made for a test."},
		"sign_up": {
			"patience": 6,
			"pitch": ["I'm %s. I'd like to sign on." % id],
			"experience": ["Some work here and there."],
			"motivation": ["The pay."],
			"limits": ["Nothing."],
		},
	})
	out.erase("class")
	out.merge(fields, true)
	return out


## Queues the roll that gives the wanted margin for this party on this quest.
static func force_margin(sim: Simulation, quest_id: String, member_ids: Array, margin: int) -> void:
	var fit := int(sim.debug_fit_preview(quest_id, member_ids)["fit"])
	var roll := fit - margin
	if roll < sim.tuning.get_int("roll.min") or roll > sim.tuning.get_int("roll.max"):
		push_error("Test set-up needs roll %d for margin %d at fit %d, outside the roll range." % [roll, margin, fit])
	sim.forced_rolls.append(roll)


## A sim with one quest and the given adventurers. The quest's slip arrives on day 1.
static func single_quest_sim(quest_fields: Dictionary, adventurer_list: Array, overrides: Dictionary = {}) -> Simulation:
	var all_overrides := ONE_SLIP_A_DAY.duplicate()
	all_overrides.merge(overrides, true)
	var data := custom_data([quest("q1", quest_fields)], adventurer_list, all_overrides)
	return Simulation.new(data, 1)


## Sees an applicant, files them as the given class and rank, and signs them:
## the shortest way through the sign-up desk.
static func sign(sim: Simulation, adventurer_id: String, cls: String, rating: String) -> Dictionary:
	sim.see_applicant(adventurer_id)
	sim.set_sign_up(adventurer_id, "class", cls)
	sim.set_sign_up(adventurer_id, "rating", rating)
	return sim.sign_up(adventurer_id)


## Sees the client, rates the quest, sets the party size, takes the client's
## first offer and posts it: the shortest way through the front desk.
static func post(sim: Simulation, quest_id: String, rating: String, party_size: int = 1) -> Dictionary:
	var key := Simulation.intake_key(quest_id)
	sim.see_client(quest_id)
	sim.set_form(quest_id, "rating", rating)
	sim.set_form(quest_id, "party_size", party_size)
	sim.choose(key, "talk_fee")
	sim.choose(key, "accept_fee")
	return sim.post_quest(quest_id)


## Posts q1, forces the margin, and dispatches the party. Returns the party id.
static func post_and_dispatch(sim: Simulation, member_ids: Array, margin: int) -> int:
	post(sim, "q1", "D")
	force_margin(sim, "q1", member_ids, margin)
	return int(sim.dispatch("q1", member_ids)["party_id"])


static func end_days(sim: Simulation, count: int) -> void:
	for i: int in range(count):
		sim.end_day()


static func end_days_until(sim: Simulation, day: int) -> void:
	while sim.calendar.day < day and not sim.campaign_over:
		sim.end_day()
