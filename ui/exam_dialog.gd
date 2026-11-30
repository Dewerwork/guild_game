extends "res://ui/modal.gd"
## An exam in the guild, as it happens. The round log runs down the left: each
## round won or lost, any harm, and what was said. On the right stand the
## candidate, the exam's purpose, where it has got to, and the proctor's word.
## The moves are numbered along the bottom, and keys 1 to 9 pick them. Moves
## are free. When it ends the result is stamped on the paper and the report
## is pinned under it.
##
## Reads only run_view(), which carries no chances or rolls.

signal move_requested(run_id: int, move: String)
signal closed

const Figures := preload("res://ui/art/figures.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const InfirmaryDialog := preload("res://ui/infirmary_dialog.gd")
const MAX_HOTKEYS := 9

var run_id: int = 0
## The paper where the result is stamped.
var result_panel: PanelContainer

var _title: Label
var _who: Label
var _scroll: ScrollContainer
var _log: VBoxContainer
var _figure: TextureRect
var _candidate: Label
var _purpose: Label
var _position: Label
var _advice: Label
var _stop: Label
var _result: VBoxContainer
var _error: Label
var _moves: HBoxContainer
var _stamping: bool = false
## How many log entries are on screen.
var _shown_entries: int = 0


func _init() -> void:
	super(1100.0)
	panel.custom_minimum_size = Vector2(1100.0, 640.0)
	_title = add_heading("")
	_title.name = "ExamTitle"
	_who = UiKit.label("", UiKit.INK_FAINT)
	body.add_child(_who)

	var columns := UiKit.hbox(18)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(columns)

	var frame := PanelContainer.new()
	var sheet := UiKit.style(UiKit.PAPER_DARK, Color(UiKit.INK, 0.35), 8)
	sheet.set_corner_radius_all(3)
	frame.add_theme_stylebox_override("panel", sheet)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_stretch_ratio = 1.4
	columns.add_child(frame)
	_scroll = UiKit.scroll_list(4)
	_scroll.name = "RoundLog"
	_scroll.custom_minimum_size = Vector2(0, 380)
	_log = _scroll.get_child(0)
	frame.add_child(_scroll)
	_scroll.get_v_scroll_bar().changed.connect(func() -> void:
		_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value))

	var right := UiKit.vbox(6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	var top := UiKit.hbox(14)
	right.add_child(top)
	var figure_frame := PanelContainer.new()
	var box := UiKit.style(Color(0.776, 0.690, 0.537), Color(UiKit.INK, 0.55), 6)
	box.set_border_width_all(2)
	figure_frame.add_theme_stylebox_override("panel", box)
	figure_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(figure_frame)
	_figure = UiKit.picture(null)
	_figure.name = "Candidate"
	figure_frame.add_child(_figure)
	var facts := UiKit.vbox(4)
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(facts)
	_candidate = UiKit.title("", UiKit.INK, 18)
	facts.add_child(_candidate)
	_purpose = UiKit.wrapped("", UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	facts.add_child(_purpose)
	_position = UiKit.label("", UiKit.INK)
	_position.name = "Position"
	_position.add_theme_font_override("font", UiKit.bold_font())
	facts.add_child(_position)
	_advice = UiKit.wrapped("", UiKit.INK)
	_advice.name = "Advice"
	right.add_child(_advice)
	_stop = UiKit.wrapped("", UiKit.INK_WARN)
	_stop.name = "AskedToStop"
	right.add_child(_stop)

	result_panel = PanelContainer.new()
	result_panel.name = "Result"
	result_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	right.add_child(result_panel)
	_result = UiKit.vbox(8)
	result_panel.add_child(_result)

	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	body.add_child(_error)
	_moves = UiKit.hbox(10)
	_moves.name = "Moves"
	body.add_child(_moves)


## Opens on a run. The dialog keeps its parts between runs.
func open_for(run: Dictionary) -> void:
	_stamping = false
	_error.text = ""
	_shown_entries = 0
	show_run(run)
	visible = true


func show_run(run: Dictionary) -> void:
	run_id = int(run["id"])
	_title.text = "%s  ·  %s exam" % [run["exam"], run["rank"]]
	var candidate: Dictionary = run["candidate"]
	if run["clerk_may_play"]:
		_who.text = "You run it and sign it."
	else:
		_who.text = "%s runs it and signs it. You may watch, or call it." % run["proctor"]
	var drawn := str(candidate.get("look", ""))
	var image := Figures.image(str(candidate["class"]), Figures.look_for(str(candidate["id"])),
		drawn if not drawn.is_empty() else str(candidate["condition"]))
	_figure.texture = Pixel.texture(Pixel.scaled(image, 4))
	_candidate.text = str(candidate["name"])
	_purpose.text = str(run["text"])
	_position.text = str(run["position"])
	_advice.text = str(run["advice"])
	_advice.visible = not _advice.text.is_empty()
	_stop.text = "%s has asked to stop." % candidate["name"] if run["asked_to_stop"] and run.get("result") == null else ""
	_stop.visible = not _stop.text.is_empty()
	_show_log(run["log"], str(candidate["name"]))
	_show_result(run)
	_show_moves(run)


func show_error(text: String) -> void:
	_error.text = text


## Holds every move still while a stamp shows.
func set_stamping(on: bool) -> void:
	_stamping = on
	for node: Node in _moves.find_children("*", "BaseButton", true, false):
		(node as BaseButton).disabled = on


func close() -> void:
	visible = false
	run_id = 0


func close_dialog() -> void:
	close()
	closed.emit()


## The word stamped on a finished exam.
static func stamp_word(run: Dictionary) -> String:
	var result: Dictionary = run.get("result", {})
	if result.is_empty():
		return ""
	if result["died"]:
		return "DIED"
	if result["called"]:
		return "STOPPED"
	return "PASSED" if result["passed"] else "FAILED"


## The round log's lines, and each round's verdict, for tests.
func log_texts() -> Array[String]:
	var out: Array[String] = []
	for label: Node in _log.find_children("*", "Label", true, false):
		if label.name == "LogText" or label.name == "Verdict":
			out.append((label as Label).text)
	return out


func _show_log(entries: Array, candidate_name: String) -> void:
	# The log only grows, so lines already shown stay; a new run starts afresh.
	if _shown_entries > entries.size():
		UiKit.clear(_log)
		_shown_entries = 0
	if _shown_entries == 0:
		UiKit.clear(_log)
	var last_part := ""
	for i: int in range(entries.size()):
		var entry: Dictionary = entries[i]
		var starts_part: bool = entry.has("won") and str(entry["part"]) != last_part
		if entry.has("won"):
			last_part = str(entry["part"])
		if i < _shown_entries:
			continue
		if starts_part:
			var caption := UiKit.label(last_part, UiKit.INK_FAINT, UiKit.SMALL_SIZE)
			caption.add_theme_font_override("font", UiKit.bold_font())
			_log.add_child(caption)
		_log.add_child(_log_line(entry, candidate_name))
	_shown_entries = entries.size()
	if entries.is_empty():
		var waiting := UiKit.wrapped("Not begun. They are waiting to start.", UiKit.INK_FAINT, UiKit.SMALL_SIZE)
		waiting.name = "LogText"
		_log.add_child(waiting)


## A round: its number, what it tests, won or lost, and any harm.
## Something said: who said it, in a bubble like the conversations'.
func _log_line(entry: Dictionary, candidate_name: String) -> Control:
	if entry.has("won"):
		var row := UiKit.vbox(0)
		var line := UiKit.hbox(8)
		row.add_child(line)
		var what := "Round %d%s: %s" % [entry["round"], ", one more" if entry.get("extra", false) else "", entry["label"]]
		var said := UiKit.wrapped(what, UiKit.INK, 14)
		said.name = "LogText"
		said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(said)
		var won: bool = entry["won"]
		var verdict := "Won" if won else "Lost"
		if not str(entry.get("harm", "")).is_empty():
			verdict += ", " + str(entry["harm"]).replace("_", " ")
		var mark := UiKit.label(verdict, UiKit.INK if won else UiKit.INK_DANGER)
		mark.name = "Verdict"
		mark.add_theme_font_override("font", UiKit.bold_font())
		mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(mark)
		if not str(entry.get("note", "")).is_empty():
			var note := UiKit.wrapped(str(entry["note"]), UiKit.INK_WARN, UiKit.SMALL_SIZE)
			note.name = "LogText"
			row.add_child(note)
		var ruled := UiKit.rule()
		ruled.color = Color(UiKit.INK, 0.15)
		row.add_child(ruled)
		return row
	var speaker := str(entry.get("speaker", ""))
	var mine := speaker == "You"
	var bubble := PanelContainer.new()
	var style := UiKit.style(Color(0.808, 0.741, 0.608) if mine else Color(1, 1, 1, 0.6),
		Color(UiKit.INK, 0.3 if mine else 0.6), 6)
	style.set_corner_radius_all(4 if mine else 9)
	bubble.add_theme_stylebox_override("panel", style)
	var column := UiKit.vbox(0)
	bubble.add_child(column)
	var who := UiKit.label(speaker, UiKit.INK_DANGER if speaker == candidate_name else UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	who.add_theme_font_override("font", UiKit.bold_font())
	column.add_child(who)
	var said := UiKit.wrapped(UiKit.speech(str(entry.get("line", ""))), UiKit.INK, 14)
	said.name = "LogText"
	column.add_child(said)
	var holder := UiKit.hbox(0)
	var gap := UiKit.spacer()
	bubble.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bubble.size_flags_stretch_ratio = 4.0
	if mine:
		holder.add_child(gap)
		holder.add_child(bubble)
	else:
		holder.add_child(bubble)
		holder.add_child(gap)
	return holder


## Once it is over: the result in red ink, as stamped, and the report.
func _show_result(run: Dictionary) -> void:
	UiKit.clear(_result)
	var result: Variant = run.get("result")
	if not result is Dictionary:
		return
	var word := UiKit.label(str(result["words"]).to_upper() if not result["called"] else "STOPPED", UiKit.STAMP_RED, 24)
	word.name = "ResultWord"
	word.add_theme_font_override("font", UiKit.HEADING_FONT)
	var stamp := PanelContainer.new()
	var ink := UiKit.style(Color(0, 0, 0, 0), Color(UiKit.STAMP_RED, 0.85), 6)
	ink.set_border_width_all(3)
	ink.set_corner_radius_all(3)
	stamp.add_theme_stylebox_override("panel", ink)
	stamp.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	stamp.add_child(word)
	_result.add_child(stamp)
	if result["died"]:
		_result.add_child(UiKit.wrapped("%s died in the exam." % run["candidate"]["name"], UiKit.INK_DANGER))
	var report: Dictionary = run.get("report", {})
	if not report.is_empty():
		_result.add_child(InfirmaryDialog.report_panel(report))


## The moves, numbered, then Step away (it stays open; whoever runs it
## finishes it tonight) or, once it is over, Close.
func _show_moves(run: Dictionary) -> void:
	UiKit.clear(_moves)
	var moves: Array = run["moves"]
	for i: int in range(moves.size()):
		var move: Dictionary = moves[i]
		var move_id := str(move["id"])
		var number := "%d.  " % (i + 1) if i < MAX_HOTKEYS else ""
		var button := UiKit.button(number + str(move["label"]), "Move_%s" % move_id)
		button.focus_mode = Control.FOCUS_NONE
		button.disabled = _stamping
		if move_id == "call":
			button.add_theme_color_override("font_color", UiKit.INK_DANGER)
			button.tooltip_text = "Stop the exam now. You may call any exam held in the guild."
		elif move_id == "push":
			button.tooltip_text = "One more round of this part. It can lift the result, or hurt them."
		if i < MAX_HOTKEYS:
			button.shortcut = _hotkey(i)
			button.shortcut_in_tooltip = false
		button.pressed.connect(func() -> void: move_requested.emit(run_id, move_id))
		_moves.add_child(button)
	_moves.add_child(UiKit.spacer())
	var open := not moves.is_empty()
	var leave := UiKit.button("Step away" if open else "Close", "CloseExam")
	leave.custom_minimum_size = Vector2(110, 0)
	if open:
		leave.tooltip_text = "Leave it for now. Come back from the top bar, or whoever runs it finishes it tonight."
	leave.pressed.connect(close_dialog)
	_moves.add_child(leave)


func _hotkey(index: int) -> Shortcut:
	var shortcut := Shortcut.new()
	var row := InputEventKey.new()
	row.keycode = (KEY_1 + index) as Key
	var pad := InputEventKey.new()
	pad.keycode = (KEY_KP_1 + index) as Key
	shortcut.events = [row, pad]
	return shortcut
