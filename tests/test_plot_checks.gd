extends GutTest
## PlotChecks (plot build brief, section 7): the sample is valid, and each
## check, broken one way in a fresh copy of the sample, says so in its words.

const P := preload("res://tests/plot_helpers.gd")

const BR := "Plot barrow_rising"
const GRAVES := "Plot barrow_rising, beat hollin_graves, slip graves"
const BELLS := "Plot barrow_rising, beat hollin_graves, slip bells"
const FLAG_SOURCES := "a flag is set by a band, a visit, a chase, a recon, a finale result or a villain lesson"

var _data: GameData


func before_all() -> void:
	_data = P.plot_data()


## The problems with the sample once change has changed it.
func _problems(change: Callable) -> Array[String]:
	return P.problems(P.plot_content_with(change, _data))


func _assert_problem(change: Callable, message: String) -> void:
	var problems := _problems(change)
	assert_has(problems, message)
	if not problems.has(message):
		gut.p("The problems were:\n  " + "\n  ".join(problems))


func _beat(content: Dictionary, id: String) -> Dictionary:
	return P.beat_in(content, "barrow_rising", id)


func _graves(content: Dictionary) -> Dictionary:
	return P.slip_in(content, "barrow_rising", "hollin_graves", "graves")


## The second slip of the same beat, which has no disruption condition.
func _bells(content: Dictionary) -> Dictionary:
	return P.slip_in(content, "barrow_rising", "hollin_graves", "bells")


func _br(content: Dictionary) -> Dictionary:
	return P.plot_in(content, "barrow_rising")


func _part(content: Dictionary, id: String) -> Dictionary:
	for part: Dictionary in _br(content)["finale"]["parts"]:
		if part["id"] == id:
			return part
	return {}


func _visit(content: Dictionary) -> Dictionary:
	return _beat(content, "quiet_stranger")["visit"]


func test_the_sample_is_valid() -> void:
	assert_eq(P.problems(_data), [] as Array[String])
	assert_eq(_data.validate(), [] as Array[String], "and the whole game with it")


# ---------------------------------------------------------------------------
# Files and fields


func _read_disk(folder: String) -> Array[String]:
	return PlotContent.read(folder + "/villains", folder + "/plots")["problems"]


func test_f1_a_file_that_is_not_json() -> void:
	var folder := P.copy_to_disk("f1")
	P.write_file(folder + "/plots/barrow_rising/beats/hollin_graves.json", "{\"format\": 1,")
	assert_has(_read_disk(folder),
		"%s/plots/barrow_rising/beats/hollin_graves.json is not a JSON object; export it again or mend it by hand." % folder)
	assert_false(PlotContent.read(folder + "/villains", folder + "/plots")["plots"].any(
		func(plot: Dictionary) -> bool: return plot["id"] == "barrow_rising"), "its plot is left out")


func test_f4_files_are_named_by_their_ids() -> void:
	var folder := P.copy_to_disk("f4")
	var beats := folder + "/plots/barrow_rising/beats/"
	DirAccess.rename_absolute(beats + "hollin_graves.json", beats + "graves.json")
	DirAccess.rename_absolute(folder + "/plots/cold_harvest", folder + "/plots/harvest")
	var problems := _read_disk(folder)
	assert_has(problems,
		"%sgraves.json holds the beat \"hollin_graves\"; name each file by the id inside it (hollin_graves.json)." % beats)
	assert_has(problems,
		"%s/plots/harvest/plot.json holds the plot \"cold_harvest\"; name the folder by the plot's id (data/plots/cold_harvest/)." % folder)


func test_f5_every_plot_folder_has_its_three_files() -> void:
	var folder := P.copy_to_disk("f5")
	DirAccess.remove_absolute(folder + "/plots/barrow_rising/finale.json")
	assert_has(_read_disk(folder),
		"%s/plots/barrow_rising/ has no finale.json; every plot folder holds plot.json, facts.json and finale.json." % folder)


func test_f6_facts_and_finale_name_their_own_plot() -> void:
	var folder := P.copy_to_disk("f6")
	P.change_file(folder + "/plots/barrow_rising/facts.json", func(record: Dictionary) -> void:
		record["plot"] = "cold_harvest")
	assert_has(_read_disk(folder),
		"%s/plots/barrow_rising/facts.json says it belongs to the plot \"cold_harvest\"; it sits in barrow_rising's folder." % folder)


func test_f7_nothing_else_in_a_plot_folder() -> void:
	var folder := P.copy_to_disk("f7")
	P.write_file(folder + "/plots/barrow_rising/notes.txt", "ideas")
	DirAccess.make_dir_absolute(folder + "/plots/barrow_rising/drafts")
	var problems := _read_disk(folder)
	assert_has(problems,
		"%s/plots/barrow_rising/notes.txt is not a plot file; a plot folder holds plot.json, facts.json, finale.json, beats/ and ripples/." % folder)
	assert_has(problems,
		"%s/plots/barrow_rising/drafts/ is not a plot folder; a plot folder holds plot.json, facts.json, finale.json, beats/ and ripples/." % folder)


func test_f8_every_field_is_there_and_of_its_kind() -> void:
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "hollin_graves").erase("window_days"),
		"%s, beat hollin_graves needs window_days, a whole number from 0." % BR)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["distance_days"] = "lots",
		"%s: distance_days should be a whole number from 0." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["deadline_days"] = 2.5,
		"%s: deadline_days should be a whole number from 0." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["tracks"] = {},
		"%s: tracks should be a list." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["facts_file"]["draft"] = "yes",
		"%s, facts.json: draft should be true or false." % BR)


func test_f9_no_unknown_field() -> void:
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "hollin_graves")["windows"] = 3,
		"%s, beat hollin_graves has an unknown field, windows; the fields are format, id, kind, entry, appear, window_days, route, variant_group, priority, requires, excludes, facts, slips, visit, draft, writer." % BR)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["draft"] = true,
		"%s has an unknown field, draft; the fields are id, client, title, client_text, claimed_rank, party_asked, place, region_place, place_text, deadline_days, distance_days, fell_through, rumours, truth, disruption, interview, recon, observations, debrief, cause, bands, writer." % GRAVES)


func test_f10_ids_are_lower_case_words() -> void:
	_assert_problem(func(content: Dictionary) -> void: _br(content)["tracks"][0]["routes"][0]["id"] = "Hollin Dead",
		"%s, track risen_dead, route Hollin Dead: id \"Hollin Dead\" must be lower case letters, digits and underscores." % BR)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["truth"]["tags"] = ["undead", "Heavy"],
		"%s, truth: tags names \"Heavy\", which is not an id (lower case letters, digits and underscores)." % GRAVES)


