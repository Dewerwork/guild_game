extends GutTest
## World effects (plot P10 brief; EFF-1 to EFF-6): what a stage, a band or an
## agent's reaction does to the town. A road's danger and the intake's mix
## last while their source does; a posting comes in on its day; a notice is
## in the morning's notices; a stage's hall mood is overheard; a band's
## standing moves a group's view of the guild. Prices wait for the market.
## The sample changed one way where a rule needs it.

const P := preload("res://tests/plot_helpers.gd")
const H := preload("res://tests/helpers.gd")

const SEED := 1
const PLOT := "barrow_rising"
const FIRST := "first_signs"
const SECOND := "the_dead_walk"
const ROAD := "north_road"
const UNDEAD := "undead"
const PLAIN_QUEST := "q001"
const UNDEAD_QUEST := "q007"
const ROW := "tanners_row"
const MOOD := "Nobody walks the lanes after dark now."
const NOTICE := "The ford on the Hollin road is shut until the water drops."


func _sim(change: Callable = Callable(), overrides: Dictionary = {}) -> Simulation:
	var settings := {"calendar.months_in_campaign": 6}
	settings.merge(overrides, true)
	var data := P.plot_data(settings)
	if change.is_valid():
		data = P.plot_content_with(change, data)
	return Simulation.new(data, SEED)


## A campaign with the sample's first plot running.
func _started(change: Callable = Callable(), overrides: Dictionary = {}) -> Simulation:
	var sim := _sim(change, overrides)
	assert_true(P.play_until(sim, _running, 5), "the plot started")
	return sim


func _running(sim: Simulation) -> bool:
	return not P.running(sim).is_empty()


func _world(sim: Simulation) -> PlotWorld:
	return sim.plot_world


func _plot(sim: Simulation) -> Dictionary:
	return PlotContent.plot(sim.data, PLOT)


func _stage(content: Dictionary, index: int) -> Dictionary:
	return P.plot_in(content, PLOT)["stages"][index]


## How far the plot has raised a road, over its raises and lowerings.
func _raised(sim: Simulation, road: String = ROAD) -> int:
	var by := 0
	for entry: Dictionary in sim.road_raises.get(road, []):
		if str(entry["source"]) == "plot:%s" % PLOT:
			by += int(entry["by"])
	return by


func _road(danger: int) -> Dictionary:
	return {"kind": "road", "road": ROAD, "danger": danger}


func _first_stage_road(content: Dictionary) -> void:
	_stage(content, 0)["effects"] = [_road(2)]


func _standings(sim: Simulation) -> Array:
	return sim.events.events.filter(_is_standing)


func _is_standing(event: Dictionary) -> bool:
	return str(event["type"]) == "plot_standing"


func _plot_notices(notices: Array[Dictionary]) -> Array:
	var out: Array = []
	for notice: Dictionary in notices:
		if str(notice["type"]) == PlotDesk.NOTICE:
			out.append(str(notice["text"]))
	return out


# --- Roads (EFF-1) ---------------------------------------------------------------


func test_a_stage_raises_a_road_while_it_lasts() -> void:
	var sim := _started(_first_stage_road)
	assert_eq(P.running(sim)["stage"], FIRST)
	assert_eq(_raised(sim), 2, "raised from the plot's first day")
	assert_eq(int(RoadNotes.road_now(ROAD, sim)["raised"]), 2, "as the road is read for a job")
	WorldEffects.stage_changed(sim, _plot(sim), FIRST, SECOND)
	assert_eq(_raised(sim), 0, "brought down as the stage turns")
	assert_eq(_world(sim).effects, [], "nothing of the stage lasts")


func test_a_band_road_lasts_until_the_plot_ends() -> void:
	var sim := _started()
	WorldEffects.from_band(sim, PLOT, {"effects": [_road(1)], "standing": []})
	assert_eq(_raised(sim), 1)
	WorldEffects.stage_changed(sim, _plot(sim), FIRST, SECOND)
	assert_eq(_raised(sim), 1, "a band's lasts past the stage")
	WorldEffects.ended(sim, PLOT)
	assert_eq(_raised(sim), 0, "and ends with the plot")


func test_the_plots_end_brings_its_roads_down() -> void:
	var sim := _started(_first_stage_road)
	var plot := _plot(sim)
	for track: Dictionary in plot["tracks"]:
		P.running(sim)["tracks"][track["id"]]["value"] = int(track["threshold"])
	P.play_days(sim, 2)
	assert_false(_world(sim).history.is_empty(), "the plot ended")
	assert_eq(_raised(sim), 0)


func test_the_inspector_lists_what_lasts() -> void:
	var sim := _started(_first_stage_road)
	assert_eq(WorldEffects.debug(sim), ["road %s +2 (%s, stage %s, from day %d)" % [ROAD, PLOT, FIRST,
		int(_world(sim).effects[0]["day"])]] as Array[String])
	assert_eq(Plots.debug(sim)["effects"], WorldEffects.debug(sim))


