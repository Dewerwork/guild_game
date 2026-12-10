extends GutTest
## The finale (plot P7 brief): the sample's night composed the morning it is
## set; the guild master at the counter when the clerk was forewarned, and at
## dusk either way; the watch's list; sending parties wave by wave, the steps
## of tiers, flags and helpers; parties back and sent again; fallen places and
## their people; dawn's result; deaths on the night kept out of the month
## review; what is not played played out at the day's end; a save mid-night;
## the checks; and nothing of it without plots.

const P := preload("res://tests/plot_helpers.gd")

const SEED := 1
const PLOT := "barrow_rising"
const NIGHT_KEY := "visit:finale:barrow_rising:night"
const ENTRY_KEY := "visit:finale:barrow_rising:entry"
const W1 := "barrow_rising/wave/first_wave"
const W2 := "barrow_rising/wave/second_wave"
const HOST := "graveyard_host"
const CIRCLE := "bone_circle"
const BELL := "bell_before_the_rising"
const BR := "Plot barrow_rising"


func _data(change: Callable = Callable(), overrides: Dictionary = {}) -> GameData:
	var settings := {"calendar.months_in_campaign": 6}
	settings.merge(overrides, true)
	var data := P.plot_data(settings)
	return P.plot_content_with(change, data) if change.is_valid() else data


func _world(sim: Simulation) -> PlotWorld:
	return sim.plot_world


func _night(sim: Simulation) -> Dictionary:
	return PlotFinale.night_state(sim)


func _plot(sim: Simulation) -> Dictionary:
	return PlotContent.plot(sim.data, PLOT)


func _part(sim: Simulation, id: String) -> Dictionary:
	return PlotFinale._part(_plot(sim), id)


func _key(sim: Simulation, fact: String) -> String:
	return CaseNotes.key_for(sim.data, PLOT, fact)


func _learn(sim: Simulation, fact: String) -> void:
	CaseNotes.learn(sim, _key(sim, fact), CaseNotes.NOTICED, "test", "reported")


## A campaign on the sample played to the morning of its finale's night. The
## tracks are filled from their first routes, so nothing shifts the parts;
## forewarned, the clerk knows the warning fact when the finale is set.
func _to_night(forewarned: bool = false, change: Callable = Callable(), overrides: Dictionary = {}) -> Simulation:
	var sim := Simulation.new(_data(change, overrides), SEED)
	P.play_to(sim, 3)
	var running := P.running(sim)
	running["tracks"]["risen_dead"]["value"] = 12
	running["tracks"]["risen_dead"]["by_route"] = {"hollin_dead": 12}
	running["tracks"]["binding_power"]["value"] = 8
	running["tracks"]["binding_power"]["by_route"] = {"stolen_stones": 8}
	_world(sim).known.erase(_key(sim, BELL))
	if forewarned:
		_learn(sim, BELL)
	sim.end_day()
	if forewarned:
		P.play_days(sim, 3)
	return sim


func _choice_ids(sim: Simulation, key: String = NIGHT_KEY) -> Array:
	var id_of := func(choice: Dictionary) -> String: return choice["id"]
	return (sim.conversation_view(key).get("choices", []) as Array).map(id_of)


func _texts(sim: Simulation, key: String = NIGHT_KEY) -> Array:
	var text_of := func(line: Dictionary) -> String: return line["text"]
	return (sim.conversation_view(key).get("transcript", []) as Array).map(text_of)


func _choose(sim: Simulation, choice_id: String, key: String = NIGHT_KEY) -> void:
	assert_true(sim.choose(key, choice_id)["ok"], "chose %s" % choice_id)


func _events(sim: Simulation, type: String) -> Array:
	return P.plot_events(sim, type).map(func(event: Dictionary) -> Dictionary: return event["facts"])


