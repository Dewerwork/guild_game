extends "res://ui/views/view.gd"
## The base view (UXD-1, UXD-2): the guild hall across the counter, taking
## four fifths of the stage, and below it only the lip of the desk.
##
## - In the hall: the quest board on the left wall, too small to read until
##   the clerk walks up to it; the calendar and the tally slate on the back
##   wall beside the door (B1), read close by clicking; and things left at
##   the counter's left end.
## - On the desk lip: the snuffer and the row of candles at the left, the
##   stamp rack at the right (Main lays it there, over every paper), and a
##   small form waiting while people are called over for it (B2, B8).
##
## Nothing here carries printed words. Everything else that was on the desk
## is on the desk top, a look down (desk_top_view.gd), or under it.

signal end_day_pressed
## The board in the hall was clicked: go up to it.
signal board_pressed
## The calendar or the tally slate on the wall was clicked: read it close.
signal calendar_pressed
signal quota_pressed
## The desk lip was clicked: look down at the desk top.
signal lip_pressed
## The form waiting on the lip was clicked: take it up again.
signal waiting_form_pressed
## A thing lying on the counter was clicked: pick it up (L6).
signal thing_clicked(uid: int)
## Something to say with nobody to say it: Main puts it in a bubble (UX-B5).
signal message(text: String)

const UiKit := preload("res://ui/ui_kit.gd")
const HallScene := preload("res://ui/hall_scene.gd")
const SmallBoard := preload("res://ui/small_board.gd")
const HallArt := preload("res://ui/art/hall_art.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const Picture := preload("res://ui/picture.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")
const DeskObject := preload("res://ui/desk/desk_object.gd")
const ItemArt := preload("res://ui/art/item_art.gd")

const S := Pixel.SCALE
## Where the desk lip starts: the counter's near edge.
const LIP_TOP := HallScene.HEIGHT
const LIP := Rect2(0, LIP_TOP, Picture.BASE.x, Picture.BASE.y - LIP_TOP)
## The snuffer, at the left of the lip, and the candles after it; each
## candle takes CANDLE_STEP across.
const SNUFFER_AT := Vector2(48, LIP_TOP + 66)
const CANDLES_AT := Vector2(120, LIP_TOP + 66)
const CANDLE_STEP := 36.0
## Where a form waits on the lip while people are called over (B8).
const WAITING_AT := Vector2(820, LIP_TOP + 40)
## How many things show at the counter's end before they pile.
const COUNTER_THINGS_SHOWN := 6

var hall: HallScene
var board: SmallBoard
## The things on the wall and the lip, by their node names.
var calendar: DeskObject
var quota: DeskObject
var candles: Control
var end_day: DeskObject
var lip: Button
var waiting_form: DeskObject

var _days: Control
var _tally: Control
var _counter_things: Control
var _slots_shown: int = -1
## What was last said with nobody to say it, for whoever asks.
var last_message: String = ""


func _init() -> void:
	super()
	name = "Desk"
	hall = HallScene.new()
	add_child(hall)
	board = SmallBoard.new()
	board.pressed.connect(func() -> void: board_pressed.emit())
	hall.board_slot.add_child(board)
	_build_wall()
	_build_lip()
	_counter_things = Control.new()
	_counter_things.name = "CounterThings"
	_counter_things.position = Vector2(150, (HallArt.COUNTER_TOP - 11) * S)
	_counter_things.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hall.add_child(_counter_things)


# --- Building -----------------------------------------------------------------------

func _object(node_name: String, at: Vector2, art_size: Vector2i, texture: Texture2D, tip: String, into: Control = null) -> DeskObject:
	var object := DeskObject.new(node_name, at, Vector2(art_size) * S)
	object.set_picture(texture)
	object.tooltip_text = UiKit.tip(tip)
	(into if into != null else self).add_child(object)
	return object


## The calendar and the tally slate, hanging on the hall's back wall beside
## the door (B1): pictures only, behind anyone who stands in front of them.
func _build_wall() -> void:
	calendar = _object("Calendar", Vector2(HallArt.CALENDAR.position) * S, HallArt.CALENDAR.size,
		DeskArt.calendar(HallArt.CALENDAR.size.x, HallArt.CALENDAR.size.y), "The calendar", hall.wall_slot)
	calendar.pressed.connect(func() -> void: calendar_pressed.emit())
	_days = Control.new()
	_days.name = "Days"
	_days.position = Vector2(9, 36)
	_days.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calendar.add_child(_days)
	quota = _object("Quota", Vector2(HallArt.SLATE.position) * S, HallArt.SLATE.size,
		DeskArt.slate(HallArt.SLATE.size.x, HallArt.SLATE.size.y), "The tally slate", hall.wall_slot)
	quota.pressed.connect(func() -> void: quota_pressed.emit())
	_tally = Control.new()
	_tally.name = "Tally"
	_tally.position = Vector2(12, 12)
	_tally.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quota.add_child(_tally)


## The desk's near edge: its boards, the snuffer and the candles at the left,
## and the place a form waits. The whole lip is a look down at the desk top.
func _build_lip() -> void:
	var boards := TextureRect.new()
	boards.name = "DeskLipBoards"
	boards.texture = Pixel.texture(HallArt.desk(ceili(LIP.size.x / S), ceili(LIP.size.y / S)))
	boards.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	boards.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	boards.stretch_mode = TextureRect.STRETCH_TILE
	boards.position = LIP.position
	boards.size = LIP.size
	boards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boards)
	lip = Button.new()
	lip.name = "DeskLip"
	lip.flat = true
	lip.focus_mode = Control.FOCUS_NONE
	lip.tooltip_text = "The desk"
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		lip.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	# Clear of the picture's edge, as everything clickable is.
	lip.position = LIP.position + Vector2(18, 12)
	lip.size = LIP.size - Vector2(36, 30)
	lip.pressed.connect(func() -> void: lip_pressed.emit())
	add_child(lip)
	end_day = _object("EndDay", SNUFFER_AT, Vector2i(14, 22), DeskArt.snuffer(), "Snuffer: ends the day")
	end_day.pressed.connect(func() -> void: end_day_pressed.emit())
	candles = Control.new()
	candles.name = "Candles"
	candles.position = CANDLES_AT
	candles.size = Vector2(CANDLE_STEP * 8, 66)
	candles.mouse_filter = Control.MOUSE_FILTER_STOP
	candles.tooltip_text = "Candles: the time left today"
	add_child(candles)
	waiting_form = _object("WaitingForm", WAITING_AT, Vector2i(40, 28), DeskArt.waiting_form(40, 28), "The form, waiting")
	waiting_form.pressed.connect(func() -> void: waiting_form_pressed.emit())
	waiting_form.visible = false


