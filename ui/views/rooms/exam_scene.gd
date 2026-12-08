extends Control
## An exam or an attribute test played in its room (R3, R4; ROM-3): the
## candidate stands in front, the proctor beside them (unless the clerk runs
## it), and the position, the round or step log and, at the end, the result
## or reading and the report are chalked on a slate.
## What the proctor and candidate say comes in bubbles, and the moves are on
## the notepad: both are Main's. Laid over a room as its overlay.

const HallPerson := preload("res://ui/hall_person.gd")
const Figures := preload("res://ui/art/figures.gd")
const UiKit := preload("res://ui/ui_kit.gd")

## The slate ends before the sheet of moves at the room's right (the talk
## view's SHEET_AT, x 1514), and stops above the word from the hall at the foot.
const SLATE := Rect2(960, 105, 540, 775)
const CANDIDATE_AT := Vector2(800, 1035)
const PROCTOR_AT := Vector2(580, 960)
## A drill's party stands in a row between these, left of the slate.
const MEMBERS_FROM := 540.0
const MEMBERS_TO := 860.0
const MEMBER_STEP := 138.0
const CHALK := Color(0.93, 0.92, 0.86)
const CHALK_FAINT := Color(0.78, 0.77, 0.72)
## How a proctor is drawn, by the first word of their name.

var run_id: int = 0
var result_panel: PanelContainer
var slate: PanelContainer

var _title: Label
var _who: Label
var _purpose: Label
var _position: Label
var _advice: Label
var _stop: Label
var _log: VBoxContainer
## The round log's frame: it clips, and the newest lines stay in it.
var _scroll: Control
var _result: VBoxContainer
var _candidate: HallPerson
var _proctor: HallPerson
## A drill's party, in front of the slate (R6).
var _members: Array[HallPerson] = []


func _init() -> void:
	name = "ExamScene"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	slate = PanelContainer.new()
	slate.name = "Slate"
	var board := UiKit.style(Color("2f3236"), Color("1c1e21"), 12)
	board.set_border_width_all(6)
	board.border_color = Color("6e4729")
	slate.add_theme_stylebox_override("panel", board)
	slate.position = SLATE.position
	slate.size = SLATE.size
	slate.custom_minimum_size = SLATE.size
	add_child(slate)
	var column := UiKit.vbox(4)
	slate.add_child(column)
	_title = UiKit.wrapped("", CHALK, 20)
	_title.name = "ExamTitle"
	_title.add_theme_font_override("font", UiKit.HEADING_FONT)
	column.add_child(_title)
	_who = UiKit.wrapped("", CHALK_FAINT, UiKit.SMALL_SIZE)
	column.add_child(_who)
	_purpose = UiKit.wrapped("", CHALK_FAINT, UiKit.SMALL_SIZE)
	column.add_child(_purpose)
	_position = UiKit.label("", CHALK, 15)
	_position.name = "Position"
	_position.add_theme_font_override("font", UiKit.bold_font())
	column.add_child(_position)
	_advice = UiKit.wrapped("", CHALK, UiKit.SMALL_SIZE)
	_advice.name = "Advice"
	column.add_child(_advice)
	_stop = UiKit.wrapped("", Color(0.98, 0.78, 0.45), UiKit.SMALL_SIZE)
	_stop.name = "AskedToStop"
	column.add_child(_stop)
	# Nothing scrolls: the slate keeps its newest lines in sight, and the
	# oldest go off the top as chalk is wiped (the whole is in the day book).
	_scroll = Control.new()
	_scroll.name = "RoundLog"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.clip_contents = true
	_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_scroll)
	_log = UiKit.vbox(2)
	_scroll.add_child(_log)
	_scroll.resized.connect(_place_log)
	_log.minimum_size_changed.connect(_place_log)
	result_panel = PanelContainer.new()
	result_panel.name = "Result"
	result_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	column.add_child(result_panel)
	_result = UiKit.vbox(4)
	result_panel.add_child(_result)
	_candidate = HallPerson.new()
	_candidate.name = "Candidate"
	_candidate.disabled = true
	_candidate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_candidate)
	_proctor = HallPerson.new()
	_proctor.name = "Proctor"
	_proctor.disabled = true
	_proctor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_proctor)


## Keeps the foot of the round log at the foot of its frame.
func _place_log() -> void:
	_log.size = Vector2(_scroll.size.x, 0)
	var tall := _log.get_combined_minimum_size().y
	_log.size = Vector2(_scroll.size.x, tall)
	_log.position = Vector2(0, minf(0.0, _scroll.size.y - tall))