## Two adventurers free to go tonight.
func _two_free(sim: Simulation) -> Array[Adventurer]:
	var free := PlotFinale.free_to_go(sim)
	assert_gt(free.size(), 1, "the sample has people in town")
	return free.slice(0, 2)


## A helper added to the sample's finale.
func _with_helper(helper: Dictionary) -> Callable:
	return func(content: Dictionary) -> void: P.plot_in(content, PLOT)["finale"]["helpers"] = [helper]


# --- Composing (6.1) ------------------------------------------------------------


func test_the_main_source_is_the_route_that_gave_most_and_the_first_on_a_tie() -> void:
	var track := {"routes": [{"id": "a"}, {"id": "b"}]}
	assert_eq(PlotFinale.main_source(track, {"by_route": {"a": 3, "b": 5}}), "b")
	assert_eq(PlotFinale.main_source(track, {"by_route": {"a": 4, "b": 4}}), "a", "a tie goes to the first listed")
	assert_eq(PlotFinale.main_source(track, {"by_route": {}}), "", "nothing yet")


func test_overflow_is_a_rank_for_each_full_step_over_the_threshold() -> void:
	var sim := Simulation.new(_data(), SEED)
	var track := {"threshold": 12}
	assert_eq(sim.tuning.get_int("plots.overflow_step_percent"), 50)
	assert_eq(PlotFinale.overflow_steps(sim, track, {"value": 12}), 0)
	assert_eq(PlotFinale.overflow_steps(sim, track, {"value": 17}), 0)
	assert_eq(PlotFinale.overflow_steps(sim, track, {"value": 18}), 1)
	assert_eq(PlotFinale.overflow_steps(sim, track, {"value": 30}), 3)


func test_the_parts_are_composed_the_morning_the_finale_is_set() -> void:
	var sim := Simulation.new(_data(), SEED)
	P.play_to(sim, 3)
	_world(sim).known.erase(_key(sim, BELL))
	var running := P.running(sim)
	running["tracks"]["risen_dead"]["value"] = 18
	running["tracks"]["risen_dead"]["by_route"] = {"hollin_dead": 4, "dead_livestock": 14}
	running["tracks"]["binding_power"]["value"] = 8
	running["tracks"]["binding_power"]["by_route"] = {"old_bones": 8}
	sim.end_day()
	var parts: Dictionary = _night(sim)["parts"]
	assert_eq(parts[HOST], {"rank": sim.data.rank_value("D"), "tags": ["undead", "heavy_combat", "beasts"]},
		"dead livestock: a rank less and beasts added; six over twelve: a rank more")
	assert_eq(parts[CIRCLE], {"rank": sim.data.rank_value("C"), "tags": ["undead"]}, "old bones: arcane taken out")
	assert_eq(P.running(sim)["finale"], {"set_day": 4, "night": 4}, "the finale keeps its P2 shape")


# --- The guild master (6.2) -----------------------------------------------------


func test_taken_by_surprise_the_night_waits_for_dusk() -> void:
	var sim := _to_night()
	assert_false(PlotFinale.forewarned(sim))
	assert_false((sim.view()["visitors"] as Array).any(func(row: Dictionary) -> bool: return row["id"] == "finale_entry"),
		"nobody at the counter this morning")
	assert_eq(sim.view()["dusk"], {"id": "finale_night", "key": NIGHT_KEY, "name": "The guild master", "figure": ""})
	assert_eq(_choice_ids(sim), ["barrow_rising/dusk/bell"])
	_choose(sim, "barrow_rising/dusk/bell")
	var said := _texts(sim)
	assert_has(said, PlotFinale.LINES["surprise"][0][1], "the bell")
	assert_has(said, PlotFinale.LINES["list"])
	assert_has(said, "The first wave")
	assert_eq(_choice_ids(sim).back(), W1 + "/wait")


