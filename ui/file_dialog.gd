extends "res://ui/modal.gd"
## The adventurer file: their likeness, name, the class and rank on file
## (with what they claimed, and whether an exam certified it), condition, pay earned,
## past quests and exams in words, and the player's own notes, which start with
## what they said at sign-up. The file scrolls on the left; a chat sits beside it. Talk is free. Their health
## shows what is on file: conditions, a word for how tired they look, Sister
## Thole's clearance, and her reports. An assessment and a signature over her
## advice are stamped; sitting with them is free.
##
## Exams: Order exam (stamped, the desk pays) for the ranks held in the guild;
## above the clerk's authority Hugh Tallis runs it. While the visiting
## examiner's nominations are open, Nominate (stamped) for C, B or A. Someone
## certified A may be petitioned for S (stamped). An examiner's result may be
## argued once (free).

signal talk_requested(adventurer_id: String)
signal choice_requested(key: String, choice_id: String)
signal recall_requested(key: String, line_index: int)
signal file_update_requested(adventurer_id: String, field: String, value: String)
signal file_closed(adventurer_id: String, notes: String)
signal assess_requested(adventurer_id: String)
signal sign_fit_requested(adventurer_id: String)
signal sit_with_requested(adventurer_id: String)
signal exam_order_requested(adventurer_id: String, rank: String)
signal exam_open_requested(run_id: int)
signal nominate_requested(adventurer_id: String, rank: String)
signal petition_requested(adventurer_id: String)
signal argue_requested(run_id: int)

const ConversationView := preload("res://ui/conversation_view.gd")
const InfirmaryDialog := preload("res://ui/infirmary_dialog.gd")
const Figures := preload("res://ui/art/figures.gd")
const Pixel := preload("res://ui/art/pixel.gd")

var adventurer_id: String = ""
var chat: ConversationView
## The conversation the chat is showing: their chat, or their request for work.
var chat_key: String = ""
## How the clerk raises topics in a chat: "warm", "businesslike" or "pressing".
var approach: String = "warm"
var _talk: Button
var _notes: TextEdit
var _error: Label
var _campaign_over: bool = false


func _init() -> void:
	super(1040.0)


