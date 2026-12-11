extends GutTest
## Seeding the world (regional map M8; regional-map-build-brief.md section
## 10): a regular job's cause goes on the true map before anyone hears of it
## (SEE-2), and reaches the desk by its reporting mode (SEE-3, SEE-4): a job
## in town walks in, one at a village walks in or is noticed first, one at a
## cave must be noticed. Unnoticed, it grows and strikes (SEE-6), or ends on
## its own (SEE-7); a mover comes toward its place (SEE-5); and the pacing
## rule keeps work at the desk (SEE-9).

const H := preload("res://tests/helpers.gd")
const ON := {"region.enabled": true, "route.enabled": true, "nav.enabled": true, "map.enabled": true,
	"notice.enabled": true, "seed.enabled": true, "intake.min_slips_per_day": 0, "intake.max_slips_per_day": 0,
	"seed.work_least": 0, "seed.end_percent": 0, "trade.visit_chance_percent": 0, "work_requests.chance_percent": 0}
## Nobody passing ever notices anything.
const UNSEEN := {"seed.passing_base": 0, "seed.passing_per_size": 0}


func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(UNSEEN, true)
	all.merge(overrides, true)
	var quests := [
		H.quest("town", {"place": "homes", "true_rank": "E", "visible_tags": ["traps"]}),
		H.quest("village", {"region_place": "westcombe", "visible_tags": ["undead"]}),
		H.quest("quiet_village", {"region_place": "westcombe", "visible_tags": ["negotiation"]}),
		H.quest("cave", {"region_place": "forgotten_rook", "true_rank": "D", "visible_tags": ["wilderness"]}),
	]
	var data := H.custom_data(quests, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Rogue", "D")], all)
	return Simulation.new(data, 1)


func _cell(place: String) -> Vector2i:
	var spot: Dictionary = Region.map().places[place]
	return Vector2i(int(spot["x"]), int(spot["y"]))


## Ends days until the morning of a day.
func _to(sim: Simulation, day: int) -> void:
	while sim.calendar.day < day:
		sim.end_day()


func _in(sim: Simulation, def_id: String) -> bool:
	return sim.intake.any(func(quest_id: String) -> bool: return (sim.quests[quest_id] as Quest).def_id == def_id)


func test_with_seeding_off_a_slip_walks_in_as_before() -> void:
	var sim := _sim({"seed.enabled": false, "intake.min_slips_per_day": 1, "intake.max_slips_per_day": 1})
	assert_eq(sim.intake.size(), 1, "the first morning's slip came in at once")
	assert_true(Seeding.causes(sim).is_empty())
	assert_false(Seeding.on(sim.tuning))


func test_a_jobs_mode_is_by_the_kind_of_its_place() -> void:
	var sim := _sim()
	var tuning := sim.tuning
	assert_eq(Seeding.mode_of(tuning, sim.data.quest_def("town"), "", false), Seeding.WALKS_IN, "a job in town")
	assert_eq(Seeding.mode_of(tuning, sim.data.quest_def("village"), "village", true), Seeding.EITHER)
	assert_eq(Seeding.mode_of(tuning, sim.data.quest_def("cave"), "cave", true), Seeding.NOTICED, "nobody lives there")
	var own := sim.data.quest_def("cave").duplicate()
	own["reporting"] = Seeding.WALKS_IN
	assert_eq(Seeding.mode_of(tuning, own, "cave", true), Seeding.WALKS_IN, "the quest's own word first")


func test_a_job_in_town_walks_in_on_its_day() -> void:
	var sim := _sim({"seed.walk_in_days": [1, 1]})
	var record := Seeding.plant(sim, "town")
	assert_eq([str(record["mode"]), int(record["x"])], [Seeding.WALKS_IN, -1], "in town, off the map")
	assert_false(_in(sim, "town"), "not yet")
	assert_has(Seeding.waiting_defs(sim), "town")
	_to(sim, sim.calendar.day + 1)
	assert_true(_in(sim, "town"), "its client walked in")
	assert_eq(str(record["stage"]), Seeding.STRUCK)
	assert_eq(str(record["quest_id"]), sim.intake[0])


func test_at_a_village_the_client_comes_or_word_comes_sooner() -> void:
	var sim := _sim({"seed.either_days": [4, 4]})
	var first := sim.calendar.day
	var record := Seeding.plant(sim, "quiet_village")
	assert_eq(str(record["mode"]), Seeding.EITHER)
	assert_eq(int(record["walk_day"]), first + 4)
	assert_eq(Vector2i(int(record["x"]), int(record["y"])), _cell("westcombe"), "at its place on the true map")
	_to(sim, first + 1)
	Seeding.noticed(sim, str(record["id"]))
	assert_eq(int(record["walk_day"]), first + 2, "noticed, its client comes the next day")
	_to(sim, first + 2)
	assert_true(_in(sim, "quiet_village"))


func test_at_a_cave_it_waits_to_be_noticed() -> void:
	var sim := _sim({"seed.strike_days": [20, 20]})
	var first := sim.calendar.day
	var record := Seeding.plant(sim, "cave")
	assert_eq(str(record["mode"]), Seeding.NOTICED)
	assert_eq(int(record["walk_day"]), -1, "nobody is coming")
	_to(sim, first + 3)
	assert_false(_in(sim, "cave"))
	Seeding.noticed(sim, str(record["id"]))
	_to(sim, first + 4)
	assert_true(_in(sim, "cave"), "noticed, and the client came in the next day")
	assert_eq(int(record["grown"]), 0, "noticed in time, it never grew")


func test_unnoticed_it_grows_and_strikes_a_rank_harder() -> void:
	var sim := _sim({"seed.strike_days": [8, 8], "seed.grow_days": 5})
	var first := sim.calendar.day
	var record := Seeding.plant(sim, "cave")
	_to(sim, first + 5)
	assert_eq([int(record["grown"]), str(record["stage"])], [1, Seeding.GROWING], "nobody noticed (SEE-6)")
	assert_false(_in(sim, "cave"))
	_to(sim, first + 8)
	assert_true(_in(sim, "cave"), "it struck, and its client came in with the aftermath")
	var quest: Quest = sim.quests[str(record["quest_id"])]
	assert_eq(quest.true_rank, sim.data.rank_value("C"), "a rank harder than the D it was written")
	var loaded := Simulation.from_save(sim.data, sim.snapshot())
	assert_eq((loaded.quests[quest.id] as Quest).true_rank, sim.data.rank_value("C"), "and so after a load")


func test_some_end_on_their_own_and_come_back_to_the_pool() -> void:
	var sim := _sim({"seed.end_percent": 100, "seed.strike_days": [10, 10]})
	var first := sim.calendar.day
	var record := Seeding.plant(sim, "cave")
	var end := int(record["end_day"])
	assert_between(end, first + 1, first + 9, "before it would strike (SEE-7)")
	_to(sim, end)
	assert_eq(str(record["stage"]), Seeding.ENDED)
	assert_eq(int(record["closed_day"]), end)
	assert_false(_in(sim, "cave"), "nobody ever came")
	assert_false(Seeding.waiting_defs(sim).has("cave"))
	sim._refill_quest_pool()
	assert_has(sim.quest_pool, "cave", "it can be drawn again")


func test_a_cause_out_there_stays_out_of_the_pool() -> void:
	var sim := _sim()
	Seeding.plant(sim, "cave")
	sim._refill_quest_pool()
	assert_does_not_have(sim.quest_pool, "cave")
	assert_has(sim.quest_pool, "town")


func test_once_its_job_is_done_with_it_ends() -> void:
	var sim := _sim({"seed.walk_in_days": [0, 0]})
	var record := Seeding.plant(sim, "town")
	assert_true(_in(sim, "town"), "one due today walks in at once")
	var quest: Quest = sim.quests[str(record["quest_id"])]
	quest.status = Quest.Status.COMPLETED
	_to(sim, sim.calendar.day + 1)
	assert_eq(str(record["stage"]), Seeding.ENDED)


func test_a_mover_comes_toward_its_place_and_arrives_as_its_client_does() -> void:
	var sim := _sim({"seed.either_days": [4, 4]})
	var record := Seeding.plant(sim, "village")
	assert_true(bool(record["moves"]), "the dead walk")
	var first := int(record["begun"])
	var start := Vector2i(int(record["start_x"]), int(record["start_y"]))
	var place := _cell("westcombe")
	assert_almost_eq(Vector2(start - place).length(), float(sim.tuning.get_int("seed.move_cells")), 1.5, "set out from afar")
	assert_eq(Seeding.cell_on(record, first), start)
	assert_eq(Seeding.cell_on(record, first + 4), place, "there on the day its client walks in")
	var midway := Seeding.cell_on(record, first + 2)
	assert_lt(Vector2(midway - place).length(), Vector2(start - place).length(), "and nearer each day")
	assert_false(bool(Seeding.plant(sim, "quiet_village")["moves"]), "what does not move waits at its place")
	assert_false(bool(Seeding.plant(sim, "town")["moves"]))


func test_someone_passing_may_notice_it() -> void:
	var sim := _sim({"seed.passing_base": 100, "seed.strike_days": [20, 20], "seed.passing_cells": 64})
	var record := Seeding.plant(sim, "cave")
	_to(sim, sim.calendar.day + 1)
	assert_eq(int(record["noticed"]), sim.calendar.day, "seen by someone on the way (SEE-3)")
	_to(sim, sim.calendar.day + 1)
	assert_true(_in(sim, "cave"))


func test_the_pacing_rule_keeps_work_at_the_desk() -> void:
	var sim := _sim({"seed.work_least": 2})
	assert_eq(sim.intake.size(), 2, "on the first morning, two jobs walked in (SEE-9)")
	assert_true(Seeding.causes(sim).all(func(record: Dictionary) -> bool: return str(record["stage"]) == Seeding.STRUCK))


func test_drawing_from_the_pool_leans_to_plot_areas_and_small_town_work() -> void:
	var sim := _sim()
	var none: Array[Vector2i] = []
	assert_eq(Seeding.weight(sim, sim.data.quest_def("town"), none), 200, "an E-rank job in town")
	var bigger := sim.data.quest_def("town").duplicate()
	bigger["true_rank"] = "C"
	assert_eq(Seeding.weight(sim, bigger, none), 100)
	assert_eq(Seeding.weight(sim, sim.data.quest_def("cave"), none), 100)
	var near: Array[Vector2i] = [_cell("forgotten_rook") + Vector2i(3, 0)]
	assert_eq(Seeding.weight(sim, sim.data.quest_def("cave"), near), 200, "near a plot at work")


func test_a_party_can_notice_one_and_telling_it_brings_the_client() -> void:
	var sim := _sim({"seed.strike_days": [20, 20]})
	var record := Seeding.plant(sim, "cave")
	var found := RoadSights.things(sim).filter(func(thing: Dictionary) -> bool: return str(thing["id"]) == str(record["id"]))
	assert_eq(found.size(), 1, "on the true map for a party to notice")
	assert_eq(int(found[0]["size"]), 2, "a D-rank thing")
	var party := Party.new()
	party.id = 9
	party.report = {"road_sights": [{"thing": str(record["id"]), "who": "a1", "clear": true, "words": "something big",
		"x": int(record["x"]), "y": int(record["y"]), "day": sim.calendar.day, "told": true, "marked": false}]}
	RoadSights.heard(sim, party)
	assert_eq(int(record["noticed"]), sim.calendar.day)
	_to(sim, sim.calendar.day + 1)
	assert_true(_in(sim, "cave"), "the client came in the day after")
	assert_true(RoadSights.things(sim).filter(func(thing: Dictionary) -> bool:
		return str(thing["id"]) == str(record["id"])).is_empty(), "known now: nothing to notice")


func test_troubles_about_a_cell_make_it_more_dangerous() -> void:
	var sim := _sim()
	var rook := _cell("forgotten_rook")
	var trouble := {"id": "seed:9", "x": rook.x, "y": rook.y, "rank": 4, "place": "forgotten_rook", "from": 3, "to": -1}
	var state := {"day": 3, "raised_by": {}, "troubles": [trouble]}
	var near := rook + Vector2i(2, 1)
	assert_eq(Seeding.danger_near(state, near, 3, "", sim.data), 3, "a rank under the trouble's own (REG-5)")
	assert_eq(Seeding.danger_near(state, rook + Vector2i(3, 0), 3, "", sim.data), 0, "too far off")
	assert_eq(Seeding.danger_near(state, near, 2, "", sim.data), 0, "not there yet")
	assert_eq(Seeding.danger_near(state, near, 3, "forgotten_rook", sim.data), 0, "the job's own place is the work's")
	var two := {"day": 3, "troubles": [trouble, trouble.merged({"id": "seed:10", "rank": 2})]}
	assert_eq(Seeding.danger_near(two, near, 3, "", sim.data), 4, "several troubles make it worse")
	assert_eq(Seeding.danger_near({"day": 3, "raised_by": {}}, near, 3, "", sim.data), 0, "nothing seeded")


func test_a_trip_past_a_trouble_is_the_more_dangerous() -> void:
	var sim := _sim({"seed.walk_in_days": [0, 0]})
	var quest: Quest = sim.quests[str(Seeding.plant(sim, "town")["quest_id"])]
	var rook := _cell("forgotten_rook")
	var trip := {"cells": [[rook.x - 4, rook.y + 1, 0.0], [rook.x - 1, rook.y + 1, 0.5], [rook.x - 4, rook.y + 1, 1.0]],
		"turn": 1}
	var quiet := Roads.from_trip(trip, quest, sim.data, {"day": 1, "raised_by": {}}, 1)
	var trouble := {"id": "seed:9", "x": rook.x, "y": rook.y, "rank": 7, "place": "forgotten_rook", "from": 1, "to": -1}
	var troubled := Roads.from_trip(trip, quest, sim.data, {"day": 1, "raised_by": {}, "troubles": [trouble]}, 1)
	assert_eq(int(troubled["danger_rank"]), 6, "an S-rank trouble beside the way")
	assert_lt(int(quiet["danger_rank"]), 6)
	assert_has(RoadNotes.state(sim), "troubles", "the walk reads what is out there")


func test_at_the_wrong_place_a_party_finds_what_is_there() -> void:
	var sim := _sim({"seed.strike_days": [20, 20]})
	var record := Seeding.plant(sim, "cave")
	var rook := _cell("forgotten_rook")
	var state := RoadNotes.state(sim)
	var cells := [[rook.x - 4, rook.y, 0.0], [rook.x - 1, rook.y + 1, 1.0], [rook.x - 4, rook.y, 2.0]]
	var trip := {"cells": cells, "turn": 1, "reached": Navigation.WRONG_PLACE, "wrong_cell": [rook.x - 1, rook.y + 1]}
	Seeding.found(trip, state, "westcombe", sim.data, sim.calendar.day)
	assert_eq(str(trip.get("found", "")), str(record["id"]), "whatever the true map held there (ARR-3)")
	var mine := {"cells": cells, "turn": 1, "reached": Navigation.WRONG_PLACE, "wrong_cell": [rook.x - 1, rook.y + 1]}
	Seeding.found(mine, state, "forgotten_rook", sim.data, sim.calendar.day)
	assert_false(mine.has("found"), "not the job's own cause")
	var far := {"cells": cells, "turn": 1, "reached": Navigation.WRONG_PLACE, "wrong_cell": [rook.x - 4, rook.y]}
	Seeding.found(far, state, "westcombe", sim.data, sim.calendar.day)
	assert_false(far.has("found"), "nothing near where they stopped")
	var site := {"cells": cells, "turn": 1, "reached": Navigation.SITE, "wrong_cell": []}
	Seeding.found(site, state, "westcombe", sim.data, sim.calendar.day)
	assert_false(site.has("found"))


func test_what_a_party_found_at_the_wrong_place_it_tells_unasked() -> void:
	var sim := _sim({"seed.strike_days": [20, 20], "seed.walk_in_days": [0, 0]})
	var quest: Quest = sim.quests[str(Seeding.plant(sim, "village", Seeding.WALKS_IN)["quest_id"])]
	var record := Seeding.plant(sim, "cave")
	var rook := _cell("forgotten_rook")
	var party := Party.new()
	party.id = 4
	party.quest_id = quest.id
	party.member_ids.assign(["a1", "a2"])
	party.lead_id = "a1"
	party.depart_day = sim.calendar.day
	party.trip = {"cells": [[rook.x - 4, rook.y, 0.0], [rook.x - 1, rook.y + 1, 1.0], [rook.x - 4, rook.y, 2.0]], "turn": 1,
		"reached": Navigation.WRONG_PLACE, "wrong_cell": [rook.x - 1, rook.y + 1], "found": str(record["id"])}
	var survivors: Array[Adventurer] = [sim.find_adventurer("a1"), sim.find_adventurer("a2")]
	var seen := RoadSights.look(sim, party, quest, survivors).filter(func(sight: Dictionary) -> bool:
		return str(sight["thing"]) == str(record["id"]))
	assert_eq(seen.size(), 1, "found for sure")
	var sight: Dictionary = seen[0]
	assert_true(bool(sight["found"]))
	assert_true(bool(sight["clear"]), "they had a good look")
	assert_true(bool(sight["volunteered"]), "it is what the trip came to")
	assert_eq(Vector2i(int(sight["x"]), int(sight["y"])), rook, "the marker at the thing")
	var hints: Array = sim.data.road_notes["seen"]["hint"]["found"]
	assert_true(hints.any(func(line: String) -> bool: return line.format({"place": sight["place"]}) == str(sight["hint"])))


func test_what_ended_long_ago_is_forgotten() -> void:
	var sim := _sim({"seed.end_percent": 100, "seed.strike_days": [4, 4], "seed.keep_days": 2})
	var record := Seeding.plant(sim, "cave")
	var end := int(record["end_day"])
	_to(sim, end + 2)
	assert_has(Seeding.causes(sim), record, "kept a while, for parties still out")
	_to(sim, end + 3)
	assert_does_not_have(Seeding.causes(sim), record)


func test_a_plots_job_in_play_is_a_trouble_at_its_place() -> void:
	var sim := _sim()
	var quest := Quest.from_def(sim.data.quest_def("cave"), sim.data, 1)
	quest.id = "plot:the_drive:m1_rook"
	quest.def_id = quest.id
	quest.status = Quest.Status.POSTED
	sim.quests[quest.id] = quest
	var found := Seeding.troubles(sim).filter(func(thing: Dictionary) -> bool:
		return str(thing["id"]) == Seeding.JOB + quest.id)
	assert_eq(found.size(), 1, "placed on the true map as it appears (SEE-8)")
	assert_eq(int(found[0]["rank"]), quest.true_rank)
	assert_eq(Vector2i(int(found[0]["x"]), int(found[0]["y"])), _cell("forgotten_rook"))
	quest.status = Quest.Status.COMPLETED
	assert_true(Seeding.troubles(sim).filter(func(thing: Dictionary) -> bool:
		return str(thing["id"]) == Seeding.JOB + quest.id).is_empty(), "gone once it is done with")