## Shows the run as it stands: who sits it and who runs it, the margin, the
## proctor's advice, the round log, and the result once it is over.
func show_run(run: Dictionary) -> void:
	run_id = int(run["id"])
	var test := str(run.get("kind", "")) in ["test", "drill", "party_exam", "reading"]
	_title.text = "%s  ·  %s" % [run["exam"], run["attribute"]] if test else "%s  ·  %s exam" % [run["exam"], run["rank"]]
	var candidate: Dictionary = run["candidate"]
	if str(run.get("kind", "")) == "reading":
		_who.text = "%s reads them and signs the report. You may %s." % [run["proctor"],
			"push it another cast, or stop it" if str(run["exam"]) == "The Circle" else "stop it"]
	elif str(run.get("kind", "")) == "drill":
		_who.text = "%s runs it and writes it up. You may set off a twist, or stop it." % StaffNames.short("yard_master")
	elif str(run.get("kind", "")) == "party_exam":
		_who.text = "%s and %s judge it, over two days." % [StaffNames.short("yard_master"), StaffNames.short("examiner")]
	elif test:
		_who.text = "%s proctors it and signs the report. You choose the moves." % run["proctor"]
	else:
		_who.text = "You run it and sign it." if run["clerk_may_play"] else \
			"%s runs it and signs it. You may watch, or call it." % run["proctor"]
	_purpose.text = str(run["text"])
	_position.text = str(run["position"])
	_position.visible = not _position.text.is_empty()
	# A test's advice comes in the proctor's bubble; an exam's is chalked up.
	_advice.text = str(run["advice"]) if not test else ""
	_advice.visible = not _advice.text.is_empty()
	_stop.text = "%s has asked to stop." % candidate["name"] if run["asked_to_stop"] and run.get("result") == null else ""
	_stop.visible = not _stop.text.is_empty()
	var id := str(candidate["id"])
	_candidate.setup(id, str(candidate["class"]), Figures.look_for(id), str(candidate["name"]).get_slice(" ", 0))
	_candidate.condition = str(candidate.get("condition", "Healthy"))
	_candidate.drawn = str(candidate.get("look", ""))
	_candidate.tooltip_text = str(candidate["name"])
	_candidate.place_at(CANDIDATE_AT, HallPerson.NEAR * 1.15)
	_show_members(run.get("members", []) if str(run.get("kind", "")) in ["drill", "party_exam"] else [])
	_proctor.visible = str(run["proctor"]) != "You"
	if _proctor.visible:
		var proctor_name := str(run["proctor"])
		# Drawn and called as their record says, whichever of their names the run carries.
		var member := StaffNames.by_name(proctor_name)
		_proctor.setup("proctor_%s" % proctor_name, StaffNames.figure_of(str(member.get("id", "")), "Paladin"),
			Figures.look_for(proctor_name), str(member.get("called", proctor_name.get_slice(" ", 0))))
		_proctor.tooltip_text = UiKit.tip(proctor_name)
		var drilling := not (run.get("members", []) as Array).is_empty() and str(run.get("kind", "")) in ["drill", "party_exam"]
		_proctor.place_at(Vector2(members_from(run.get("members", []).size()) - 150.0, 930) if drilling else PROCTOR_AT, HallPerson.NEAR)
	_show_log(run["log"])
	_show_result(run)


## A drill's party in a row in front of the slate; anyone pulled out by a
## twist stands back, faded.
func _show_members(members: Array) -> void:
	while _members.size() < members.size():
		var person := HallPerson.new()
		person.name = "Member_%d" % _members.size()
		person.disabled = true
		person.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(person)
		_members.append(person)
	for i: int in range(_members.size()):
		var person := _members[i]
		person.visible = i < members.size()
		if not person.visible:
			continue
		var row: Dictionary = members[i]
		var id := str(row["id"])
		person.setup(id, str(row["class"]), Figures.look_for(id), str(row["name"]).get_slice(" ", 0))
		person.condition = str(row.get("condition", "Healthy"))
		person.drawn = str(row.get("look", ""))
		person.tooltip_text = str(row["name"])
		person.modulate.a = 1.0 if bool(row.get("present", true)) else 0.45
		person.place_at(Vector2(members_from(members.size()) + i * member_step(members.size()),
			1035 if bool(row.get("present", true)) else 960), HallPerson.NEAR)
	_candidate.visible = members.is_empty()


## How far apart a drill's party of this many stands, so the row ends left
## of the slate.
static func member_step(count: int) -> float:
	return minf(MEMBER_STEP, (MEMBERS_TO - MEMBERS_FROM) / maxf(1.0, count - 1.0))


## Where the first of a drill's party of this many stands.
static func members_from(count: int) -> float:
	return MEMBERS_TO - maxf(0.0, count - 1.0) * member_step(count)


