extends PanelContainer
## The front desk's tray: a card for each client waiting to be seen. See one
## to hear them out and fill in their posting form, or turn them away. The
## same clients stand at the counter in the hall.

signal see_requested(quest_id: String)
signal reject_requested(quest_id: String)

const UiKit := preload("res://ui/ui_kit.gd")
const UiArt := preload("res://ui/art/ui_art.gd")
const Figures := preload("res://ui/art/figures.gd")

var _heading: Label
var _scroll: ScrollContainer
var _list: VBoxContainer


func _init() -> void:
	add_theme_stylebox_override("panel", UiArt.nine_patch(UiArt.tray(), 8, Vector4(20, 12, 18, 18)))
	var column := UiKit.vbox(6)
	add_child(column)
	_heading = UiKit.heading("Front desk", UiKit.TEXT)
	column.add_child(_heading)
	_scroll = UiKit.scroll_list(10)
	_list = _scroll.get_child(0)
	column.add_child(_scroll)


func show_view(view: Dictionary) -> void:
	var clients: Array = view["desk"]
	_heading.text = "Front desk  ·  %d waiting" % clients.size() if not clients.is_empty() else "Front desk"
	UiKit.clear(_list)
	for client: Dictionary in clients:
		_list.add_child(_client_card(client, view))
	if clients.is_empty():
		_list.add_child(UiKit.wrapped("Nobody is waiting. New clients come in each morning.", UiKit.TEXT_FAINT))


func _client_card(client: Dictionary, view: Dictionary) -> Control:
	var quest_id := str(client["id"])
	var card := UiKit.paper(10)
	var row := UiKit.hbox(10)
	card.add_child(row)
	var face := UiKit.picture(Figures.bust(Figures.townsfolk_for(quest_id), Figures.look_for(quest_id)))
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(face)

	var column := UiKit.vbox(3)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	column.add_child(UiKit.title(str(client["client_name"]), UiKit.INK, 17))
	column.add_child(UiKit.wrapped(str(client["client_about"]), UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	column.add_child(UiKit.rule())
	if client["seen"]:
		column.add_child(UiKit.wrapped("“%s”" % client["title"], UiKit.INK))
		var mood := UiKit.label(str(client["mood"]), UiKit.mood_color(str(client["mood"])), UiKit.SMALL_SIZE)
		mood.add_theme_font_override("font", UiKit.bold_font())
		column.add_child(mood)
	else:
		column.add_child(UiKit.label("Waiting to be seen.", UiKit.INK_FAINT, UiKit.SMALL_SIZE))

	# Neither uses a time slot, so both are in plain ink.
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