func test_f11_one_villain_and_plots_only_with_one() -> void:
	_assert_problem(func(content: Dictionary) -> void:
		var other: Dictionary = P.villain_in(content).duplicate(true)
		other["id"] = "second_villain"
		content["villains"].append(other),
		"data/villains/ holds 2 villains; there is one villain (DES-2).")
	_assert_problem(func(content: Dictionary) -> void: content["villains"].clear(),
		"There are plots in data/plots/ but no villain in data/villains/.")


func test_f12_ids_are_unique_where_they_meet() -> void:
	_assert_problem(func(content: Dictionary) -> void:
		_br(content)["facts"].append(_beat(content, "hollin_graves")["facts"][5].duplicate(true)),
		"%s: the fact id cold_marks is used twice (facts.json and beat hollin_graves)." % BR)
	_assert_problem(func(content: Dictionary) -> void:
		P.villain_in(content)["facts"][0]["id"] = "cold_marks",
		"%s: the fact id cold_marks is used twice (the villain and beat hollin_graves)." % BR)
	_assert_problem(func(content: Dictionary) -> void:
		_br(content)["stages"][1]["id"] = "first_signs",
		"%s: the stage id first_signs is used twice." % BR)
	_assert_problem(func(content: Dictionary) -> void:
		_br(content)["tracks"][1]["routes"][1]["id"] = "dead_livestock",
		"%s: the route id dead_livestock is used twice." % BR)
	_assert_problem(func(content: Dictionary) -> void:
		_beat(content, "hollin_graves")["slips"][1]["id"] = "graves",
		"%s, beat hollin_graves: the slip id graves is used twice." % BR)
	_assert_problem(func(content: Dictionary) -> void:
		_visit(content)["scene"][2]["id"] = "door",
		"%s, beat quiet_stranger: the scene line id door is used twice." % BR)
	_assert_problem(func(content: Dictionary) -> void:
		_br(content)["finale"]["results"][2]["id"] = "town_held",
		"%s, finale: the result id town_held is used twice." % BR)


func test_f13_enumerations_hold_their_words() -> void:
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "hollin_graves")["entry"] = "seen",
		"%s, beat hollin_graves: entry is \"seen\"; it is posted, observed or ripple, or \"\" for none." % BR)
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "hollin_graves")["facts"][0]["kind"] = "big",
		"%s, beat hollin_graves, fact from_below: kind is \"big\"; it is key, supporting or thread." % BR)
	_assert_problem(func(content: Dictionary) -> void: _visit(content)["scene"][0]["speaker"] = "stranger",
		"%s, beat quiet_stranger, visit, scene line door: speaker is \"stranger\"; it is visitor, clerk or narration." % BR)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["bands"]["fled"] = _graves(content)["bands"]["hollow"],
		"%s has a band called fled; the bands are disrupted, costly_disrupted, hollow, costly_hollow, repelled, loud_failure, turned_back, ignored and fell_through." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void:
		var ripple: Dictionary = _br(content)["ripples"][0]
		ripple["surfaces"]["shout"] = ripple["surfaces"]["gossip"],
		"%s, ripple cold_well has a surface called shout; the surfaces are debrief_line, interview_question, loot, gossip and notice." % BR)


func test_f14_ranks_money_and_days() -> void:
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["claimed_rank"] = "E+",
		"%s: claimed_rank \"E+\" is not a rank; the ranks are F, E, D, C, B, A and S." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["distance_days"] = -5,
		"%s: distance_days should be a whole number from 0." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["start"]["gap_days"] = -1,
		"%s, start: gap_days should be a whole number from 0." % BR)


# ---------------------------------------------------------------------------
# References


func test_r1_facts_are_in_scope() -> void:
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["disruption"]["facts"] = ["binding_stones"],
		"%s: disruption names the fact binding_stones, which is not a fact of this plot or its villain." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["tells"] = ["grain_smells_of_graves"],
		"%s: tells names the fact grain_smells_of_graves, which is not a fact of this plot or its villain." % BR)
	_assert_problem(func(content: Dictionary) -> void: _part(content, "bone_circle")["revealed_by"] = ["stone_dust"],
		"%s, finale, part bone_circle: revealed_by names the fact stone_dust, which is not a fact of this plot or its villain." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["ripples"][0]["fact"] = "warm_well",
		"%s, ripple cold_well: the ripple names the fact warm_well, which is not a fact of this plot or its villain." % BR)
	_assert_problem(func(content: Dictionary) -> void: _visit(content)["exit"]["chase"]["results"][0]["fact"] = "ash_glove",
		"%s, beat quiet_stranger: chase result 1 names the fact ash_glove, which is not a fact of this plot or its villain." % BR)
	_assert_problem(func(content: Dictionary) -> void: P.villain_in(content)["hunt"]["needs"] = ["true_name"],
		"Villain vesper_marlow: the hunt needs the fact true_name, which is not a fact of the villain or any plot.")
	_assert_problem(func(content: Dictionary) -> void:
		P.villain_in(content)["agents"][0]["if_caught"]["facts"] = ["cold_marks"],
		"Villain vesper_marlow, agent absalom_grieve: if_caught names the fact cold_marks, which is not one of the villain's or its agents' facts.")


func test_r2_every_flag_read_is_set_somewhere() -> void:
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["bands"]["disrupted"]["flags"] = [],
		"%s: route hollin_dead is blocked by the flag hollin_graves_salted, which nothing sets; %s." % [BR, FLAG_SOURCES])
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "drowned_bell")["appear"]["after_flag"] = "bell_heard",
		"%s: beat drowned_bell appears after the flag bell_heard, which nothing sets; %s." % [BR, FLAG_SOURCES])
	_assert_problem(func(content: Dictionary) -> void: _part(content, "bone_circle")["removed_by"] = ["circle_salted"],
		"%s: finale part bone_circle is removed by the flag circle_salted, which nothing sets; %s." % [BR, FLAG_SOURCES])
	_assert_problem(func(content: Dictionary) -> void:
		P.plot_in(content, "cold_harvest")["start"]["modifiers"][1]["flags"] = ["harvest_feast"],
		"Plot cold_harvest: a start modifier waits for the flag harvest_feast, which nothing sets; %s." % FLAG_SOURCES)


func test_r2_flags_count_from_every_source() -> void:
	# Each flag read here is set by one kind of thing: a visit choice, a
	# let-go, a chase, a recon, a finale result and a villain lesson.
	var problems := _problems(func(content: Dictionary) -> void:
		_beat(content, "mill_lights")["requires"] = ["grieve_was_asked", "grieve_let_go", "grieve_followed",
			"barrow_took_thornwick", "marlow_watches_the_guild"]
		_graves(content)["recon"]["exposed_flags"] = ["graves_watchers_seen"]
		_beat(content, "mill_lights")["excludes"] = ["graves_watchers_seen"])
	assert_eq(problems, [] as Array[String])


