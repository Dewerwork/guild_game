extends PanelContainer
## The outgoing clerk's note, pinned at the top left of the screen in every
## view through the tutorial week: what to do now, in plain words, and how
## it is done, with the click or the key named. It stays until the step is
## done and then shows the next, with the one just finished ticked off above
## it for a moment. A line beginning "Now:" says what the chalk mark on
## screen is asking for, so the note and the mark never disagree.
##
## At its foot: how far through today's lessons the clerk is; "Show me",
## which says the step again and flashes the mark and changes nothing; and
## a small "Skip this lesson", which asks "Skip it?" before it does.
##
## All of it comes from onboarding_view(): "task" while a lesson is on
## offer, "standing" (what the desk needs, or that the day can end) when
## none is. When she has a word waiting it says how to hear it.

signal let_go_pressed
signal show_pressed

const UiKit := preload("res://ui/ui_kit.gd")

const AT := Vector2(18, 18)
const WIDE := 600.0
## In a talk the note lies along the foot of the counter, under whoever is
## being spoken to, so their words above are not covered.
const TALK_WIDE := 920.0
const TALK_FOOT := 1066.0
const HER_INK := Color(0.16, 0.13, 0.24)

var _head: Label
var _task: Label
var _how: Label
var _count: Label
var _was: Label
var _now: Label
var _show: Button
var _skip: Button
var _ask: Label
var _yes: Button
var _no: Button
var _shown: Array = []
var _in_talk: bool = false
## The step the note last showed, to tick it off when the next is written.
var _step: String = ""
var _step_text: String = ""
var _was_text: String = ""
var _was_until: int = 0
var _asking_until: int = 0
var _now_text: String = ""
## Skips the ticking off: tests and screenshots.
var quick: bool = false
## How long a finished step stays ticked off, and how long "Skip it?" waits.
const WAS_SECONDS := 4.0
const ASK_SECONDS := 6.0


func _init() -> void:
	name = "TaskSlip"
	position = AT
	custom_minimum_size = Vector2(WIDE, 0)
	var paper := UiKit.paper_style(14, Color(0.965, 0.93, 0.82))
	paper.border_color = Color(0.25, 0.17, 0.1, 0.9)
	paper.set_border_width_all(2)
	paper.shadow_color = Color(0, 0, 0, 0.35)
	paper.shadow_size = 6
	paper.shadow_offset = Vector2(3, 4)
	add_theme_stylebox_override("panel", paper)
	var column := UiKit.vbox(4)
	add_child(column)
	_head = UiKit.label("", UiKit.INK_FAINT, 13)
	_head.name = "SlipHead"
	column.add_child(_head)
	_was = UiKit.label("", UiKit.INK_FAINT, 14)
	_was.name = "SlipWas"
	_was.visible = false
	column.add_child(_was)
	_task = UiKit.wrapped("", HER_INK, 0)
	_task.name = "SlipTask"
	_task.add_theme_font_override("font", UiKit.bold_font())
	_task.add_theme_font_size_override("font_size", UiKit.fs(21))
	column.add_child(_task)
	_how = UiKit.wrapped("", UiKit.INK, 0)
	_how.name = "SlipHow"
	_how.add_theme_font_size_override("font_size", UiKit.fs(16))
	column.add_child(_how)
	_now = UiKit.wrapped("", HER_INK, 0)
	_now.name = "SlipNow"
	_now.add_theme_font_override("font", UiKit.bold_font())
	_now.add_theme_font_size_override("font_size", UiKit.fs(16))
	_now.visible = false
	column.add_child(_now)
	# A wrapped label with no width of its own asks for a line a word.
	for label: Label in [_task, _how, _now]:
		label.custom_minimum_size.x = WIDE - 32.0
	var foot := UiKit.hbox(12)
	column.add_child(foot)
	_count = UiKit.label("", UiKit.INK_FAINT, 13)
	_count.name = "SlipCount"
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_count)
	_show = UiKit.button("Show me", "SlipShow")
	_show.add_theme_font_size_override("font_size", UiKit.fs(14))
	_show.focus_mode = Control.FOCUS_NONE
	_show.tooltip_text = "Say it again and flash the mark"
	_show.pressed.connect(func() -> void:
		_stop_asking()
		show_pressed.emit())
	foot.add_child(_show)
	_skip = UiKit.button("Skip this lesson", "SlipSkip")
	_skip.flat = true
	_skip.add_theme_font_size_override("font_size", UiKit.fs(11))
	_skip.add_theme_color_override("font_color", UiKit.INK_FAINT)
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.tooltip_text = "Leave this lesson undone"
	_skip.pressed.connect(func() -> void:
		_asking_until = Time.get_ticks_msec() + int(ASK_SECONDS * 1000.0)
		_lay_foot())
	foot.add_child(_skip)
	_ask = UiKit.label("Skip it?", HER_INK, 14)
	_ask.name = "SlipAsk"
	foot.add_child(_ask)
	_yes = UiKit.button("Yes, skip", "SlipSkipYes")
	_no = UiKit.button("No", "SlipSkipNo")
	for button: Button in [_yes, _no]:
		button.add_theme_font_size_override("font_size", UiKit.fs(13))
		button.focus_mode = Control.FOCUS_NONE
		foot.add_child(button)
	_yes.pressed.connect(func() -> void:
		_stop_asking()
		let_go_pressed.emit())
	_no.pressed.connect(_stop_asking)
	_lay_foot()
	visible = false


