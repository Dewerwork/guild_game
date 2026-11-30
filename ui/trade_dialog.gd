extends "res://ui/modal.gd"
## A bill of sale with a visiting tradesperson: their goods on the left, what
## they would buy out of the armoury on the right. Tick what you want, check
## the totals, and sign. Signing is stamped; looking is free.

signal bill_requested(trader_id: String, buy_uids: Array, sell_uids: Array)
signal send_away_requested(trader_id: String)

const Figures := preload("res://ui/art/figures.gd")

var trader_id: String = ""
var _buys: Dictionary = {}
var _sells: Dictionary = {}
var _budget: int = 0
var _can_stamp: bool = true
var _totals: Label
var _error: Label
var _sign: Button


func _init() -> void:
	super(900.0)


func open_for(trader: Dictionary, view: Dictionary) -> void:
	UiKit.clear(body)
	trader_id = str(trader["id"])
	_buys.clear()
	_sells.clear()
	_budget = int(view["desk_budget"])
	_can_stamp = int(view["slots_left"]) > 0 and not view["campaign_over"]
	add_heading("Bill of sale")

	var top := UiKit.hbox(14)
	body.add_child(top)
	top.add_child(UiKit.picture(Figures.bust(Figures.townsfolk_for(trader_id), Figures.look_for(trader_id), "Healthy", 3)))
	var who := UiKit.vbox(2)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(who)
	var name_row := UiKit.hbox(10)
	name_row.add_child(UiKit.title(str(trader["name"]), UiKit.INK, 20))
	var attitude := UiKit.label(str(trader["attitude"]), UiKit.attitude_color(str(trader["attitude"])), 15)
	attitude.add_theme_font_override("font", UiKit.HEADING_FONT)
	attitude.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(attitude)
	who.add_child(name_row)
	who.add_child(UiKit.label(str(trader["trade"]).capitalize(), UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	who.add_child(UiKit.wrapped(UiKit.speech(str(trader["greeting"])), UiKit.INK))

	var columns := UiKit.hbox(24)
	body.add_child(columns)
	columns.add_child(_column("Their goods", trader["stock"], "Buy", "price", _buys,
		"They have nothing for you today."))
	columns.add_child(_column("They would buy from the armoury", trader["wants"], "Sell", "offer", _sells,
		"Nothing in the armoury is their trade. They buy %s." % ", ".join(PackedStringArray(trader["buys"])).to_lower()))

	body.add_child(UiKit.rule())
	_totals = UiKit.wrapped("", UiKit.INK)
	body.add_child(_totals)
	body.add_child(UiKit.wrapped("Prices follow how they feel about the guild. Every bill you sign warms them a little; a bill that sells something earns your commission.",
		UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	body.add_child(_error)

	var away := UiKit.button("Send away", "TradeSendAway")
	away.pressed.connect(func() -> void: send_away_requested.emit(trader_id))
	var later := UiKit.button("Not now", "CloseTrade")
	later.pressed.connect(close)
	_sign = UiKit.stamp_button("Sign the bill", "SignBill")
	_sign.custom_minimum_size = Vector2(140, 0)
	_sign.pressed.connect(func() -> void: bill_requested.emit(trader_id, _picked(_buys), _picked(_sells)))
	add_buttons([away, later, _sign])
	_update()
	open()


func show_error(text: String) -> void:
	_error.text = text


func _column(title_text: String, rows: Array, prefix: String, price_key: String, ticks: Dictionary, empty_text: String) -> Control:
	var column := UiKit.vbox(4)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.custom_minimum_size = Vector2(400, 0)
	column.add_child(UiKit.caption(title_text))
	if rows.is_empty():
		column.add_child(UiKit.wrapped(empty_text, UiKit.INK_FAINT, 14))
	for row: Dictionary in rows:
		var uid := int(row["uid"])
		var line := UiKit.hbox(6)
		var box := UiKit.tick("%s  ·  %s" % [row["name"], UiKit.item_kind_text(str(row["kind"]))],
			"%s_%d" % [prefix, uid], str(row["description"]))
		box.toggled.connect(func(_on: bool) -> void: _update())
		ticks[uid] = {"box": box, "copper": int(row[price_key])}
		line.add_child(box)
		var price := UiKit.label("%d c" % int(row[price_key]), UiKit.INK, 14)
		price.add_theme_font_override("font", UiKit.bold_font())
		line.add_child(price)
		column.add_child(line)
		column.add_child(UiKit.wrapped(str(row["description"]), UiKit.INK_FAINT, 12))
	return column


func _picked(ticks: Dictionary) -> Array:
	var out: Array = []
	for uid: int in ticks:
		if (ticks[uid]["box"] as CheckBox).button_pressed:
			out.append(uid)
	return out


func _sum(ticks: Dictionary) -> int:
	var total := 0
	for uid: int in _picked(ticks):
		total += int(ticks[uid]["copper"])
	return total


func _update() -> void:
	var pay := _sum(_buys)
	var paid := _sum(_sells)
	var after := _budget - pay + paid
	_totals.text = "You pay %d copper  ·  They pay %d copper  ·  The desk would hold %d copper" % [pay, paid, after]
	_totals.add_theme_color_override("font_color", UiKit.INK_DANGER if after < 0 else UiKit.INK)
	_sign.disabled = not _can_stamp or after < 0 or (_picked(_buys).is_empty() and _picked(_sells).is_empty())