# --- The intake's mix (EFF-3) -------------------------------------------------


func test_without_a_mix_the_pick_is_the_even_draw() -> void:
	var sim := _started()
	var copy := RandomNumberGenerator.new()
	copy.seed = sim.rng.seed
	copy.state = sim.rng.state
	for i: int in range(10):
		assert_eq(WorldEffects.pick(sim), copy.randi_range(0, sim.quest_pool.size() - 1), "one roll, as before")


func test_without_plots_the_pick_is_the_even_draw() -> void:
	var sim := Simulation.new(H.content_data({}), SEED)
	assert_null(sim.plot_world)
	var copy := RandomNumberGenerator.new()
	copy.seed = sim.rng.seed
	copy.state = sim.rng.state
	assert_eq(WorldEffects.pick(sim), copy.randi_range(0, sim.quest_pool.size() - 1))
	assert_eq(WorldEffects.mix(sim), [] as Array[Dictionary])


func test_a_mix_weights_the_intake_while_its_stage_lasts() -> void:
	var sim := _started()
	sim.quest_pool.assign([PLAIN_QUEST, UNDEAD_QUEST])
	WorldEffects.apply(sim, [{"kind": "mix", "tag": UNDEAD, "weight": 1000000}], PLOT, FIRST)
	assert_eq(WorldEffects.mix(sim), [{"tag": UNDEAD, "place": "", "weight": 1000000}] as Array[Dictionary])
	var undead := 0
	for i: int in range(20):
		if WorldEffects.pick(sim) == 1:
			undead += 1
	assert_gt(undead, 18, "the undead job nearly always")
	WorldEffects.stage_changed(sim, _plot(sim), FIRST, SECOND)
	assert_eq(WorldEffects.mix(sim), [] as Array[Dictionary], "gone with the stage")


func test_a_mix_below_nothing_never_draws_its_jobs() -> void:
	var sim := _started()
	sim.quest_pool.assign([PLAIN_QUEST, UNDEAD_QUEST])
	WorldEffects.apply(sim, [{"kind": "mix", "tag": UNDEAD, "weight": -100}], PLOT, FIRST)
	for i: int in range(10):
		assert_eq(WorldEffects.pick(sim), 0)


# --- Standing (EFF-4) -----------------------------------------------------------


func test_a_group_is_the_town_a_place_or_one_person() -> void:
	var sim := _started()
	var town := WorldEffects.group(sim, WorldEffects.TOWN)
	var row := WorldEffects.group(sim, ROW)
	assert_false(row.is_empty(), "someone lives or works on the row")
	assert_lt(row.size(), town.size())
	for person_id: String in row:
		assert_has(town, person_id)
	assert_eq(WorldEffects.group(sim, row[0]), [row[0]] as Array[String])
	assert_eq(WorldEffects.group(sim, "nowhere_at_all"), [] as Array[String])


func test_a_band_standing_moves_the_groups_view_of_the_guild() -> void:
	var sim := _started(Callable(), {"repute.enabled": true})
	var row := WorldEffects.group(sim, ROW)
	var person: Townsperson = sim.town[row[0]]
	var before := Repute.of(sim, person)
	WorldEffects.from_band(sim, PLOT, {"effects": [], "standing": [{"group": ROW, "by": 3}]})
	var written := _standings(sim)
	assert_eq(written.size(), 1, "one event for the group")
	assert_eq(written[0]["facts"], {"plot": PLOT, "group": ROW, "by": "3"})
	assert_eq((written[0]["people"] as Dictionary).keys().size(), row.size(), "everyone on the row")
	person.guild_view_day = -1
	assert_gt(Repute.of(sim, person), before, "their view of the guild rose")


func test_a_standing_is_held_to_five_and_nothing_for_nobody() -> void:
	var sim := _started()
	WorldEffects.move_standing(sim, PLOT, ROW, 9)
	assert_eq(_standings(sim)[0]["facts"]["by"], "5")
	WorldEffects.move_standing(sim, PLOT, "nowhere_at_all", 2)
	WorldEffects.move_standing(sim, PLOT, ROW, 0)
	assert_eq(_standings(sim).size(), 1)


# --- Postings and notices (EFF-5, EFF-6) --------------------------------------


func test_a_posting_comes_in_on_its_day() -> void:
	var sim := _started()
	var def_id := sim.quest_pool[0]
	sim.quest_pool.erase(def_id)
	var due := sim.calendar.day + 2
	WorldEffects.apply(sim, [{"kind": "posting", "quest": def_id, "days": 2}], PLOT)
	assert_eq(_world(sim).effects.size(), 1, "waiting")
	P.play_to(sim, due - 1)
	assert_false(sim.quests.has(Quest.instance_id(def_id, sim.calendar.month())), "not yet")
	P.play_to(sim, due)
	var quest_id := Quest.instance_id(def_id, sim.calendar.month())
	assert_true(sim.quests.has(quest_id), "came in")
	assert_has(sim.intake, quest_id, "and waits at the desk")
	assert_eq(_world(sim).effects, [], "done with")


