extends "res://ui/paper/paper.gd"
## The chit that sends someone to a room (R3; WAT-2, R3-6; R4-1; R5; R7): it
## names them, the room and the purpose, and the guild seal on it sends them.
## The purpose is a day in the yard or the Magic Room; an attribute test, from
## the formats that suit them, each with its cost and time; training in the
## yard with Jory Brask, with a focus and perhaps a sparring partner, or for a
## caster in the Magic Room with Mirabel Lune; a reading with Mirabel; or,
## with what the clerk knows on (dispatch puzzle K6), a trial that proves a
## skill, in the room its tag names; or, with the rooms automatic (K8),
## training a skill a level, in the room its tag names, free, in place of
## training at a focus. Laid where the clerk is: on the desk, or in a room.

signal send_requested(adventurer_id: String, room: String, purpose: String, arg: String)

const StampBox := preload("res://ui/desk/stamp_box.gd")
const Choices := preload("res://ui/paper/choices.gd")
const TickBox := preload("res://ui/paper/tick_box.gd")

## The rooms a chit can name for the day, and their words.
const ROOMS := {"yard": "the Training Yard", "magic": "the Magic Room"}

var adventurer_id: String = ""
var _room: String = ""
var _purpose: String = ""
var _arg: String = ""
## Every printed list on the chit, by what it chooses: one ring on the chit.
var _lists: Dictionary = {}
var _tests: Dictionary = {}
var _detail: Label
var _detail_room: Control
var _focus_pick: Choices
var _partner_pick: Choices
var _drill_pick: Choices
var _drill_with: Dictionary = {}
var _train_room_pick: Choices
var _readings: Dictionary = {}
## The trials the chit lists, by skill id (Simulation.trial_options).
var _trials: Dictionary = {}
## The skills the chit offers to train, by skill id (Simulation.train_options).
var _skills: Dictionary = {}
var _seal: StampBox
var _over: bool = false


func _init() -> void:
	super("form")
	name = "SendChit"