func open_file(adventurer: Dictionary, view: Dictionary) -> void:
	clear_sheet()
	adventurer_id = str(adventurer["id"])
	_campaign_over = view["campaign_over"]
	add_heading("Adventurer file")

	# The file on the left scrolls on its own, orders and all (D16); the chat
	# on the right keeps its own scrolling transcript.
	var parts := add_columns([{"scroll": true, "ratio": 1.3, "min_width": 560.0}, {"scroll": false, "ratio": 1.0}])
	var left := parts[0]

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
	var rank_label := UiKit.label("Rank on file: %s  (claimed %s)" % [adventurer["rank_line"], adventurer["claimed_rank"]],
		UiKit.STAMP_RED if adventurer["examined"] else UiKit.INK)
	rank_label.name = "RankLine"
	if adventurer["examined"]:
		rank_label.add_theme_font_override("font", UiKit.bold_font())
	sheet_column.add_child(rank_label)
	var condition := str(adventurer["condition"])
	var condition_text := "Condition: %s, %s" % [condition, str(adventurer["fatigue"]).to_lower()]
	if adventurer["waiting_debrief"]:
		condition_text += ", back and waiting for a debrief"
	if adventurer["in_bed"]:
		condition_text += ", in a bed in the infirmary"
	if int(adventurer["open_run"]) > 0:
		condition_text += ", sitting an exam today"
	elif adventurer["busy"]:
		condition_text += ", busy with an exam until tomorrow"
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
	var exams: Array = adventurer["exams"]
	if not exams.is_empty():
		sheet_column.add_child(_caption("Exams"))
		sheet_column.add_child(_exam_rows(exams, view))

	var company: Array = adventurer.get("company", [])
	if not company.is_empty():
		var listed := str(company[0]) if company.size() == 1 else "%s and %s" % [
			", ".join(PackedStringArray(company.slice(0, company.size() - 1))), company[company.size() - 1]]
		var company_line := UiKit.wrapped("Keeps company with %s." % listed, UiKit.INK, UiKit.SMALL_SIZE)
		company_line.name = "Company"
		left.add_child(company_line)
	var promises: Array = adventurer.get("promises", [])
	if not promises.is_empty():
		var promised := UiKit.vbox(1)
		promised.name = "Promises"
		promised.add_child(_caption("Promises"))
		for words: Variant in promises:
			promised.add_child(UiKit.wrapped(str(words), UiKit.INK, UiKit.SMALL_SIZE))
		left.add_child(promised)
	left.add_child(_caption("Your notes"))
	_notes = TextEdit.new()
	_notes.name = "Notes"
	_notes.text = str(adventurer["notes"])
	_notes.placeholder_text = "Anything you want to remember about them. Notes last for this session."
	_notes.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_notes.custom_minimum_size = Vector2(0, 78)
	# The box grows with what is written, so the file scrolls, not the box.
	_notes.scroll_fit_content_height = true
	left.add_child(_notes)

	var right := parts[1]
	right.add_child(_caption("Talk"))
	chat = ConversationView.new(150.0, 250.0)
	chat.name = "Chat"
	chat.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_key = Simulation.chat_key(adventurer_id)
	chat.choice_pressed.connect(func(choice_id: String) -> void:
		choice_requested.emit(chat_key, choice_id))
	# The approach stays chosen between topics, and between chats.
	chat.approach = approach
	chat.approach_changed.connect(func(chosen: String) -> void: approach = chosen)
	chat.recall_requested.connect(func(line_index: int) -> void: recall_requested.emit(chat_key, line_index))
	chat.visible = false
	right.add_child(chat)
	_talk = UiKit.button("Talk", "Talk")
	_talk.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_talk.disabled = _campaign_over
	_talk.pressed.connect(func() -> void: talk_requested.emit(adventurer_id))
	right.add_child(_talk)

	left.add_child(_caption("On file"))
	var on_file := UiKit.hbox(8)
	on_file.add_child(UiKit.label("Class", UiKit.INK))
	on_file.add_child(_picker("FileClass", view["classes"], str(adventurer["class"]), "class"))
	on_file.add_child(UiKit.label("Rank", UiKit.INK))
	var rank_now := str(adventurer["rank_on_file"]) if not str(adventurer["rank_on_file"]).is_empty() else str(adventurer["claimed_rank"])
	on_file.add_child(_picker("FileRank", view["ranks"], rank_now, "rank"))
	left.add_child(on_file)
	_exam_controls(left, adventurer, view)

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
	left.add_child(kit_line)

	# Reports, newest first: the latest in full, the rest by title.
	var reports: Array = adventurer["reports"]
	if not reports.is_empty():
		left.add_child(_caption("Reports"))
		left.add_child(InfirmaryDialog.report_panel(reports[0]))
		for older: Dictionary in reports.slice(1, 4):
			left.add_child(UiKit.wrapped("Day %d  ·  %s" % [older["day"], older["title"]], UiKit.INK_FAINT, UiKit.SMALL_SIZE))

	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	foot.add_child(_error)

	var done := UiKit.button("Close", "CloseFile")
	done.custom_minimum_size = Vector2(100, 0)
	done.pressed.connect(close_file)
	var row := add_buttons([done])
	var stampable: bool = int(view["slots_left"]) > 0 and not view["campaign_over"]
	var assess_cost := int(view["infirmary"]["assess_cost"])
	var assess := UiKit.stamp_button("Assess (%d c)" % assess_cost, "Assess")
	assess.tooltip_text = "Have Sister Thole examine them."
	assess.disabled = not stampable or int(view["desk_budget"]) < assess_cost
	assess.pressed.connect(func() -> void: assess_requested.emit(adventurer_id))
	row.add_child(assess)
	row.move_child(assess, 0)
	if adventurer["held"] and not adventurer["signed_fit"]:
		var sign := UiKit.stamp_button("Sign fit", "SignFit")
		sign.tooltip_text = "Sign them fit for duty over Sister Thole's advice. It goes on record."
		sign.disabled = not stampable
		sign.pressed.connect(func() -> void: sign_fit_requested.emit(adventurer_id))
		row.add_child(sign)
		row.move_child(sign, 1)
	if conditions.any(func(cond: Dictionary) -> bool: return cond["kind"] == "mind"):
		var sit := UiKit.button("Sit with them", "SitWith")
		sit.tooltip_text = "Free, once a day. Eases a hurt of the mind a step."
		sit.disabled = view["campaign_over"]
		sit.pressed.connect(func() -> void: sit_with_requested.emit(adventurer_id))
		row.add_child(sit)
		row.move_child(sit, 0)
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
	_error.add_theme_color_override("font_color", UiKit.INK_DANGER)
	_error.text = text


