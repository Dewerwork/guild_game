extends "res://ui/views/view.gd"
## The base screen (SCR-2, DSK-1): the hall across the counter at the top,
## with the quest board on its partition, and the desk top below with the
## things on it in place of the top bar and the panels (DSK-2):
##
## - along the back edge, the calendar (with the visiting examiner's days),
##   a candle for each time slot and the snuffer that ends the day, the tally
##   slate, the cash box and the coin pouch;
## - on the left, the morning tray, and in front of it the Infirmary's bed
##   board and a slip for each exam open today; beside them the slip tray,
##   with the slips posted and not pinned (L4), and the spike, with this
##   week's filed slips;
## - along the front edge, right of the stamp rack, the crate kept under the
##   desk and the things lying on the desk (L6; DSK-5, CAR-1); things left on
##   the counter lie at its left end, in the hall;
## - on the right, the tracking book, the day book and the stock ledger;
## - along the front edge, the message slip.
## The middle is kept clear for the papers later stages lay there.
##
## Every readout shows without clicking and comes only from sim.view().

signal end_day_pressed
signal tray_pressed
signal month_summary_pressed
signal infirmary_pressed
signal exam_pressed(run_id: int)
signal tracking_pressed
signal day_book_pressed
signal armoury_pressed
## A slip in the slip tray was clicked.
signal slip_clicked(quest_id: String, around: Rect2)
## The slip tray itself was clicked: a slip in hand is laid down in it.
signal slip_tray_pressed
## The board in the hall was clicked: go up to it.
signal board_pressed
## A thing lying on the desk or the counter was clicked: pick it up (L6).
signal thing_clicked(uid: int)
## The crate under the desk was clicked: take everything up in it, or put it back.
signal crate_pressed
## The desk's front edge was clicked: put down the thing in hand there.
signal desk_edge_pressed

const UiKit := preload("res://ui/ui_kit.gd")
const HallScene := preload("res://ui/hall_scene.gd")
const SmallBoard := preload("res://ui/small_board.gd")
const HallArt := preload("res://ui/art/hall_art.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")
const DeskObject := preload("res://ui/desk/desk_object.gd")
const ItemArt := preload("res://ui/art/item_art.gd")

const S := Pixel.SCALE
## Where the desk top starts: the counter's edge.
const DESK_TOP := HallScene.HEIGHT
## The candles start here; each takes CANDLE_STEP across.
const CANDLES_AT := Vector2(186, 326)
const CANDLE_STEP := 25.0
const CHALK := Color("e9e6dc")
const CREAM := Color(0.957, 0.918, 0.835)

var hall: HallScene
var board: SmallBoard
var slip_tray: DeskObject
var spike: DeskObject
var crate: DeskObject
var _desk_things: HBoxContainer
var _counter_things: HBoxContainer
var _things_more: Label
var _tray_slips: HBoxContainer
var _tray_count: Label
var _spike_count: Label
## The things on the desk, by their node names.
var calendar: DeskObject
var candles: Control
var end_day: DeskObject
var quota: DeskObject
var desk_budget: DeskObject
var purse: DeskObject
var tray: DeskObject
var month_summary: Button
var bed_board: DeskObject
var exam_slips: Control
var tracking_book: DeskObject
var day_book: DeskObject
var armoury: DeskObject
var message: DeskObject
## Papers waiting in the morning tray. Main keeps the count.
var tray_papers: int = 0

var _month_day: Label
var _week: Label
var _days: Control
var _examiner: Label
var _end_day_word: Label
var _tally: Control
var _quota_text: Label
var _budget_text: Label
var _purse_text: Label
var _slip_count: Label
var _pegs: Control
var _ticks: Control
var _tracking_count: Label
var _day_book_day: Label
var _last_line: Label
var _ledger_count: Label
var _message_text: Label
var _slots_shown: int = -1


func _init() -> void:
	super()
	name = "Desk"
	var desk := TextureRect.new()
	desk.name = "DeskTop"
	var art := HallArt.desk(ceili(1280.0 / S), ceili((720.0 - DESK_TOP) / S))
	desk.texture = Pixel.texture(art)
	desk.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	desk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# The boards are painted a pixel wider than the picture; tiling into the
	# picture's width trims that pixel rather than squeezing the grain.
	desk.stretch_mode = TextureRect.STRETCH_TILE
	desk.position = Vector2(0, DESK_TOP)
	desk.size = Vector2(1280, 720 - DESK_TOP)
	desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(desk)

	hall = HallScene.new()
	hall.position = Vector2.ZERO
	hall.size = Vector2(1280, DESK_TOP)
	add_child(hall)
	board = SmallBoard.new()
	board.pressed.connect(func() -> void: board_pressed.emit())
	hall.board_slot.add_child(board)

	_build_back_edge()
	_build_left()
	_build_slips()
	_build_right()
	_build_things()
	_build_message()


