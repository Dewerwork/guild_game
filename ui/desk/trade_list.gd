extends "res://ui/paper/paper.gd"
## A list that lies beside the bill of sale (L2; UXD-7): a loose sheet of
## things to tick. One is the tradesperson's wares, what the guild can buy
## from them; the other is the guild's own things that they would buy. Each
## thing is a line with its box, its price and, under it, what it is: a line
## and its description are one piece, and are never parted by a page. What
## is ticked here is written on the bill, which has the totals, the haggle
## and the seal box. Each sheet can be moved about the desk like any paper.
##
## The wares list also carries furnishings for the clerk's own room, bought
## at once from the clerk's own purse and not on the guild's bill (L7).

## A box was ticked or cleared.
signal ticked
signal furnishing_requested(furnishing_id: String)

## Each thing listed, by uid: {"box", "copper", "name"}.
var ticks: Dictionary = {}
## Whether a line says what kind of thing it is, after its name.
var with_kind: bool = true


func _init(paper_kind: String, node_name: String, place: Vector2) -> void:
	super(paper_kind)
	name = node_name
	outside_puts_down = false
	# It has a place of its own on the talk view's desk, and goes with the
	# bill of sale rather than being a dealing's paper itself.
	set_meta("talk_place", place)
	add_to_group("side_sheets")
	body.gap = 6.0


## Prints the list. `prefix` names each box ("Buy" or "Sell", then the uid);
## `price_key` is where a row keeps its price; `picked` are the uids ticked.
func show_rows(title: String, rows: Array, prefix: String, price_key: String, picked: Array, empty_text: String) -> void:
	clear()
	ticks.clear()
	var heading := add_section(title)
	heading.name = "ListTitle"
	if rows.is_empty():
		add_text(empty_text, "faint")
	for row: Dictionary in rows:
		var uid := int(row["uid"])
		var block := UiKit.vbox(0)
		block.name = "Line_%s_%d" % [prefix, uid]
		var line := UiKit.hbox(6)
		var label := str(row["name"])
		if str(row.get("wear", "sound")) != "sound":
			label += " (%s)" % row["wear"]
		var words := "%s, %s" % [label, UiKit.item_kind_text(str(row["kind"])).to_lower()] if with_kind else label
		var box := UiKit.tick(words, "%s_%d" % [prefix, uid])
		box.button_pressed = picked.has(uid)
		box.toggled.connect(func(_on: bool) -> void: ticked.emit())
		ticks[uid] = {"box": box, "copper": int(row[price_key]), "name": label}
		line.add_child(box)
		var price := UiKit.label("%d c" % int(row[price_key]), UiKit.INK, PRINT_SIZE)
		price.add_theme_font_override("font", UiKit.bold_font())
		line.add_child(price)
		block.add_child(line)
		block.add_child(UiKit.wrapped(str(row["description"]), UiKit.INK_FAINT, SMALL_PRINT))
		add_block(block)


## Furnishings for the clerk's own room, after the wares: each with Buy.
func add_furnishings(rows: Array, purse: int, campaign_over: bool) -> void:
	if rows.is_empty():
		return
	add_section("For your own room, from your purse (%d c)" % purse)
	for row: Dictionary in rows:
		var block := UiKit.vbox(0)
		block.name = "Furnishing_%s" % row["id"]
		var line := UiKit.hbox(8)
		var named := UiKit.label(str(row["name"]), UiKit.INK, PRINT_SIZE)
		named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(named)
		var price := UiKit.label("%d c" % int(row["price"]), UiKit.INK, PRINT_SIZE)
		price.add_theme_font_override("font", UiKit.bold_font())
		line.add_child(price)
		var buy := UiKit.button("Buy", "BuyFurnishing_%s" % row["id"])
		buy.disabled = campaign_over or not bool(row.get("affordable", false))
		var furnishing_id := str(row["id"])
		buy.pressed.connect(func() -> void: furnishing_requested.emit(furnishing_id))
		line.add_child(buy)
		block.add_child(line)
		block.add_child(UiKit.wrapped(str(row["description"]), UiKit.INK_FAINT, SMALL_PRINT))
		add_block(block)


## The uids ticked.
func picked() -> Array:
	var out: Array = []
	for uid: int in ticks:
		if (ticks[uid]["box"] as BaseButton).button_pressed:
			out.append(uid)
	return out


## What the things ticked come to at the listed prices.
func sum() -> int:
	var total := 0
	for uid: int in picked():
		total += int(ticks[uid]["copper"])
	return total


## While a haggle is on, the ticks hold still.
func lock(on: bool) -> void:
	for uid: int in ticks:
		(ticks[uid]["box"] as BaseButton).disabled = on


func close() -> void:
	super()
	ticks.clear()
