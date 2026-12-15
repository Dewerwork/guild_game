extends "res://ui/paper/paper.gd"
## The adventurer file (UXD-7): pages in a folder. Its sections each start a
## page of their own: who they are, their record, their health, their kit
## and reports, the orders that can be sealed, and the clerk's own notes,
## which start with what they said at sign-up. It can lie on top of a form
## during a dealing; talking is done from the question sheet, never in the
## file. Writing in the notes never picks a choice on the sheet. A file
## pulled from the shelf for someone away or gone shows what is on file,
## without the orders.
##
## Stamps (L3): a rank stamp pressed anywhere on the file re-rates them, while
## the rank is unexamined; the guild seal goes in the box of an exam order, a
## nomination or a petition. The marks stay on the page they were pressed
## on, kept in the layout record. The assessment and the fitness slip lie in
## the Infirmary (L3-3).
##
## Exams: Order exam (sealed, the desk pays) for the ranks held in the guild;
## above the clerk's authority Hugh Tallis runs it. While the visiting
## examiner's nominations are open, Nominate (sealed) for C, B or A. Someone
## certified A may be petitioned for S (sealed). An examiner's result may be
## argued once (free).

signal file_update_requested(adventurer_id: String, field: String, value: String)
signal file_closed(adventurer_id: String, notes: String)
signal sit_with_requested(adventurer_id: String)
signal exam_order_requested(adventurer_id: String, rank: String)
signal exam_open_requested(run_id: int)
signal nominate_requested(adventurer_id: String, rank: String)
signal petition_requested(adventurer_id: String)
signal argue_requested(run_id: int)
signal stone_requested(adventurer_id: String, stone_id: String)

const InfirmaryDialog := preload("res://ui/views/rooms/infirmary_paper.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")
const Choices := preload("res://ui/paper/choices.gd")
const NotesPage := preload("res://ui/paper/notes_page.gd")
const Blank := preload("res://ui/paper/blank.gd")
const Portraits := preload("res://ui/art/portraits.gd")
const Figures := preload("res://ui/art/figures.gd")
const TickBox := preload("res://ui/paper/tick_box.gd")

## How many notes pages a file may run to.
const MAX_NOTES_PAGES := 4
## The width of a tag's name beside its skills ("Heavy combat:").
const SKILL_TAG_WIDTH := 120.0

var adventurer_id: String = ""
## Whether the file is of someone in town, who can be given orders.
var in_town: bool = true
## The file itself: the marks pressed on it are kept by page.
var pages: Control
var _notes: NotesPage
var _more_notes: Array[Blank] = []
var _campaign_over: bool = false


func _init() -> void:
	super("file")
	name = "AdventurerFile"
	outside_puts_down = false
	pages = self


## Opens the file. `here` is false for someone away or gone: the file shows
## what is on file, without the orders.
func open_file(adventurer: Dictionary, view: Dictionary, here: bool = true) -> void:
	var same := visible and adventurer_id == str(adventurer["id"])
	var kept_marks := _marks.duplicate(true) if same else {}
	clear()
	adventurer_id = str(adventurer["id"])
	in_town = here
	_campaign_over = view["campaign_over"]
	_who(adventurer, view)
	_record(adventurer, view)
	_health(adventurer)
	_kit_and_reports(adventurer)
	if in_town:
		_orders(adventurer, view)
	_notes_pages(adventurer)
	open()
	if same:
		show_marks(kept_marks)


# --- Who they are --------------------------------------------------------------