## Shows or hides the small form waiting on the lip (B8).
func show_waiting_form(on: bool) -> void:
	waiting_form.visible = on


## The things left on the counter, from the stock ledger's rows (room
## "counter"), at its left end. Those in hand show lifted. More than fit pile
## closer together (UX-B4).
func show_things(rows: Array, held: Array = []) -> void:
	UiKit.clear(_counter_things)
	var on_counter := rows.filter(func(row: Dictionary) -> bool: return row["in_store"] and str(row["room"]) == "counter")
	var step := 36.0 if on_counter.size() <= COUNTER_THINGS_SHOWN else 36.0 * (COUNTER_THINGS_SHOWN - 1) / (on_counter.size() - 1)
	for i: int in range(on_counter.size()):
		var thing := thing_button(on_counter[i], "CounterThing_%d", 33, held)
		thing.position = Vector2(roundf(i * step), 0)
		var uid := int(on_counter[i]["uid"])
		thing.pressed.connect(func() -> void: thing_clicked.emit(uid))
		_counter_things.add_child(thing)


## A thing lying somewhere, as a picture to click. Its hover names it.
static func thing_button(row: Dictionary, pattern: String, size: int, held: Array) -> Button:
	var uid := int(row["uid"])
	var thing := Button.new()
	thing.name = pattern % uid
	thing.flat = true
	thing.focus_mode = Control.FOCUS_NONE
	thing.icon = ItemArt.picture(str(row["item"]), str(row.get("wear", "sound")))
	thing.expand_icon = true
	thing.custom_minimum_size = Vector2(size, size)
	thing.size = Vector2(size, size)
	thing.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for state: String in ["normal", "pressed", "focus", "hover"]:
		thing.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	thing.mouse_entered.connect(func() -> void: thing.self_modulate = Color(1.2, 1.15, 1.0))
	thing.mouse_exited.connect(func() -> void: thing.self_modulate = Color.WHITE)
	thing.tooltip_text = str(row["name"]).left(40)
	if held.has(uid):
		thing.modulate = Color(0.55, 0.5, 0.45)
	return thing


