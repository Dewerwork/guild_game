extends PanelContainer
## The front desk's tray: a card for everyone waiting at the counter. Clients
## with a job to post, applicants who want to sign up, adventurers asking for
## work or wanting a word, and tradespeople come to trade. The same people
## stand at the counter in the hall.

signal see_requested(quest_id: String)
signal reject_requested(quest_id: String)
signal see_applicant_requested(adventurer_id: String)
signal turn_away_applicant_requested(adventurer_id: String)
signal answer_request_requested(adventurer_id: String)
signal hear_story_requested(adventurer_id: String)
signal trade_requested(trader_id: String)
signal send_away_requested(trader_id: String)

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
	_scroll = UiKit.paper_scroll(10)
	_list = _scroll.get_child(0)
	column.add_child(_scroll)


func show_view(view: Dictionary) -> void:
	var clients: Array = view["desk"]
	var applicants: Array = view["applicants"]
	var asking: Array = view["requests"]
	var telling: Array = view["stories"]
	var traders: Array = view.get("traders", [])
	var waiting := clients.size() + applicants.size() + asking.size() + telling.size() + traders.size()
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
	for trader: Dictionary in traders:
		_list.add_child(_trader_card(trader, view))
	if waiting == 0:
		_list.add_child(UiKit.wrapped("Nobody is waiting. New clients come in each morning.", UiKit.TEXT_FAINT))


## A card with a face on the left and words on the right. Returns the words column.
func _card(face: Texture2D) -> Array:
	var card := UiKit.paper(10)
	var row := UiKit.hbox(10)
	card.add_child(row)
	var picture := UiKit.picture(face)
	picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(picture)
	var column := UiKit.vbox(3)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	return [card, column]
## Someone from the hall who has come to ask for work. Answering is free.
func _request_card(request: Dictionary, view: Dictionary) -> Control:
	var why := "Wants work"
	var action := "Answer"
	match str(request.get("kind", "work")):
		"with":
			why = "Would like to go out with %s" % request.get("about", "someone")
		"not_with":
			why = "Would rather not go out with %s" % request.get("about", "someone")
		"farewell":
			why = "Has come to say goodbye"
			action = "Hear them out"
	return _hall_card(request, view, why, action, "AnswerRequest_%s", answer_request_requested)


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
	var parts := _card(Figures.bust(Figures.townsfolk_for(quest_id), Figures.look_for(quest_id)))
	var column: VBoxContainer = parts[1]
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
	return parts[0]


## A tradesperson come to trade: who they are, how warmly they greet you, and what they buy.
func _trader_card(trader: Dictionary, view: Dictionary) -> Control:
	var trader_id := str(trader["id"])
	var parts := _card(Figures.bust(Figures.townsfolk_for(trader_id), Figures.look_for(trader_id)))
	var column: VBoxContainer = parts[1]
	column.add_child(UiKit.title(str(trader["name"]), UiKit.INK, 17))
	var trade_row := UiKit.hbox(8)
	trade_row.add_child(UiKit.label(str(trader["trade"]).capitalize(), UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	var attitude := UiKit.label(str(trader["attitude"]), UiKit.attitude_color(str(trader["attitude"])), UiKit.SMALL_SIZE)
	attitude.add_theme_font_override("font", UiKit.bold_font())
	trade_row.add_child(attitude)
	column.add_child(trade_row)
	column.add_child(UiKit.rule())
	column.add_child(UiKit.wrapped(UiKit.speech(str(trader["greeting"])), UiKit.INK, 14))
	column.add_child(UiKit.wrapped("Buys: %s" % ", ".join(PackedStringArray(trader["buys"])).to_lower(),
		UiKit.INK_FAINT, UiKit.SMALL_SIZE))

	var actions := UiKit.hbox(6)
	column.add_child(actions)
	actions.add_child(UiKit.spacer())
	var away := UiKit.button("Send away", "SendAway_%s" % trader_id)
	away.disabled = view["campaign_over"]
	away.pressed.connect(func() -> void: send_away_requested.emit(trader_id))
	actions.add_child(away)
	var trade := UiKit.button("Trade", "Trade_%s" % trader_id)
	trade.disabled = view["campaign_over"]
	trade.pressed.connect(func() -> void: trade_requested.emit(trader_id))
	actions.add_child(trade)
	return parts[0]