func _who(adventurer: Dictionary, view: Dictionary) -> void:
	add_heading("Adventurer file")
	var top := UiKit.hbox(15)
	top.add_child(_portrait(adventurer))
	var column := UiKit.vbox(0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(column)
	var name_label := UiKit.title(str(adventurer["name"]), UiKit.INK, 17)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(name_label)
	var rank_label := UiKit.wrapped("Rank on file: %s (claimed %s)" % [adventurer["rank_line"], adventurer["claimed_rank"]],
		UiKit.STAMP_RED if adventurer["examined"] else UiKit.INK, SMALL_PRINT)
	rank_label.name = "RankLine"
	if adventurer["examined"]:
		rank_label.add_theme_font_override("font", UiKit.bold_font())
	column.add_child(rank_label)
	var signed := int(adventurer["signed_day"])
	var facts := "%s, aged %d" % [adventurer["people"], adventurer["age"]] if int(adventurer["age"]) > 0 else ""
	if signed > 0:
		facts += (", " if not facts.is_empty() else "") + "signed on day %d" % signed
	facts += (", " if not facts.is_empty() else "") + "earned %d copper" % adventurer["earned"]
	column.add_child(UiKit.wrapped(facts, UiKit.INK_FAINT, SMALL_PRINT))
	add_block(top)

	var class_block := UiKit.vbox(0)
	var class_text := "Class on file"
	if adventurer["claimed_class"] != adventurer["class"]:
		class_text += " (says %s)" % adventurer["claimed_class"]
	class_block.add_child(UiKit.label(class_text, UiKit.PRINT_FADED, SMALL_PRINT))
	class_block.add_child(_picker("FileClass", view["classes"], str(adventurer["class"]), "class"))
	add_block(class_block)
	_skills(adventurer)
	_attributes(adventurer)

	var condition := str(adventurer["condition"])
	var condition_text := "%s, %s" % [condition, str(adventurer["fatigue"]).to_lower()]
	if adventurer["waiting_debrief"]:
		condition_text += ", back and waiting for a debrief"
	if adventurer["in_bed"]:
		condition_text += ", in a bed in the infirmary"
	if int(adventurer["open_run"]) > 0:
		condition_text += ", sitting an exam today"
	elif adventurer["busy"]:
		condition_text += ", busy with an exam until tomorrow"
	add_block(field("Condition", UiKit.wrapped(condition_text,
		UiKit.condition_color(condition) if condition != "Healthy" else UiKit.INK, SMALL_PRINT)))
	if not str(adventurer["description"]).is_empty():
		add_text(str(adventurer["description"]), "faint")
	var company: Array = adventurer.get("company", [])
	if not company.is_empty():
		var listed := str(company[0]) if company.size() == 1 else "%s and %s" % [
			", ".join(PackedStringArray(company.slice(0, company.size() - 1))), company[company.size() - 1]]
		var company_line := UiKit.wrapped("Keeps company with %s." % listed, UiKit.INK, SMALL_PRINT)
		company_line.name = "Company"
		add_block(company_line)
	var promises: Array = adventurer.get("promises", [])
	if not promises.is_empty():
		var promised := UiKit.vbox(0)
		promised.name = "Promises"
		promised.add_child(_caption("Promises"))
		for words: Variant in promises:
			promised.add_child(UiKit.wrapped(str(words), UiKit.INK, SMALL_PRINT))
		add_block(promised)
	# A rank stamp pressed anywhere on the file re-rates them (L3).
	var rank_now := str(adventurer["rank_on_file"]) if not str(adventurer["rank_on_file"]).is_empty() else str(adventurer["claimed_rank"])
	var rank_box := StampBox.new("FileRank", StampBox.rank_stamps(), "Rank: %s" % rank_now)
	rank_box.area = self
	if not in_town or _campaign_over:
		rank_box.set_ready(false)
	elif adventurer["examined"]:
		rank_box.set_ready(false, "Certified: only an exam changes it")
	rank_box.pressed_with.connect(func(stamp: String, _at: Vector2) -> void:
		file_update_requested.emit(adventurer_id, "rank", stamp))
	set_foot(rank_box)


## Their skills as the clerk's file has them, with the dispatch puzzle on
## (K1; brief 6.5): a line for each tag, each of its skills proven in ink,
## claimed in pencil, or an empty box for one the clerk knows nothing of.
func _skills(adventurer: Dictionary) -> void:
	var rows: Array = adventurer.get("skills", [])
	if rows.is_empty():
		return
	var block := UiKit.vbox(0)
	block.name = "Skills"
	block.add_child(_caption(str(adventurer.get("skills_heading", "Skills"))))
	for row: Dictionary in rows:
		# The tag in a column of its own; its three skills wrap beside it.
		var tag_row := HBoxContainer.new()
		tag_row.add_theme_constant_override("separation", 9)
		var tag := UiKit.label("%s:" % row["tag"], UiKit.PRINT_FADED, SMALL_PRINT)
		tag.custom_minimum_size.x = SKILL_TAG_WIDTH
		tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		tag_row.add_child(tag)
		var line := HFlowContainer.new()
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_theme_constant_override("h_separation", 9)
		tag_row.add_child(line)
		for skill: Dictionary in row["skills"]:
			match str(skill["state"]):
				"proven":
					var proven := UiKit.label("%s %d" % [skill["name"], int(skill["level"])], UiKit.INK, SMALL_PRINT)
					# With what the clerk knows on (K6), the day and the way it was proven.
					if not str(skill.get("since", "")).is_empty():
						var cell := UiKit.hbox(3)
						cell.add_child(proven)
						cell.add_child(UiKit.label("(%s)" % skill["since"], UiKit.INK_FAINT, SMALL_PRINT))
						line.add_child(cell)
					else:
						line.add_child(proven)
				"claimed":
					line.add_child(UiKit.hand("%s %d" % [skill["name"], int(skill["level"])], SMALL_PRINT))
				_:
					var blank := TickBox.new(str(skill["name"]))
					blank.disabled = true
					blank.mouse_filter = Control.MOUSE_FILTER_IGNORE
					blank.keep_on_one_line()
					line.add_child(blank)
		block.add_child(tag_row)
	add_block(block)


## Their attributes as the stones read them (dispatch puzzle K6): a number
## in ink for each read, an empty box for one never read, and an odd
## reading's words in the clerk's hand where its number would be.
func _attributes(adventurer: Dictionary) -> void:
	var rows: Array = adventurer.get("attribute_rows", [])
	if rows.is_empty():
		return
	var block := UiKit.vbox(0)
	block.name = "Attributes"
	block.add_child(_caption(str(adventurer.get("attributes_heading", "Attributes"))))
	var line := HFlowContainer.new()
	line.add_theme_constant_override("h_separation", 9)
	block.add_child(line)
	var odd_lines: Array[Control] = []
	for row: Dictionary in rows:
		if not str(row["odd"]).is_empty():
			line.add_child(UiKit.hand("%s ?" % row["name"], SMALL_PRINT))
			var words := UiKit.hand("%s: %s" % [row["name"], row["odd"]], SMALL_PRINT)
			words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			odd_lines.append(words)
		elif int(row["score"]) >= 0:
			line.add_child(UiKit.label("%s %d" % [row["name"], int(row["score"])], UiKit.INK, SMALL_PRINT))
		else:
			var blank := TickBox.new(str(row["name"]))
			blank.disabled = true
			blank.mouse_filter = Control.MOUSE_FILTER_IGNORE
			blank.keep_on_one_line()
			line.add_child(blank)
	for words: Control in odd_lines:
		block.add_child(words)
	var read := UiKit.wrapped(str(adventurer.get("attributes_read", "")), UiKit.INK_FAINT, SMALL_PRINT)
	read.name = "AttributesRead"
	block.add_child(read)
	add_block(block)


# --- Their record --------------------------------------------------------------


func _record(adventurer: Dictionary, view: Dictionary) -> void:
	start_page()
	add_section("Past quests")
	var history: Array = adventurer["history"]
	if history.is_empty():
		add_text("None yet.", "faint")
	for entry: Dictionary in history:
		add_block(UiKit.wrapped("Day %d: %s. %s, came back %s" % [
			entry["day"], entry["quest"], entry["outcome"], entry["condition"]], UiKit.INK, SMALL_PRINT))
	var exams: Array = adventurer["exams"]
	if not exams.is_empty():
		add_section("Exams")
		_exam_rows(exams, view)
	var readings: Array = adventurer.get("readings", [])
	if not readings.is_empty() or bool(adventurer.get("cannot_read", false)):
		add_section("Readings")
		_reading_rows(readings, bool(adventurer.get("cannot_read", false)))
	var yard_log: Array = adventurer.get("yard_log", [])
	var training: Dictionary = adventurer.get("training", {})
	if not yard_log.is_empty() or not training.is_empty():
		var title := add_section("Yard log")
		title.name = "YardLog"
		if not training.is_empty():
			add_block(UiKit.wrapped("Training at %s until the end of week %d." % [training["focus"], int(training["until_week"])],
				UiKit.INK_FAINT, SMALL_PRINT))
		for entry: Dictionary in yard_log:
			add_block(UiKit.wrapped("Week %d: %s" % [int(entry["week"]), entry["line"]], UiKit.INK, SMALL_PRINT))
	# Training a skill a level (dispatch puzzle K8), while they are at it.
	var skill_training: Dictionary = adventurer.get("skill_training", {})
	if not skill_training.is_empty():
		add_section("Training")
		var said := UiKit.wrapped(str(skill_training["text"]), UiKit.INK, SMALL_PRINT)
		said.name = "SkillTraining"
		add_block(said)


# --- Their health --------------------------------------------------------------


func _health(adventurer: Dictionary) -> void:
	var conditions: Array = adventurer["conditions"]
	if conditions.is_empty() and not adventurer["held"] and not adventurer["signed_fit"]:
		return
	start_page()
	var title := add_section("Health")
	title.name = "Health"
	for cond: Dictionary in conditions:
		add_block(UiKit.wrapped(InfirmaryDialog.condition_text(cond), UiKit.INK, SMALL_PRINT))
	var clearance := UiKit.wrapped(InfirmaryDialog.clearance_text(adventurer),
		UiKit.INK_WARN if adventurer["held"] else UiKit.INK_FAINT, SMALL_PRINT)
	clearance.name = "Clearance"
	add_block(clearance)
	if in_town and conditions.any(func(cond: Dictionary) -> bool: return cond["kind"] == "mind"):
		var sit := UiKit.button("Sit with them", "SitWith")
		sit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		sit.disabled = _campaign_over
		sit.pressed.connect(func() -> void: sit_with_requested.emit(adventurer_id))
		add_block(sit)
		add_text("Free, once a day. Eases a hurt of the mind a step.", "faint")


# --- Kit and reports -----------------------------------------------------------


func _kit_and_reports(adventurer: Dictionary) -> void:
	start_page()
	add_section("Kit")
	var kit: Array = adventurer["kit"]
	var kit_words := PackedStringArray()
	for item: Dictionary in kit:
		var word := str(item["item"])
		if not str(item["state"]).is_empty():
			word += " (%s)" % item["state"]
		kit_words.append(word)
	var kit_line := UiKit.wrapped(", ".join(kit_words) if not kit_words.is_empty() else "Nothing of note.", UiKit.INK, SMALL_PRINT)
	kit_line.name = "Kit"
	add_block(kit_line)
	# Reports, newest first: the latest in full, the rest by title.
	var reports: Array = adventurer["reports"]
	if not reports.is_empty():
		var title := add_section("Reports")
		title.name = "Reports"
		InfirmaryDialog.add_report(self, reports[0])
		for older: Dictionary in reports.slice(1, 4):
			add_block(UiKit.wrapped("Day %d: %s" % [older["day"], older["title"]], UiKit.INK_FAINT, SMALL_PRINT))


# --- Notes ---------------------------------------------------------------------


## The clerk's own notes: ruled pages in the clerk's hand. What does not fit
## one page runs on to the next.
func _notes_pages(adventurer: Dictionary) -> void:
	start_page()
	add_section("Your notes")
	_notes = NotesPage.new("Notes")
	_notes.text = str(adventurer["notes"])
	_notes.placeholder_text = "Anything to remember about them."
	_notes.editable = true
	add_block(_notes)
	_more_notes.clear()
	for i: int in range(1, MAX_NOTES_PAGES):
		start_page()
		var more := Blank.new("Notes_%d" % (i + 1))
		more.lines = NotesPage.PAGE_LINES + 2
		more.first_line = NotesPage.PAGE_LINES + (i - 1) * (NotesPage.PAGE_LINES + 2)
		more.editable = false
		more.gui_input.connect(func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click != null and click.pressed:
				_notes.start())
		add_block(more)
		_more_notes.append(more)
	_notes.text_changed.connect(func(_text: String) -> void: _show_more_notes())
	_show_more_notes()


## A notes page after the first is there only while the notes run on to it:
## until then it and its page break are out of the file altogether.
func _show_more_notes() -> void:
	# The lines are counted at the page's width: asked before the page is
	# laid out, a page of no width yet would count every word as a line.
	var written := _notes.written_lines(page_width()).size()
	for more: Blank in _more_notes:
		more.text = _notes.text
		var on := written > more.first_line
		if more.visible != on:
			more.visible = on
			# Its page-break marker goes with it.
			var marker := body.get_child(more.get_index() - 1) as Control
			if marker != null and marker.has_meta("new_page"):
				marker.visible = on


## A printed list of options for changing what is on file. Ringing another
## asks the main screen to change it; the file is redrawn after.
func _picker(node_name: String, options: Array, chosen: String, key: String) -> Choices:
	var picker := Choices.new(node_name)
	for option: Variant in options:
		picker.add_item(str(option))
		if str(option) == chosen:
			picker.select(picker.item_count - 1)
	# Only the file of someone in town can be changed.
	picker.disabled = _campaign_over or not in_town
	picker.item_selected.connect(func(index: int) -> void:
		file_update_requested.emit(adventurer_id, key, picker.get_item_text(index)))
	return picker


## Their likeness, as if clipped to the file.
func _portrait(adventurer: Dictionary) -> Control:
	var id := str(adventurer["id"])
	var drawn := str(adventurer.get("look", ""))
	var face := UiKit.picture(Portraits.bust(id, Figures.look_for(id), drawn if not drawn.is_empty() else str(adventurer["condition"]),
		str(adventurer["class"])))
	face.name = "Portrait"
	face.custom_minimum_size = Vector2(128, 128)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return face


func _caption(text: String) -> Label:
	var out := UiKit.label(text, UiKit.PRINT_FADED, SMALL_PRINT)
	return out


func show_error(text: String) -> void:
	note(text)


## A word that is not a refusal, such as what the examiner said.
func show_note(text: String) -> void:
	note(text)


func notes_text() -> String:
	return _notes.text if _notes != null and is_instance_valid(_notes) else ""


## Closes the file and hands back the notes so they can be kept.
func close_file() -> void:
	if not visible:
		return
	var notes := notes_text()
	var closing_id := adventurer_id
	close()
	file_closed.emit(closing_id, notes)


func put_away() -> void:
	close_file()
	put_down.emit()


# --- Exams ------------------------------------------------------------------------


## Each exam on file: the day, the rank, the result in words, and who signed
## it. An examiner's result not yet argued may be.
func _exam_rows(exams: Array, view: Dictionary) -> void:
	var arguable := {}
	for result: Dictionary in view["examiner"]["results"]:
		if not result["argued"]:
			arguable[int(result["run_id"])] = true
	var first := true
	for exam: Dictionary in exams:
		var text := "Day %d: %s exam%s. %s. Signed %s" % [exam["day"], exam["rank"],
			", re-examined" if exam.get("reexam", false) else "", exam["words"], exam["signed_by"]]
		var row := UiKit.vbox(0)
		if first:
			row.name = "Exams"
			first = false
		row.add_child(UiKit.wrapped(text, UiKit.INK, SMALL_PRINT))
		var run_id := int(exam.get("run", 0))
		if arguable.has(run_id) and not _campaign_over:
			var argue := UiKit.button("Argue it", "Argue_%d" % run_id)
			argue.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			argue.pressed.connect(func() -> void: argue_requested.emit(run_id))
			row.add_child(argue)
		add_block(row)


## The Readings table (R4): each attribute test on file, newest first, with
## its band, day, test and proctor, every reason that pulled it, and a note
## once an exam passed since may have made it stale.
func _reading_rows(readings: Array, cannot_read: bool) -> void:
	var first := true
	if cannot_read:
		var cannot := UiKit.wrapped("Cannot read.", UiKit.INK_WARN, SMALL_PRINT)
		cannot.name = "Readings"
		first = false
		add_block(cannot)
	for reading: Dictionary in readings:
		var rows := UiKit.vbox(0)
		if first:
			rows.name = "Readings"
			first = false
		var line := UiKit.wrapped("%s: %s. Day %d, %s, signed %s" % [str(reading["attribute"]).capitalize(),
			reading["reading"], int(reading["day"]), reading["format"], reading["proctor"]], UiKit.INK, SMALL_PRINT)
		line.name = "Reading_%s" % reading["attribute"]
		rows.add_child(line)
		for reason: Variant in reading.get("reasons", []):
			rows.add_child(UiKit.wrapped("    %s" % reason, UiKit.INK_FAINT, SMALL_PRINT))
		if bool(reading.get("stale", false)):
			rows.add_child(UiKit.wrapped("    %s" % reading["note"], UiKit.INK_WARN, SMALL_PRINT))
		add_block(rows)


## The orders that can be sealed from the file: an exam held in the guild
## (or the way back to one open today); a nomination while the visiting
## examiner's nominations are open; a petition for S once certified A. Each
## is a printed order line with its seal box.
func _orders(adventurer: Dictionary, view: Dictionary) -> void:
	start_page()
	var title := add_section("Orders")
	title.name = "Orders"
	var open_run := int(adventurer["open_run"])
	if open_run > 0:
		var back := UiKit.button("Back to the exam", "BackToExam")
		back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		back.pressed.connect(func() -> void: exam_open_requested.emit(open_run))
		add_block(back)
	else:
		var ranks: Array = view["guild_exams"]
		var chosen := _rank_to_sit(adventurer, ranks, view["ranks"])
		var block := UiKit.vbox(0)
		block.name = "ExamRow"
		block.add_child(UiKit.label("Exam order: the rank to sit", UiKit.PRINT_FADED, SMALL_PRINT))
		var picker := Choices.new("ExamRank")
		for letter: Variant in ranks:
			picker.add_item(str(letter))
			if str(letter) == chosen:
				picker.select(picker.item_count - 1)
		picker.disabled = _campaign_over
		block.add_child(picker)
		# The exam order: the guild seal in its box orders it (L3-3).
		var order := StampBox.new("OrderExam", ["seal"], "Guild seal")
		block.add_child(order)
		var fee := UiKit.label("", UiKit.PRINT_FADED, SMALL_PRINT)
		fee.name = "ExamFee"
		block.add_child(fee)
		var hint := UiKit.wrapped("", UiKit.INK_FAINT, SMALL_PRINT)
		hint.name = "ExamHint"
		block.add_child(hint)
		var describe := func(letter: String) -> void:
			var cost := int(view["exam_costs"].get(letter, 0))
			fee.text = "Fee for the %s exam: %d c" % [letter, cost]
			order.set_ready(true)
			if _campaign_over:
				order.set_ready(false, "The campaign is over.")
			elif adventurer["busy"]:
				order.set_ready(false, "They have sat an exam today.")
			elif int(view["desk_budget"]) < cost:
				order.set_ready(false, "The desk budget cannot cover it.")
			var authority: int = (view["ranks"] as Array).find(view["exam_authority"])
			if (view["ranks"] as Array).find(letter) > authority:
				hint.text = "Above your authority: %s will run the %s exam and sign it." % [StaffNames.short("examiner"), letter]
			else:
				hint.text = "You run the %s exam and sign it." % letter
			if adventurer["busy"]:
				hint.text = "They have sat an exam today."
		describe.call(chosen)
		picker.item_selected.connect(func(index: int) -> void: describe.call(picker.get_item_text(index)))
		order.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void:
			exam_order_requested.emit(adventurer_id, picker.get_item_text(picker.selected)))
		add_block(block)

	var examiner: Dictionary = view["examiner"]
	var nominated := ""
	for entry: Dictionary in examiner.get("nominations", []):
		if str(entry["id"]) == adventurer_id:
			nominated = str(entry["rank"])
	var certified := str(adventurer["certified"])
	if examiner["open"] and nominated.is_empty():
		var block := UiKit.vbox(0)
		block.name = "ExaminerRow"
		block.add_child(UiKit.label("Nomination to the visiting examiner", UiKit.PRINT_FADED, SMALL_PRINT))
		var picker := Choices.new("NominateRank")
		var above := (view["ranks"] as Array).find(certified if not certified.is_empty() else str(adventurer["rank_on_file"])) + 1
		for letter: String in ["C", "B", "A"]:
			picker.add_item(letter)
			if (view["ranks"] as Array).find(letter) == maxi(above, (view["ranks"] as Array).find("C")):
				picker.select(picker.item_count - 1)
		block.add_child(picker)
		# The nomination form: the guild seal in its box puts them forward.
		var nominate := StampBox.new("Nominate", ["seal"], "Guild seal")
		if _campaign_over:
			nominate.set_ready(false, "The campaign is over.")
		nominate.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void:
			nominate_requested.emit(adventurer_id, picker.get_item_text(picker.selected)))
		block.add_child(nominate)
		block.add_child(UiKit.wrapped("%s comes on day %d. Nominations close on day %d. The desk pays when they sit it." % [
			examiner["name"], examiner["start_day"], examiner["close_day"]], UiKit.INK_FAINT, SMALL_PRINT))
		add_block(block)
	elif not nominated.is_empty():
		var said := UiKit.wrapped("Nominated for the %s exam when %s comes." % [nominated, examiner["name"]], UiKit.INK, SMALL_PRINT)
		said.name = "ExaminerRow"
		add_block(said)
	if certified == "A":
		if adventurer["petitioned"]:
			add_block(UiKit.label("Petition for S sent.", UiKit.INK_FAINT, SMALL_PRINT))
		else:
			# The S petition: the guild seal in its box sends it.
			var block := UiKit.vbox(0)
			block.add_child(UiKit.wrapped("Petition for S: ask the examiner to set them the S exam on her next visit.",
				UiKit.PRINT_FADED, SMALL_PRINT))
			var petition := StampBox.new("Petition", ["seal"], "Guild seal")
			if _campaign_over:
				petition.set_ready(false, "The campaign is over.")
			petition.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: petition_requested.emit(adventurer_id))
			block.add_child(petition)
			add_block(block)
	_stone_order(adventurer)