func test_r3_tracks_are_the_plots() -> void:
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["bands"]["ignored"]["tracks"] = {"bodies": 2},
		"%s: the ignored band changes the track bodies, which is not a track of this plot." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["ripples"][0]["track_nudge"] = {"bodies": 1},
		"%s, ripple cold_well: track_nudge changes the track bodies, which is not a track of this plot." % BR)
	_assert_problem(func(content: Dictionary) -> void: _part(content, "bone_circle")["track"] = "bodies",
		"%s, finale, part bone_circle: the track bodies is not a track of this plot." % BR)


func test_r4_routes_are_the_plots() -> void:
	_assert_problem(func(content: Dictionary) -> void:
		_part(content, "graveyard_host")["by_route"] = {"old_bones": {"rank_shift": 0, "add_tags": [], "remove_tags": []}},
		"%s, finale, part graveyard_host: by_route names old_bones, which is not a route of its track, risen_dead." % BR)
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "standing_stones")["route"] = "carted_stones",
		"%s, beat standing_stones: route carted_stones is not a route of this plot." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["ripples"][0]["route"] = "dead_sheep",
		"%s, ripple cold_well: route dead_sheep is not a route of this plot." % BR)


func test_r5_agents() -> void:
	_assert_problem(func(content: Dictionary) -> void: _visit(content)["visitor"] = "edda_quill",
		"%s, beat quiet_stranger: the visitor edda_quill is not the villain or one of this plot's agents." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["agents"] = ["edda_quill"],
		"%s: agents names edda_quill, which is not one of the villain's agents." % BR)
	_assert_problem(func(content: Dictionary) -> void: _visit(content)["visitor"] = "vesper_marlow",
		"%s, beat quiet_stranger: chase result 2 sets an agent's status, but the visitor is the villain, who is never caught at a visit (VIS-7)." % BR)


func test_r6_waves() -> void:
	_assert_problem(func(content: Dictionary) -> void: _part(content, "bone_circle")["wave"] = "third_wave",
		"%s, finale, part bone_circle: the wave third_wave is not one of the finale's waves." % BR)


func test_r7_places() -> void:
	_assert_problem(func(content: Dictionary) -> void: _part(content, "graveyard_host")["place"] = "country_round",
		"%s, finale, part graveyard_host: the place country_round is not in the town; finale parts strike places in town." % BR)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["place"] = "hollin",
		"%s: the place hollin is not in data/places/." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "hollin_graves")["facts"][1]["place"] = "hollin",
		"%s, beat hollin_graves: the fact binding_stone is at hollin, which is not a place in data/places/." % BR)


func test_r8_lessons() -> void:
	_assert_problem(func(content: Dictionary) -> void:
		P.plot_in(content, "cold_harvest")["start"]["answers_lessons"] = ["guard_the_stones"],
		"Plot cold_harvest: answers_lessons names guard_the_stones, which is not one of the villain's lessons.")
	_assert_problem(func(content: Dictionary) -> void:
		P.villain_in(content)["villain_lessons"][0]["after_results"] = ["town_lost"],
		"Villain vesper_marlow, villain lesson watch_the_guild: after_results names town_lost, which is not a finale result of any plot.")


func test_r9_clients() -> void:
	_assert_problem(func(content: Dictionary) -> void:
		P.slip_in(content, "barrow_rising", "hollin_graves", "bells")["client"] = "osric_pye",
		"%s, beat hollin_graves, slip bells: the client osric_pye is not in data/townsfolk/ or data/staff/; give an id, or {\"name\", \"about\"} for someone seen only once." % BR)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["client"] = {"name": "Osric Pye"},
		"%s: client should be a townsperson's id, or {\"name\", \"about\"} for someone passing through." % GRAVES)


func test_r10_plots() -> void:
	_assert_problem(func(content: Dictionary) -> void: P.plot_in(content, "cold_harvest")["start"]["after"] = "barrow_risen",
		"Plot cold_harvest: start.after names barrow_risen, which is not a plot.")
	_assert_problem(func(content: Dictionary) -> void:
		P.plot_in(content, "cold_harvest")["start"]["modifiers"][0]["result"] = "town_lost",
		"Plot cold_harvest: a start modifier names the result town_lost, which is not a result of barrow_rising's finale.")
	_assert_problem(func(content: Dictionary) -> void: P.villain_in(content)["hunt"]["plot"] = "the_hunt",
		"Villain vesper_marlow: the hunt is the plot the_hunt, which is not a plot in data/plots/.")


func test_r11_roads_tags_skills_and_lines() -> void:
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["truth"]["road"] = "fen_road",
		"%s: the road fen_road is not in data/roads/." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["rumours"] = {"ghosts": "Something walks."},
		"%s: the rumours names the tag ghosts, which is not a tag in data/classes.json." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["observations"][0]["skill"] = "juggling",
		"%s: observation 1 tests juggling, which is not a field skill or an attribute." % GRAVES)
	assert_eq(_problems(func(content: Dictionary) -> void:
		_visit(content)["exit"]["chase"]["tests"][0]["skill"] = "dexterity"), [] as Array[String],
		"an attribute may be tested")
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["interview"]["questions"][1]["after_nodes"] = ["nowhere"],
		"%s, question anything_taken: after_nodes names nowhere, which is not a question of this slip." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _visit(content)["scene"][0]["next"] = "porch",
		"%s, beat quiet_stranger: scene line door goes on to porch, which is not a line of the scene." % BR)
	_assert_problem(func(content: Dictionary) -> void: _visit(content)["scene"][1]["choices"][0]["next"] = "porch",
		"%s, beat quiet_stranger: scene line counter's choice 1 goes on to porch, which is not a line of the scene." % BR)


# ---------------------------------------------------------------------------
# The plot holds together


func test_s1_one_fallback_per_track() -> void:
	_assert_problem(func(content: Dictionary) -> void: _br(content)["tracks"][0]["routes"][0]["fallback"] = true,
		"%s, track risen_dead has 2 fallback routes; it needs exactly one." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["tracks"][0]["routes"][1]["fallback"] = false,
		"%s, track risen_dead has 0 fallback routes; it needs exactly one." % BR)


func test_s2_the_fallback_comes_last_unblocked() -> void:
	_assert_problem(func(content: Dictionary) -> void: (_br(content)["tracks"][0]["routes"] as Array).reverse(),
		"%s, track risen_dead: the fallback route, dead_livestock, must come last and be blocked by nothing." % BR)
	_assert_problem(func(content: Dictionary) -> void:
		_br(content)["tracks"][0]["routes"][1]["blocked_by"] = ["hollin_left_alone"],
		"%s, track risen_dead: the fallback route, dead_livestock, must come last and be blocked by nothing." % BR)