# --- Showing the view ---------------------------------------------------------------

func show_view(view: Dictionary) -> void:
	hall.show_view(view)
	_show_calendar(view)
	show_slots(view)
	_show_quota(view)
	end_day.disabled = view["campaign_over"]
	end_day.visible = not view["campaign_over"]
	if view["campaign_over"]:
		show_message("The campaign is over.")


## The calendar: a mark for each of the month's days, today's in red, the
## days gone crossed off, and, while the visiting examiner's visit is
## announced, her days ringed in red (D12). No words: clicking it reads it.
func _show_calendar(view: Dictionary) -> void:
	var examiner: Dictionary = view["examiner"]
	var per_month := int(view["days_in_month"])
	var today := int(view["day_of_month"])
	var ringed := {}
	if examiner["announced"]:
		var visit_month := (int(examiner["start_day"]) - 1) / per_month + 1
		if visit_month == int(view["month"]):
			for day: int in range(int(examiner["start_day_of_month"]), int(examiner["end_day_of_month"]) + 1):
				ringed[day] = true
	UiKit.clear(_days)
	for day: int in range(1, per_month + 1):
		var at := Vector2(((day - 1) % 7) * 18, floori((day - 1) / 7.0) * 21)
		var mark := ColorRect.new()
		mark.name = "Day_%d" % day
		mark.color = UiKit.STAMP_RED if day == today else (UiKit.PAPER_BORDER if day < today else UiKit.INK_FAINT)
		mark.size = Vector2(9, 9) if day >= today else Vector2(9, 3)
		mark.position = at + (Vector2(3, 6) if day >= today else Vector2(3, 9))
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_days.add_child(mark)
		if ringed.has(day):
			var ring := TextureRect.new()
			ring.name = "Ring_%d" % day
			ring.texture = DeskArt.ring()
			ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ring.position = at + Vector2(-2, 0)
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_days.add_child(ring)


## One candle per time slot, lit while it is left and burnt down once used.
## The candle that has just gone out gives a puff of smoke. With the day in
## segments (K7) there is one candle for each, and the tooltip names the
## segment the day is in.
func show_slots(view: Dictionary) -> void:
	var left := int(view["slots_left"])
	var total := int(view["slots_per_day"])
	var segments: Dictionary = view.get("segments", {})
	candles.tooltip_text = "Candles: the time left today" if segments.is_empty() \
		else "Candles: %s. %s" % [segments["now"], segments["tooltip"]]
	var puff := _slots_shown > left and _slots_shown <= total
	UiKit.clear(candles)
	candles.size = Vector2(CANDLE_STEP * total, 66)
	for i: int in range(total):
		var candle := TextureRect.new()
		candle.name = "Candle_%d" % i
		candle.texture = DeskArt.candle(i < left)
		candle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		candle.position = Vector2(i * CANDLE_STEP, 0)
		candle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		candles.add_child(candle)
	if puff and left >= 0 and left < total:
		_smoke(left)
	_slots_shown = left


func _smoke(index: int) -> void:
	var smoke := TextureRect.new()
	smoke.name = "Smoke"
	smoke.texture = DeskArt.smoke()
	smoke.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Over the candles, not among them, so redrawing them does not clear it.
	smoke.position = candles.position + Vector2(index * CANDLE_STEP - 3, 18)
	smoke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(smoke)
	var rise := smoke.create_tween()
	rise.tween_property(smoke, "position:y", candles.position.y - 10.0, 0.6)
	rise.parallel().tween_property(smoke, "modulate:a", 0.0, 0.6)
	rise.tween_callback(smoke.queue_free)


## Chalk tally marks, in fives: quests completed this week. The figures are
## on the notice the slate opens.
func _show_quota(view: Dictionary) -> void:
	var done := int(view["completed_this_week"])
	UiKit.clear(_tally)
	var left := done
	var group := 0
	while left > 0 and group < 6:
		var marks := TextureRect.new()
		marks.name = "Marks_%d" % group
		marks.texture = DeskArt.tally(mini(left, 5))
		marks.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		marks.position = Vector2((group % 3) * 32, floori(group / 3.0) * 27)
		marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tally.add_child(marks)
		left -= 5
		group += 1


## Something to say with nobody to say it, such as why an action was
## refused. Main says it in a bubble; "" says nothing (UX-B5).
func show_message(text: String) -> void:
	last_message = text
	message.emit(text)
