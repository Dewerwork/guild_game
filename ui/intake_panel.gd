extends PanelContainer
## The intake tray: new quest slips to rate F to S and post, or reject.

signal post_requested(quest_id: String, rating: String)
signal reject_requested(quest_id: String)

const UiKit := preload("res://ui/ui_kit.gd")

var _heading: Label
var _scroll: ScrollContainer
var _list: VBoxContainer
## Quest id -> the rating ticked on its slip but not yet posted.
var _chosen: Dictionary = {}
## Quest id -> its slip card, for stamping.
var _cards: Dictionary = {}


func _init() -> void:
	add_theme_stylebox_override("panel", UiKit.style(UiKit.PANEL, UiKit.PANEL_BORDER, 8))
	var column := UiKit.vbox(8)
	add_child(column)
	_heading = UiKit.heading("Intake tray")
	column.add_child(_heading)
	_scroll = UiKit.scroll_list(8)
	_list = _scroll.get_child(0)
	column.add_child(_scroll)


func show_view(view: Dictionary) -> void:
	var slips: Array = view["intake"]
	var can_stamp: bool = int(view["slots_left"]) > 0 and not view["month_over"]
	_heading.text = "Intake tray (%d)" % slips.size()
	UiKit.clear(_list)
	_cards.clear()
	var still_here := {}
	for slip: Dictionary in slips:
		still_here[slip["id"]] = true
		var card := _slip_card(slip, view, can_stamp)
		_cards[str(slip["id"])] = card
		_list.add_child(card)
	for quest_id: Variant in _chosen.keys():
		if not still_here.has(quest_id):
			_chosen.erase(quest_id)
	if slips.is_empty():
		_list.add_child(UiKit.wrapped("The tray is empty.", UiKit.TEXT_FAINT))


## A slip's card, for stamping, or null if it is not shown.
func card_for(quest_id: String) -> Control:
	return _cards.get(quest_id)


func _slip_card(slip: Dictionary, view: Dictionary, can_stamp: bool) -> Control:
	var quest_id := str(slip["id"])
	var card := UiKit.paper(10)
	var column := UiKit.vbox(5)
	card.add_child(column)
	column.add_child(UiKit.wrapped(str(slip["title"]), UiKit.INK, UiKit.TITLE_SIZE))
	column.add_child(UiKit.wrapped("\"%s\"" % slip["client_text"], UiKit.INK))
	for line: String in UiKit.slip_facts(slip, int(view["day"])):
		column.add_child(UiKit.wrapped(line, UiKit.INK_FAINT, UiKit.SMALL_SIZE))

	var actions := UiKit.hbox(4)
	column.add_child(actions)
	actions.add_child(UiKit.label("Rate", UiKit.INK))
	var post := UiKit.button("Post", "Post_%s" % quest_id)
	var group := ButtonGroup.new()
	for rank: String in view["ranks"]:
		var rate := UiKit.button(rank, "Rate_%s_%s" % [quest_id, rank])
		rate.toggle_mode = true
		rate.button_group = group
		rate.custom_minimum_size = Vector2(28, 0)
		# The chosen rating stands out: dark ink with an amber letter.
		var chosen_style := UiKit.style(UiKit.INK, UiKit.WARN, 4)
		chosen_style.set_border_width_all(2)
		rate.add_theme_stylebox_override("pressed", chosen_style)
		rate.add_theme_stylebox_override("hover_pressed", chosen_style)
		rate.add_theme_color_override("font_pressed_color", UiKit.WARN)
		rate.add_theme_color_override("font_hover_pressed_color", UiKit.WARN)
		rate.button_pressed = _chosen.get(quest_id, "") == rank
		rate.toggled.connect(func(on: bool) -> void:
			if on:
				_chosen[quest_id] = rank
				post.disabled = not can_stamp)
		actions.add_child(rate)
	actions.add_child(UiKit.spacer())
	post.disabled = not can_stamp or not _chosen.has(quest_id)
	post.pressed.connect(func() -> void: post_requested.emit(quest_id, str(_chosen.get(quest_id, ""))))
	actions.add_child(post)
	var reject := UiKit.button("Reject", "Reject_%s" % quest_id)
	reject.disabled = view["month_over"]
	reject.pressed.connect(func() -> void: reject_requested.emit(quest_id))
	actions.add_child(reject)
	return card