func test_s3_the_fallback_can_fill() -> void:
	_assert_problem(func(content: Dictionary) -> void: _br(content)["tracks"][1]["routes"][1]["growth"] = 0,
		"%s, track binding_power: the fallback route, old_bones, has no way to fill; give it growth, or a beat or ripple on it that adds to binding_power." % BR)
	var problems := _problems(func(content: Dictionary) -> void:
		_br(content)["tracks"][1]["routes"][1]["growth"] = 0
		var ripple: Dictionary = _br(content)["ripples"][0]
		ripple["route"] = "old_bones"
		ripple["track_nudge"] = {"binding_power": 1})
	assert_eq(problems, [] as Array[String], "a ripple on it that adds to its track is a way")
	problems = _problems(func(content: Dictionary) -> void:
		_br(content)["tracks"][1]["routes"][1]["growth"] = 0
		_beat(content, "standing_stones")["route"] = "old_bones")
	assert_eq(problems, [] as Array[String], "so is a beat on it whose band adds to its track")


func test_s4_stages() -> void:
	_assert_problem(func(content: Dictionary) -> void: _br(content)["stages"][2]["from_pct"] = 40,
		"%s: stage the_rising starts at 40, no later than the stage before it; each stage starts later than the last." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["stages"][0]["from_pct"] = 10,
		"%s: the first stage, first_signs, starts at 10; the first stage starts at 0." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["stages"][2]["from_pct"] = 120,
		"%s, stage the_rising: from_pct should be a whole number from 0 to 100." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["stages"] = [],
		"%s has no stages; a plot needs at least one, from 0." % BR)


func test_s5_thresholds_growth_gaps_and_percents() -> void:
	_assert_problem(func(content: Dictionary) -> void: _br(content)["tracks"][0]["threshold"] = 0,
		"%s, track risen_dead: threshold should be a whole number from 1." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["tracks"][0]["routes"][0]["growth"] = -1,
		"%s, track risen_dead, route hollin_dead: growth should be a whole number from 0." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["deadline_day"] = -3,
		"%s: deadline_day should be a whole number from 0." % BR)
	_assert_problem(func(content: Dictionary) -> void:
		P.plot_in(content, "cold_harvest")["start"]["modifiers"][0]["worse_percent"] = 150,
		"Plot cold_harvest, start, start modifier 1: worse_percent should be a whole number from 0 to 100.")


func test_s6_key_facts_have_two_ways() -> void:
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["observations"] = [],
		"%s: the key fact cold_marks can be found only one way (beat drowned_bell, slip drowned_bell, the interview); a key fact needs at least two." % BR)
	_assert_problem(func(content: Dictionary) -> void:
		_graves(content)["observations"] = []
		_beat(content, "drowned_bell")["slips"][0]["interview"]["questions"] = [],
		"%s: the key fact cold_marks can be found no way; a key fact needs at least two." % BR)
	# Two questions in one interview are one way.
	_assert_problem(func(content: Dictionary) -> void:
		_graves(content)["observations"] = []
		var questions: Array = _beat(content, "drowned_bell")["slips"][0]["interview"]["questions"]
		var again: Dictionary = questions[0].duplicate(true)
		again["id"] = "pond_again"
		questions.append(again),
		"%s: the key fact cold_marks can be found only one way (beat drowned_bell, slip drowned_bell, the interview); a key fact needs at least two." % BR)


func test_s7_every_slip_has_eight_bands_and_a_debrief_in_parts() -> void:
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["debrief"]["endings"]["driven_off"] = "",
		"%s: the debrief has no driven_off ending; it needs done, driven_off and went_badly." % GRAVES)
	assert_eq(_problems(func(content: Dictionary) -> void: _graves(content)["debrief"]["endings"]["turned_back"] = ""),
		[] as Array[String], "the turned_back ending is optional (DEB-1)")
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["debrief"]["harms"] = ["bitten by one of the dead"],
		"%s: the debrief has 1 harms; it needs two or three ways this job hurts people." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["debrief"]["harms"][0] = "bitten by one of the dead.",
		"%s: harm 1 of the debrief ends in a full stop; it is dropped into a sentence, so leave the stop off." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["debrief"]["concern"]["undone"] = "",
		"%s: the debrief's concern has no undone line, and the slip has a disruption condition; it needs both: unfinished for a job done with the cause left, undone for the cause dealt with." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["debrief"]["next"]["unfinished"] = "",
		"%s: the debrief's next has no unfinished line to go with that concern; it says what the party thinks should happen now." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _bells(content)["debrief"]["concern"]["undone"] = "",
		"%s: the debrief has no concern; with no disruption condition it needs one: unfinished if nothing at this job can reach the cause, undone if every success undoes the villain's work." % BELLS)
	_assert_problem(func(content: Dictionary) -> void: _bells(content)["debrief"]["concern"]["unfinished"] = "It is not over.",
		"%s: the debrief has both concerns, and the slip has no disruption condition to choose between them; write unfinished or undone, not both." % BELLS)
	_assert_problem(func(content: Dictionary) -> void: _bells(content)["debrief"]["next"]["unfinished"] = "Go back.",
		"%s: the debrief's next has an unfinished line, and no unfinished concern to go with it; it would never be said." % BELLS)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["debrief"]["next"]["failure"] = "",
		"%s: the debrief's next has no failure line; it says what the party thinks should happen now." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["bands"]["ignored"]["aftermath"] = "",
		"%s: the ignored band has no aftermath; it needs one." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["bands"].erase("hollow"),
		"%s needs the hollow band; a slip has all eight: disrupted, costly_disrupted, hollow, costly_hollow, repelled, loud_failure, turned_back and ignored." % GRAVES)


func test_s8_finale_texts() -> void:
	_assert_problem(func(content: Dictionary) -> void: _part(content, "bone_circle")["results"]["costly"] = "",
		"%s, finale, part bone_circle has no text for the result costly." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["finale"]["results"][0]["text"] = "",
		"%s, finale, result town_held has no text." % BR)


func test_s9_the_last_result_covers_every_place() -> void:
	_assert_problem(func(content: Dictionary) -> void: _br(content)["finale"]["results"][2]["max_places_lost"] = 1,
		"%s, finale: the last result, town_broken, allows 1 place lost, but the finale can take 2; the last result must cover them all." % BR)