func test_forewarned_the_guild_master_comes_in_the_morning_and_again_at_dusk() -> void:
	var sim := _to_night(true)
	assert_true(PlotFinale.forewarned(sim))
	assert_eq(int(P.running(sim)["finale"]["night"]), 7, "the warning gives three days")
	var rows := (sim.view()["visitors"] as Array).filter(func(row: Dictionary) -> bool: return row["id"] == "finale_entry")
	assert_eq(rows.size(), 1)
	assert_eq(rows[0]["key"], ENTRY_KEY)
	assert_has(_texts(sim, ENTRY_KEY), PlotFinale.LINES["forewarned"][1][1])
	_choose(sim, "barrow_rising/entry/done", ENTRY_KEY)
	assert_eq(sim.conversations[ENTRY_KEY].end_reason, PlotFinale.HEARD)
	assert_eq(_choice_ids(sim), ["barrow_rising/dusk/back"])
	_choose(sim, "barrow_rising/dusk/back")
	assert_has(_texts(sim), PlotFinale.LINES["back_at_dusk"])


func _named(content: Dictionary) -> void:
	P.plot_in(content, PLOT)["finale"]["master"] = "Godric Stannard"
	P.plot_in(content, PLOT)["finale"]["runner"] = "Rosie Dray"


func test_the_finale_names_who_brings_it() -> void:
	var sim := _to_night(false, _named)
	assert_eq(sim.view()["dusk"]["name"], "Godric Stannard")
	assert_eq(PlotFinale.name_of(sim, PLOT, "runner"), "Rosie Dray")
	assert_eq(PlotFinale.name_of(sim, PLOT, "sergeant"), "The sergeant", "the draft when not written")


# --- The watch's list (6.3) -----------------------------------------------------


func test_the_list_shows_a_known_part_in_full_and_the_rest_by_their_wave() -> void:
	var sim := _to_night()
	var host := _part(sim, HOST)
	assert_eq(PlotFinale.list_line(sim, _plot(sim), host), "At midnight the dead come up the temple lane.",
		"not known: its wave's text")
	assert_eq(PlotFinale.where(sim, _plot(sim), host), str(sim.data.place_def("temple").get("name", "temple")))
	_learn(sim, BELL)
	assert_eq(PlotFinale.list_line(sim, _plot(sim), host), "The host from the graveyard: rank D, %s, %s." % [
		sim.data.tag_label("undead"), sim.data.tag_label("heavy_combat")])
	assert_eq(PlotFinale.where(sim, _plot(sim), host), "The host from the graveyard")


func test_an_unknown_line_is_said_before_the_wave_text() -> void:
	var change := func(content: Dictionary) -> void: P.plot_in(content, PLOT)["finale"]["parts"][0]["unknown"] = "Trouble expected at the temple"
	var sim := _to_night(false, change)
	assert_eq(PlotFinale.list_line(sim, _plot(sim), _part(sim, HOST)), "Trouble expected at the temple")


# --- A wave (6.4) ---------------------------------------------------------------


func test_a_result_is_the_defence_moved_by_flags_tier_and_helpers() -> void:
	assert_eq(PlotFinale.result_of("lost", 0, "", 0), "lost", "nobody sent")
	assert_eq(PlotFinale.result_of("lost", 1, "", 0), "costly", "a weakening flag")
	assert_eq(PlotFinale.result_of("costly", -1, "", 0), "lost", "a flag that makes it worse")
	assert_eq(PlotFinale.result_of("lost", 0, "triumph", 0), "won")
	assert_eq(PlotFinale.result_of("lost", 0, "clean_success", 0), "costly")
	assert_eq(PlotFinale.result_of("lost", 0, "costly_success", 0), "lost")
	assert_eq(PlotFinale.result_of("lost", 0, "retreat", 0), "disaster")
	assert_eq(PlotFinale.result_of("lost", 0, "bad_failure", 0), "disaster")
	assert_eq(PlotFinale.result_of("disaster", 0, "wipe_out", 0), "disaster", "never past disaster")
	assert_eq(PlotFinale.result_of("won", 1, "triumph", 1), "won", "never past won")
	assert_eq(PlotFinale.result_of("costly", 0, "", -1), "lost", "a helper without what it needs")
	assert_eq(PlotFinale.result_of("", 0, "", 0), "lost", "no defence written")