# --- Building -----------------------------------------------------------------------


func _object(node_name: String, at: Vector2, art_size: Vector2i, texture: Texture2D, tip: String) -> DeskObject:
	var object := DeskObject.new(node_name, at, Vector2(art_size) * S)
	object.set_picture(texture)
	object.tooltip_text = tip
	add_child(object)
	return object


func _build_back_edge() -> void:
	calendar = _object("Calendar", Vector2(24, DESK_TOP + 10), Vector2i(48, 54), DeskArt.calendar(48, 54),
		"The calendar: the day and the week.")
	calendar.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_month_day = calendar.ink("MonthDay", Vector2(8, 26), 128, 13)
	_month_day.add_theme_font_override("font", UiKit.bold_font())
	_week = calendar.ink("Week", Vector2(8, 43), 128, 12, UiKit.INK_FAINT)
	_days = Control.new()
	_days.name = "Days"
	_days.position = Vector2(10, 62)
	_days.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calendar.add_child(_days)
	_examiner = calendar.ink("Examiner", Vector2(8, 128), 128, 11, UiKit.STAMP_RED, true)

	candles = Control.new()
	candles.name = "Candles"
	candles.position = CANDLES_AT
	candles.size = Vector2(CANDLE_STEP * 8, 66)
	candles.mouse_filter = Control.MOUSE_FILTER_STOP
	candles.tooltip_text = "Time slots left today. Each stamp uses one."
	add_child(candles)
	end_day = _object("EndDay", CANDLES_AT + Vector2(CANDLE_STEP * 8 + 8, 0), Vector2i(14, 22), DeskArt.snuffer(),
		"End Day: snuff the candles and close the desk for the night. Tomorrow brings new slips.")
	end_day.pressed.connect(func() -> void: end_day_pressed.emit())
	_end_day_word = end_day.ink("EndDayWord", Vector2(-10, -20), 70, 13)
	_end_day_word.text = "End Day"
	_end_day_word.add_theme_font_override("font", UiKit.bold_font())
	_end_day_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_day_word.visible = false
	end_day.mouse_entered.connect(func() -> void: _end_day_word.visible = true)
	end_day.mouse_exited.connect(func() -> void: _end_day_word.visible = false)

	quota = _object("Quota", Vector2(458, DESK_TOP + 18), Vector2i(38, 26), DeskArt.slate(38, 26),
		"The tally slate: quests completed this week, against the quota.")
	quota.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_tally = Control.new()
	_tally.name = "Tally"
	_tally.position = Vector2(12, 12)
	_tally.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quota.add_child(_tally)
	_quota_text = quota.ink("QuotaText", Vector2(12, 46), 90, 14, CHALK)
	_quota_text.add_theme_font_override("font", UiKit.bold_font())

	desk_budget = _object("DeskBudget", Vector2(592, DESK_TOP + 20), Vector2i(40, 24), DeskArt.cash_box(40, 24),
		"The cash box. Desk budget: guild fees come in here; exams and back pay go out.")
	desk_budget.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_budget_text = desk_budget.ink("BudgetText", Vector2(22, 46), 78, 12)
	_budget_text.add_theme_font_override("font", UiKit.bold_font())
	_budget_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	purse = _object("Purse", Vector2(730, DESK_TOP + 18), Vector2i(44, 26), DeskArt.pouch(44, 26),
		"The coin pouch. Your own purse: your commission on completed quests.")
	purse.mouse_default_cursor_shape = Control.CURSOR_ARROW
	_purse_text = purse.ink("PurseText", Vector2(54, 18), 72, 12)
	_purse_text.add_theme_font_override("font", UiKit.bold_font())
	_purse_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_left() -> void:
	tray = _object("MorningTray", Vector2(24, DESK_TOP + 176), Vector2i(50, 30), DeskArt.tray(50, 30, 0),
		"The morning tray: notices, and the week's and month's summaries to read again.")
	tray.pressed.connect(func() -> void: tray_pressed.emit())
	_tray_count = tray.ink("TrayCount", Vector2(12, 66), 126, 12, CREAM)
	month_summary = UiKit.button("Summary", "MonthSummary")
	month_summary.position = Vector2(30, 22)
	month_summary.tooltip_text = "The summary of the campaign, to read again."
	month_summary.visible = false
	month_summary.pressed.connect(func() -> void: month_summary_pressed.emit())
	tray.add_child(month_summary)

	bed_board = _object("Infirmary", Vector2(24, DESK_TOP + 272), Vector2i(44, 22), DeskArt.bed_board(44, 22),
		"The Infirmary's bed board.")
	bed_board.pressed.connect(func() -> void: infirmary_pressed.emit())
	_pegs = Control.new()
	_pegs.name = "Pegs"
	_pegs.position = Vector2(30, 12)
	_pegs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bed_board.add_child(_pegs)
	_ticks = Control.new()
	_ticks.name = "Ticks"
	_ticks.position = Vector2(30, 36)
	_ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bed_board.add_child(_ticks)

	exam_slips = Control.new()
	exam_slips.name = "ExamSlips"
	exam_slips.position = Vector2(166, DESK_TOP + 272)
	exam_slips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(exam_slips)