func test_s10_visits() -> void:
	_assert_problem(func(content: Dictionary) -> void: _visit(content)["exit"]["chase"]["results"] = [],
		"%s, beat quiet_stranger: the visit's chase has no results; a chase needs at least one." % BR)
	_assert_problem(func(content: Dictionary) -> void: (_visit(content)["exit"]["chase"]["results"] as Array).reverse(),
		"%s, beat quiet_stranger: the chase results must go best first, by min_margin from highest to lowest." % BR)
	_assert_problem(func(content: Dictionary) -> void: _visit(content)["scene"][2]["next"] = "why",
		"%s, beat quiet_stranger: the scene lines from why go round in a loop with no choice to leave it." % BR)
	_assert_problem(func(content: Dictionary) -> void: _visit(content)["exit"].erase("let_go"),
		"%s, beat quiet_stranger, visit, exit needs let_go, an object." % BR)
	_assert_problem(func(content: Dictionary) -> void: _visit(content)["scene"] = [],
		"%s, beat quiet_stranger: the visit's scene has no lines." % BR)


func test_s11_ripples() -> void:
	_assert_problem(func(content: Dictionary) -> void: _br(content)["ripples"][0]["surfaces"]["gossip"]["plain"] = "",
		"%s, ripple cold_well, the gossip surface: plain should be words or an object, not empty." % BR)
	_assert_problem(func(content: Dictionary) -> void:
		var surfaces: Dictionary = _br(content)["ripples"][0]["surfaces"]
		surfaces["notice"] = surfaces["gossip"].duplicate(true),
		"%s, ripple cold_well: the notice surface needs attach.to morning; it attaches to hall." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["ripples"][0]["surfaces"] = {},
		"%s, ripple cold_well: surfaces should be an object of one or more surfaces." % BR)


func test_s38_each_surface_in_its_shape() -> void:
	# Plot P5 brief, 6.3 (PB94): the fixture's night_carts and reeve_notice are whole.
	var carts := "%s, ripple night_carts" % BR
	_assert_problem(func(content: Dictionary) -> void:
		_br(content)["ripples"][1]["surfaces"]["interview_question"]["faint"] = "Ask about the road.",
		"%s, the interview_question surface: faint should be an object with topic, prompt and answer." % carts)
	_assert_problem(func(content: Dictionary) -> void:
		(_br(content)["ripples"][1]["surfaces"]["interview_question"]["clear"] as Dictionary).erase("prompt"),
		"%s, the interview_question surface: clear has no prompt." % carts)
	_assert_problem(func(content: Dictionary) -> void:
		_br(content)["ripples"][1]["surfaces"]["loot"]["clear"] = {"value": 3},
		"%s, the loot surface: clear has no name." % carts)
	_assert_problem(func(content: Dictionary) -> void:
		_br(content)["ripples"][1]["surfaces"]["loot"]["plain"]["value"] = -1,
		"%s, the loot surface: plain's value should be a number of copper, 0 or more." % carts)
	_assert_problem(func(content: Dictionary) -> void:
		_br(content)["ripples"][1]["surfaces"]["debrief_line"]["plain"] = {"text": "Ruts.", "who": "the lead"},
		"%s, the debrief_line surface: plain has who, which the debrief_line surface doesn't take; it takes text." % carts)
	_assert_problem(func(content: Dictionary) -> void:
		_br(content)["ripples"][2]["surfaces"]["notice"]["clear"] = {"title": "From the reeve", "body": "Closed."},
		"%s, ripple reeve_notice, the notice surface: clear has no text." % BR)
	assert_eq(_problems(func(content: Dictionary) -> void:
		_br(content)["ripples"][0]["surfaces"]["gossip"]["clear"] = {"who": "A drover, at the counter", "text": "Cold."}),
		[] as Array[String], "a gossip line may name who says it")


func test_s12_beats() -> void:
	_assert_problem(func(content: Dictionary) -> void:
		_beat(content, "whispers_at_the_mill")["slips"] = [_graves(content).duplicate(true)],
		"%s, beat whispers_at_the_mill: a beat with ripple entry has no slips; its facts are found through ripples and visits." % BR)
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "mill_lights")["slips"] = [],
		"%s, beat mill_lights: a quest beat that is posted or observed needs at least one slip." % BR)
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "mill_lights")["window_days"] = 0,
		"%s, beat mill_lights: window_days is 0; a quest beat that is posted or observed needs a window of at least 1 day." % BR)
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "drowned_bell")["appear"]["at_progress_pct"] = 10,
		"%s, beat drowned_bell appears both after a flag and at a progress; give it one anchor or none." % BR)
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "hollin_graves")["appear"]["days"] = [10, 6],
		"%s, beat hollin_graves, appear: days should be [first, last], whole numbers from 0, first no more than last." % BR)
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "quiet_stranger")["entry"] = "posted",
		"%s, beat quiet_stranger: a visit beat has no entry; leave it \"\"." % BR)
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "quiet_stranger")["visit"] = {},
		"%s, beat quiet_stranger: a visit beat needs a visit." % BR)
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "mill_lights")["entry"] = "",
		"%s, beat mill_lights: a quest beat needs an entry: posted, observed or ripple." % BR)


func test_s13_variant_group_priorities_differ() -> void:
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "mill_lights")["priority"] = 1,
		"%s: beats hollin_graves and mill_lights share the variant group first_sign and the priority 1; give them different priorities." % BR)


func test_s14_slip_tags_and_party() -> void:
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["truth"]["visible_tags"] = ["undead"],
		"%s: undead is both a visible tag and a hazard." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["truth"]["visible_tags"] = ["beasts"],
		"%s: beasts is a visible tag but not one of the true tags." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void:
		_graves(content)["truth"]["party_min"] = 4
		_graves(content)["truth"]["party_max"] = 3,
		"%s: party_min is more than party_max." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["truth"]["party_max"] = 5,
		"%s: party_max is 5; a party is at most 4." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["truth"]["hazards"][0]["tag"] = "traps",
		"%s: the hazard traps is not one of the true tags." % GRAVES)


func test_s15_the_chain() -> void:
	_assert_problem(func(content: Dictionary) -> void: P.plot_in(content, "cold_harvest")["start"]["after"] = "",
		"Plots barrow_rising and cold_harvest both start the game (no start.after); only one may.")
	_assert_problem(func(content: Dictionary) -> void: _br(content)["start"]["after"] = "cold_harvest",
		"Plots barrow_rising and cold_harvest follow each other round a loop.")
	_assert_problem(func(content: Dictionary) -> void: _br(content)["start"]["after"] = "cold_harvest",
		"No plot starts the game: one plot needs no start.after.")
	_assert_problem(func(content: Dictionary) -> void: P.plot_in(content, "cold_harvest")["start"]["after"] = "cold_harvest",
		"Plot cold_harvest follows itself.")
	_assert_problem(func(content: Dictionary) -> void: P.villain_in(content)["hunt"]["plot"] = "cold_harvest",
		"Plot cold_harvest is the hunt, so it follows no plot; leave start.after empty.")
	_assert_problem(func(content: Dictionary) -> void: _br(content)["start"]["requires"] = ["hollin_left_alone"],
		"Plot barrow_rising starts the game, so nothing can have set the flags it requires; leave start.requires empty.")


