extends PanelContainer
## The front desk: clients waiting to be seen. See one to hear them out and
## fill in their posting form, or turn them away.

signal see_requested(quest_id: String)
signal reject_requested(quest_id: String)

const UiKit := preload("res://ui/ui_kit.gd")

var _heading: Label
var _scroll: ScrollContainer
var _list: VBoxContainer
## Quest id -> its client's card.
var _cards: Dictionary = {}


func _init() -> void:
	add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, UiKit.PANEL_BORDER, 8))
	var column := UiKit.vbox(8)
	add_child(column)
	_heading = UiKit.heading("Front desk")
	column.add_child(_heading)
	_scroll = UiKit.scroll_list(8)
	_list = _scroll.get_child(0)
	column.add_child(_scroll)


func show_view(view: Dictionary) -> void:
	var clients: Array = view["desk"]
	_heading.text = "Front desk (%d waiting)" % clients.size()
	UiKit.clear(_list)
	_cards.clear()
	for client: Dictionary in clients:
		var card := _client_card(client, view)
		_cards[str(client["id"])] = card
		_list.add_child(card)
	if clients.is_empty():
		_list.add_child(UiKit.wrapped("Nobody is waiting at the desk.", UiKit.TEXT_FAINT))


## A client's card, or null if it is not shown.
func card_for(quest_id: String) -> Control:
	return _cards.get(quest_id)


func _client_card(client: Dictionary, view: Dictionary) -> Control:
	var quest_id := str(client["id"])
	var card := UiKit.paper(10)
	var column := UiKit.vbox(4)
	card.add_child(column)
	column.add_child(UiKit.wrapped(str(client["client_name"]), UiKit.INK, UiKit.TITLE_SIZE))
	column.add_child(UiKit.wrapped(str(client["client_about"]), UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	if client["seen"]:
		column.add_child(UiKit.wrapped("\"%s\"" % client["title"], UiKit.INK))
		column.add_child(UiKit.label(str(client["mood"]), UiKit.mood_color(str(client["mood"]), true), UiKit.SMALL_SIZE))
	else:
		column.add_child(UiKit.label("Waiting to be seen.", UiKit.INK_FAINT, UiKit.SMALL_SIZE))

	var actions := UiKit.hbox(6)
	column.add_child(actions)
	actions.add_child(UiKit.spacer())
	var reject := UiKit.button("Turn away", "Reject_%s" % quest_id)
	reject.disabled = view["month_over"]
	reject.pressed.connect(func() -> void: reject_requested.emit(quest_id))
	actions.add_child(reject)
	var see := UiKit.button("Carry on" if client["seen"] else "See client", "SeeClient_%s" % quest_id)
	see.disabled = view["month_over"]
	see.pressed.connect(func() -> void: see_requested.emit(quest_id))
	actions.add_child(see)
	return card