func test_someone_sent_fights_the_part_and_the_wave_is_settled() -> void:
	var sim := _to_night()
	var sent := _two_free(sim)[0]
	_choose(sim, "barrow_rising/dusk/bell")
	assert_has(_choice_ids(sim), W1 + "/to/" + HOST)
	_choose(sim, W1 + "/to/" + HOST)
	assert_eq(_choice_ids(sim).back(), W1 + "/enough")
	_choose(sim, W1 + "/send/" + sent.id)
	assert_eq(_night(sim)["sent"], {HOST: [sent.id]})
	assert_false(_choice_ids(sim).has(W1 + "/send/" + sent.id), "not sent twice")
	_choose(sim, W1 + "/enough")
	assert_false(_choice_ids(sim).has(W1 + "/to/" + HOST), "one party to a part")
	sim.forced_rolls.append(-1000)
	_choose(sim, W1 + "/wait")
	var part: Dictionary = _events(sim, "finale_part")[0]
	assert_eq(part, {"plot": PLOT, "part": HOST, "sent": [sent.id], "tier": "triumph", "result": "won"})
	assert_eq(int(_night(sim)["wave"]), 1)
	assert_eq(_night(sim)["returned"], [[sent.id]], "back at the desk")
	assert_has(_texts(sim), PlotFinale.LINES["back_one"] % sent.name)
	assert_false(sim.fallen_places.has("temple"), "won: the temple stands")
	assert_has(_texts(sim), "The second wave")


func test_a_party_back_is_sent_again_whole() -> void:
	var sim := _to_night()
	var two := _two_free(sim)
	var night := _night(sim)
	night["wave"] = 1
	night["used"] = [two[0].id, two[1].id]
	night["returned"] = [[two[0].id, two[1].id]]
	PlotFinale.pick(sim, CIRCLE)
	var offered := PlotFinale.choices(sim, _plot(sim), W2 + "/pick")
	var again: Dictionary = offered.filter(func(choice: Dictionary) -> bool: return choice["id"] == W2 + "/again/" + two[0].id)[0]
	assert_eq(again["text"], "(Send %s and %s again.)" % [two[0].name, two[1].name])
	assert_false(offered.any(func(choice: Dictionary) -> bool: return choice["id"] == W2 + "/send/" + two[0].id),
		"those back go as their party")
	PlotFinale.again(sim, two[0].id)
	assert_eq(night["sent"], {CIRCLE: [two[0].id, two[1].id]})
	assert_eq(night["returned"], [])


func test_a_party_met_with_disaster_does_not_come_back_and_its_dead_are_not_the_clerks() -> void:
	var sim := _to_night()
	var sent := _two_free(sim)
	var month := Summary.month_of_day(sim, sim.calendar.day)
	var counted := int(Career.deaths_in(sim, month)["all"])
	PlotFinale.pick(sim, HOST)
	PlotFinale.send(sim, sent[0].id)
	PlotFinale.send(sim, sent[1].id)
	sim.forced_rolls.append(1000)
	PlotFinale.settle_wave(sim, _plot(sim), Callable())
	assert_eq(_night(sim)["tiers"][HOST], "wipe_out")
	assert_eq(_night(sim)["results"][HOST], "disaster")
	assert_eq(_night(sim)["returned"], [], "nobody comes back")
	assert_true(sim.fallen_places.has("temple"))
	var dead := sent.filter(func(adventurer: Adventurer) -> bool: return not adventurer.alive)
	assert_false(dead.is_empty(), "a wipe-out kills")
	for adventurer: Adventurer in dead:
		var ordered := false
		for entry: Dictionary in sim.inquiry_record:
			ordered = ordered or (entry["kind"] == PlotFinale.ORDER and (entry["who"] as Array).has(adventurer.id))
		assert_true(ordered, "%s is written as the guild master's order" % adventurer.name)
	assert_eq(int(Career.deaths_in(sim, month)["all"]), counted, "the month review does not count them")


