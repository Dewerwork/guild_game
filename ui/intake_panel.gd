extends PanelContainer
## The front desk's tray: a card for each client waiting to be seen, and for
## each applicant who wants to sign up. See one to hear them out and fill in
## their form, or turn them away. The same people stand at the counter in the hall.

signal see_requested(quest_id: String)
signal reject_requested(quest_id: String)
signal see_applicant_requested(adventurer_id: String)
signal turn_away_applicant_requested(adventurer_id: String)
signal answer_request_requested(adventurer_id: String)
signal hear_story_requested(adventurer_id: String)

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
	var applicants: Array = view["applicants"]
	var asking: Array = view["requests"]
	var telling: Array = view["stories"]
	var waiting := clients.size() + applicants.size() + asking.size() + telling.size()
	_heading.text = "Front desk  ·  %d waiting" % waiting if waiting > 0 else "Front desk"
	UiKit.clear(_list)
	for story: Dictionary in telling:
		_list.add_child(_hall_card(story, view, "Would like a word", "Hear them out", "HearStory_%s", hear_story_requested))
	for request: Dictionary in asking:
		_list.add_child(_request_card(request, view))
	for applicant: Dictionary in applicants:
		_list.add_child(_applicant_card(applicant, view))
	for client: Dictionary in clients:
		_list.add_child(_client_card(client, view))
	if waiting == 0:
		_list.add_child(UiKit.wrapped("Nobody is waiting. New clients come in each morning.", UiKit.TEXT_FAINT))


## Someone from the hall who has come to ask for work. Answering is free.
func _request_card(request: Dictionary, view: Dictionary) -> Control:
	return _hall_card(request, view, "Wants work", "Answer", "AnswerRequest_%s", answer_request_requested)


## A card for someone from the hall at the desk, with one free button.
func _hall_card(person: Dictionary, view: Dictionary, why: String, action: String, node_name: String, pressed: Signal) -> Control:
	var adventurer_id := str(person["id"])
	var card := UiKit.paper(10)
	var row := UiKit.hbox(10)
	card.add_child(row)
	var face := UiKit.picture(Figures.bust(str(person["class"]), Figures.look_for(adventurer_id)))
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(face)
	var column := UiKit.vbox(3)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	column.add_child(UiKit.title(str(person["name"]), UiKit.INK, 17))
	column.add_child(UiKit.wrapped(why, UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	var actions := UiKit.hbox(6)
	column.add_child(actions)
	actions.add_child(UiKit.spacer())
	var answer := UiKit.button(action, node_name % adventurer_id)
	answer.disabled = view["campaign_over"]
	answer.pressed.connect(func() -> void: pressed.emit(adventurer_id))
	actions.add_child(answer)
	return card


## Someone who wants to join the guild, drawn in the kit of the class they claim.
func _applicant_card(applicant: Dictionary, view: Dictionary) -> Control:
	var adventurer_id := str(applicant["id"])
	var card := UiKit.paper(10)
	var row := UiKit.hbox(10)
	card.add_child(row)
	var face := UiKit.picture(Figures.bust(str(applicant["looks_like"]), Figures.look_for(adventurer_id)))
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(face)

	var column := UiKit.vbox(3)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	column.add_child(UiKit.title(str(applicant["name"]), UiKit.INK, 17))
	column.add_child(UiKit.wrapped("Wants to sign up", UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	column.add_child(UiKit.rule())
	if applicant["seen"]:
		var mood := UiKit.label(str(applicant["mood"]), UiKit.mood_color(str(applicant["mood"])), UiKit.SMALL_SIZE)
		mood.add_theme_font_override("font", UiKit.bold_font())
		column.add_child(mood)
	else:
		column.add_child(UiKit.label("Waiting to be seen.", UiKit.INK_FAINT, UiKit.SMALL_SIZE))

	var actions := UiKit.hbox(6)
	column.add_child(actions)
	actions.add_child(UiKit.spacer())
	var away := UiKit.button("Turn away", "TurnAway_%s" % adventurer_id)
	away.disabled = view["campaign_over"]
	away.pressed.connect(func() -> void: turn_away_applicant_requested.emit(adventurer_id))
	actions.add_child(away)
	var see := UiKit.button("Carry on" if applicant["seen"] else "See applicant", "SeeApplicant_%s" % adventurer_id)
	see.disabled = view["campaign_over"]
	see.pressed.connect(func() -> void: see_applicant_requested.emit(adventurer_id))
	actions.add_child(see)
	return card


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
	reject.disabled = view["campaign_over"]
	reject.pressed.connect(func() -> void: reject_requested.emit(quest_id))
	actions.add_child(reject)
	var see := UiKit.button("Carry on" if client["seen"] else "See client", "SeeClient_%s" % quest_id)
	see.disabled = view["campaign_over"]
	see.pressed.connect(func() -> void: see_requested.emit(quest_id))
	actions.add_child(see)
	return card