func _build_right() -> void:
	tracking_book = _book("TrackingBook", Vector2(944, DESK_TOP + 12), "red", "Tracking book",
		"The tracking book: every party away, and when they are expected back.")
	tracking_book.pressed.connect(func() -> void: tracking_pressed.emit())
	_tracking_count = tracking_book.get_node("Count") as Label
	day_book = _book("DayBook", Vector2(1108, DESK_TOP + 12), "blue", "Day book",
		"The day book: what happened today.")
	day_book.pressed.connect(func() -> void: day_book_pressed.emit())
	_day_book_day = day_book.get_node("Count") as Label
	_last_line = day_book.ink("LastLine", Vector2(4, 106), 142, 11, CREAM, true)
	armoury = _book("Armoury", Vector2(944, DESK_TOP + 132), "green", "Stock ledger",
		"The stock ledger: what the guild owns, what it is for, and where it is.")
	armoury.pressed.connect(func() -> void: armoury_pressed.emit())
	_ledger_count = armoury.get_node("Count") as Label


## A book lying closed on the desk, with its title and a count on its label.
func _book(node_name: String, at: Vector2, cover: String, title: String, tip: String) -> DeskObject:
	var book := _object(node_name, at, Vector2i(50, 34), DeskArt.book(50, 34, cover, false), tip)
	var heading := book.ink("Title", Vector2(24, 20), 100, 12)
	heading.text = title
	heading.add_theme_font_override("font", UiKit.bold_font())
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var count := book.ink("Count", Vector2(24, 40), 100, 12, UiKit.INK_FAINT)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return book


func _build_message() -> void:
	message = _object("Message", Vector2(456, DESK_TOP + 356), Vector2i(200, 16), DeskArt.message_slip(200, 16),
		"Click to put it aside.")
	_message_text = message.ink("MessageText", Vector2(14, 6), 572, 13, UiKit.INK_DANGER, true)
	message.pressed.connect(func() -> void: show_message(""))
	message.visible = false


## How many things show along the desk's edge, and on the counter, before
## the rest are counted.
const DESK_THINGS_SHOWN := 11
const COUNTER_THINGS_SHOWN := 5
## The strip along the desk's front edge where things lie, right of the rack.
const DESK_EDGE := Rect2(512, 646, 540, 56)


## The crate under the desk and the strip of things along its front edge,
## and the things left at the counter's left end (L6).
func _build_things() -> void:
	var edge := Button.new()
	edge.name = "DeskEdge"
	edge.flat = true
	edge.focus_mode = Control.FOCUS_NONE
	edge.tooltip_text = "The desk's front edge. With a thing in hand, click to put it down here."
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		edge.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	edge.position = DESK_EDGE.position
	edge.size = DESK_EDGE.size
	edge.pressed.connect(func() -> void: desk_edge_pressed.emit())
	add_child(edge)
	_desk_things = UiKit.hbox(4)
	_desk_things.name = "DeskThings"
	_desk_things.position = DESK_EDGE.position + Vector2(4, 6)
	add_child(_desk_things)
	_things_more = UiKit.label("", CREAM, 12)
	_things_more.name = "MoreThings"
	_things_more.position = Vector2(DESK_EDGE.end.x - 60, DESK_EDGE.position.y + 18)
	_things_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_things_more)
	crate = _object("Crate", Vector2(450, 648), Vector2i(18, 16), DeskArt.crate(false),
		"The crate under the desk. Click to carry everything on the desk and the counter in it.")
	crate.pressed.connect(func() -> void: crate_pressed.emit())
	_counter_things = UiKit.hbox(3)
	_counter_things.name = "CounterThings"
	_counter_things.position = Vector2(528, DESK_TOP - 40)
	hall.add_child(_counter_things)