func test_a_helper_adds_a_step_and_one_that_goes_home_is_not_offered_again() -> void:
	var sim := _to_night(false, _with_helper({"id": "reserve", "name": "The watch's reserve", "requires": [],
		"suits": [HOST], "once": true, "worse_without": []}))
	var offered := PlotFinale.choices(sim, _plot(sim), W1 + "/plan")
	assert_true(offered.any(func(choice: Dictionary) -> bool: return choice["id"] == W1 + "/helper/reserve/" + HOST))
	PlotFinale.place_helper(sim, "reserve/" + HOST)
	var helping := func(choice: Dictionary) -> bool: return str(choice["id"]).contains("/helper/")
	assert_false(PlotFinale.choices(sim, _plot(sim), W1 + "/plan").any(helping), "placed once a wave")
	PlotFinale.settle_wave(sim, _plot(sim), Callable())
	assert_eq(_night(sim)["results"][HOST], "costly", "lost, a step better")
	assert_false(sim.fallen_places.has("temple"))
	assert_eq(_night(sim)["gone_home"], ["reserve"])


func test_a_helper_without_what_it_needs_makes_it_worse() -> void:
	var sim := _to_night(false, _with_helper({"id": "south_side", "name": "The south-side men", "requires": [],
		"suits": [], "once": false, "worse_without": ["hollin_graves_salted"]}))
	PlotFinale.place_helper(sim, "south_side/" + HOST)
	PlotFinale.settle_wave(sim, _plot(sim), Callable())
	assert_eq(_night(sim)["results"][HOST], "disaster")


func test_a_weakening_flag_moves_the_defence() -> void:
	var sim := _to_night()
	_world(sim).flags["hollin_graves_salted"] = sim.calendar.day
	PlotFinale.settle_wave(sim, _plot(sim), Callable())
	assert_eq(_night(sim)["results"][HOST], "costly")
	assert_false(sim.fallen_places.has("temple"))


# --- After a wave (6.5) and dawn (6.6) ------------------------------------------


func test_a_fallen_place_hurts_or_kills_the_people_who_live_there() -> void:
	var sim := _to_night(false, Callable(), {"plots.finale_killed_percent": 100})
	var ids := sim.town.keys()
	ids.sort()
	var person: Townsperson = sim.town[ids[0]]
	person.lives_at = "temple"
	sim.end_day()
	var ended: Dictionary = _world(sim).history[0]
	assert_eq(ended["people"][person.id], {"harm": PlotFinale.KILLED, "place": "temple"})


func test_the_whole_night_played_at_the_desk_ends_at_dawn() -> void:
	var sim := _to_night()
	_choose(sim, "barrow_rising/dusk/bell")
	_choose(sim, W1 + "/wait")
	_choose(sim, W2 + "/wait")
	var talk: Conversation = sim.conversations[NIGHT_KEY]
	assert_true(talk.ended)
	assert_eq(talk.end_reason, PlotFinale.DAWN)
	assert_eq(_night(sim)["result"], "town_broken", "both places lost")
	assert_true(_world(sim).has_flag("barrow_took_thornwick"), "the result's flags at dawn")
	assert_eq(sim.view()["dusk"], {}, "the day can end")
	sim.end_day()
	assert_eq(P.running(sim), {})
	assert_eq(_events(sim, "plot_ended")[0]["result"], "town_broken")


