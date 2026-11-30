extends "res://ui/modal.gd"
## The adventurer file: their likeness, name, the class and rank on file
## (with what they claimed), tested rank once tested, condition, pay earned,
## past quests in words, and the player's own notes, which start with what
## they said at sign-up. A chat sits beside it. Talk is free; a rank test is
## stamped and paid from the desk budget. Their health shows what is on file:
## conditions, a word for how tired they look, Sister Thole's clearance, and
## her reports. An assessment and a signature over her advice are stamped;
## sitting with them is free.

signal talk_requested(adventurer_id: String)
signal choice_requested(key: String, choice_id: String)
signal rank_test_requested(adventurer_id: String)
signal file_update_requested(adventurer_id: String, field: String, value: String)
signal file_closed(adventurer_id: String, notes: String)
signal assess_requested(adventurer_id: String)
signal sign_fit_requested(adventurer_id: String)
signal sit_with_requested(adventurer_id: String)

const ConversationView := preload("res://ui/conversation_view.gd")
const InfirmaryDialog := preload("res://ui/infirmary_dialog.gd")
const Figures := preload("res://ui/art/figures.gd")
const Pixel := preload("res://ui/art/pixel.gd")

var adventurer_id: String = ""
var chat: ConversationView
## The conversation the chat is showing: their chat, or their request for work.
var chat_key: String = ""
var _talk: Button
var _notes: TextEdit
var _error: Label
var _campaign_over: bool = false


func _init() -> void:
	super(1040.0)