## A word that is not a refusal, such as what the examiner said.
func show_note(text: String) -> void:
	_error.add_theme_color_override("font_color", UiKit.INK)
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


# --- Exams ------------------------------------------------------------------------


## Each exam on file: the day, the rank, the result in words, and who signed
## it. An examiner's result not yet argued may be.
func _exam_rows(exams: Array, view: Dictionary) -> Control:
	var arguable := {}
	for result: Dictionary in view["examiner"]["results"]:
		if not result["argued"]:
			arguable[int(result["run_id"])] = true
	var rows := UiKit.vbox(1)
	rows.name = "Exams"
	for exam: Dictionary in exams:
		var text := "Day %d  ·  %s exam%s  ·  %s  ·  signed %s" % [exam["day"], exam["rank"],
			", re-examined" if exam.get("reexam", false) else "", exam["words"], exam["signed_by"]]
		var row := UiKit.hbox(6)
		var line := UiKit.wrapped(text, UiKit.INK, 14)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(line)
		var run_id := int(exam.get("run", 0))
		if arguable.has(run_id) and not _campaign_over:
			var argue := UiKit.button("Argue it", "Argue_%d" % run_id)
			UiKit.slim(argue)
			argue.tooltip_text = "Tell the examiner she was wrong. Free. It will not change her result."
			argue.pressed.connect(func() -> void: argue_requested.emit(run_id))
			row.add_child(argue)
		rows.add_child(row)
	return rows