func test_what_is_not_played_is_played_out_at_the_days_end() -> void:
	var sim := _to_night()
	var sent := _two_free(sim)[0]
	_choose(sim, "barrow_rising/dusk/bell")
	_choose(sim, W1 + "/to/" + HOST)
	_choose(sim, W1 + "/send/" + sent.id)
	sim.end_day()
	var who := func(part: Dictionary) -> Array: return [part["part"], part["sent"]]
	assert_eq(_events(sim, "finale_part").map(who), [[HOST, [sent.id]], [CIRCLE, []]],
		"who the clerk chose still goes; nobody more")
	assert_eq(P.running(sim), {})


func test_a_save_mid_night_loads_and_plays_on() -> void:
	var sim := _to_night()
	var sent := _two_free(sim)[0]
	_choose(sim, "barrow_rising/dusk/bell")
	_choose(sim, W1 + "/to/" + HOST)
	_choose(sim, W1 + "/send/" + sent.id)
	var back := SaveFile.unpack(SaveFile.pack(sim.snapshot(), {}, "x"), "x")
	var data := _data()
	assert_eq(SaveFile.missing(back["game"], data), [] as Array[String])
	var loaded := Simulation.from_save(data, back["game"])
	assert_eq(JSON.stringify(loaded.conversation_view(NIGHT_KEY)), JSON.stringify(sim.conversation_view(NIGHT_KEY)))
	assert_true(loaded.choose(NIGHT_KEY, W1 + "/enough")["ok"])
	assert_true(sim.choose(NIGHT_KEY, W1 + "/enough")["ok"])
	assert_eq(JSON.stringify(loaded.snapshot()), JSON.stringify(sim.snapshot()), "the same game")


# --- Checks (8) ---------------------------------------------------------------


func _problems(change: Callable) -> Array[String]:
	return P.problems(P.plot_content_with(change, P.plot_data()))


func _all_optional(content: Dictionary) -> void:
	var finale: Dictionary = P.plot_in(content, PLOT)["finale"]
	finale["master"] = "Godric Stannard"
	finale["parts"][0]["defence"] = "costly"
	finale["parts"][0]["unknown"] = "Trouble at the temple"
	finale["waves"][0]["hall"] = "The hall is quiet."


func test_optional_fields_are_checked_when_written() -> void:
	assert_eq(_problems(_all_optional), [] as Array[String])
	var held := func(content: Dictionary) -> void: P.plot_in(content, PLOT)["finale"]["parts"][0]["defence"] = "held"
	var wrong := _problems(held)
	assert_true(wrong.any(func(problem: String) -> bool: return problem.contains("part graveyard_host") and problem.contains("defence")),
		"a defence that is not a result: %s" % [wrong])
	var misspelt := func(content: Dictionary) -> void: P.plot_in(content, PLOT)["finale"]["parts"][0]["defense"] = "won"
	assert_true(_problems(misspelt).any(func(problem: String) -> bool: return problem.contains("has an unknown field, defense")))


func test_a_helper_suits_parts_of_its_finale() -> void:
	assert_has(_problems(_with_helper({"id": "reserve", "name": "The reserve", "requires": [], "suits": ["the_bridge"],
		"once": false, "worse_without": []})),
		"%s, finale, helper reserve: suits the_bridge, which is not a part of this finale." % BR)


func test_s40_the_night_passes_the_dialog_checks() -> void:
	var braces := func(content: Dictionary) -> void: P.plot_in(content, PLOT)["finale"]["waves"][0]["name"] = "The {first} wave"
	assert_true(_problems(braces).any(func(problem: String) -> bool: return problem.begins_with("The finale's night: ")))


# --- Nothing without plots ------------------------------------------------------


func test_nothing_of_the_night_without_plots() -> void:
	var sim := Simulation.new(P.plot_data({"plots.enabled": false}), SEED)
	P.play_days(sim, 3)
	assert_false(sim.data.dialogs.has(PlotFinale.GRAPH))
	assert_false(sim.view().has("dusk"))
	assert_eq(PlotFinale.night_state(sim), {})