## The tops of the candidate's and the proctor's heads, on screen, by name.
func anchor_for(full_name: String) -> Vector2:
	for person: HallPerson in _members:
		if person.visible and person.tooltip_text == full_name:
			return global_position + Vector2(person.goal.x, person.goal.y - Figures.HEIGHT * person.goal_scale)
	for person: HallPerson in [_candidate, _proctor]:
		if person.visible and person.tooltip_text == full_name:
			return global_position + Vector2(person.goal.x, person.goal.y - Figures.HEIGHT * person.goal_scale)
	# Staff speak under their short names ("Mirabel Lune" of "Magister Mirabel Lune").
	if _proctor.visible and not full_name.is_empty() and _proctor.tooltip_text.ends_with(full_name):
		return global_position + Vector2(_proctor.goal.x, _proctor.goal.y - Figures.HEIGHT * _proctor.goal_scale)
	# Anyone else speaks from the floor left of the slate, not over it.
	return global_position + Vector2(SLATE.position.x - 280.0, 450)


## The round log's lines and verdicts, for tests.
func log_texts() -> Array[String]:
	var out: Array[String] = []
	for label: Node in _log.find_children("*", "Label", true, false):
		if label.name == "LogText" or label.name == "Verdict":
			out.append((label as Label).text)
	return out


## The word stamped on a finished exam. A test is signed, not stamped.
static func stamp_word(run: Dictionary) -> String:
	var result: Dictionary = run.get("result", {})
	if result.is_empty() or str(run.get("kind", "")) in ["test", "reading"]:
		return ""
	if result["died"]:
		return "DIED"
	if result["called"]:
		return "STOPPED"
	return "PASSED" if result["passed"] else "FAILED"


## Every round chalked up: what it tested, won or lost, and any harm. What
## was said goes in bubbles, not on the slate.
func _show_log(entries: Array) -> void:
	UiKit.clear(_log)
	var last_part := ""
	for entry: Dictionary in entries:
		if entry.has("incidents"):
			# A drill's beat: what it was, and what was seen (R6).
			var beat := UiKit.label("%d. %s" % [int(entry["round"]), entry["label"]], CHALK_FAINT, UiKit.SMALL_SIZE)
			beat.add_theme_font_override("font", UiKit.bold_font())
			_log.add_child(beat)
			for incident: Variant in entry["incidents"]:
				var seen := UiKit.wrapped(str(incident), CHALK, 13)
				seen.name = "LogText"
				_log.add_child(seen)
			continue
		if not entry.has("won"):
			continue
		if str(entry["part"]) != last_part:
			last_part = str(entry["part"])
			var caption := UiKit.label(last_part, CHALK_FAINT, UiKit.SMALL_SIZE)
			caption.add_theme_font_override("font", UiKit.bold_font())
			_log.add_child(caption)
		var line := UiKit.hbox(8)
		var step := entry.has("format") or entry.has("verdict")
		var said := UiKit.wrapped(str(entry["label"]) if step else "Round %d%s: %s" % [entry["round"],
			", one more" if entry.get("extra", false) else "", entry["label"]], CHALK, 13)
		said.name = "LogText"
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(said)
		var won: bool = entry["won"]
		var verdict := str(entry["verdict"]) if entry.has("verdict") else (("Passed" if won else "Failed") if step else ("Won" if won else "Lost"))
		if not str(entry.get("harm", "")).is_empty():
			verdict += ", " + str(entry["harm"]).replace("_", " ")
		var mark := UiKit.label(verdict, CHALK if won else Color(0.98, 0.6, 0.5), 13)
		mark.name = "Verdict"
		mark.add_theme_font_override("font", UiKit.bold_font())
		line.add_child(mark)
		_log.add_child(line)
		if not str(entry.get("note", "")).is_empty():
			var note := UiKit.wrapped(str(entry["note"]), Color(0.98, 0.78, 0.45), 12)
			note.name = "LogText"
			_log.add_child(note)
	if _log.get_child_count() == 0:
		var waiting := UiKit.wrapped("Not begun. They are waiting to start.", CHALK_FAINT, UiKit.SMALL_SIZE)
		waiting.name = "LogText"
		_log.add_child(waiting)


## Once it is over: the result, as stamped, and the report.
func _show_result(run: Dictionary) -> void:
	UiKit.clear(_result)
	var result: Variant = run.get("result")
	if not result is Dictionary:
		return
	var test := str(run.get("kind", "")) in ["test", "reading"]
	var word := UiKit.label(str(result["words"]).to_upper() if not result["called"] else "STOPPED",
		CHALK if test else Color(0.98, 0.55, 0.45), 22)
	word.name = "ResultWord"
	word.add_theme_font_override("font", UiKit.HEADING_FONT)
	_result.add_child(word)
	if result["died"]:
		_result.add_child(UiKit.wrapped("%s died in the exam." % run["candidate"]["name"], Color(0.98, 0.6, 0.5)))
	var report: Dictionary = run.get("report", {})
	if not report.is_empty():
		var box := UiKit.paper(8)
		box.name = "Report"
		var column := UiKit.vbox(2)
		box.add_child(column)
		column.add_child(UiKit.title("%s, day %d" % [report["title"], report["day"]], UiKit.INK, 14))
		for line: String in report["lines"]:
			column.add_child(UiKit.wrapped(line, UiKit.INK, 12))
		_result.add_child(box)
