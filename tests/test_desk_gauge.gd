extends GutTest
## The gauge at the desk (quest slip brief QS5; QD-5, QD-6): a brass dial
## that rises out of a slot in the desk's back edge once the view has leaned
## in over the job's slip, and sinks before the view levels or the slip is
## put by. Its needle stands at the levels the party row meets, and a window
## for each line shows how that line is covered. It reads only what
## Simulation.cover_view gives and changes nothing in the game.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const DeskGauge := preload("res://ui/desk/desk_gauge.gd")
const DeskView := preload("res://ui/views/desk_view.gd")
const GaugeArt := preload("res://ui/art/gauge_art.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const S := Pixel.SCALE
const ON := {"resolution.puzzle": true}
## With the clerk's map to unfold and the reading kit to raise.
const MAP_AND_KIT := {"resolution.puzzle": true, "items.enchant": true, "items.reading": true, "region.enabled": true,
	"route.enabled": true, "nav.enabled": true, "map.enabled": true}
## The brief's worked example (section 5), in the game's own tags: two lines
## at 3, each for one member, so six levels to meet.
const TWO_LINES := {"true_rank": "D", "visible_tags": ["heavy_combat", "undead"],
	"puzzle": {"tags": [{"tag": "heavy_combat", "level": 3, "stake": "job"}, {"tag": "undead", "level": 3, "stake": "blood"}],
		"party_min": 1, "party_max": 4}}

var main: Main
## The test runner's own panels, out of the mouse's way while these run.
var _runner_panels: Array[Node] = []


func before_all() -> void:
	for label: Node in get_tree().root.find_children("TestOutput", "", true, false):
		var panel: Node = label
		while panel.get_parent() != null and not panel.get_parent().is_ancestor_of(self):
			panel = panel.get_parent()
		if panel != label.get_tree().root and bool(panel.get("visible")):
			panel.set("visible", false)
			_runner_panels.append(panel)


func after_all() -> void:
	for panel: Node in _runner_panels:
		if is_instance_valid(panel):
			panel.set("visible", true)


func after_each() -> void:
	await wait_process_frames(2)


# --- Helpers ---------------------------------------------------------------------------

## The game, with three in the hall and a job posted.
func _main(overrides: Dictionary = ON) -> Simulation:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.start_data = H.content_data()
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D"), H.adventurer("a2", "Fighter", "D"),
		H.adventurer("a3", "Rogue", "D")], overrides)
	H.post(sim, "q1", "D", 2)
	main.use_simulation(sim)
	main.refresh()
	return sim


## The game with the job's slip laid on the desk, leaned in over.
func _start(overrides: Dictionary = ON) -> Simulation:
	var sim := _main(overrides)
	await main._open_dispatch("q1")
	await wait_process_frames(2)
	return sim


## The worked example's people: the first meets the first line (weapons 3,
## on a card), the second is a level short of the second (holy rites 2),
## the third meets it (holy rites 3, on a card).
func _worked_example(quest_fields: Dictionary = TWO_LINES) -> Simulation:
	var sim := H.quiet_sim(quest_fields, [
		H.adventurer("a1", "Fighter", "D", {"skill_levels": {"weapons": 3}, "skills_proven": {"weapons": "card"}}),
		H.adventurer("a2", "Cleric", "D", {"skill_levels": {"holy_rites": 2}, "skills_proven": {"holy_rites": "card"}}),
		H.adventurer("a3", "Cleric", "D", {"skill_levels": {"holy_rites": 3}, "skills_proven": {"holy_rites": "card"}}),
	], ON)
	H.post(sim, "q1", "D", 2)
	return sim


## A gauge of its own, every move a cut.
func _gauge() -> DeskGauge:
	var gauge := DeskGauge.new()
	gauge.skip_moves = true
	add_child_autofree(gauge)
	return gauge


## A cover as cover_view gives it, made up.
func _cover(lines: Array, levels: int = 6, covered: int = 3, cap: int = 3) -> Dictionary:
	return {"lines": lines, "gauge": {"levels": levels, "covered": covered, "cap": cap, "hurt": {},
		"dial": "%d of %d levels met" % [covered, levels]}}