## Writes the note from the week's view: the task, or that she has a word,
## or that nothing is asked. Hidden once she has gone, and for someone who
## said they know the work and has nothing waiting.
func show_task(view: Dictionary, in_talk: bool = false, reading: String = "", with_another: bool = false) -> void:
	var guide: Dictionary = view.get("guide", {})
	var active := bool(view.get("active", false)) and str(guide.get("at", "gone")) != "gone"
	var task: Dictionary = view.get("task", {})
	# Her own word waits while the clerk is with someone else.
	var has_word := bool(guide.get("has_word", false)) and not with_another
	var who := str(guide.get("short_name", guide.get("name", "")))
	visible = active and (not task.is_empty() or has_word or str(view.get("mode", "")) != "none")
	if not visible:
		return
	var head := "%s's note" % who
	var text := ""
	var how := ""
	var count := ""
	var can_let_go := false
	var can_show := false
	var essential := false
	var step := ""
	var standing: Dictionary = view.get("standing", {})
	if not reading.is_empty():
		text = "Read the letter"
		how = reading
	elif has_word and in_talk:
		text = "Answer %s" % who
		how = "Read what she says. Then click one of the answers on the sheet at the right, or press 1."
	elif has_word:
		text = "%s has something to say" % who
		how = "Click %s at the right hand end of the counter and choose Hear her out. Then click an answer at the foot of the sheet, or press 1." % who
	elif not task.is_empty():
		text = str(task["text"])
		how = str(task["how"])
		if int(task["of"]) > 1:
			head += "  ·  step %d of %d" % [int(task["step"]), int(task["of"])]
		can_let_go = bool(task.get("can_let_go", true))
		can_show = true
		essential = bool(task.get("essential", false))
		step = "%s/%d" % [task["lesson"], int(task["step"])]
	elif not standing.is_empty():
		text = str(standing["text"])
		how = str(standing["how"])
		can_show = true
	else:
		text = "Nothing more from me for now"
		how = "Work the desk as you see fit. When you are done for the day, click the snuffer to the left of the candles."
	if int(task.get("total_today", 0)) > 0 and not has_word:
		count = "%d of %d of today's lessons done" % [int(task["done_today"]), int(task["total_today"])]
	# The step before this one, ticked off for a moment.
	if step != _step:
		var settled: Dictionary = view.get("settled", {})
		var was_lesson := _step.get_slice("/", 0)
		if not _step.is_empty() and not _step_text.is_empty() and not quick:
			var word := "Done"
			if was_lesson != step.get_slice("/", 0):
				word = "" if str(settled.get("lesson", "")) != was_lesson else ("Skipped" if str(settled.get("state", "")) == "skipped" else "Done")
			if not word.is_empty():
				_was_text = "%s: %s" % [word, _step_text]
				_was_until = Time.get_ticks_msec() + int(WAS_SECONDS * 1000.0)
		_step = step
		_step_text = text if not step.is_empty() else ""
		_stop_asking()
	var ticks := Time.get_ticks_msec()
	if ticks >= _was_until:
		_was_text = ""
	if _asking_until > 0 and (ticks >= _asking_until or not can_let_go):
		_stop_asking()
	var now := [head, text, how, count, can_let_go, can_show, essential, in_talk, _was_text, _now_text]
	if now == _shown:
		return
	_shown = now
	_head.text = head
	_was.text = _was_text
	_was.visible = not _was_text.is_empty()
	_task.text = text
	_how.text = how
	_how.visible = not how.is_empty()
	_now.text = _now_text
	_now.visible = not _now_text.is_empty() and can_show
	_count.text = count
	_show.set_meta("can", can_show)
	_skip.set_meta("can", can_let_go)
	_ask.text = "The week leans on this one. Skip it?" if essential else "Skip it?"
	_lay_foot()
	_in_talk = in_talk
	var wide := TALK_WIDE if in_talk else WIDE
	for label: Label in [_task, _how, _now]:
		label.custom_minimum_size.x = wide - 32.0
	custom_minimum_size.x = wide
	size = Vector2(wide, 0)
	reset_size()
	_settle.call_deferred()


## What the mark on screen is asking for, in a line: "" for no mark.
func show_now(line: String) -> void:
	_now_text = line


func _stop_asking() -> void:
	_asking_until = 0
	_lay_foot()


## The foot of the note: "Show me" and the small skip, or the question the
## skip asks before it does anything.
func _lay_foot() -> void:
	var asking := _asking_until > 0
	_show.visible = bool(_show.get_meta("can", false)) and not asking
	_skip.visible = bool(_skip.get_meta("can", false)) and not asking
	for control: Control in [_ask, _yes, _no]:
		control.visible = asking


## What the note must not lie over: the marks on screen. It steps aside to
## another corner when its own would cover one.
var _avoid: Array[Rect2] = []


func avoid(rects: Array[Rect2]) -> void:
	if rects == _avoid:
		return
	_avoid = rects
	_settle()


func _settle() -> void:
	reset_size()
	var holder := get_parent() as Control
	var room := holder.size if holder != null else Vector2(1920, 1080)
	var origin := holder.global_position if holder != null else Vector2.ZERO
	var foot := Vector2(AT.x, TALK_FOOT - size.y)
	var corners: Array[Vector2] = [AT, Vector2(room.x - size.x - AT.x, AT.y), Vector2(AT.x, room.y - size.y - 150.0),
		Vector2(room.x - size.x - AT.x, room.y - size.y - 150.0)]
	if _in_talk:
		corners = [foot, AT, Vector2(room.x - size.x - AT.x, AT.y)]
	position = corners[0]
	for corner: Vector2 in corners:
		var here := Rect2(origin + corner, size).grow(12.0)
		if not _avoid.any(func(rect: Rect2) -> bool: return here.intersects(rect)):
			position = corner
			break


## What the note says now: [task, how].
func words() -> Array[String]:
	return [_task.text, _how.text] if visible else ["", ""]
