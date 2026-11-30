extends PanelContainer
## The hall: parties back from quests waiting for a debrief, and every
## adventurer in town with their class, claimed rank, and condition.

signal debrief_requested(party_id: int)
signal file_requested(adventurer_id: String)

const UiKit := preload("res://ui/ui_kit.gd")

var _scroll: ScrollContainer
var _list: VBoxContainer
## Party id -> its card in the "Back from quests" list, for stamping.
var _waiting_cards: Dictionary = {}


func _init() -> void:
	add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, UiKit.PANEL_BORDER, 8))
	var column := UiKit.vbox(8)
	add_child(column)
	column.add_child(UiKit.heading("Hall"))
	_scroll = UiKit.scroll_list(6)
	_list = _scroll.get_child(0)
	column.add_child(_scroll)


func show_view(view: Dictionary) -> void:
	var can_stamp: bool = int(view["slots_left"]) > 0 and not view["month_over"]
	UiKit.clear(_list)
	_waiting_cards.clear()

	var waiting: Array = view["waiting_debrief"]
	if not waiting.is_empty():
		_list.add_child(UiKit.label("Back from quests", UiKit.TEXT_FAINT, UiKit.SMALL_SIZE))
		for party: Dictionary in waiting:
			var card := _waiting_card(party, can_stamp)
			_waiting_cards[int(party["id"])] = card
			_list.add_child(card)

	_list.add_child(UiKit.label("In town", UiKit.TEXT_FAINT, UiKit.SMALL_SIZE))
	var hall: Array = view["hall"]
	if hall.is_empty():
		_list.add_child(UiKit.wrapped("Nobody is in town.", UiKit.TEXT_FAINT))
	for adventurer: Dictionary in hall:
		_list.add_child(_adventurer_row(adventurer))


func _waiting_card(party: Dictionary, can_stamp: bool) -> Control:
	var card := UiKit.paper(8)
	var column := UiKit.vbox(4)
	card.add_child(column)
	column.add_child(UiKit.wrapped("Back from \"%s\"" % party["quest_title"], UiKit.INK, UiKit.TITLE_SIZE))
	column.add_child(UiKit.wrapped(", ".join(PackedStringArray(party["members"])), UiKit.INK_FAINT))
	var debrief := UiKit.button("Debrief", "Debrief_%d" % party["id"])
	debrief.disabled = not can_stamp
	debrief.size_flags_horizontal = Control.SIZE_SHRINK_END
	var party_id := int(party["id"])
	debrief.pressed.connect(func() -> void: debrief_requested.emit(party_id))
	column.add_child(debrief)
	return card


## A returned party's card, for stamping, or null if it is not shown.
func waiting_card_for(party_id: int) -> Control:
	return _waiting_cards.get(party_id)


func _adventurer_row(adventurer: Dictionary) -> Control:
	var row := UiKit.panel(UiKit.ROW, UiKit.PANEL_BORDER, 6)
	var line := UiKit.hbox(6)
	row.add_child(line)
	var column := UiKit.vbox(2)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(column)
	var adventurer_id := str(adventurer["id"])
	var open_file := UiKit.button("File", "File_%s" % adventurer_id)
	open_file.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	open_file.pressed.connect(func() -> void: file_requested.emit(adventurer_id))
	line.add_child(open_file)
	column.add_child(UiKit.label(str(adventurer["name"]), UiKit.TEXT, UiKit.TITLE_SIZE))
	var rank_text := "claims %s" % adventurer["claimed_rank"]
	if adventurer.has("tested_rank"):
		rank_text += ", tested %s" % adventurer["tested_rank"]
	column.add_child(UiKit.label("%s  ·  %s" % [adventurer["class"], rank_text], UiKit.TEXT_FAINT))
	var condition := str(adventurer["condition"])
	var status := condition
	if adventurer["waiting_debrief"]:
		status += "  ·  waiting for a debrief"
	column.add_child(UiKit.wrapped(status, UiKit.condition_color(condition)))
	return row