func open_file(adventurer: Dictionary, view: Dictionary) -> void:
	UiKit.clear(body)
	adventurer_id = str(adventurer["id"])
	_campaign_over = view["campaign_over"]
	add_heading("Adventurer file")

	var columns := UiKit.hbox(22)
	body.add_child(columns)
	var left := UiKit.vbox(8)
	left.custom_minimum_size = Vector2(540, 0)
	columns.add_child(left)

	var top := UiKit.hbox(18)
	left.add_child(top)
	top.add_child(_portrait(adventurer))

	var sheet_column := UiKit.vbox(3)
	sheet_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sheet_column)
	var name_label := UiKit.title(str(adventurer["name"]), UiKit.INK, 22)
	sheet_column.add_child(name_label)
	var class_text := "Class on file: %s" % adventurer["class"]
	if adventurer["claimed_class"] != adventurer["class"]:
		class_text += " (says %s)" % adventurer["claimed_class"]
	sheet_column.add_child(UiKit.label(class_text, UiKit.INK))
	var rank_text := "Claimed rank: %s" % adventurer["claimed_rank"]
	if not str(adventurer["rank_on_file"]).is_empty() and adventurer["rank_on_file"] != adventurer["claimed_rank"]:
		rank_text = "Rank on file: %s (claimed %s)" % [adventurer["rank_on_file"], adventurer["claimed_rank"]]
	sheet_column.add_child(UiKit.label(rank_text, UiKit.INK))
	if adventurer.has("tested_rank"):
		var tested_row := UiKit.hbox(8)
		var tested := UiKit.label("Tested rank: %s" % adventurer["tested_rank"], UiKit.STAMP_RED)
		tested.add_theme_font_override("font", UiKit.bold_font())
		tested_row.add_child(tested)
		# A test shows the rank on the day it was taken; people grow.
		var when := UiKit.label("on day %d" % adventurer["tested_day"], UiKit.INK_FAINT, UiKit.SMALL_SIZE)
		when.name = "TestedDay"
		when.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tested_row.add_child(when)
		sheet_column.add_child(tested_row)
	else:
		sheet_column.add_child(UiKit.label("Tested rank: not tested", UiKit.INK_FAINT))
	var condition := str(adventurer["condition"])
	var condition_text := "Condition: %s, %s" % [condition, str(adventurer["fatigue"]).to_lower()]
	if adventurer["waiting_debrief"]:
		condition_text += ", back and waiting for a debrief"
	if adventurer["in_bed"]:
		condition_text += ", in a bed in the infirmary"
	sheet_column.add_child(UiKit.wrapped(condition_text,
		UiKit.condition_color(condition) if condition != "Healthy" else UiKit.INK))
	var conditions: Array = adventurer["conditions"]
	if not conditions.is_empty() or adventurer["held"] or adventurer["signed_fit"]:
		var health := UiKit.vbox(0)
		health.name = "Health"
		for cond: Dictionary in conditions:
			health.add_child(UiKit.wrapped(InfirmaryDialog.condition_text(cond), UiKit.INK, 14))
		var clearance := UiKit.label(InfirmaryDialog.clearance_text(adventurer),
			UiKit.INK_WARN if adventurer["held"] else UiKit.INK_FAINT, UiKit.SMALL_SIZE)
		clearance.name = "Clearance"
		health.add_child(clearance)
		sheet_column.add_child(health)
	var signed := int(adventurer["signed_day"])
	var facts := "%s, aged %d" % [adventurer["people"], adventurer["age"]] if int(adventurer["age"]) > 0 else ""
	if signed > 0:
		facts += ("  ·  " if not facts.is_empty() else "") + "signed on day %d" % signed
	facts += ("  ·  " if not facts.is_empty() else "") + "earned %d copper" % adventurer["earned"]
	sheet_column.add_child(UiKit.wrapped(facts, UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	if not str(adventurer["description"]).is_empty():
		sheet_column.add_child(UiKit.wrapped(str(adventurer["description"]), UiKit.INK_FAINT, UiKit.SMALL_SIZE))

	sheet_column.add_child(UiKit.rule())
	var past := UiKit.label("Past quests", UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	past.add_theme_font_override("font", UiKit.bold_font())
	sheet_column.add_child(past)
	var history: Array = adventurer["history"]
	if history.is_empty():
		sheet_column.add_child(UiKit.label("None yet.", UiKit.INK_FAINT))
	for entry: Dictionary in history:
		sheet_column.add_child(UiKit.wrapped("Day %d  ·  %s  ·  %s, came back %s" % [
			entry["day"], entry["quest"], entry["outcome"], entry["condition"]], UiKit.INK, 14))

	left.add_child(_caption("Your notes"))
	_notes = TextEdit.new()
	_notes.name = "Notes"
	_notes.text = str(adventurer["notes"])
	_notes.placeholder_text = "Anything you want to remember about them. Notes last for this session."
	_notes.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_notes.custom_minimum_size = Vector2(0, 78)
	_notes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_notes)

	var right := UiKit.vbox(8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	right.add_child(_caption("Talk"))
	chat = ConversationView.new(200.0)
	chat.name = "Chat"
	chat_key = Simulation.chat_key(adventurer_id)
	chat.choice_pressed.connect(func(choice_id: String) -> void:
		choice_requested.emit(chat_key, choice_id))
	chat.visible = false
	right.add_child(chat)
	_talk = UiKit.button("Talk", "Talk")
	_talk.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_talk.disabled = _campaign_over
	_talk.pressed.connect(func() -> void: talk_requested.emit(adventurer_id))
	right.add_child(_talk)

	right.add_child(_caption("On file"))
	var on_file := UiKit.hbox(8)
	on_file.add_child(UiKit.label("Class", UiKit.INK))
	on_file.add_child(_picker("FileClass", view["classes"], str(adventurer["class"]), "class"))
	on_file.add_child(UiKit.label("Rank", UiKit.INK))
	var rank_now := str(adventurer["rank_on_file"]) if not str(adventurer["rank_on_file"]).is_empty() else str(adventurer["claimed_rank"])
	on_file.add_child(_picker("FileRank", view["ranks"], rank_now, "rank"))
	right.add_child(on_file)

	# What they carry, on one line: anything seen to says so.
	var kit_words := PackedStringArray()
	for item: Dictionary in adventurer["kit"]:
		var word := str(item["item"])
		if not str(item["state"]).is_empty():
			word += " (%s)" % item["state"]
		kit_words.append(word)
	var kit_line := UiKit.wrapped("Kit: %s" % (", ".join(kit_words) if not kit_words.is_empty() else "nothing of note"),
		UiKit.INK, UiKit.SMALL_SIZE)
	kit_line.name = "Kit"
	right.add_child(kit_line)

	# Reports, newest first: the latest in full, the rest by title.
	var reports: Array = adventurer["reports"]
	if not reports.is_empty():
		right.add_child(_caption("Reports"))
		right.add_child(InfirmaryDialog.report_panel(reports[0]))
		for older: Dictionary in reports.slice(1, 4):
			right.add_child(UiKit.label("Day %d  ·  %s" % [older["day"], older["title"]], UiKit.INK_FAINT, UiKit.SMALL_SIZE))

	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	body.add_child(_error)

	var cost := int(view["rank_test_cost"])
	var test := UiKit.stamp_button("Rank test (%d c)" % cost, "RankTest")
	test.disabled = int(adventurer.get("tested_day", 0)) == int(view["day"]) or int(view["slots_left"]) <= 0 \
		or int(view["desk_budget"]) < cost or view["campaign_over"]
	test.pressed.connect(func() -> void: rank_test_requested.emit(adventurer_id))
	var done := UiKit.button("Close", "CloseFile")
	done.custom_minimum_size = Vector2(100, 0)
	done.pressed.connect(close_file)
	var row := add_buttons([done])
	row.add_child(test)
	row.move_child(test, 0)
	var stampable: bool = int(view["slots_left"]) > 0 and not view["campaign_over"]
	var assess_cost := int(view["infirmary"]["assess_cost"])
	var assess := UiKit.stamp_button("Assess (%d c)" % assess_cost, "Assess")
	assess.tooltip_text = "Have Sister Thole examine them."
	assess.disabled = not stampable or int(view["desk_budget"]) < assess_cost
	assess.pressed.connect(func() -> void: assess_requested.emit(adventurer_id))
	row.add_child(assess)
	row.move_child(assess, 1)
	if adventurer["held"] and not adventurer["signed_fit"]:
		var sign := UiKit.stamp_button("Sign fit", "SignFit")
		sign.tooltip_text = "Sign them fit for duty over Sister Thole's advice. It goes on record."
		sign.disabled = not stampable
		sign.pressed.connect(func() -> void: sign_fit_requested.emit(adventurer_id))
		row.add_child(sign)
		row.move_child(sign, 2)
	if conditions.any(func(cond: Dictionary) -> bool: return cond["kind"] == "mind"):
		var sit := UiKit.button("Sit with them", "SitWith")
		sit.tooltip_text = "Free, once a day. Eases a hurt of the mind a step."
		sit.disabled = view["campaign_over"]
		sit.pressed.connect(func() -> void: sit_with_requested.emit(adventurer_id))
		row.add_child(sit)
		row.move_child(sit, 1)
	open()


## A drop-down for changing what is on file. Picking another entry asks the
## main screen to change it; the file is redrawn from the simulation after.
func _picker(node_name: String, options: Array, chosen: String, field: String) -> OptionButton:
	var picker := OptionButton.new()
	picker.name = node_name
	picker.focus_mode = Control.FOCUS_NONE
	for option: Variant in options:
		picker.add_item(str(option))
		if str(option) == chosen:
			picker.select(picker.item_count - 1)
	picker.disabled = _campaign_over
	picker.item_selected.connect(func(index: int) -> void:
		file_update_requested.emit(adventurer_id, field, picker.get_item_text(index)))
	return picker


## Their likeness, drawn large in a little frame, as if clipped to the file.
func _portrait(adventurer: Dictionary) -> Control:
	var frame := PanelContainer.new()
	var box := UiKit.style(Color(0.776, 0.690, 0.537), Color(UiKit.INK, 0.55), 6)
	box.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", box)
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var id := str(adventurer["id"])
	var drawn := str(adventurer.get("look", ""))
	var image := Figures.image(str(adventurer["class"]), Figures.look_for(id), drawn if not drawn.is_empty() else str(adventurer["condition"]))
	frame.add_child(UiKit.picture(Pixel.texture(Pixel.scaled(image, 4))))
	return frame


func _caption(text: String) -> Label:
	var out := UiKit.label(text, UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	out.add_theme_font_override("font", UiKit.bold_font())
	return out


## Shows a conversation in the chat panel: their chat, or their request for
## work. While it is open, Talk waits; once it has ended, Talk starts a chat.
func show_chat(view: Dictionary) -> void:
	if chat == null or view.is_empty():
		return
	chat_key = str(view["key"])
	chat.visible = true
	chat.show_conversation(view)
	_talk.text = "Talk again" if view["ended"] else "Talk"
	_talk.visible = view["ended"]
	_talk.disabled = _campaign_over


func show_error(text: String) -> void:
	_error.text = text


func notes_text() -> String:
	return _notes.text if _notes != null else ""


## Closes the file and hands back the notes so they can be kept.
func close_file() -> void:
	var notes := notes_text()
	var closing_id := adventurer_id
	close()
	chat = null
	file_closed.emit(closing_id, notes)