## tests: the formats that suit them (Simulation.tests_for). training: the
## foci they could train (Simulation.training_options); partners: others in
## town, {id, name}, to spar with.
## drills: what can be drilled (Simulation.drill_options), with partners as
## the others who could drill with them. readings: Mirabel's readings
## (Simulation.reading_options); train_rooms: where they may train
## (Simulation.training_rooms); trials: the skills they could be tried in
## (Simulation.trial_options, K6); skills: the skills they could train a
## level (Simulation.train_options, K8).
func open_for(adventurer: Dictionary, campaign_over: bool, tests: Array = [], training: Array = [],
		partners: Array = [], drills: Array = [], readings: Array = [], train_rooms: Array = [],
		trials: Array = [], skills: Array = []) -> void:
	clear()
	adventurer_id = str(adventurer["id"])
	_lists.clear()
	_tests.clear()
	_readings.clear()
	_trials.clear()
	_skills.clear()
	_room = ""
	_purpose = ""
	_arg = ""
	_over = campaign_over
	add_heading("Send to...")
	add_block(UiKit.hand(str(adventurer["name"]), PRINT_SIZE + 2))
	var here := str(adventurer.get("room", "hall"))
	add_text("Now in %s." % (ROOMS.get(here, "the hall") if here != "infirmary" else "the Infirmary"), "faint")
	add_section("For the day")
	var day := Choices.new("DayRoom")
	for room: String in ROOMS:
		day.add_item(str(ROOMS[room]).trim_prefix("the "), room, "Room_%s" % room)
		day.set_item_disabled(day.item_count - 1, room == here)
	day.chosen.connect(func(room: Variant) -> void: _choose("room", str(room)))
	add_block(day)
	_lists["room"] = day
	_drill_pick = null
	_drill_with.clear()
	if not drills.is_empty():
		add_section("Or a drill, with others")
		_drill_pick = Choices.new("DrillPick")
		for drill: Dictionary in drills:
			_drill_pick.add_item("%s, %d c" % [drill["name"], int(drill["cost"])], str(drill["id"]))
			_drill_pick.set_item_metadata(_drill_pick.item_count - 1, drill)
		_drill_pick.chosen.connect(func(id: Variant) -> void: _choose("drill", str(id)))
		add_block(_drill_pick)
		_lists["drill"] = _drill_pick
		var flow := HFlowContainer.new()
		flow.name = "DrillWith"
		for partner: Dictionary in partners:
			if str(partner["id"]) == adventurer_id or not bool(partner.get("available", true)):
				continue
			var box := TickBox.new(str(partner["name"]).get_slice(" ", 0), "DrillWith_%s" % partner["id"])
			box.keep_on_one_line()
			box.toggled.connect(func(_on: bool) -> void:
				if _purpose == "drill":
					_choose("drill", _arg.get_slice("|", 0)))
			flow.add_child(box)
			_drill_with[str(partner["id"])] = box
		add_block(flow)
	if not readings.is_empty():
		add_section("Or a reading, with %s" % StaffNames.short("warden"))
		var list := Choices.new("Readings")
		for reading: Dictionary in readings:
			var id := str(reading["id"])
			list.add_item("%s, %d c" % [str(reading["name"]).trim_prefix("The "), int(reading["cost"])], id, "Reading_%s" % id)
			_readings[id] = reading
		list.chosen.connect(func(id: Variant) -> void: _choose("reading", str(id)))
		add_block(list)
		_lists["reading"] = list
	_focus_pick = null
	_partner_pick = null
	_train_room_pick = null
	if not training.is_empty():
		# Each long part of the chit keeps to its own page, under its heading.
		start_page()
		var with_magic := train_rooms.has("magic")
		add_section("Or training" if with_magic else "Or training, with %s" % StaffNames.short("yard_master"))
		if with_magic:
			# A caster may train in the Magic Room with Mirabel (MAG-6).
			_train_room_pick = Choices.new("TrainRoom")
			_train_room_pick.add_item("In the yard, with %s" % StaffNames.short("yard_master"), "yard")
			_train_room_pick.add_item("In the Magic Room, with %s" % StaffNames.short("warden"), "magic")
			_train_room_pick.select(0)
			_train_room_pick.item_selected.connect(func(_index: int) -> void:
				if _purpose == "train":
					_choose("train", _arg.get_slice("|", 0)))
			add_block(_train_room_pick)
		_focus_pick = Choices.new("TrainFocus")
		for option: Dictionary in training:
			_focus_pick.add_item(str(option["words"]), str(option["focus"]), "Focus_%s" % option["focus"])
		_focus_pick.chosen.connect(func(focus: Variant) -> void: _choose("train", str(focus)))
		add_block(_focus_pick)
		_lists["train"] = _focus_pick
		_partner_pick = Choices.new("SparPartner")
		_partner_pick.add_item("No sparring partner", "")
		for partner: Dictionary in partners:
			if str(partner["id"]) == adventurer_id:
				continue
			_partner_pick.add_item("Spar with %s" % str(partner["name"]).get_slice(" ", 0), str(partner["id"]))
		_partner_pick.select(0)
		_partner_pick.item_selected.connect(func(_index: int) -> void:
			if _purpose == "train":
				_choose("train", _arg.get_slice("|", 0)))
		add_block(_partner_pick)
	if not skills.is_empty():
		start_page()
		add_section("Or training, to raise a skill a level")
		var list := Choices.new("TrainSkills")
		for option: Dictionary in skills:
			var skill := str(option["skill"])
			list.add_item(str(option["text"]), skill, "Train_%s" % skill)
			_skills[skill] = option
		list.chosen.connect(func(skill: Variant) -> void: _choose("skill", str(skill)))
		add_block(list)
		_lists["skill"] = list
	if not tests.is_empty():
		start_page()
		add_section("Or a test")
		var by_attribute := {}
		for test: Dictionary in tests:
			var attribute := str(test["attribute"])
			if not by_attribute.has(attribute):
				by_attribute[attribute] = []
			(by_attribute[attribute] as Array).append(test)
		for attribute: String in by_attribute:
			var list := Choices.new("Tests_%s" % attribute)
			for test: Dictionary in by_attribute[attribute]:
				var id := str(test["id"])
				list.add_item("%s, %d c" % [str(test["name"]).trim_prefix("The "), int(test["cost"])], id, "Test_%s" % id)
				_tests[id] = test
			list.chosen.connect(func(id: Variant) -> void: _choose("test", str(id)))
			add_block(field(attribute, list))
			_lists["test:%s" % attribute] = list
	if not trials.is_empty():
		start_page()
		add_section("Or a trial, to prove a skill")
		var list := Choices.new("Trials")
		for trial: Dictionary in trials:
			var skill := str(trial["skill"])
			list.add_item(str(trial["text"]), skill, "Trial_%s" % skill)
			_trials[skill] = trial
		list.chosen.connect(func(skill: Variant) -> void: _choose("trial", str(skill)))
		add_block(list)
		_lists["trial"] = list
	# The seal box, and beside it what the chit as ringed would do: the foot
	# keeps its height whatever is ringed, so the lists stay on their pages.
	var row := UiKit.hbox(9)
	row.name = "SealRow"
	_seal = StampBox.new("SendSeal", ["seal"], "Guild seal")
	_seal.area = self
	_seal.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_seal.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void:
		send_requested.emit(adventurer_id, _room, _purpose, _arg))
	row.add_child(_seal)
	_detail_room = Control.new()
	_detail_room.name = "DetailRoom"
	_detail_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail = UiKit.wrapped("For the day, training, or a test. They may refuse.", UiKit.INK, SMALL_PRINT)
	_detail.name = "ChitDetail"
	_detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_detail_room.add_child(_detail)
	row.add_child(_detail_room)
	foot.add_child(row)
	_seal.set_ready(false, "The campaign is over." if campaign_over else "Ring the room or the test first")
	_fit_detail()
	open()