## The things lying on the desk and on the counter, from the stock ledger's
## rows (room "desk" or "counter"). Those in hand show lifted.
func show_things(rows: Array, held: Array = []) -> void:
	UiKit.clear(_desk_things)
	UiKit.clear(_counter_things)
	var on_desk := rows.filter(func(row: Dictionary) -> bool: return row["in_store"] and str(row["room"]) == "desk")
	var on_counter := rows.filter(func(row: Dictionary) -> bool: return row["in_store"] and str(row["room"]) == "counter")
	for row: Dictionary in on_desk.slice(0, DESK_THINGS_SHOWN):
		_desk_things.add_child(_thing(row, "DeskThing_%d", 44, held))
	for row: Dictionary in on_counter.slice(0, COUNTER_THINGS_SHOWN):
		_counter_things.add_child(_thing(row, "CounterThing_%d", 32, held))
	var more := maxi(0, on_desk.size() - DESK_THINGS_SHOWN) + maxi(0, on_counter.size() - COUNTER_THINGS_SHOWN)
	_things_more.text = "+%d more" % more if more > 0 else ""
	crate.set_picture(DeskArt.crate(not on_desk.is_empty() or not on_counter.is_empty()))


func _thing(row: Dictionary, pattern: String, size: int, held: Array) -> Button:
	var uid := int(row["uid"])
	var thing := Button.new()
	thing.name = pattern % uid
	thing.flat = true
	thing.focus_mode = Control.FOCUS_NONE
	thing.icon = ItemArt.picture(str(row["item"]), str(row.get("wear", "sound")))
	thing.expand_icon = true
	thing.custom_minimum_size = Vector2(size, size)
	thing.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for state: String in ["normal", "pressed", "focus"]:
		thing.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var lit := StyleBoxFlat.new()
	lit.bg_color = Color(1, 0.9, 0.6, 0.2)
	thing.add_theme_stylebox_override("hover", lit)
	thing.tooltip_text = "%s, %s. Click to pick it up." % [row["name"], UiKit.room_name(str(row["room"])).to_lower()]
	if held.has(uid):
		thing.modulate.a = 0.35
	thing.pressed.connect(func() -> void: thing_clicked.emit(uid))
	return thing


## The slip tray, where a posted slip lies until it is pinned, and the spike
## the week's filed slips go on (L4).
func _build_slips() -> void:
	slip_tray = _object("SlipTray", Vector2(190, DESK_TOP + 176), Vector2i(50, 30), DeskArt.tray(50, 30, 0),
		"The slip tray: posted slips, not yet pinned to the board.")
	slip_tray.pressed.connect(func() -> void: slip_tray_pressed.emit())
	_tray_slips = UiKit.hbox(2)
	_tray_slips.name = "TraySlips"
	_tray_slips.position = Vector2(10, 12)
	slip_tray.add_child(_tray_slips)
	_slip_count = slip_tray.ink("SlipCount", Vector2(10, 66), 130, 12, CREAM)
	spike = _object("Spike", Vector2(356, DESK_TOP + 176), Vector2i(14, 30), DeskArt.spike(0),
		"The spike: this week's filed slips.")
	_spike_count = spike.ink("SpikeCount", Vector2(-6, 92), 60, 11, CREAM)


## The slips lying in the tray, not held: each a small slip to click.
func show_desk_slips(rows: Array) -> void:
	UiKit.clear(_tray_slips)
	for row: Dictionary in rows.slice(0, 4):
		var id := str(row["id"])
		var slip := UiKit.button("%s  %s" % [row["rating"], str(row["title"]).left(10)], "DeskSlip_%s" % id)
		slip.add_theme_font_size_override("font_size", 10)
		slip.custom_minimum_size = Vector2(30, 40)
		slip.clip_text = false
		slip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slip.text = str(row["rating"])
		slip.tooltip_text = "%s\nClick for what to do with the slip." % row["title"]
		slip.focus_mode = Control.FOCUS_NONE
		slip.pressed.connect(func() -> void: slip_clicked.emit(id, slip.get_global_rect()))
		_tray_slips.add_child(slip)
	_slip_count.text = "No slips" if rows.is_empty() else "%d slip%s" % [rows.size(), "" if rows.size() == 1 else "s"]
	slip_tray.set_picture(DeskArt.tray(50, 30, 0))


