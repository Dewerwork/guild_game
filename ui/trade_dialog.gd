extends "res://ui/paper/paper.gd"
## A bill of sale with a visiting tradesperson (L2; UXD-7). They stand in the
## talk view and talk in bubbles; the clerk asks from the question sheet. The
## dealing is three loose sheets lying side by side on the desk:
## - their wares, what the guild can buy, each with a box to tick (`wares`);
## - the guild's own things that they would buy, each with a box (`goods`);
## - the bill itself, this paper: what is ticked on each list, the totals,
##   the haggle, and the box for the guild seal.
## A tick on a list is written on the bill at once. Once something is ticked
## you can ask them for better terms, once a visit, and haggle; the ticks hold
## still while you do. Signing is stamped; looking and talking are free. After
## the seal the bill shows what was signed today, and the lists what is left.
##
## Reads only view() and conversation_view().

signal bill_requested(trader_id: String, buy_uids: Array, sell_uids: Array)
signal send_away_requested(trader_id: String)
signal bill_changed(trader_id: String, buy_uids: Array, sell_uids: Array)
signal strike_requested(key: String, at: int)
## A furnishing for your own room, bought from your purse (L7).
signal furnishing_requested(trader_id: String, furnishing_id: String)

const BargainBox := preload("res://ui/bargain_box.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")
const TradeList := preload("res://ui/desk/trade_list.gd")
const TalkView := preload("res://ui/views/talk_view.gd")

## More lines than this on one side, and the two sides are written one under
## the other rather than side by side.
const LONG_SIDE := 8

var trader_id: String = ""
var bargain_box: BargainBox
## The loose sheets that go with the bill: whoever lays the bill on a desk
## lays these there too.
var wares: TradeList
var goods: TradeList

var _trader_name: String = ""
var _budget: int = 0
var _campaign_over: bool = false
var _bill: Dictionary = {}
var _totals: Label
var _totals_room: Control
var _sign: StampBox
## What was signed with this tradesperson today, a line a bill.
var _signed: Array[String] = []
var _signed_for: String = ""
## The bill the seal was last pressed on, until it is known whether it went through.
var _pending: Dictionary = {}


func _init() -> void:
	super("bill")
	name = "BillOfSalePaper"
	outside_puts_down = false
	body.gap = 6.0
	wares = TradeList.new("wares", "TraderWaresPaper", TalkView.WARES_AT)
	goods = TradeList.new("stub", "GuildGoodsPaper", TalkView.GOODS_AT)
	# The small sheet names each thing without its kind, to keep to a line.
	goods.with_kind = false
	for list: TradeList in [wares, goods]:
		list.ticked.connect(_ticked)
	wares.furnishing_requested.connect(func(id: String) -> void: furnishing_requested.emit(trader_id, id))


## The loose sheets that lie with the bill.
func side_sheets() -> Array:
	return [wares, goods]