## Chooses the room on the chit, for the day.
func choose_room(room: String) -> void:
	if (_lists["room"] as Choices).select_id(room):
		_choose("room", room)


## Chooses a test on the chit.
func choose_test(format_id: String) -> void:
	if _tests.has(format_id):
		_choose("test", format_id)


## The test formats the chit lists, by id.
func test_ids() -> Array:
	return _tests.keys()


## Chooses a training focus on the chit, and a sparring partner or nobody.
func choose_training(focus: String, partner_id: String = "") -> void:
	if _focus_pick == null:
		return
	if _partner_pick != null:
		_partner_pick.select_id(partner_id)
	if _focus_pick.select_id(focus):
		_choose("train", focus)


## Chooses a trial of a skill on the chit (K6).
func choose_trial(skill_id: String) -> void:
	if _trials.has(skill_id):
		_choose("trial", skill_id)


## The skills the chit offers trials of, in its order.
func trial_skills() -> Array:
	return _trials.keys()


## Chooses a skill to train a level on the chit (K8).
func choose_skill_training(skill_id: String) -> void:
	if _skills.has(skill_id):
		_choose("skill", skill_id)


## The skills the chit offers to train, in its order.
func training_skills() -> Array:
	return _skills.keys()


## Chooses a reading on the chit: "font", "circle" or "lantern".
func choose_reading(which: String) -> void:
	if _readings.has(which):
		_choose("reading", which)


## Chooses where to train: "yard" or "magic". Only a caster has the choice.
func choose_train_room(room: String) -> void:
	if _train_room_pick == null:
		return
	_train_room_pick.select_id(room)
	if _purpose == "train":
		_choose("train", _arg.get_slice("|", 0))


## Chooses a drill on the chit, and who drills with them.
func choose_drill(drill_id: String, with_ids: Array) -> void:
	if _drill_pick == null:
		return
	for id: String in _drill_with:
		(_drill_with[id] as BaseButton).set_pressed_no_signal(with_ids.has(id))
		(_drill_with[id] as Control).queue_redraw()
	if _drill_pick.select_id(drill_id):
		_choose("drill", drill_id)


## The foci the chit offers, for tests.
func training_foci() -> Array:
	var out := []
	if _focus_pick != null:
		for i: int in range(_focus_pick.item_count):
			out.append(str(_focus_pick.get_item_id(i)))
	return out