func test_s16_start_modifiers_have_a_condition() -> void:
	_assert_problem(func(content: Dictionary) -> void:
		var modifier: Dictionary = P.plot_in(content, "cold_harvest")["start"]["modifiers"][1]
		modifier["flags"] = [],
		"Plot cold_harvest: a start modifier has no result, flags or awareness to wait for; put its days in gap_days.")


func test_s17_awareness() -> void:
	_assert_problem(func(content: Dictionary) -> void:
		P.villain_in(content)["awareness"]["reactions"][1]["level"] = 2,
		"Villain vesper_marlow: two awareness reactions are at level 2.")
	_assert_problem(func(content: Dictionary) -> void:
		P.villain_in(content)["awareness"]["reactions"][0]["level"] = 0,
		"Villain vesper_marlow: an awareness reaction is at level 0; levels run from 1 to 100.")
	_assert_problem(func(content: Dictionary) -> void:
		P.villain_in(content)["awareness"]["reactions"][0]["level"] = 101,
		"Villain vesper_marlow, awareness, awareness reaction 1: level should be a whole number from 0 to 100.")
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["bands"]["ignored"]["awareness"] = 150,
		"%s, the ignored band: awareness should be a whole number from -100 to 100." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void:
		P.plot_in(content, "cold_harvest")["start"]["modifiers"][1]["awareness_at_least"] = -5,
		"Plot cold_harvest, start, start modifier 2: awareness_at_least should be a whole number from 0 to 100.")


func test_s18_a_fact_on_the_map_has_a_place() -> void:
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "hollin_graves")["facts"][5]["lands"] = "map",
		"%s, beat hollin_graves: the fact cold_marks lands on the map but has no place." % BR)


# ---------------------------------------------------------------------------
# Draft 2 (plot P3 brief, 6.6)


func _stones(content: Dictionary) -> Dictionary:
	return P.slip_in(content, "barrow_rising", "standing_stones", "stones")


func test_s19_a_line_is_words_or_text_with_variants() -> void:
	_assert_problem(func(content: Dictionary) -> void:
		_graves(content)["debrief"]["endings"]["done"] = {"text": "Done.", "variants": [{"requires": [], "excludes": [], "text": "Done again."}]},
		"%s, ending done: a variant needs requires or excludes; without either it would always be said." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void:
		_graves(content)["debrief"]["endings"]["done"] = {"text": "Done.", "variants": [{"requires": ["hollin_left_alone"], "excludes": [], "text": ""}]},
		"%s, ending done: a variant has no text." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["client_text"] = 7,
		"%s: client_text should be words, or {\"text\", \"variants\"}." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["client_text"] = {"text": "Help.", "variant": []},
		"%s, client text needs variants, a list." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void:
		_graves(content)["debrief"]["harms"][0] = {"text": "bitten by one of the dead", "variants": [
			{"requires": ["hollin_left_alone"], "excludes": [], "text": "bitten twice."}]},
		"%s: harm 1 of the debrief ends in a full stop; it is dropped into a sentence, so leave the stop off." % GRAVES)
	assert_eq(_problems(func(content: Dictionary) -> void:
		_br(content)["finale"]["results"][0]["text"] = {"text": "Held.", "variants": [
			{"requires": ["hollin_left_alone"], "excludes": [], "text": "Held, barely."}]}), [] as Array[String],
		"a finale result may vary too")


func test_r12_flags_read_by_the_new_fields_are_set() -> void:
	_assert_problem(func(content: Dictionary) -> void:
		_graves(content)["debrief"]["endings"]["done"] = {"text": "Done.", "variants": [{"requires": ["bells_rung"], "excludes": [], "text": "Done again."}]},
		"%s: ending done has a variant that reads the flag bells_rung, which nothing sets; %s." % [GRAVES, FLAG_SOURCES])
	_assert_problem(func(content: Dictionary) -> void: _bells(content)["fell_through"]["requires"] = ["bells_rung"],
		"%s: fell_through requires the flag bells_rung, which nothing sets; %s." % [BELLS, FLAG_SOURCES])
	_assert_problem(func(content: Dictionary) -> void: _br(content)["hall_days"][0]["excludes"] = ["bells_rung"],
		"%s: hall talk on day 30 excludes the flag bells_rung, which nothing sets; %s." % [BR, FLAG_SOURCES])
	_assert_problem(func(content: Dictionary) -> void: _stones(content)["cause"]["closes_on"] = ["bells_rung"],
		"%s, beat standing_stones, slip stones: the cause closes on the flag bells_rung, which nothing sets; %s." % [BR, FLAG_SOURCES])
	assert_eq(_problems(func(content: Dictionary) -> void:
		_stones(content)["bands"]["disrupted"]["flags"] = ["stones_broken"]
		_stones(content)["cause"]["bands"]["done"]["flags"] = ["standing_stones_guarded"]), [] as Array[String],
		"a cause's band sets flags too")


func test_an_observation_waits_only_for_bands_the_slip_has() -> void:
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["observations"][1]["bands"] = ["disrupted", "caught"],
		"%s: observation 2 waits for the caught band, which the slip doesn't have; it is one of %s." % [GRAVES,
			", ".join(PackedStringArray(P.slip_in(P.fixture(), "barrow_rising", "hollin_graves", "graves")["bands"].keys()))])


func test_s20_every_observation_has_an_unnoticed_line() -> void:
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["observations"][0]["unnoticed"] = "",
		"%s: the observation on cold_marks has no unnoticed line; say what a party without perception would tell, without the clue." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["observations"][0].erase("unnoticed"),
		"%s, observation 1 needs unnoticed, words, or {\"text\", \"variants\"}." % GRAVES)


func test_s21_went_badly_names_each_temperament_once() -> void:
	_assert_problem(func(content: Dictionary) -> void:
		_graves(content)["debrief"]["endings"]["went_badly"] = [{"temperament": "low_discipline", "text": "Badly."},
			{"temperament": "low_discipline", "text": "Badly again."}],
		"%s: went_badly names low_discipline twice; each temperament once." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["debrief"]["endings"]["went_badly"] = [],
		"%s: the debrief has no went_badly ending; it needs done, driven_off and went_badly." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void:
		_graves(content)["debrief"]["endings"]["went_badly"][0]["temperament"] = "rash",
		"%s, debrief, endings, went_badly 1: temperament is \"rash\"; it is low_discipline, reckless, low_empathy or any." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["debrief"]["endings"]["went_badly"] = "Badly.",
		"%s, debrief, endings: went_badly should be a list." % GRAVES)