func _line(tag_id: String, state: String, short: int = 0, unproven: bool = false) -> Dictionary:
	return {"tag_id": tag_id, "state": state, "short": short, "unproven": unproven, "window": "%s, %s" % [tag_id, state]}


func _key(keycode: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	main._input(key)


func _plate(gauge: DeskGauge, k: int) -> TextureRect:
	return gauge.windows()[k].get_node("Plate") as TextureRect


## How many pixels of a colour a picture has in a stretch of its rows.
func _count(image: Image, colour: Color, from_row: int = 0, to_row: int = -1) -> int:
	var count := 0
	for y: int in range(from_row, image.get_height() if to_row < 0 else to_row):
		for x: int in range(image.get_width()):
			if image.get_pixel(x, y).is_equal_approx(colour):
				count += 1
	return count


# --- Up and down -----------------------------------------------------------------------

func test_it_rises_once_the_lean_has_settled_and_sinks_before_the_view_levels() -> void:
	_main()
	main.skip_moves = false
	var desk := main.desk_view
	var gauge: DeskGauge = desk.gauge
	assert_false(gauge.visible, "down in its slot before there is a job")
	main._open_dispatch("q1")
	var up_early := false
	var until := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < until:
		if desk.leaning == "dispatch" and is_equal_approx(desk.lean_amount, 1.0) and not desk.is_leaning_moving():
			break
		up_early = up_early or gauge.visible
		await wait_process_frames(1)
	assert_eq(desk.lean_amount, 1.0, "the view leans in over the slip")
	assert_false(up_early, "the gauge stays down while the view leans in")
	await wait_process_frames(1)
	assert_true(gauge.is_up(), "once leaned in, it rises")
	assert_true(gauge.visible)
	await wait_seconds(DeskGauge.RISE_SECONDS + 0.15)
	assert_false(gauge.is_moving(), "and seats")
	assert_almost_eq(gauge.position.y, float(DeskGauge.OVERSHOOT), 0.5, "its foot on the desk's back edge")
	_key(KEY_ESCAPE)
	await wait_process_frames(1)
	assert_true(gauge.is_moving(), "put away, the gauge sinks first")
	assert_eq(desk.lean_amount, 1.0, "while the view stays leaned in")
	await desk.lean_settled()
	await wait_process_frames(1)
	assert_false(gauge.visible, "down in its slot")
	assert_false(gauge.is_up())
	assert_lt(desk.lean_amount, 1.0, "then the view levels")


func test_with_moves_skipped_it_rises_and_sinks_at_once() -> void:
	await _start()
	var desk := main.desk_view
	var gauge: DeskGauge = desk.gauge
	assert_true(gauge.is_up())
	assert_true(gauge.visible)
	assert_false(gauge.is_moving(), "a cut")
	assert_eq(gauge.position.y, float(DeskGauge.OVERSHOOT), "up")
	desk.lean_out()
	assert_false(gauge.is_moving(), "a cut")
	assert_false(gauge.visible, "down at once")
	assert_eq(gauge.position.y, DeskGauge.SIZE.y + DeskGauge.OVERSHOOT, "in its slot")
	assert_eq(desk.lean_amount, 0.0, "and the view level")


func test_it_stands_over_the_middle_of_the_job_s_slip() -> void:
	await _start()
	var gauge: DeskGauge = main.desk_view.gauge
	var slip: Control = main.desk_view.job_slip
	assert_almost_eq(gauge.get_global_rect().get_center().x, slip.get_global_rect().get_center().x, 1.0,
		"its middle over the slip's middle")
	var holder := gauge.get_parent() as Control
	assert_true(holder.clip_contents, "it comes up out of the desk's back edge")
	assert_almost_eq(gauge.get_global_rect().end.y, holder.get_global_rect().end.y, 1.0, "its foot on the edge")


func test_it_sinks_for_the_map_and_a_kit_and_rises_after() -> void:
	await _start(MAP_AND_KIT)
	var desk := main.desk_view
	var gauge: DeskGauge = desk.gauge
	assert_true(gauge.is_up())
	await main.open_map()
	assert_eq(desk.leaning, "map")
	assert_false(gauge.is_up(), "the map out, the slip put by: the gauge sinks")
	assert_false(gauge.visible)
	main.map_paper.put_away()
	await desk.lean_settled()
	await wait_process_frames(1)
	assert_eq(desk.leaning, "dispatch")
	assert_true(gauge.is_up(), "folded, the gauge rises again")
	_key(KEY_R)
	await main.lever_settled()
	assert_eq(desk.leaning, "reading")
	assert_false(gauge.is_up(), "the kit raised: it sinks")
	_key(KEY_D)
	await main.lever_settled()
	await wait_process_frames(1)
	assert_eq(desk.leaning, "dispatch")
	assert_true(gauge.is_up(), "the lever back to Desk: it rises")


func test_with_the_puzzle_off_no_gauge_rises() -> void:
	await _start({})
	var gauge: DeskGauge = main.desk_view.gauge
	assert_true(main.desk_view.job_slip.is_visible_in_tree(), "the job's slip lies on the desk")
	assert_false(gauge.has_cover(), "nothing to measure")
	assert_false(gauge.is_up())
	assert_false(gauge.visible)


func test_nothing_in_the_simulation_changes_while_it_moves() -> void:
	var sim := await _start()
	var desk := main.desk_view
	var gauge: DeskGauge = desk.gauge
	var before := JSON.stringify(sim.snapshot())
	main.skip_moves = false
	await desk.lean_out()
	desk.lean_in("dispatch")
	await wait_seconds(0.2)
	gauge.show_cover(sim.cover_view("q1", ["a1", "a2"], []))
	await wait_seconds(0.2)
	gauge.show_cover(sim.cover_view("q1", [], []))
	await desk.lean_settled()
	await wait_seconds(DeskGauge.RISE_SECONDS + DeskGauge.NEEDLE_SECONDS + 0.1)
	assert_true(gauge.is_up())
	assert_eq(JSON.stringify(sim.snapshot()), before, "rising, sinking, the needle and the windows change nothing")


func test_a_click_on_the_gauge_reaches_nobody_behind_it() -> void:
	await _start()
	var gauge: DeskGauge = main.desk_view.gauge
	assert_eq(gauge.mouse_filter, Control.MOUSE_FILTER_STOP, "a click on it goes no further")
	var face := gauge.get_global_transform() * (Vector2(GaugeArt.CENTRE.x, GaugeArt.CENTRE.y - 20) * S)
	var move := InputEventMouseMotion.new()
	move.position = face
	move.global_position = face
	get_viewport().push_input(move, true)
	await wait_process_frames(1)
	var hovered := get_viewport().gui_get_hovered_control()
	assert_true(hovered == gauge or gauge.is_ancestor_of(hovered), "the face takes the mouse: %s" % hovered)
	var row := main.job_row()
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = face
		click.global_position = face
		get_viewport().push_input(click, true)
		await wait_process_frames(1)
	assert_eq(main.job_row(), row, "nobody behind it is brought over")
	assert_eq(main.desk_view.leaning, "dispatch", "and the view stays leaned in")
	var corner := gauge.get_global_transform() * Vector2(2, 2) * S
	move = InputEventMouseMotion.new()
	move.position = corner
	move.global_position = corner
	get_viewport().push_input(move, true)
	await wait_process_frames(1)
	hovered = get_viewport().gui_get_hovered_control()
	assert_false(hovered == gauge or (hovered != null and gauge.is_ancestor_of(hovered)), "the clear corner over the dial is not the gauge's")


# --- The needle ------------------------------------------------------------------------

func test_the_needle_stands_at_the_levels_met_as_the_brief_s_worked_example() -> void:
	var sim := _worked_example()
	var gauge := _gauge()
	var readings := [[[] as Array[String], 165.0, "nobody called: at the left"],
		[["a1"] as Array[String], 90.0, "half the levels: half way"],
		[["a1", "a2"] as Array[String], 40.0, "five sixths"],
		[["a1", "a3"] as Array[String], 15.0, "every line met: the right end"]]
	for reading: Array in readings:
		gauge.show_cover(sim.cover_view("q1", reading[0], []))
		assert_almost_eq(gauge.angle(), float(reading[1]), 0.01, reading[2])
		assert_almost_eq(gauge.drawn_angle(), float(reading[1]), 0.01, "drawn there at once with moves skipped")
		assert_eq((gauge.get_node("Needle") as TextureRect).texture, GaugeArt.texture("needle:%d" % roundi(float(reading[1]))),
			"the needle painted at that angle")


func test_with_no_line_it_can_measure_the_needle_lies_on_the_rest_pin() -> void:
	var gauge := _gauge()
	gauge.show_cover(_cover([_line("undead", "unknown"), _line("", "empty")], 0, 0))
	assert_eq(gauge.angle(), GaugeArt.REST)
	assert_eq(gauge.drawn_angle(), 170.0, "on the pin, left of the band")
	assert_true(gauge.has_cover(), "but it still has the lines to show")


func test_the_needle_swings_past_and_settles() -> void:
	var gauge := _gauge()
	gauge.skip_moves = false
	gauge.show_cover(_cover([_line("undead", "short", 3)], 3, 0), true)
	assert_eq(gauge.drawn_angle(), 165.0)
	gauge.show_cover(_cover([_line("undead", "covered")], 3, 3))
	var furthest := 165.0
	var until := Time.get_ticks_msec() + int((DeskGauge.TURN_SECONDS + DeskGauge.NEEDLE_SECONDS + 0.3) * 1000.0)
	while Time.get_ticks_msec() < until:
		await wait_process_frames(1)
		furthest = minf(furthest, gauge.drawn_angle())
	assert_almost_eq(furthest, 15.0 - DeskGauge.NEEDLE_PAST, 1.0, "past the new angle by a little")
	assert_eq(gauge.drawn_angle(), 15.0, "and back")


# --- The windows -----------------------------------------------------------------------

func test_a_window_for_each_line_s_state() -> void:
	var gauge := _gauge()
	var lines := [_line("beasts", "covered"), _line("undead", "short", 2), _line("traps", "nobody"), _line("heavy_combat", "unknown")]
	gauge.show_cover(_cover(lines))
	assert_eq(gauge.windows().size(), 4)
	for k: int in range(4):
		var line: Dictionary = lines[k]
		var key := GaugeArt.window_key(29, str(line["tag_id"]), str(line["state"]), int(line["short"]), false, 3)
		assert_eq(gauge.window_key(k), key, "window %d" % k)
		assert_eq(_plate(gauge, k).texture, GaugeArt.texture(key), "its plate shows it")
	var fills := {"covered": Color("4e8a3e"), "short": Color("efc94a"), "nobody": Color("a8261f"),
		"unknown": GaugeArt.PLATES["unknown"][0], "empty": GaugeArt.FACE}
	for state: String in fills:
		var plate := GaugeArt.window_image(29, "" if state == "empty" else "beasts", state, 1)
		assert_true(plate.get_pixel(2, 2).is_equal_approx(fills[state]), "%s: %s" % [state, plate.get_pixel(2, 2).to_html()])
		assert_true(plate.get_pixel(0, 0).is_equal_approx(GaugeArt.BRASS), "a brass rim")
	assert_eq(_count(GaugeArt.window_image(29, "", "empty"), GaugeArt.INK), 0, "not yet written: a plain plate")
	assert_eq(_count(GaugeArt.window_image(29, "beasts", "unknown", 2), GaugeArt.INK), 0, "a level not given: no pips")


func test_a_window_with_no_line_has_its_shutter_closed() -> void:
	var gauge := _gauge()
	gauge.show_cover(_cover([_line("beasts", "covered"), _line("undead", "nobody")]))
	assert_eq(gauge.windows().size(), 4, "four windows at least")
	for k: int in [2, 3]:
		assert_eq(gauge.window_key(k), "shutter:29", "window %d shut" % k)
		assert_eq(gauge.windows()[k].tooltip_text, "", "with nothing to say")
		assert_eq(gauge.windows()[k].mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(gauge.windows()[0].mouse_filter, Control.MOUSE_FILTER_PASS, "a line's window has its hover")


func test_five_and_six_lines_take_five_and_six_narrower_windows() -> void:
	var gauge := _gauge()
	for count: int in [5, 6, 3]:
		var lines: Array = []
		for k: int in range(count):
			lines.append(_line("beasts", "covered"))
		gauge.show_cover(_cover(lines))
		var windows := maxi(count, 4)
		var wide: int = {4: 29, 5: 24, 6: 19}[windows]
		assert_eq(gauge.windows().size(), windows, "%d lines" % count)
		for k: int in range(windows):
			var window := gauge.windows()[k]
			assert_eq(window.size, Vector2(wide, 22) * S, "%d wide" % wide)
			assert_gte(window.position.x, 12.0 * S)
			assert_lte(window.position.x + window.size.x, (12.0 + 134.0) * S, "spread over the same width")
			if k > 0:
				assert_gt(window.position.x, gauge.windows()[k - 1].position.x + window.size.x - 1.0, "side by side")
		assert_true(gauge.window_key(0).begins_with("window:%d:" % wide), "%d windows of %d" % [windows, wide])


func test_the_pips_stop_at_the_cap() -> void:
	var gauge := _gauge()
	gauge.show_cover(_cover([_line("undead", "short", 1), _line("undead", "short", 2), _line("undead", "short", 5)]))
	assert_string_contains(gauge.window_key(0), ":short:1:")
	assert_string_contains(gauge.window_key(1), ":short:2:")
	assert_string_contains(gauge.window_key(2), ":short:3:", "five short shows three: the cap")
	var pip_row := GaugeArt.WINDOW_HEIGHT - 6
	for pair: Array in [[1, 1], [2, 2], [5, 3]]:
		var plate := GaugeArt.window_image(29, "undead", "short", pair[0])
		assert_eq(_count(plate, GaugeArt.INK, pip_row, pip_row + 2), int(pair[1]) * 4, "%d short: %d pips" % pair)
	assert_eq(GaugeArt.window_key(29, "undead", "short", 5, false, 3), GaugeArt.window_key(29, "undead", "short", 3, false, 3),
		"past the cap, the same plate")


func test_on_their_word_alone_the_plate_is_hatched() -> void:
	var gauge := _gauge()
	gauge.show_cover(_cover([_line("beasts", "covered", 0, true), _line("beasts", "covered"), _line("traps", "nobody", 0, true),
		_line("undead", "short", 1, true)]))
	assert_true(gauge.window_key(0).ends_with(":1:3"), "hatched")
	assert_true(gauge.window_key(1).ends_with(":0:3"), "proven: plain")
	assert_true(gauge.window_key(2).ends_with(":0:3"), "nobody has it: nothing to doubt")
	assert_true(gauge.window_key(3).ends_with(":1:3"), "short on their word: hatched too")
	for state: String in ["covered", "short"]:
		var edge: Color = GaugeArt.PLATES[state][1]
		var hatched := GaugeArt.window_image(29, "", state, 1, true)
		var plain := GaugeArt.window_image(29, "", state, 1, false)
		assert_gt(_count(hatched, edge, 2, GaugeArt.WINDOW_HEIGHT - 1), 100, "%s: thin lines across the plate" % state)
		assert_eq(_count(plain, edge, 2, GaugeArt.WINDOW_HEIGHT - 1), 0, "%s: none without" % state)


func test_a_blank_line_has_no_window_and_leaves_no_sign_of_it() -> void:
	var with_blank := TWO_LINES.duplicate(true)
	with_blank["puzzle"]["tags"][1]["shown"] = "blank"
	var one_line := TWO_LINES.duplicate(true)
	(one_line["puzzle"]["tags"] as Array).pop_back()
	var seen := []
	for fields: Dictionary in [with_blank, one_line]:
		var sim := _worked_example(fields)
		var gauge := _gauge()
		gauge.show_cover(sim.cover_view("q1", ["a1", "a2"], []))
		var keys: Array[String] = []
		for k: int in range(gauge.windows().size()):
			keys.append(gauge.window_key(k))
		seen.append([keys, gauge.angle(), (gauge.get_node("Dial") as Control).tooltip_text])
	assert_eq(seen[0][0][1], "shutter:29", "the blank line has no window")
	assert_eq_deep(seen[0], seen[1])


func test_a_line_written_by_the_clerk_turns_its_window() -> void:
	var gauge := _gauge()
	gauge.show_cover(_cover([_line("beasts", "covered"), _line("", "empty")]))
	var empty_key := gauge.window_key(1)
	assert_string_contains(empty_key, ":empty:", "not yet written: a cream plate")
	gauge.show_cover(_cover([_line("beasts", "covered"), _line("undead", "short", 1)]))
	assert_string_contains(gauge.window_key(1), ":undead:short:1:", "written: it turns")
	assert_eq(gauge.windows()[1].get_child_count(), 1, "the old plate gone, with moves skipped")


# --- What it says ----------------------------------------------------------------------

func test_every_hover_is_the_line_s_words_at_most_40_characters() -> void:
	var sim := _worked_example()
	var gauge := _gauge()
	var cover := sim.cover_view("q1", ["a1", "a2"], [])
	gauge.show_cover(cover)
	var lines: Array = cover["lines"]
	for k: int in range(lines.size()):
		assert_eq(gauge.windows()[k].tooltip_text, str(lines[k]["window"]), "window %d" % k)
	assert_eq(gauge.windows()[1].tooltip_text, "%s 3, 1 short" % sim.data.tag_label("undead"))
	assert_eq((gauge.get_node("Dial") as Control).tooltip_text, "5 of 6 levels met")
	# Every hover the words can make, with the longest tag and the most levels.
	var words: Dictionary = sim.data.reports["puzzle"]
	var most := sim.tuning.get_int("skills.max_level")
	var cap := sim.tuning.get_int("shortfall.gap_levels")
	for tag: String in sim.data.tags:
		for said: String in ["covered", "short", "nobody", "nobody_hidden", "unknown", "empty"]:
			var hover := str(words["window"][said]).format({"tag": sim.data.tag_label(tag), "level": most, "short": cap})
			if said in ["covered", "short"]:
				hover += str(words["window"]["unproven"])
			assert_lte(hover.length(), 40, hover)
	for said: String in ["levels", "none"]:
		var dial := str(words["dial"][said]).format({"covered": 6 * cap, "levels": 6 * cap})
		assert_lte(dial.length(), 40, dial)


func test_the_same_cover_paints_the_same_picture() -> void:
	var sim := _worked_example()
	var cover := sim.cover_view("q1", ["a1", "a2"], [])
	var first := _gauge()
	var second := _gauge()
	first.show_cover(cover)
	second.show_cover(cover.duplicate(true))
	for k: int in range(first.windows().size()):
		assert_eq(_plate(first, k).texture, _plate(second, k).texture, "window %d" % k)
	assert_eq((first.get_node("Needle") as TextureRect).texture, (second.get_node("Needle") as TextureRect).texture)
	var plate := _plate(first, 0)
	first.show_cover(cover.duplicate(true))
	assert_eq(_plate(first, 0), plate, "the same cover again turns nothing")
	assert_eq(first.windows()[0].get_child_count(), 1)


func test_no_slip_in_the_data_shows_more_than_six_lines_before_or_after_a_debrief() -> void:
	var data := H.content_data({"resolution.puzzle": true, "interview.facts": true, "debrief.beats": true})
	var quests: Array[Quest] = []
	for def: Dictionary in data.quests:
		quests.append(Quest.from_def(def, data, 1))
	for plot: Dictionary in data.plots:
		for beat: Dictionary in plot["beats"]:
			for slip: Dictionary in beat.get("slips", []):
				quests.append(Quest.from_slip(str(plot["id"]), str(beat["id"]), slip, data, 1))
	assert_gt(quests.size(), 48, "the quests and the plots' slips")
	var most := 0
	for quest: Quest in quests:
		most = maxi(most, (PuzzleView.slip(quest, data)["puzzle"]["lines"] as Array).size())
		quest.debriefed = true
		most = maxi(most, (PuzzleView.slip(quest, data)["puzzle"]["lines"] as Array).size())
	assert_lte(most, 6, "six windows at most (QB-4)")
