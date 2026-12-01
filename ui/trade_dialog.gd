extends "res://ui/desk/desk_paper.gd"
## A bill of sale with a visiting tradesperson, lying on the desk (L2). They
## stand at the counter and talk in bubbles; the clerk asks on the notepad.
## The bill holds their goods, and what they would buy out of the armoury. Tick what you want and check the totals. Once something is
## ticked you can ask them for better terms, once a visit, and haggle; the
## ticks hold still while you do. Signing is stamped; looking and talking are
## free.
##
## Reads only view() and conversation_view().

signal bill_requested(trader_id: String, buy_uids: Array, sell_uids: Array)
signal send_away_requested(trader_id: String)
signal bill_changed(trader_id: String, buy_uids: Array, sell_uids: Array)
signal strike_requested(key: String, at: int)
## A furnishing for your own room, bought from your purse (L7).
signal furnishing_requested(trader_id: String, furnishing_id: String)

const Figures := preload("res://ui/art/figures.gd")
const BargainBox := preload("res://ui/bargain_box.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")

var trader_id: String = ""
var bargain_box: BargainBox
var _buys: Dictionary = {}
var _sells: Dictionary = {}
var _budget: int = 0
var _campaign_over: bool = false
var _bill: Dictionary = {}
var _mood: Label
var _totals: Label
var _error: Label
var _sign: StampBox


func _init() -> void:
	super(860.0)
	name = "BillOfSalePaper"


