extends PanelContainer
## The outgoing clerk's note, pinned at the top left of the screen in every
## view through the tutorial week: what to do now, in plain words, and how
## it is done, with the click or the key named. It stays until the step is
## done and then shows the next. Under it, how far through today's lessons
## the clerk is, and a small "Let it go" for a lesson they would rather skip.
##
## All of it comes from onboarding_view()["task"]. With nothing asked it
## says so; when she has a word waiting it says how to hear it.

signal let_go_pressed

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
var _let_go: Button
var _shown: Array = []
var _in_talk: bool = false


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
	_task = UiKit.wrapped("", HER_INK, 0)
	_task.name = "SlipTask"
	_task.add_theme_font_override("font", UiKit.bold_font())
	_task.add_theme_font_size_override("font_size", UiKit.fs(21))
	column.add_child(_task)
	_how = UiKit.wrapped("", UiKit.INK, 0)
	_how.name = "SlipHow"
	_how.add_theme_font_size_override("font_size", UiKit.fs(16))
	column.add_child(_how)
	# A wrapped label with no width of its own asks for a line a word.
	for label: Label in [_task, _how]:
		label.custom_minimum_size.x = WIDE - 32.0
	var foot := UiKit.hbox(12)
	column.add_child(foot)
	_count = UiKit.label("", UiKit.INK_FAINT, 13)
	_count.name = "SlipCount"
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_count)
	_let_go = UiKit.button("Let it go", "SlipLetGo")
	_let_go.add_theme_font_size_override("font_size", UiKit.fs(12))
	_let_go.focus_mode = Control.FOCUS_NONE
	_let_go.tooltip_text = "Skip this lesson"
	_let_go.pressed.connect(func() -> void: let_go_pressed.emit())
	foot.add_child(_let_go)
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
	else:
		text = "Nothing more from me for now"
		how = "Work the desk as you see fit. When you are done for the day, click the snuffer to the left of the candles."
	if int(task.get("total_today", 0)) > 0 and not has_word:
		count = "%d of %d of today's lessons done" % [int(task["done_today"]), int(task["total_today"])]
	var now := [head, text, how, count, can_let_go, in_talk]
	if now == _shown:
		return
	_shown = now
	_head.text = head
	_task.text = text
	_how.text = how
	_how.visible = not how.is_empty()
	_count.text = count
	_let_go.visible = can_let_go
	_in_talk = in_talk
	var wide := TALK_WIDE if in_talk else WIDE
	for label: Label in [_task, _how]:
		label.custom_minimum_size.x = wide - 32.0
	custom_minimum_size.x = wide
	size = Vector2(wide, 0)
	reset_size()
	_settle.call_deferred()


func _settle() -> void:
	reset_size()
	position = Vector2(AT.x, TALK_FOOT - size.y) if _in_talk else AT


## What the note says now: [task, how].
func words() -> Array[String]:
	return [_task.text, _how.text] if visible else ["", ""]