func test_s22_a_slip_that_can_fall_through_has_its_ending() -> void:
	_assert_problem(func(content: Dictionary) -> void: _bells(content)["debrief"]["endings"]["fell_through"] = "",
		"%s: it can fall through (chance 10) but has no fell_through ending." % BELLS)
	_assert_problem(func(content: Dictionary) -> void:
		P.slip_in(content, "barrow_rising", "mill_lights", "lights")["debrief"]["endings"]["fell_through"] = "",
		"%s, beat mill_lights, slip lights: it can fall through (when hollin_graves_salted is set) but has no fell_through ending." % BR)
	_assert_problem(func(content: Dictionary) -> void: _bells(content)["fell_through"]["chance"] = 120,
		"%s, fell through: chance should be a whole number from 0 to 100." % BELLS)
	assert_eq(_problems(func(content: Dictionary) -> void:
		_bells(content)["bands"]["fell_through"] = _bells(content)["bands"]["turned_back"].duplicate(true)), [] as Array[String],
		"the ninth band, fell_through, may be written (PB44)")
	_assert_problem(func(content: Dictionary) -> void:
		_bells(content)["bands"]["fell_through"] = _bells(content)["bands"]["turned_back"].duplicate(true)
		_bells(content)["bands"]["fell_through"]["tracks"] = {"lost_souls": 1},
		"%s: the fell_through band changes the track lost_souls, which is not a track of this plot." % BELLS)


func test_s23_the_ignored_line() -> void:
	_assert_problem(func(content: Dictionary) -> void: _bells(content)["debrief"]["ignored"]["who"] = "",
		"%s: the ignored line is said in the hall and needs a who." % BELLS)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["debrief"]["ignored"]["text"] = "",
		"%s: the ignored line has no text; say what the player hears when nobody takes the job." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["debrief"]["ignored"]["where"] = "board",
		"%s, debrief, ignored: where is \"board\"; it is notice or hall." % GRAVES)


func test_s24_patience_is_a_word() -> void:
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["interview"]["patience"] = 6,
		"%s, interview: patience is 6; it is desperate, urgent, ordinary or brisk." % GRAVES)


func test_s25_the_reward_is_retired() -> void:
	var problems := _problems(func(content: Dictionary) -> void: _graves(content)["reward"] = 120)
	assert_has(problems, "%s: the slip has a reward, which is retired; a plot quest pays the going rate for its claimed rank." % GRAVES)
	assert_false(problems.any(func(problem: String) -> bool: return problem.contains("unknown field, reward")),
		"said once, as retired")


func test_s26_a_client_is_a_townsperson_staff_or_seen_once() -> void:
	assert_eq(_problems(func(content: Dictionary) -> void: _graves(content)["client"] = "thava_sorn"), [] as Array[String],
		"a member of staff may be a client (QST-1)")
	_assert_problem(func(content: Dictionary) -> void: _bells(content)["client"] = "osric_pye",
		"%s: the client osric_pye is not in data/townsfolk/ or data/staff/; give an id, or {\"name\", \"about\"} for someone seen only once." % BELLS)


func test_s27_region_places_are_on_the_region_map() -> void:
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["region_place"] = "hollin_churchyard",
		"%s: region_place hollin_churchyard is not a place on the region map." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _beat(content, "hollin_graves")["facts"][0]["region_place"] = "hollin_churchyard",
		"%s, beat hollin_graves: the fact from_below's region_place hollin_churchyard is not a place on the region map." % BR)
	_assert_problem(func(content: Dictionary) -> void: _stones(content)["cause"]["region_place"] = "the_downs",
		"%s, beat standing_stones, slip stones: the cause's region_place the_downs is not a place on the region map." % BR)


func test_s28_agent_status_names_this_plots_agents() -> void:
	var drowned := func(content: Dictionary) -> Dictionary: return P.slip_in(content, "barrow_rising", "drowned_bell", "drowned_bell")
	var at := "%s, beat drowned_bell, slip drowned_bell" % BR
	_assert_problem(func(content: Dictionary) -> void:
		drowned.call(content)["bands"]["disrupted"]["agent_status"] = {"absalom_grieve": "captured"},
		"%s: the disrupted band sets absalom_grieve to captured; it is caught, dead, gone or active." % at)
	_assert_problem(func(content: Dictionary) -> void:
		drowned.call(content)["bands"]["disrupted"]["agent_status"] = {"osric_pye": "gone"},
		"%s: the disrupted band sets the status of osric_pye, who is not one of this plot's agents." % at)
	_assert_problem(func(content: Dictionary) -> void:
		drowned.call(content)["bands"]["disrupted"]["agent_status"] = {"vesper_marlow": "caught"},
		"%s: the disrupted band sets the status of the villain, vesper_marlow; agent_status is for this plot's agents, and the villain is never caught (VIS-7)." % at)


func test_s29_pool_ranges() -> void:
	_assert_problem(func(content: Dictionary) -> void: _br(content)["pool"] = [[40, 30]],
		"%s: pool range [40, 30] runs backwards." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["pool"] = [[0, 5]],
		"%s: pool range [0, 5] starts on day 0; plot days start at 1." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["pool"] = [[1, 10], [10, 20]],
		"%s: pool ranges [1, 10] and [10, 20] overlap." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["pool"] = [[1, 10, 20]],
		"%s: pool should be a list of [first, last] days." % BR)


func test_s30_withdraws_names_quests() -> void:
	_assert_problem(func(content: Dictionary) -> void: _br(content)["withdraws"] = ["q999"],
		"%s: withdraws q999, which is not a quest in data/quests/." % BR)


func test_s31_hall_days() -> void:
	_assert_problem(func(content: Dictionary) -> void: _br(content)["hall_days"][0]["day"] = 0,
		"%s: hall talk on day 0; plot days start at 1." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["hall_days"][0]["who"] = "",
		"%s: hall talk on day 30 has no who; say who is heard, as \"A carter, at the counter\"." % BR)
	_assert_problem(func(content: Dictionary) -> void: _br(content)["hall_days"][0]["text"] = "",
		"%s: hall talk on day 30 has no line." % BR)
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["bands"]["hollow"]["hall_talk"] = [{"who": "", "text": "Odd."}],
		"%s: the hollow band's hall talk 1 has no who." % GRAVES)