## Opens the bill. talk is conversation_view() of their talk, if they have one.
func open_for(trader: Dictionary, view: Dictionary, talk: Dictionary = {}) -> void:
	clear()
	var visit := "%s:%d" % [trader["id"], int(view.get("day", 0))]
	if visit != _signed_for:
		_signed.clear()
		_signed_for = visit
		_pending = {}
	trader_id = str(trader["id"])
	_trader_name = "%s, %s" % [trader["name"], str(trader["trade"]).to_lower()]
	_bill = talk.get("bill", {})
	_budget = int(view["desk_budget"])
	_campaign_over = view["campaign_over"]
	_note_signed(trader)

	wares.show_rows("Their wares", trader["stock"], "Buy", "price", _bill.get("buys", []),
		"They have nothing for you today.")
	wares.add_furnishings(trader.get("furnishings", []), int(view.get("purse", 0)), _campaign_over)
	goods.show_rows("The guild's, to sell", trader["wants"], "Sell", "offer", _bill.get("sells", []),
		"Nothing in the armoury is their trade. They buy %s." % ", ".join(PackedStringArray(trader["buys"])).to_lower())
	for list: TradeList in [wares, goods]:
		list.lay_at(list.get_meta("talk_place"))
		list.open()

	bargain_box = BargainBox.new()
	bargain_box.struck.connect(func(at: int) -> void: strike_requested.emit(Simulation.trade_key(trader_id), at))
	foot.add_child(bargain_box)
	# The guild seal, pressed anywhere on the bill, signs it (L3). The
	# totals are written beside its box.
	_sign = StampBox.new("SignBill", ["seal"], "Guild seal")
	_sign.area = self
	_sign.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_sign.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void:
		_pending = {"buys": _names(wares), "sells": _names(goods), "buy_uids": wares.picked(), "sell_uids": goods.picked(),
			"pay": _amounts()[0], "paid": _amounts()[1]}
		bill_requested.emit(trader_id, wares.picked(), goods.picked()))
	var row := UiKit.hbox(9)
	row.name = "SealRow"
	row.add_child(_sign)
	_totals_room = Control.new()
	_totals_room.name = "TotalsRoom"
	_totals_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_totals_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_totals = UiKit.wrapped("", UiKit.INK, SMALL_PRINT)
	_totals.name = "Totals"
	_totals.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_totals_room.add_child(_totals)
	row.add_child(_totals_room)
	foot.add_child(row)
	show_talk(talk)
	open()


## Shows their talk and the bill's terms as they stand now.
func show_talk(talk: Dictionary) -> void:
	if bargain_box == null:
		return
	if not talk.is_empty():
		_bill = talk.get("bill", {})
	var locked := bool(_bill.get("locked", false))
	for list: TradeList in [wares, goods]:
		list.lock(locked)
	var haggle: Dictionary = _bill.get("bargain", {})
	var open_haggle := not haggle.is_empty() and str(haggle.get("phase", "")) in ["argue", "strike", "final"]
	bargain_box.show_bargain(haggle if open_haggle else {}, _terms_text())
	_update()


func show_error(text: String) -> void:
	note(text)


func close() -> void:
	super()
	bargain_box = null
	for list: TradeList in [wares, goods]:
		if list != null and list.visible:
			list.close()


## A bill the seal was pressed on has gone through if what it named is no
## longer on the lists: it is written under "Signed today".
func _note_signed(trader: Dictionary) -> void:
	if _pending.is_empty():
		return
	var gone := true
	for uid: int in _pending["buy_uids"]:
		if (trader["stock"] as Array).any(func(row: Dictionary) -> bool: return int(row["uid"]) == uid):
			gone = false
	for uid: int in _pending["sell_uids"]:
		if (trader["wants"] as Array).any(func(row: Dictionary) -> bool: return int(row["uid"]) == uid):
			gone = false
	if gone:
		if not (_pending["buys"] as Array).is_empty():
			_signed.append("Bought %s, for %d c." % [", ".join(PackedStringArray(_pending["buys"])), int(_pending["pay"])])
		if not (_pending["sells"] as Array).is_empty():
			_signed.append("Sold %s, for %d c." % [", ".join(PackedStringArray(_pending["sells"])), int(_pending["paid"])])
	_pending = {}


## A tick changed: the bill under discussion follows the ticks.
func _ticked() -> void:
	if bargain_box == null:
		return
	_update()
	bill_changed.emit(trader_id, wares.picked(), goods.picked())


func _names(list: TradeList) -> Array:
	var out: Array = []
	for uid: int in list.picked():
		out.append(str(list.ticks[uid]["name"]))
	return out


## True if the ticks are the bill the talk is about.
func _on_bill() -> bool:
	return _same(wares.picked(), _bill.get("buys", [])) and _same(goods.picked(), _bill.get("sells", []))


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
	# Short enough for one line of the small bill.
	return "%s: %d%% in your favour" % [", ".join(PackedStringArray(parts)), int(_bill.get("terms", 0))]


## What the guild pays and is paid for what is ticked: [pay, paid], at the
## terms haggled if the ticks are the bill talked over.
func _amounts() -> Array:
	if _on_bill() and int(_bill.get("terms", 0)) > 0:
		return [int(_bill["spend"]), int(_bill["earn"])]
	return [wares.sum(), goods.sum()]


