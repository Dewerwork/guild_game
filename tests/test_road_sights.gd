extends GutTest
## On the road (regional map M7; regional-map-build-brief.md section 10):
## what the true map holds near a party's trip, on the day the trip passed it,
## can be noticed (ROD-1, ROD-2, FIX-2), from how close the trip came, how big
## it is, and the party's Survival, Perception, Stealth and Wilderness. The
## one who saw it hints at it in the debrief, unasked or when asked how the
## road was, and asking what it was gives the detail and the marker (ROD-3).

const H := preload("res://tests/helpers.gd")
const ON := {"region.enabled": true, "route.enabled": true, "nav.enabled": true, "map.enabled": true,
	"notice.enabled": true, "resolution.layers": true}
## Every thing near enough is seen.
const SURE := {"notice.least": 100, "notice.most": 100}
## The drive's first slip's cause: at Forgotten Rook, rank E, beasts.
const ROOK := "the_drive:m1_rook:m1_rook"
const ROOK_PLACE := "forgotten_rook"
const CLEAR_WORDS := "something big laired up"
const VAGUE_WORDS := "something not right"


func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	var sim := H.quiet_sim({"region_place": "westcombe", "party_size": 2, "visible_tags": []},
		[H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Rogue", "D")], all)
	H.post(sim, "q1", "D", 2)
	sim.plot_world = PlotWorld.new()
	return sim


## The cause at the rook open from a day (today if none is given).
func _open(sim: Simulation, opened: int = -1) -> void:
	sim.plot_world.causes[ROOK] = {"opened": sim.calendar.day if opened < 0 else opened, "closed": "", "closed_day": -1}


func _rook() -> Vector2i:
	var place: Dictionary = Region.map().places[ROOK_PLACE]
	return Vector2i(int(place["x"]), int(place["y"]))


## A trip that comes within `off` cells of the rook on its way out, on its
## second day, and goes home well clear of it.
func _cells(off: int) -> Array:
	var rook := _rook()
	return [[rook.x - 6, rook.y + off, 0.0], [rook.x - 3, rook.y + off, 0.5], [rook.x, rook.y + off, 1.0],
		[rook.x - 3, rook.y + off + 5, 2.0], [rook.x - 6, rook.y + off + 5, 2.5]]


func _party(sim: Simulation, cells: Array, id: int = 4) -> Party:
	var party := Party.new()
	party.id = id
	party.quest_id = "q1"
	party.member_ids.assign(["a1", "a2"])
	party.lead_id = "a1"
	for member_id: String in party.member_ids:
		party.fates[member_id] = Outcome.FATE_NONE
	party.depart_day = sim.calendar.day
	party.trip = {"cells": cells, "turn": 2}
	return party


func _survivors(sim: Simulation) -> Array[Adventurer]:
	return [sim.find_adventurer("a1"), sim.find_adventurer("a2")] as Array[Adventurer]


func _look(sim: Simulation, party: Party) -> Array[Dictionary]:
	return RoadSights.look(sim, party, sim.quests["q1"], _survivors(sim))


func _sharp(sim: Simulation, adventurer_id: String, rating: int) -> void:
	var sheet := sim.find_adventurer(adventurer_id).sheet
	(sheet.get_or_add("field_skills", {}) as Dictionary)["perception"] = rating


## The sight markers as the map draws them.
func _sight_marks(sim: Simulation) -> Array:
	return (MapNotes.view(sim)["markers"] as Array).filter(func(mark: Dictionary) -> bool:
		return str(mark.get("kind", "")) == "sight")


func test_the_true_map_holds_the_plots_open_causes_at_their_places() -> void:
	var sim := _sim()
	sim.plot_world = null
	assert_eq(RoadSights.things(sim), [] as Array[Dictionary], "no plot, nothing")
	sim.plot_world = PlotWorld.new()
	_open(sim)
	var found := RoadSights.things(sim)
	assert_eq(found.size(), 1)
	var thing: Dictionary = found[0]
	assert_eq(str(thing["id"]), RoadSights.CAUSE + ROOK)
	assert_eq(Vector2i(int(thing["x"]), int(thing["y"])), _rook(), "at its region place")
	assert_eq(int(thing["size"]), 1, "an E-rank thing is small (notice.size_by_rank)")
	assert_has(thing["tags"], "beasts")
	assert_eq([int(thing["from"]), int(thing["to"])], [sim.calendar.day, -1])
	sim.plot_world.causes[ROOK].merge({"closed": Causes.GONE, "closed_day": sim.calendar.day + 4}, true)
	thing = RoadSights.things(sim)[0]
	assert_eq(int(thing["to"]), sim.calendar.day + 4, "it keeps when it ended")
	assert_true(RoadSights.there_on(thing, sim.calendar.day + 3))
	assert_false(RoadSights.there_on(thing, sim.calendar.day + 4))
	assert_false(RoadSights.there_on(thing, sim.calendar.day - 1), "nor before it began")


func test_a_party_passing_near_notices_it_and_one_passing_far_does_not() -> void:
	var sim := _sim(SURE)
	_open(sim)
	var seen := _look(sim, _party(sim, _cells(2)))
	assert_eq(seen.size(), 1, "two cells off")
	assert_eq(str(seen[0]["thing"]), RoadSights.CAUSE + ROOK)
	assert_eq(str(seen[0]["stretch"]), RoadSights.OUT)
	assert_eq(int(seen[0]["day"]), sim.calendar.day + 1, "the day the trip came closest")
	assert_eq([bool(seen[0]["hinted"]), bool(seen[0]["told"]), bool(seen[0]["marked"])], [false, false, false])
	assert_true(_look(sim, _party(sim, _cells(4))).is_empty(), "farther than notice.within_cells")
	var rook := _rook()
	var home := _look(sim, _party(sim, [[rook.x - 6, rook.y + 9, 0.0], [rook.x - 6, rook.y + 9, 0.5],
		[rook.x - 6, rook.y + 9, 1.0], [rook.x - 1, rook.y + 1, 2.0]]))
	assert_eq(str(home[0]["stretch"]), RoadSights.HOME, "after the turn, on the way home")


func test_only_what_was_there_the_day_they_passed_is_seen() -> void:
	var sim := _sim(SURE)
	var today := sim.calendar.day
	var rook := _rook()
	# Near it only on their second day out.
	var cells := [[rook.x - 8, rook.y, 0.0], [rook.x, rook.y + 1, 1.0], [rook.x - 8, rook.y + 8, 2.0]]
	_open(sim, today + 2)
	assert_true(_look(sim, _party(sim, cells)).is_empty(), "it began after they passed (FIX-2)")
	_open(sim, today + 1)
	assert_eq(_look(sim, _party(sim, cells)).size(), 1, "it began the day they passed")
	_open(sim, 0)
	sim.plot_world.causes[ROOK].merge({"closed": Causes.GONE, "closed_day": today + 1}, true)
	assert_true(_look(sim, _party(sim, cells)).is_empty(), "it ended the day they passed")
	sim.plot_world.causes[ROOK]["closed_day"] = today + 2
	assert_eq(_look(sim, _party(sim, cells)).size(), 1, "it ended the day after")


func test_the_job_itself_is_not_seen_on_the_road() -> void:
	var sim := _sim(SURE)
	_open(sim)
	(sim.quests["q1"] as Quest).region_place = ROOK_PLACE
	assert_true(_look(sim, _party(sim, _cells(0))).is_empty(), "the debrief tells of the job")


func test_with_noticing_off_nothing_is_seen() -> void:
	var sim := _sim({"notice.enabled": false, "notice.least": 100, "notice.most": 100})
	_open(sim)
	assert_true(_look(sim, _party(sim, _cells(0))).is_empty())
	assert_false(RoadSights.on(_sim({"map.enabled": false}).tuning), "and none without the clerk's map")


func test_the_chance_grows_with_size_closeness_and_the_partys_skills() -> void:
	var tuning := _sim().tuning
	var base := RoadSights.chance(tuning, 2, 2, {}, 0)
	assert_gt(RoadSights.chance(tuning, 4, 2, {}, 0), base, "an army more than a lone wolf")
	assert_gt(RoadSights.chance(tuning, 2, 0, {}, 0), base, "nearer the path")
	for skill: String in ["survival", "perception", "stealth"]:
		assert_gt(RoadSights.chance(tuning, 2, 2, {skill: 2}, 0), base, skill)
		assert_lt(RoadSights.chance(tuning, 2, 2, {skill: -2}, 0), base, skill + ", poor")
	assert_gt(RoadSights.chance(tuning, 2, 2, {}, 2), base, "wilderness")
	var best := {"survival": 3, "perception": 3, "stealth": 3}
	assert_eq(RoadSights.chance(tuning, 5, 0, best, 3), tuning.get_int("notice.most"))
	var worst := {"survival": -3, "perception": -3, "stealth": -3}
	assert_eq(RoadSights.chance(tuning, 1, 3, worst, -3), tuning.get_int("notice.least"))


func test_the_roll_is_the_partys_own_and_some_parties_miss_it() -> void:
	var sim := _sim()
	_open(sim)
	var seen := 0
	for id: int in range(1, 101):
		var once := _look(sim, _party(sim, _cells(0), id)).size()
		assert_eq(_look(sim, _party(sim, _cells(0), id)).size(), once, "the same party, the same roll")
		seen += once
	var chance := RoadSights.chance(sim.tuning, 1, 0, FieldSkills.pools(_survivors(sim), sim.data),
		int(RoutePlans.party_terms(_survivors(sim), sim.data)["wilderness"]))
	assert_between(seen, chance - 20, chance + 20, "about the chance in a hundred (%d%%)" % chance)


func test_the_sharpest_saw_it_clearly_and_puts_it_at_the_thing() -> void:
	var sim := _sim(SURE)
	_open(sim)
	_sharp(sim, "a2", 2)
	var seen: Dictionary = _look(sim, _party(sim, _cells(2)))[0]
	assert_eq(str(seen["who"]), "a2", "the best Perception back")
	assert_true(bool(seen["clear"]), "at notice.clear_at or better")
	assert_eq(str(seen["words"]), CLEAR_WORDS, "by its first tag that seen.clear names")
	assert_eq(Vector2i(int(seen["x"]), int(seen["y"])), _rook(), "where it is")
	assert_eq(str(seen["place"]), "Forgotten Rook")
	assert_string_contains(str(seen["hint"]), "Forgotten Rook")
	assert_string_contains(str(seen["question"]), "Forgotten Rook")
	assert_string_starts_with(str(seen["detail"]), "Something big laired up")
	assert_true(bool(seen["volunteered"]), "honest and not reserved")


func test_one_who_saw_it_dimly_is_vague_and_puts_it_where_they_were() -> void:
	var sim := _sim(SURE)
	_open(sim)
	var seen: Dictionary = _look(sim, _party(sim, _cells(3)))[0]
	assert_eq(str(seen["who"]), "a1", "nobody sharper: the lead")
	assert_false(bool(seen["clear"]))
	assert_eq(str(seen["words"]), VAGUE_WORDS)
	var passed: Array = _cells(3)[1]
	assert_eq(Vector2i(int(seen["x"]), int(seen["y"])), Vector2i(int(passed[0]), int(passed[1])),
		"where they first came closest to it")
	assert_eq(str(seen["place"]), RoadSights.place_near(Vector2i(int(passed[0]), int(passed[1]))))
	assert_string_contains(str(seen["detail"]), "Something not right")


func test_a_quiet_one_keeps_it_until_asked() -> void:
	var sim := _sim(SURE)
	_open(sim)
	_sharp(sim, "a2", 2)
	sim.find_adventurer("a2").temperament_overrides["sociability"] = 0
	assert_false(bool(_look(sim, _party(sim, _cells(2)))[0]["volunteered"]), "reserved (ROD-3)")


## Sends the party, brings it home, and walks it past the rook before it is
## heard. The debrief's key, or "" when the party did not come home.
func _debriefed(sim: Simulation) -> String:
	sim.offer("q1", ["a1", "a2"], [])
	assert_true(sim.dispatch("q1", ["a1", "a2"], [])["ok"])
	var party: Party = sim.parties[0]
	H.end_days_until(sim, party.return_day)
	if not party.returns:
		return ""
	_open(sim, 0)
	party.trip = {"cells": _cells(2), "turn": 2}
	assert_true(bool(sim.debrief(party.id)["ok"]))
	return Simulation.debrief_key(party.id)


func _said_by(sim: Simulation, key: String, adventurer_id: String, words: String) -> Array:
	var name := sim.find_adventurer(adventurer_id).name
	return (sim.conversations[key] as Conversation).transcript.filter(func(entry: Dictionary) -> bool:
		return str(entry["name"]) == name and str(entry["text"]).contains(words))


func test_at_the_debrief_they_hint_and_asking_puts_it_on_the_map() -> void:
	var sim := _sim(SURE)
	_sharp(sim, "a2", 2)
	var key := _debriefed(sim)
	if key.is_empty():
		pending("the party did not come home")
		return
	assert_eq(_said_by(sim, key, "a2", "Forgotten Rook").size(), 1, "the one who saw it hints, unasked")
	assert_true(_sight_marks(sim).is_empty(), "nothing on the map until asked")
	var asked := sim.choose(key, "sight_ask_0")
	assert_true(bool(asked["ok"]), "asked what it was: %s" % asked)
	assert_eq(_said_by(sim, key, "a2", "Something big laired up").size(), 1, "the detail")
	var marks := _sight_marks(sim)
	assert_eq(marks.size(), 1)
	var mark: Dictionary = marks[0]
	assert_eq(str(mark["level"]), "reported", "a debrief (MRK-3)")
	assert_eq(Vector2i(int(mark["x"]), int(mark["y"])), _rook())
	assert_string_starts_with(str(mark["texts"][0]), CLEAR_WORDS + ", seen day")
	assert_string_contains(str(mark["texts"][0]), sim.find_adventurer("a2").name)
	assert_false(bool(sim.choose(key, "sight_ask_0")["ok"]), "asked once")


func test_a_quiet_one_tells_it_when_asked_about_the_road() -> void:
	var sim := _sim(SURE)
	_sharp(sim, "a2", 2)
	sim.find_adventurer("a2").temperament_overrides["sociability"] = 0
	var key := _debriefed(sim)
	if key.is_empty():
		pending("the party did not come home")
		return
	assert_true(_said_by(sim, key, "a2", "Forgotten Rook").is_empty(), "nothing unasked")
	assert_false(bool(sim.choose(key, "sight_ask_0")["ok"]), "nothing to ask about yet")
	assert_true(bool(sim.choose(key, "ask_road")["ok"]))
	assert_eq(_said_by(sim, key, "a2", "Forgotten Rook").size(), 1, "asked how the road was, they say it")
	assert_true(bool(sim.choose(key, "sight_ask_0")["ok"]))
	assert_eq(_sight_marks(sim).size(), 1)


func test_a_vague_report_then_a_clear_one_moves_the_marker_and_two_confirm() -> void:
	var sim := _sim()
	var thing := RoadSights.CAUSE + ROOK
	var near := _rook() + Vector2i(-2, 2)
	MapNotes.hear_sight(sim, thing, VAGUE_WORDS, false, RoadNotes.DEBRIEF, "Hob", "party:1", near, 3)
	var mark: Dictionary = _sight_marks(sim)[0]
	assert_eq(Vector2i(int(mark["x"]), int(mark["y"])), near)
	assert_eq(str(mark["level"]), "reported")
	MapNotes.hear_sight(sim, thing, CLEAR_WORDS, true, RoadNotes.DEBRIEF, "Wren", "party:2", _rook(), 2)
	var marks := _sight_marks(sim)
	assert_eq(marks.size(), 1, "the same thing")
	mark = marks[0]
	assert_eq(Vector2i(int(mark["x"]), int(mark["y"])), _rook(), "moved to where it was seen clearly")
	assert_string_starts_with(str(mark["texts"][0]), CLEAR_WORDS, "in the clearer words")
	assert_eq(int(mark["seen_day"]), 3, "seen last on the later day")
	assert_eq(str(mark["level"]), "confirmed", "two parties (MRK-3)")
	MapNotes.hear_sight(sim, thing, VAGUE_WORDS, false, RoadNotes.DEBRIEF, "Hob", "party:3", near, 4)
	mark = _sight_marks(sim)[0]
	assert_eq(Vector2i(int(mark["x"]), int(mark["y"])), _rook(), "a vague one later moves nothing")
	assert_true(MapNotes.danger_from(sim, [mark] as Array[Dictionary]).has(_rook()), "it raises the danger guess")