## One thing is ringed on the chit: choosing here unrings the rest.
func _choose(purpose: String, what: String) -> void:
	for key: String in _lists:
		var list := _lists[key] as Choices
		if key.get_slice(":", 0) != purpose or not list.select_id(what):
			list.select(-1)
	_purpose = {"room": "day", "test": "test", "train": "train", "drill": "drill", "reading": "reading", "trial": "trial",
		"skill": "skill"}[purpose]
	if purpose == "drill":
		var drill: Dictionary = _drill_pick.get_item_metadata(_drill_pick.selected)
		var with_ids: Array[String] = []
		for id: String in _drill_with:
			if (_drill_with[id] as BaseButton).button_pressed:
				with_ids.append(id)
		_room = "yard"
		_arg = "%s|%s" % [what, ",".join(PackedStringArray(with_ids))]
		_detail.text = "%s: %s In %s, %d copper from the desk.%s" % [drill["name"], drill["text"], drill["room_words"],
			int(drill["cost"]), " Tick who drills with them." if with_ids.is_empty() else ""]
		if not _over:
			_seal.set_ready(not with_ids.is_empty(), "Tick who drills with them")
		_fit_detail()
		return
	if purpose == "trial" or purpose == "skill":
		var option: Dictionary = _trials[what] if purpose == "trial" else _skills[what]
		_room = str(option["room"])
		_arg = what
		_detail.text = str(option["detail"])
	elif purpose == "reading":
		var reading: Dictionary = _readings[what]
		_room = "magic"
		_arg = what
		_detail.text = "%s: %s In the Magic Room, %d copper from the desk. %s reads it and writes it up.%s" % [
			reading["name"], reading["text"], int(reading["cost"]), StaffNames.short("warden"),
			" They must agree to it, and may not." if reading.get("consent", false) else " They may refuse."]
	elif purpose == "train" and _train_room_pick != null and str(_train_room_pick.selected_id()) == "magic":
		_room = "magic"
		_arg = what
		_detail.text = "Train at %s in the Magic Room with %s, for a few weeks: slower than the yard, and not without risk. The desk pays for her. They may refuse." % [
			_focus_pick.get_item_text(_focus_pick.selected).to_lower(), StaffNames.short("warden")]
	elif purpose == "train":
		var partner_id := str(_partner_pick.selected_id()) if _partner_pick != null and _partner_pick.selected >= 0 else ""
		_room = "yard"
		_arg = what if partner_id.is_empty() else "%s|%s" % [what, partner_id]
		_detail.text = "Train at %s in the yard with %s%s, for a few weeks; the desk pays for him. They may refuse." % [
			_focus_pick.get_item_text(_focus_pick.selected).to_lower(), StaffNames.short("yard_master"),
			"" if partner_id.is_empty() else ", sparring with %s" % _partner_pick.get_item_text(_partner_pick.selected).trim_prefix("Spar with ")]
	elif purpose == "room":
		_room = what
		_arg = ""
		_detail.text = "For the day in %s. They may refuse." % ROOMS[what]
	else:
		var test: Dictionary = _tests[what]
		_room = str(test["room"])
		_arg = what
		_detail.text = "%s: %s %s, %d copper from the desk. %s proctors it, in %s. They may refuse." % [
			test["name"], test["text"], test["time"], int(test["cost"]), str(test["proctor"]).capitalize(), test["room_words"]]
	if not _over:
		_seal.set_ready(true)
	_fit_detail()
	lay_out()


## Gives the words beside the seal the height they need, measured from the
## words: never less than the seal box, so the foot seldom changes height.
func _fit_detail() -> void:
	var wide := maxf(120.0, page_width() - 9.0 - _seal.get_combined_minimum_size().x)
	var font := _detail.get_theme_font("font")
	var tall := font.get_multiline_string_size(_detail.text, HORIZONTAL_ALIGNMENT_LEFT, wide,
		_detail.get_theme_font_size("font_size"), -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y
	_detail_room.custom_minimum_size = Vector2(0, maxf(72.0, ceilf(tall) + 2.0))


func show_error(text: String) -> void:
	note(text)