## Under "On file": order an exam held in the guild, or go back to one open
## today; nominate them while the visiting examiner's nominations are open;
## petition for S once they are certified A.
func _exam_controls(column: VBoxContainer, adventurer: Dictionary, view: Dictionary) -> void:
	var stampable: bool = int(view["slots_left"]) > 0 and not view["campaign_over"]
	var row := UiKit.hbox(8)
	row.name = "ExamRow"
	column.add_child(row)
	var hint := UiKit.wrapped("", UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	hint.name = "ExamHint"
	var open_run := int(adventurer["open_run"])
	if open_run > 0:
		row.add_child(UiKit.label("Exam", UiKit.INK))
		var back := UiKit.button("Back to the exam", "BackToExam")
		back.pressed.connect(func() -> void: exam_open_requested.emit(open_run))
		row.add_child(back)
	else:
		row.add_child(UiKit.label("Exam", UiKit.INK))
		var ranks: Array = view["guild_exams"]
		var chosen := _rank_to_sit(adventurer, ranks, view["ranks"])
		var picker := OptionButton.new()
		picker.name = "ExamRank"
		picker.focus_mode = Control.FOCUS_NONE
		for letter: Variant in ranks:
			picker.add_item(str(letter))
			if str(letter) == chosen:
				picker.select(picker.item_count - 1)
		picker.disabled = _campaign_over
		row.add_child(picker)
		var order := UiKit.stamp_button("", "OrderExam")
		row.add_child(order)
		var describe := func(letter: String) -> void:
			var cost := int(view["exam_costs"].get(letter, 0))
			order.text = "Order exam (%d c)" % cost
			order.disabled = not stampable or int(view["desk_budget"]) < cost or adventurer["busy"]
			var authority: int = (view["ranks"] as Array).find(view["exam_authority"])
			if (view["ranks"] as Array).find(letter) > authority:
				hint.text = "Above your authority: Hugh Tallis will run the %s exam and sign it." % letter
			else:
				hint.text = "You run the %s exam and sign it." % letter
			if adventurer["busy"]:
				hint.text = "They have sat an exam today."
		describe.call(chosen)
		picker.item_selected.connect(func(index: int) -> void: describe.call(picker.get_item_text(index)))
		order.pressed.connect(func() -> void:
			exam_order_requested.emit(adventurer_id, picker.get_item_text(picker.selected)))
	column.add_child(hint)

	var examiner: Dictionary = view["examiner"]
	var nominated := ""
	for entry: Dictionary in examiner.get("nominations", []):
		if str(entry["id"]) == adventurer_id:
			nominated = str(entry["rank"])
	var certified := str(adventurer["certified"])
	var visit_row := UiKit.hbox(8)
	visit_row.name = "ExaminerRow"
	if examiner["open"] and nominated.is_empty():
		visit_row.add_child(UiKit.label("Examiner", UiKit.INK))
		var picker := OptionButton.new()
		picker.name = "NominateRank"
		picker.focus_mode = Control.FOCUS_NONE
		var above := (view["ranks"] as Array).find(certified if not certified.is_empty() else str(adventurer["rank_on_file"])) + 1
		for letter: String in ["C", "B", "A"]:
			picker.add_item(letter)
			if (view["ranks"] as Array).find(letter) == maxi(above, 2):
				picker.select(picker.item_count - 1)
		visit_row.add_child(picker)
		var nominate := UiKit.stamp_button("Nominate", "Nominate")
		nominate.tooltip_text = "Put them forward to the visiting examiner. The desk pays when they sit it."
		nominate.disabled = not stampable
		nominate.pressed.connect(func() -> void:
			nominate_requested.emit(adventurer_id, picker.get_item_text(picker.selected)))
		visit_row.add_child(nominate)
	elif not nominated.is_empty():
		visit_row.add_child(UiKit.wrapped("Nominated for the %s exam when %s comes." % [nominated, examiner["name"]],
			UiKit.INK, UiKit.SMALL_SIZE))
	if certified == "A":
		if adventurer["petitioned"]:
			visit_row.add_child(UiKit.label("Petition for S sent.", UiKit.INK_FAINT, UiKit.SMALL_SIZE))
		else:
			var petition := UiKit.stamp_button("Petition for S", "Petition")
			petition.tooltip_text = "Ask the examiner to set them the S exam on her next visit."
			petition.disabled = not stampable
			petition.pressed.connect(func() -> void: petition_requested.emit(adventurer_id))
			visit_row.add_child(petition)
	if visit_row.get_child_count() == 0:
		visit_row.free()
	else:
		column.add_child(visit_row)
		if examiner["open"]:
			column.add_child(UiKit.wrapped("%s comes on day %d. Nominations close on day %d." % [
				examiner["name"], examiner["start_day"], examiner["close_day"]], UiKit.INK_FAINT, UiKit.SMALL_SIZE))


## The exam to offer first: the rank above their certified one, or for the
## unexamined the rank on file, kept within the exams the guild holds.
static func _rank_to_sit(adventurer: Dictionary, held: Array, ranks: Array) -> String:
	if held.is_empty():
		return ""
	var at := 0
	if not str(adventurer["certified"]).is_empty():
		at = ranks.find(adventurer["certified"]) + 1
	elif not str(adventurer["rank_on_file"]).is_empty():
		at = ranks.find(adventurer["rank_on_file"])
	var letter := str(ranks[clampi(at, 0, ranks.size() - 1)])
	return letter if held.has(letter) else str(held.back() if at > ranks.find(held.back()) else held[0])
