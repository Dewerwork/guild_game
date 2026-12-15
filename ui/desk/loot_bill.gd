extends "res://ui/paper/paper.gd"
## The loot bill (L2; UXD-7): a loose sheet beside the debrief sheet, ruled
## like a bill of materials. One line for each thing the party brought back,
## with a box to tick, what kind of thing it is and what they say of it;
## under the lines, what they ask for what is ticked, and Buy. A haggle over
## the price is struck on the bar at its foot. It comes out with the debrief
## and is put away with it, and can be moved about the desk like any paper.
## A party that brought nothing back has no loot bill.
##
## Reads only the debrief's sheet, from conversation_view().

signal picks_requested(party_id: int, picks: Array)
signal buy_requested(party_id: int)
signal strike_requested(key: String, at: int)

const BargainBox := preload("res://ui/bargain_box.gd")
const TalkView := preload("res://ui/views/talk_view.gd")

## The widths of the ruled columns after the first.
const KIND_WIDE := 144.0
const SAID_WIDE := 78.0

var party_id: int = 0
var bargain_box: BargainBox

var _buy: Button
var _state: Label


func _init() -> void:
	super("tally")
	name = "LootBillPaper"
	outside_puts_down = false
	# It has a place of its own on the talk view's desk, and goes with the
	# debrief sheet rather than being a dealing's paper itself.
	set_meta("talk_place", TalkView.LOOT_BILL_AT)
	# Ruled lines lie close together.
	body.gap = 3.0
	add_to_group("side_sheets")


## Shows what the party brought back, as the debrief's sheet has it now. With
## nothing brought back the bill is put away.
func show_loot(sheet: Dictionary, budget: int, ended: bool) -> void:
	var loot: Array = sheet.get("loot", [])
	if loot.is_empty():
		if visible:
			close()
		return
	party_id = int(sheet["party_id"])
	var was_open := visible
	UiKit.clear(body)
	if bargain_box == null or not is_instance_valid(bargain_box):
		UiKit.clear(foot)
		bargain_box = BargainBox.new()
		bargain_box.struck.connect(func(at: int) -> void: strike_requested.emit(Simulation.debrief_key(party_id), at))
		foot.add_child(bargain_box)
	var heading := add_heading("Bill of materials")
	heading.get_parent().name = "LootBill"
	add_block(_ruled_row(_print("Brought back"), _print("Kind"), _print("They say"), 2.0))
	var state := str(sheet["loot_state"])
	var can_pick: bool = sheet["can_pick"] and not ended
	for row: Dictionary in loot:
		var index := int(row["index"])
		var box := UiKit.tick(str(row["name"]), "Pick_%d" % index)
		box.button_pressed = bool(row["picked"])
		box.disabled = not can_pick
		box.toggled.connect(func(_on: bool) -> void: picks_requested.emit(party_id, picked()))
		var said := str(row["said"])
		var line := _ruled_row(box, UiKit.label(str(row["category"]), UiKit.INK, SMALL_PRINT),
			UiKit.label(said if not said.is_empty() else "not said", UiKit.INK if not said.is_empty() else UiKit.INK_FAINT, SMALL_PRINT), 1.0)
		line.name = "LootLine_%d" % index
		add_block(line)
		# An enchanted piece's card (K2), under its line.
		if row.has("card"):
			var card := UiKit.wrapped(str(row["card"]), UiKit.INK_WARN if bool(row.get("cursed", false)) else UiKit.INK_FAINT,
				SMALL_PRINT)
			card.name = "LootCard_%d" % index
			add_block(card)

	var price := int(sheet["asking"])
	var haggle: Dictionary = sheet.get("bargain", {})
	if not haggle.is_empty():
		price = int(haggle["price"])
	var total_words := "For what is ticked"
	var words := ""
	match state:
		"offered":
			# The total line says it.
			words = ""
		"haggling":
			total_words = "Their price"
		"bought":
			total_words = "Paid"
			words = "Bought for %d copper. It is in the armoury." % price
		"declined":
			words = "You turned it down. They will sell it elsewhere."
		_:
			words = "They have taken it elsewhere."
	# The total, under the lines, and Buy against it.
	var total := UiKit.hbox(9)
	total.name = "LootTotal"
	var total_label := UiKit.label(total_words, UiKit.INK, PRINT_SIZE)
	total_label.add_theme_font_override("font", UiKit.bold_font())
	total_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	total.add_child(total_label)
	var sum := UiKit.label("%d c" % price, UiKit.INK, PRINT_SIZE)
	sum.name = "LootSum"
	sum.add_theme_font_override("font", UiKit.bold_font())
	total.add_child(sum)
	var on_offer: bool = (state == "offered" or state == "haggling") and not ended
	_buy = UiKit.button("Bought" if state == "bought" else "Buy it (%d c)" % price, "BuyLoot")
	_buy.theme_type_variation = ""
	_buy.disabled = not on_offer or budget < price or picked().is_empty()
	_buy.pressed.connect(func() -> void: buy_requested.emit(party_id))
	total.add_child(_buy)
	add_block(total)
	_state = UiKit.label(words, UiKit.INK, SMALL_PRINT)
	_state.name = "LootNote"
	_state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_state.visible = not words.is_empty()
	add_block(_state)
	var small := UiKit.label("Buying uses no time, and is paid from the desk budget. What is not bought goes elsewhere once the debrief is filed.",
		UiKit.INK_FAINT, SMALL_PRINT)
	small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_block(small)

	var price_text := ""
	if not haggle.is_empty():
		price_text = "Their price: %d copper" % int(haggle["price"])
		if int(haggle["price"]) != int(haggle["opening"]):
			price_text += " (they asked %d)" % int(haggle["opening"])
	bargain_box.show_bargain(haggle if state == "haggling" else {}, price_text)
	if not was_open:
		lay_at(TalkView.LOOT_BILL_AT)
		open()


## After the loot is bought, or if buying it was refused.
func show_result(ok: bool, text: String) -> void:
	if _buy == null or not is_instance_valid(_buy):
		return
	if ok:
		_buy.text = "Bought"
		_buy.disabled = true
	_state.text = text
	_state.visible = not text.is_empty()


## The lines ticked, by their index.
func picked() -> Array:
	var out: Array = []
	for box: Node in body.find_children("Pick_*", "BaseButton", true, false):
		if (box as BaseButton).button_pressed and not box.is_queued_for_deletion():
			out.append(int(str(box.name).trim_prefix("Pick_")))
	out.sort()
	return out


func close() -> void:
	super()
	bargain_box = null
	_buy = null
	_state = null


## A line of the ruled table: three columns, and a rule under them.
func _ruled_row(first: Control, second: Control, third: Control, rule_width: float) -> Control:
	var block := UiKit.vbox(2)
	var row := UiKit.hbox(6)
	first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(first)
	for cell: Control in [second, third]:
		cell.custom_minimum_size.x = KIND_WIDE if cell == second else SAID_WIDE
		cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(cell)
	block.add_child(row)
	var line := rule()
	line.custom_minimum_size.y = rule_width
	block.add_child(line)
	return block


func _print(text: String) -> Label:
	return UiKit.label(text, UiKit.PRINT_FADED, SMALL_PRINT)