func _update() -> void:
	var amounts := _amounts()
	var pay := int(amounts[0])
	var paid := int(amounts[1])
	var terms_note := ""
	if _on_bill() and int(_bill.get("terms", 0)) > 0:
		terms_note = "  (haggled down from %d and up from %d)" % [wares.sum(), goods.sum()]
	var after := _budget - pay + paid
	_print_bill()
	_totals.text = "You pay %d copper; They pay %d copper; The desk would hold %d copper%s" % [pay, paid, after, terms_note]
	_totals.add_theme_color_override("font_color", UiKit.INK_DANGER if after < 0 else UiKit.INK)
	var nothing := wares.picked().is_empty() and goods.picked().is_empty()
	_sign.set_ready(not _campaign_over and after >= 0 and not nothing,
		"The campaign is over." if _campaign_over else "Tick something first" if nothing else "The desk cannot cover it")
	# The totals take the height their words need beside the seal box,
	# measured from the words, and never less than the box.
	var wide := maxf(120.0, page_width() - 9.0 - _sign.get_combined_minimum_size().x)
	var tall := _totals.get_theme_font("font").get_multiline_string_size(_totals.text, HORIZONTAL_ALIGNMENT_LEFT, wide,
		_totals.get_theme_font_size("font_size"), -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y
	_totals_room.custom_minimum_size = Vector2(0, maxf(72.0, ceilf(tall) + 2.0))


## Writes the bill's lines afresh: who it is with, what is ticked on each
## list, and what was signed today.
func _print_bill() -> void:
	UiKit.clear(body)
	add_heading("Bill of sale")
	# Who it is with, and Send away against their name.
	var with := field("With", UiKit.hand(_trader_name, PRINT_SIZE))
	var away := UiKit.button("Send away", "TradeSendAway")
	away.theme_type_variation = ""
	away.pressed.connect(func() -> void: send_away_requested.emit(trader_id))
	with.add_child(away)
	add_block(with)
	# What is ticked on each list, side by side: the two sides of the bill.
	# A very long bill is written one side under the other, so it can run
	# on to the next page.
	var buying := _lines("Buying", "The guild buys", wares, "Nothing ticked.")
	var selling := _lines("Selling", "The guild sells", goods, "Nothing ticked.")
	if maxi(wares.picked().size(), goods.picked().size()) > LONG_SIDE:
		add_block(buying)
		add_block(selling)
	else:
		var sides := UiKit.hbox(18)
		sides.name = "Sides"
		for side: Control in [buying, selling]:
			side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			side.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			side.custom_minimum_size.x = (page_width() - 18.0) / 2.0
			sides.add_child(side)
		add_block(sides)
	if not _signed.is_empty():
		var done := UiKit.vbox(2)
		done.name = "SignedToday"
		done.add_child(UiKit.title("Signed today", UiKit.INK, 14))
		for line: String in _signed:
			done.add_child(UiKit.wrapped(line, UiKit.INK, SMALL_PRINT))
		add_block(done)


## One side of the bill: a heading, and a line for each thing ticked with its
## listed price.
func _lines(node_name: String, title_text: String, list: TradeList, empty_text: String) -> Control:
	var block := UiKit.vbox(2)
	block.name = node_name
	block.add_child(UiKit.label(title_text, UiKit.INK, 14))
	(block.get_child(0) as Label).add_theme_font_override("font", UiKit.bold_font())
	var uids := list.picked()
	if uids.is_empty():
		block.add_child(UiKit.label(empty_text, UiKit.INK_FAINT, SMALL_PRINT))
	for uid: int in uids:
		var line := UiKit.hbox(6)
		var named := UiKit.wrapped(str(list.ticks[uid]["name"]), UiKit.INK, SMALL_PRINT)
		line.add_child(named)
		var price := UiKit.label("%d c" % int(list.ticks[uid]["copper"]), UiKit.INK, SMALL_PRINT)
		price.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(price)
		block.add_child(line)
	return block