## The slips on the spike: this week's filed debriefs.
func show_spike(titles: Array) -> void:
	spike.set_picture(DeskArt.spike(titles.size()))
	_spike_count.text = str(titles.size()) if not titles.is_empty() else ""
	spike.tooltip_text = "The spike: this week's filed slips." + ("" if titles.is_empty() else "\n" + "\n".join(PackedStringArray(titles)))


# --- Showing the view ---------------------------------------------------------------


func show_view(view: Dictionary) -> void:
	hall.show_view(view)
	_show_calendar(view)
	show_slots(view)
	_show_quota(view)
	_budget_text.text = "Desk %d c" % int(view["desk_budget"])
	_purse_text.text = "Purse\n%d c" % int(view["purse"])
	show_tray(view)
	_show_bed_board(view)
	_show_exam_slips(view)
	_show_books(view)
	end_day.disabled = view["campaign_over"]
	end_day.visible = not view["campaign_over"]
	if view["campaign_over"]:
		show_message("The campaign is over.")


## The calendar: the day and the week, the month's days with today marked,
## and, while the visiting examiner's visit is announced, her days ringed in
## red with a line under them (D12).
func _show_calendar(view: Dictionary) -> void:
	_month_day.text = "Month %d, Day %d of %d" % [view["month"], view["day_of_month"], view["days_in_month"]]
	_week.text = "Week %d" % view["week_of_month"]
	var examiner: Dictionary = view["examiner"]
	var per_month := int(view["days_in_month"])
	var visit_month := 0
	var ringed := {}
	if examiner["announced"]:
		visit_month = (int(examiner["start_day"]) - 1) / per_month + 1
		if visit_month == int(view["month"]):
			for day: int in range(int(examiner["start_day_of_month"]), int(examiner["end_day_of_month"]) + 1):
				ringed[day] = true
	UiKit.clear(_days)
	for day: int in range(1, per_month + 1):
		var at := Vector2(((day - 1) % 7) * 18, floori((day - 1) / 7.0) * 13)
		if ringed.has(day):
			var ring := TextureRect.new()
			ring.texture = DeskArt.ring()
			ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ring.position = at + Vector2(-2, -1)
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_days.add_child(ring)
		var number := UiKit.label(str(day), UiKit.STAMP_RED if day == int(view["day_of_month"]) else UiKit.INK_FAINT, 10)
		number.position = at
		number.custom_minimum_size = Vector2(17, 0)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if day == int(view["day_of_month"]):
			number.add_theme_font_override("font", UiKit.bold_font())
		_days.add_child(number)
	_examiner.visible = examiner["announced"]
	calendar.tooltip_text = "The calendar: the day and the week."
	if examiner["announced"]:
		_examiner.text = "Examiner, days %d to %d" % [examiner["start_day_of_month"], examiner["end_day_of_month"]]
		if visit_month != int(view["month"]):
			_examiner.text = "Examiner, month %d, days %d to %d" % [visit_month, examiner["start_day_of_month"],
				examiner["end_day_of_month"]]
		calendar.tooltip_text += "\n%s visits on days %d to %d. %s" % [examiner["name"], examiner["start_day"],
			examiner["end_day"], "Nominations close on day %d." % examiner["close_day"] if examiner["open"] else "Nominations are closed."]


## One candle per time slot, lit while it is left and burnt down once used.
## The candle that has just gone out gives a puff of smoke.
func show_slots(view: Dictionary) -> void:
	var left := int(view["slots_left"])
	var total := int(view["slots_per_day"])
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
	end_day.position = CANDLES_AT + Vector2(CANDLE_STEP * total + 8, 0)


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


## Chalk tally marks, in fives, and "2 of 3".
func _show_quota(view: Dictionary) -> void:
	var done := int(view["completed_this_week"])
	UiKit.clear(_tally)
	var left := done
	var group := 0
	while left > 0 and group < 3:
		var marks := TextureRect.new()
		marks.texture = DeskArt.tally(mini(left, 5))
		marks.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		marks.position = Vector2(group * 32, 0)
		marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tally.add_child(marks)
		left -= 5
		group += 1
	_quota_text.text = "%d of %d" % [done, view["quota"]]