func test_a_posting_of_a_job_in_play_does_not_come_twice() -> void:
	var sim := _started()
	var def_id := sim.quest_pool[0]
	sim.quest_pool.erase(def_id)
	DeskVisits.receive_slip(sim, def_id)
	var count := sim.quests.size()
	WorldEffects.apply(sim, [{"kind": "posting", "quest": def_id, "days": 0}], PLOT)
	P.play_days(sim, 1)
	assert_eq(sim.quests.values().filter(func(quest: Quest) -> bool: return quest.def_id == def_id).size(), 1)
	assert_true(sim.quests.size() >= count)
	assert_eq(_world(sim).effects, [], "dropped")


func test_a_notice_is_in_the_mornings_notices() -> void:
	var sim := _started()
	sim.take_notices()
	WorldEffects.apply(sim, [{"kind": "notice", "text": NOTICE}], PLOT)
	assert_eq(_plot_notices(sim.take_notices()), [NOTICE])
	assert_eq(_world(sim).effects, [], "a notice does not last")


func test_a_stages_hall_mood_is_overheard() -> void:
	var sim := _started(func(content: Dictionary) -> void: _stage(content, 1)["hall_mood"] = [MOOD])
	var heard := _world(sim).passing.size()
	WorldEffects.stage_changed(sim, _plot(sim), FIRST, SECOND)
	assert_eq(_world(sim).passing.size(), heard + 1)
	var line: Dictionary = _world(sim).passing.back()
	assert_eq([line["who"], line["text"], line["from_day"]], [WorldEffects.HALL_WHO, MOOD, sim.calendar.day + 1])


func test_a_price_does_nothing_yet() -> void:
	var sim := _started()
	var raises := sim.road_raises.duplicate(true)
	WorldEffects.apply(sim, [{"kind": "price", "item_kind": "food", "percent": 20}], PLOT)
	assert_eq(_world(sim).effects, [])
	assert_eq(sim.road_raises, raises)


# --- An agent's reaction ----------------------------------------------------------


func test_an_agent_reaction_carries_its_effects() -> void:
	var sim := _started(func(content: Dictionary) -> void: P.villain_in(content)["agents"][0]["reactions"] = [
		{"level": 3, "text": "Grieve has the north road watched.", "hall_talk": [], "effects": [_road(1)]}])
	sim.take_notices()
	Plots._add_awareness(sim, 3)
	assert_eq(_raised(sim), 1, "raised under the running plot")
	WorldEffects.ended(sim, PLOT)
	assert_eq(_raised(sim), 0, "until it ends")


# --- The checks -----------------------------------------------------------------


func test_the_checks_name_a_bad_effect() -> void:
	var data := P.plot_content_with(_bad_effects, P.plot_data())
	var problems := P.problems(data)
	for wanted: String in ["raises the road \"nowhere_road\", which is not a road in data/roads/.",
			"a road effect needs a danger, in ranks up or down.", "a price effect needs an item or an item_kind.",
			"a mix effect needs a tag or a place.", "posts the quest \"q999\", which is not a quest in data/quests/.",
			"a notice effect needs a text.", "names the group \"hollin\"; a group is town, a place or a townsperson.",
			"by should be from 1 to 5, up or down."]:
		assert_true(problems.any(func(line: String) -> bool: return line.contains(wanted)), wanted)


func test_good_effects_pass_the_checks() -> void:
	var data := P.plot_content_with(_good_effects, P.plot_data())
	assert_eq(P.problems(data), [] as Array[String])


func _bad_effects(content: Dictionary) -> void:
	_stage(content, 0)["effects"] = [{"kind": "road", "road": "nowhere_road", "danger": 0},
		{"kind": "price", "percent": 10}, {"kind": "mix", "weight": 50}, {"kind": "posting", "quest": "q999"},
		{"kind": "notice", "text": ""}]
	P.slip_in(content, PLOT, "hollin_graves", "graves")["bands"]["hollow"]["standing"] = [
		{"group": "hollin", "by": 1}, {"group": "town", "by": 9}]


func _good_effects(content: Dictionary) -> void:
	_stage(content, 0)["effects"] = [_road(1), {"kind": "mix", "tag": UNDEAD, "weight": 50},
		{"kind": "posting", "quest": PLAIN_QUEST, "days": 3}, {"kind": "notice", "text": NOTICE}]
	_stage(content, 1)["hall_mood"] = [MOOD]
	P.slip_in(content, PLOT, "hollin_graves", "graves")["bands"]["hollow"]["standing"] = [
		{"group": "town", "by": 1}, {"group": ROW, "by": -2}]