## Opens the bill. talk is conversation_view() of their talk, if they have one.
func open_for(trader: Dictionary, view: Dictionary, talk: Dictionary = {}) -> void:
	clear_sheet()
	trader_id = str(trader["id"])
	_buys.clear()
	_sells.clear()
	_bill = talk.get("bill", {})
	_budget = int(view["desk_budget"])
	_campaign_over = view["campaign_over"]
	add_heading("Bill of sale")

	var top := UiKit.hbox(14)
	head.add_child(top)
	top.add_child(UiKit.picture(Figures.bust(Figures.townsfolk_for(trader_id), Figures.look_for(trader_id), "Healthy", 3)))
	var who := UiKit.vbox(2)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(who)
	var name_row := UiKit.hbox(10)
	name_row.add_child(UiKit.title(str(trader["name"]), UiKit.INK, 20))
	var attitude := UiKit.label(str(trader["attitude"]), UiKit.attitude_color(str(trader["attitude"])), 15)
	attitude.add_theme_font_override("font", UiKit.HEADING_FONT)
	attitude.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(attitude)
	who.add_child(name_row)
	who.add_child(UiKit.label(str(trader["trade"]).capitalize(), UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	_mood = UiKit.label("", UiKit.INK_FAINT, UiKit.TITLE_SIZE)
	_mood.name = "Mood"
	_mood.add_theme_font_override("font", UiKit.bold_font())
	_mood.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_mood)

	# The bill scrolls as the paper's middle; the haggle bar is at its foot.
	var bill := body
	var lists := UiKit.hbox(16)
	var picked_buys: Array = _bill.get("buys", [])
	var picked_sells: Array = _bill.get("sells", [])
	lists.add_child(_column("Their goods", trader["stock"], "Buy", "price", _buys, picked_buys,
		"They have nothing for you today."))
	lists.add_child(_column("They would buy from the armoury", trader["wants"], "Sell", "offer", _sells, picked_sells,
		"Nothing in the armoury is their trade. They buy %s." % ", ".join(PackedStringArray(trader["buys"])).to_lower()))
	lists.name = "Bill"
	lists.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bill.add_child(lists)
	# For your own room, from your own purse: not on the guild's bill (L7).
	var own: Array = trader.get("furnishings", [])
	if not own.is_empty():
		bill.add_child(UiKit.rule())
		bill.add_child(UiKit.caption("For your own room, from your purse (%d c in it)" % int(view.get("purse", 0))))
		for row: Dictionary in own:
			var line := UiKit.hbox(8)
			line.name = "Furnishing_%s" % row["id"]
			var named := UiKit.label(str(row["name"]), UiKit.INK, 14)
			named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			named.tooltip_text = str(row["description"])
			named.mouse_filter = Control.MOUSE_FILTER_PASS
			line.add_child(named)
			var price := UiKit.label("%d c" % int(row["price"]), UiKit.INK, 14)
			price.add_theme_font_override("font", UiKit.bold_font())
			line.add_child(price)
			var buy := UiKit.button("Buy", "BuyFurnishing_%s" % row["id"])
			buy.disabled = _campaign_over or not bool(row.get("affordable", false))
			buy.tooltip_text = "From your own purse; it takes no time." if not buy.disabled else "Your purse cannot cover it."
			var furnishing_id := str(row["id"])
			buy.pressed.connect(func() -> void: furnishing_requested.emit(trader_id, furnishing_id))
			line.add_child(buy)
			bill.add_child(line)
			bill.add_child(UiKit.wrapped(str(row["description"]), UiKit.INK_FAINT, 12))
	bill.add_child(UiKit.rule())
	_totals = UiKit.wrapped("", UiKit.INK)
	_totals.name = "Totals"
	foot.add_child(_totals)
	bargain_box = BargainBox.new()
	bargain_box.struck.connect(func(at: int) -> void: strike_requested.emit(Simulation.trade_key(trader_id), at))
	foot.add_child(bargain_box)
	bill.add_child(UiKit.wrapped("Prices follow how they feel about the guild. Every bill you sign warms them a little; a bill that sells something earns your commission.",
		UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	foot.add_child(_error)

	var away := UiKit.button("Send away", "TradeSendAway")
	away.pressed.connect(func() -> void: send_away_requested.emit(trader_id))
	var later := UiKit.button("Not now", "CloseTrade")
	later.pressed.connect(close)
	# The guild seal, pressed anywhere on the bill, signs it (L3).
	_sign = StampBox.new("SignBill", ["seal"], "Seal here to sign")
	_sign.area = panel
	_sign.custom_minimum_size = Vector2(150, 40)
	_sign.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void:
		bill_requested.emit(trader_id, _picked(_buys), _picked(_sells)))
	add_buttons([away, later]).add_child(_sign)
	show_talk(talk)
	open()


## Shows their talk and the bill's terms as they stand now.
func show_talk(talk: Dictionary) -> void:
	if bargain_box == null:
		return
	if not talk.is_empty():
		_bill = talk.get("bill", {})
		var mood := str(talk.get("mood", ""))
		_mood.text = mood
		_mood.add_theme_color_override("font_color", UiKit.mood_color(mood))
	var locked := bool(_bill.get("locked", false))
	for ticks: Dictionary in [_buys, _sells]:
		for uid: int in ticks:
			(ticks[uid]["box"] as CheckBox).disabled = locked
	var haggle: Dictionary = _bill.get("bargain", {})
	var open_haggle := not haggle.is_empty() and str(haggle.get("phase", "")) in ["argue", "strike", "final"]
	bargain_box.show_bargain(haggle if open_haggle else {}, _terms_text())
	_update()


func show_error(text: String) -> void:
	_error.text = text


func close() -> void:
	super()
	bargain_box = null


func _column(title_text: String, rows: Array, prefix: String, price_key: String, ticks: Dictionary,
		picked: Array, empty_text: String) -> Control:
	var column := UiKit.vbox(4)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(UiKit.caption(title_text))
	if rows.is_empty():
		column.add_child(UiKit.wrapped(empty_text, UiKit.INK_FAINT, 14))
	for row: Dictionary in rows:
		var uid := int(row["uid"])
		var line := UiKit.hbox(6)
		var label := str(row["name"])
		if str(row.get("wear", "sound")) != "sound":
			label += " (%s)" % row["wear"]
		var box := UiKit.tick("%s  ·  %s" % [label, UiKit.item_kind_text(str(row["kind"]))],
			"%s_%d" % [prefix, uid], str(row["description"]))
		box.button_pressed = picked.has(uid)
		box.toggled.connect(func(_on: bool) -> void: _ticked())
		ticks[uid] = {"box": box, "copper": int(row[price_key])}
		line.add_child(box)
		var price := UiKit.label("%d c" % int(row[price_key]), UiKit.INK, 14)
		price.add_theme_font_override("font", UiKit.bold_font())
		line.add_child(price)
		column.add_child(line)
		column.add_child(UiKit.wrapped(str(row["description"]), UiKit.INK_FAINT, 12))
	return column


## A tick changed: the bill under discussion follows the ticks.
func _ticked() -> void:
	_update()
	bill_changed.emit(trader_id, _picked(_buys), _picked(_sells))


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


## True if the ticks are the bill the talk is about.
func _on_bill() -> bool:
	return _same(_picked(_buys), _bill.get("buys", [])) and _same(_picked(_sells), _bill.get("sells", []))


static func _same(a: Array, b: Array) -> bool:
	var left := a.duplicate()
	var right := b.duplicate()
	left.sort()
	right.sort()
	return left == right


## What the terms talked over come to, for the haggle box.
func _terms_text() -> String:
	if _bill.is_empty():
		return ""
	var parts: Array[String] = []
	if int(_bill.get("list_spend", 0)) > 0:
		parts.append("You pay %d" % int(_bill["spend"]))
	if int(_bill.get("list_earn", 0)) > 0:
		parts.append("they pay %d" % int(_bill["earn"]))
	return "%s copper  ·  %d%% in your favour" % [", ".join(PackedStringArray(parts)), int(_bill.get("terms", 0))]


func _update() -> void:
	var pay := _sum(_buys)
	var paid := _sum(_sells)
	var terms_note := ""
	if _on_bill() and int(_bill.get("terms", 0)) > 0:
		pay = int(_bill["spend"])
		paid = int(_bill["earn"])
		terms_note = "  (haggled down from %d and up from %d)" % [_sum(_buys), _sum(_sells)]
	var after := _budget - pay + paid
	_totals.text = "You pay %d copper  ·  They pay %d copper  ·  The desk would hold %d copper%s" % [pay, paid, after, terms_note]
	_totals.add_theme_color_override("font_color", UiKit.INK_DANGER if after < 0 else UiKit.INK)
	var nothing := _picked(_buys).is_empty() and _picked(_sells).is_empty()
	_sign.set_ready(not _campaign_over and after >= 0 and not nothing,
		"The campaign is over." if _campaign_over else "Tick something first" if nothing else "The desk cannot cover it")