## The tray shows a stack, one paper for each waiting; once the campaign is
## over it holds the summary.
func show_tray(view: Dictionary) -> void:
	tray.set_picture(DeskArt.tray(50, 30, tray_papers))
	_tray_count.text = "Empty" if tray_papers == 0 else ("1 paper" if tray_papers == 1 else "%d papers" % tray_papers)
	month_summary.visible = view["campaign_over"]


## One peg per bed, pushed in when the bed is taken, and a chalk tick for
## each person kept back (D11). The hover names who is in each bed.
func _show_bed_board(view: Dictionary) -> void:
	var room: Dictionary = view["infirmary"]
	var beds: Array = room["beds"]
	UiKit.clear(_pegs)
	for i: int in range(int(room["bed_count"])):
		var peg := TextureRect.new()
		peg.name = "Peg_%d" % i
		peg.texture = DeskArt.peg(i < beds.size())
		peg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		peg.position = Vector2(i * 22, 0)
		peg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pegs.add_child(peg)
	UiKit.clear(_ticks)
	var held: Array = room["held"]
	for i: int in range(mini(held.size(), 8)):
		var tick := TextureRect.new()
		tick.name = "Tick_%d" % i
		tick.texture = DeskArt.tally(1)
		tick.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tick.position = Vector2(i * 11, 0)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ticks.add_child(tick)
	var lines := PackedStringArray(["The Infirmary's bed board: %d of %d beds taken." % [beds.size(), room["bed_count"]]])
	for i: int in range(int(room["bed_count"])):
		lines.append("Bed %d: %s" % [i + 1, str(beds[i]["name"]) if i < beds.size() else "free"])
	if not held.is_empty():
		lines.append("Kept back: %s" % ", ".join(PackedStringArray(held.map(func(a: Dictionary) -> String: return str(a["name"])))))
	lines.append("Click to go into the Infirmary.")
	bed_board.tooltip_text = "\n".join(lines)


## A slip propped up for each exam open today (D13), naming the candidate and
## the exam. None once the campaign is over.
func _show_exam_slips(view: Dictionary) -> void:
	UiKit.clear(exam_slips)
	if view["campaign_over"]:
		return
	var runs: Array = view["open_runs"]
	for i: int in range(runs.size()):
		var run: Dictionary = runs[i]
		var run_id := int(run["id"])
		var slip := DeskObject.new("OpenExam_%d" % run_id, Vector2(i * 104, 0), Vector2(32, 20) * S)
		slip.set_picture(DeskArt.exam_slip(32, 20))
		var candidate: Dictionary = run["candidate"]
		slip.tooltip_text = "%s is sitting %s, the %s exam. Click to go back to it." % [candidate["name"], run["exam"], run["rank"]]
		var words := slip.ink("SlipText", Vector2(6, 14), 84, 11, UiKit.INK, true)
		words.text = "%s\n%s, %s" % [candidate["name"], run["exam"], run["rank"]]
		slip.pressed.connect(func() -> void: exam_pressed.emit(run_id))
		exam_slips.add_child(slip)


## The books' readouts: parties away (a red ribbon when any is overdue or
## missing), today in the day book with its last line, and what is in store.
func _show_books(view: Dictionary) -> void:
	var tracking: Array = view["tracking"]
	var away := tracking.size() + (view["examiner"]["away"] as Array).size()
	var worried := tracking.any(func(row: Dictionary) -> bool: return str(row["status"]) in ["Overdue", "Missing"])
	tracking_book.set_picture(DeskArt.book(50, 34, "red", worried))
	_tracking_count.text = "None away" if away == 0 else "%d away" % away
	_tracking_count.add_theme_color_override("font_color", UiKit.INK_DANGER if worried else UiKit.INK_FAINT)
	_day_book_day.text = "Day %d" % int(view["day"])
	var log: Array = view["log"]
	_last_line.text = str(log.back()) if not log.is_empty() else "Nothing yet today."
	var in_store := 0
	for entry: Dictionary in view["armoury"]:
		if entry["in_store"]:
			in_store += 1
	_ledger_count.text = "%d in store" % in_store


## Shows a short message on the slip at the front of the desk, such as why
## an action was refused. "" puts the slip aside.
func show_message(text: String) -> void:
	_message_text.text = text
	message.visible = not text.is_empty()