## Reading them again with a better stone (K6): the stones the desk has, and
## the guild seal in the box reads them with the one ringed.
func _stone_order(adventurer: Dictionary) -> void:
	var stones: Array = adventurer.get("stone_options", [])
	if stones.is_empty():
		return
	var block := UiKit.vbox(0)
	block.name = "StoneRow"
	block.add_child(UiKit.label(str(adventurer.get("stones_heading", "Read again with a stone")), UiKit.PRINT_FADED, SMALL_PRINT))
	var picker := Choices.new("StonePick")
	for stone: Dictionary in stones:
		picker.add_item(str(stone["option"]), str(stone["id"]), "Stone_%s" % stone["id"])
	block.add_child(picker)
	var order := StampBox.new("ReadStone", ["seal"], "Guild seal")
	block.add_child(order)
	var hint := UiKit.wrapped("", UiKit.INK_FAINT, SMALL_PRINT)
	hint.name = "StoneHint"
	block.add_child(hint)
	var describe := func(index: int) -> void:
		var stone: Dictionary = stones[clampi(index, 0, stones.size() - 1)]
		hint.text = str(stone["text"]) if bool(stone["ready"]) else str(stone["why"])
		if _campaign_over:
			order.set_ready(false, "The campaign is over.")
		elif index < 0:
			order.set_ready(false, "Ring a stone first")
		else:
			order.set_ready(bool(stone["ready"]), str(stone["why"]))
	picker.select(0)
	describe.call(0)
	picker.item_selected.connect(func(index: int) -> void: describe.call(index))
	order.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void:
		stone_requested.emit(adventurer_id, str(picker.selected_id())))
	add_block(block)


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