func test_s32_a_cause_is_whole() -> void:
	var at := "%s, beat standing_stones, slip stones" % BR
	_assert_problem(func(content: Dictionary) -> void: _stones(content)["cause"]["endings"]["done"] = "",
		"%s: the cause has no done ending." % at)
	_assert_problem(func(content: Dictionary) -> void: _stones(content)["cause"]["next"]["failure"] = "",
		"%s: the cause's next has no failure line." % at)
	_assert_problem(func(content: Dictionary) -> void: _stones(content)["cause"]["place"] = "",
		"%s: the cause has no place." % at)
	_assert_problem(func(content: Dictionary) -> void: _stones(content)["cause"]["facts"] = ["stone_count"],
		"%s: the cause names the fact stone_count, which is not a fact of this plot or its villain." % at)
	_assert_problem(func(content: Dictionary) -> void: _stones(content)["cause"]["bands"].erase("failed"),
		"%s, cause needs the failed band; a cause has two: done and failed." % at)
	_assert_problem(func(content: Dictionary) -> void: _stones(content)["cause"]["harms"] = [],
		"%s: the cause has no harms; it needs at least one way dealing with it hurts people." % at)
	_assert_problem(func(content: Dictionary) -> void:
		_bells(content)["cause"] = _stones(content)["cause"].duplicate(true),
		"%s: the slip has a cause but no disruption condition; a cause stays open only after a job comes back hollow, which needs a condition." % BELLS)


func test_s33_a_question_has_a_topic() -> void:
	# Plot P4 brief, 7.7: the topic is said as "You ask {topic}." (PB70).
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["interview"]["questions"][0]["topic"] = "",
		"%s, question what_seen: the topic is empty; it is said as \"You ask {topic}.\", so write it to follow \"ask\", as \"what he saw\"." % GRAVES)


func test_s34_no_question_opens_only_after_itself() -> void:
	_assert_problem(func(content: Dictionary) -> void:
		_graves(content)["interview"]["questions"][0]["after_nodes"] = ["anything_taken"],
		"%s, question anything_taken: it opens only after itself (anything_taken, what_seen); it could never be asked." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void:
		_graves(content)["interview"]["questions"][0]["after_nodes"] = ["what_seen"],
		"%s, question what_seen: it opens only after itself (what_seen); it could never be asked." % GRAVES)
	assert_eq(_problems(func(content: Dictionary) -> void:
		var first: Dictionary = _graves(content)["interview"]["questions"][0]
		first["after_nodes"] = ["anything_taken"]
		first["after_facts"] = ["cold_marks"]), [] as Array[String], "a fact known from elsewhere opens it")
	_assert_problem(func(content: Dictionary) -> void:
		var first: Dictionary = _graves(content)["interview"]["questions"][0]
		first["after_mode"] = "all"
		first["after_nodes"] = ["anything_taken"]
		first["after_facts"] = ["cold_marks"],
		"%s, question what_seen: it opens only after itself (what_seen, anything_taken); it could never be asked." % GRAVES)


func test_s35_a_question_that_teaches_a_fact_says_how_sure() -> void:
	_assert_problem(func(content: Dictionary) -> void: _graves(content)["interview"]["questions"][0]["conf"] = "",
		"%s, question what_seen: it reveals from_below but has no conf; it is hearsay, likely, reported or confirmed." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void: _bells(content)["interview"]["questions"][0]["conf"] = "",
		"%s, question who_rings: its truth gives hand_sigil but has no conf; it is hearsay, likely, reported or confirmed." % BELLS)


func test_s36_a_lie_has_a_way_to_its_truth_and_teaches_nothing_itself() -> void:
	# Plot P4 brief, 8.1 (CON-2).
	_assert_problem(func(content: Dictionary) -> void: _bells(content)["interview"]["questions"][0]["gives_pressing"] = false,
		"%s, question who_rings: the client lies, but nothing gets the truth; set gives_pressing, or gives_fact for a fact that makes them give way." % BELLS)
	_assert_problem(func(content: Dictionary) -> void: _bells(content)["interview"]["questions"][0]["truth"] = "",
		"%s, question who_rings: the client lies, but has no truth to give; write what they say when they give way." % BELLS)
	_assert_problem(func(content: Dictionary) -> void: _bells(content)["interview"]["questions"][0]["reveals"] = "from_below",
		"%s, question who_rings: a lie teaches nothing; put the fact its truth gives in truth_fact." % BELLS)
	assert_eq(_problems(func(content: Dictionary) -> void:
		var question: Dictionary = _bells(content)["interview"]["questions"][0]
		question["gives_pressing"] = false
		question["gives_fact"] = "cold_marks"), [] as Array[String], "a fact that makes them give way is a way")


func test_s37_only_a_lie_has_a_truth() -> void:
	_assert_problem(func(content: Dictionary) -> void:
		_graves(content)["interview"]["questions"][0]["truth"] = "The earth was pushed up, sir.",
		"%s, question what_seen: it has a truth but isn't a lie; set lie, or clear the truth." % GRAVES)
	_assert_problem(func(content: Dictionary) -> void:
		var question: Dictionary = _graves(content)["interview"]["questions"][0]
		question["truth_fact"] = "cold_marks"
		question["gives_pressing"] = true,
		"%s, question what_seen: it has truth_fact and gives_pressing but isn't a lie; set lie, or clear them." % GRAVES)


func test_r12_a_truths_variants_are_checked() -> void:
	# Plot P4 brief, 8.1 (PB81): a truth is a line.
	_assert_problem(func(content: Dictionary) -> void:
		_bells(content)["interview"]["questions"][0]["truth"] = {"text": "Nobody.", "variants": [
			{"requires": [], "excludes": [], "text": "Always."}]},
		"%s, question who_rings truth: a variant needs requires or excludes; without either it would always be said." % BELLS)


func after_all() -> void:
	P.remove_tree("user://plot_tests")


func test_s39_the_visit_scenes_make_a_sound_conversation() -> void:
	# Plot P6 brief, 8: the graph made from the scenes passes the dialog
	# checks, which catches text with braces the game would try to fill.
	_assert_problem(func(content: Dictionary) -> void:
		_beat(content, "quiet_stranger")["visit"]["scene"][0]["text"] = "A {thin} man comes in out of the rain.",
		"The visit scenes: Dialog plot_visits node barrow_rising/quiet_stranger/line/door uses {thin}, which is not a known value.")
	_assert_problem(func(content: Dictionary) -> void:
		P.villain_in(content)["agents"][0]["if_caught"]["scene"][0]["text"] = "Grieve says {nothing}.",
		"The visit scenes: Dialog plot_visits node held/absalom_grieve/line/cell uses {nothing}, which is not a known value.")


func test_s39_waits_for_the_scenes_own_checks() -> void:
	var problems := _problems(func(content: Dictionary) -> void:
		var scene: Array = _beat(content, "quiet_stranger")["visit"]["scene"]
		scene[0]["next"] = "porch"
		scene[1]["text"] = "Good {day}.")
	assert_false(problems.any(func(problem: String) -> bool: return problem.begins_with("The visit scenes")),
		"a scene already wrong is named once, by its own check")
