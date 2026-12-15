extends "res://ui/paper/paper.gd"
## The sign-up form (UXD-7): a guild form that fills itself in as the
## applicant talks. They stand in the talk view's left half and the clerk
## asks from the question sheet; this paper lies between them on the desk.
## The clerk's own judgement, the class and the rank to put on file, goes on
## the form directly: the class ringed, the rank stamped. The applicant
## reacts to each. They may sit The Mark, the F exam, here (sealed, paid from
## the desk budget), and the clerk runs it. Sign is sealed and needs a class
## and a rank; the file starts with what is on the form.
##
## Reads only conversation_view() and view().

signal class_requested(adventurer_id: String, cls: String)
signal rating_requested(adventurer_id: String, rating: String)
signal sign_requested(adventurer_id: String)
signal mark_requested(adventurer_id: String)
signal mark_open_requested(run_id: int)
signal closed

const StampBox := preload("res://ui/desk/stamp_box.gd")
const Choices := preload("res://ui/paper/choices.gd")

var adventurer_id: String = ""
## The sign-up form's paper, where the SIGNED and ORDERED stamps land.
var form_panel: Control
## How long a newly filled line on the form glows. Tests may set 0.
var flash_seconds: float = 0.6

var _error: String = ""
var _last_form: Dictionary = {}
var _stamping: bool = false


func _init() -> void:
	super("form", true)
	name = "SignUpFormPaper"
	outside_puts_down = false
	form_panel = self
	put_down.connect(func() -> void: closed.emit())


## Opens on an applicant.
func open_for(talk: Dictionary, view: Dictionary, _looks_like: String = "") -> void:
	var form: Dictionary = talk["form"]
	adventurer_id = str(form["id"])
	_last_form = {}
	_error = ""
	_stamping = false
	show_view(talk, view)
	open()


func show_view(talk: Dictionary, view: Dictionary) -> void:
	var form: Dictionary = talk["form"]
	clear()
	_show_form(form, talk, view)
	_show_foot(form, talk, view)
	_last_form = form.duplicate(true)


func show_error(text: String) -> void:
	_error = text
	note(text)


## Holds every control still while a stamp shows.
func set_stamping(on: bool) -> void:
	_stamping = on
	for node: Node in find_children("*", "BaseButton", true, false):
		(node as BaseButton).disabled = on or (node as BaseButton).disabled


func close() -> void:
	super()
	adventurer_id = ""


func close_dialog() -> void:
	close()
	closed.emit()


# --- The form ------------------------------------------------------------------


func _show_form(form: Dictionary, talk: Dictionary, view: Dictionary) -> void:
	var heading := add_heading("Sign-up form")
	heading.get_parent().name = "SignUpForm"
	if not form["open"]:
		add_text("Hear them out first.", "faint")
		return
	add_block(UiKit.title(str(form["name"]), UiKit.INK, 15))
	add_block(field("People and age", UiKit.wrapped("%s, aged %d" % [form["people"], form["age"]], UiKit.INK, SMALL_PRINT)))
	add_block(field("Says they are", UiKit.wrapped("%s, %s-rank" % [form["claimed_class"], form["claimed_rank"]],
		UiKit.INK, SMALL_PRINT)))
	var can_edit: bool = not talk["ended"] and not view["campaign_over"]
	add_block(_class_block(form, can_edit))
	if not str(form["mark_result"]).is_empty():
		var mark := UiKit.label("The Mark: %s" % form["mark_result"], UiKit.STAMP_RED, SMALL_PRINT)
		mark.name = "MarkResult"
		mark.add_theme_font_override("font", UiKit.bold_font())
		_line(mark, "mark_result", form)

	add_section("In their own words")
	var notes: Array = form["notes"]
	if notes.is_empty():
		add_text("Nothing noted yet.", "faint")
	var old_notes: Array = _last_form.get("notes", [])
	for i: int in range(notes.size()):
		var written := UiKit.wrapped("“%s”" % notes[i], UiKit.INK, SMALL_PRINT)
		add_block(written)
		if not _last_form.is_empty() and i >= old_notes.size():
			_flash(written)


## The twelve classes printed, the one on the form ringed.
func _class_block(form: Dictionary, can_edit: bool) -> Control:
	var box := UiKit.vbox(0)
	box.add_child(UiKit.label("Class on file", UiKit.PRINT_FADED, SMALL_PRINT))
	var picks := Choices.new("FormClass")
	for cls: String in form["classes"]:
		picks.add_item(cls, cls, "FormClass_%s" % cls)
	picks.select_id(str(form["class"]))
	picks.disabled = not can_edit
	picks.chosen.connect(func(cls: Variant) -> void: class_requested.emit(adventurer_id, str(cls)))
	box.add_child(picks)
	if _changed(form, "class"):
		_flash(picks)
	return box


func _line(control: Control, key: String, form: Dictionary) -> void:
	add_block(control)
	if _changed(form, key):
		_flash(control)


func _changed(form: Dictionary, key: String) -> bool:
	if _last_form.is_empty() or not _last_form.get("open", false):
		return false
	return form.get(key) != _last_form.get(key)


func _flash(control: Control) -> void:
	if flash_seconds <= 0.0:
		return
	control.modulate = Color(1.0, 0.75, 0.35)
	var glow := func() -> void:
		control.create_tween().tween_property(control, "modulate", Color.WHITE, flash_seconds)
	if control.is_inside_tree():
		glow.call()
	else:
		control.ready.connect(glow)


# --- The foot: the rank box, The Mark and Sign ----------------------------------


func _show_foot(form: Dictionary, talk: Dictionary, view: Dictionary) -> void:
	if not form["open"] or talk["ended"]:
		note(_error)
		return
	var can_edit: bool = not view["campaign_over"]
	var column := UiKit.vbox(3)
	var row := UiKit.hbox(15)
	row.name = "Seals"
	column.add_child(row)
	# The rank on file: a box where a rank stamp goes, though a press
	# anywhere on the form counts.
	var rated := str(form["rating"])
	var rank := StampBox.new("FormRank", StampBox.rank_stamps(), "Rank" if rated.is_empty() else "Rank: %s" % rated)
	rank.show_mark(rated)
	rank.area = self
	if not can_edit:
		rank.set_ready(false)
	rank.pressed_with.connect(func(stamp: String, _at: Vector2) -> void: rating_requested.emit(adventurer_id, stamp))
	row.add_child(rank)
	if _changed(form, "rating"):
		_flash(rank)
	if int(form["mark_run"]) > 0:
		var back := UiKit.button("Back to The Mark", "BackToMark")
		back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		back.pressed.connect(func() -> void: mark_open_requested.emit(int(form["mark_run"])))
		row.add_child(back)
	elif str(form["mark_result"]).is_empty():
		# The Mark's box: the seal here has them sit the F exam now (L3-4).
		var cost := int(form["mark_cost"])
		var mark := StampBox.new("SitMark", ["seal"], "The Mark")
		if view["campaign_over"]:
			mark.set_ready(false)
		elif int(view["desk_budget"]) < cost:
			mark.set_ready(false, "The desk budget cannot cover it")
		elif _stamping:
			mark.set_ready(false)
		mark.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: mark_requested.emit(adventurer_id))
		row.add_child(mark)
		var fee := UiKit.label("Fee for The Mark: %d c" % cost, UiKit.PRINT_FADED, SMALL_PRINT)
		fee.name = "MarkFee"
		column.add_child(fee)
	var missing: Array[String] = []
	if str(form["class"]).is_empty():
		missing.append("a class")
	if rated.is_empty():
		missing.append("a rank")
	# The Sign box: the seal here signs them; it uses a time slot.
	var sign_box := StampBox.new("SignForm", ["seal"], "Guild seal")
	if view["campaign_over"]:
		sign_box.set_ready(false, "The campaign is over.")
	elif not missing.is_empty():
		sign_box.set_ready(false, "Needs %s" % " and ".join(PackedStringArray(missing)))
	elif _stamping:
		sign_box.set_ready(false, "Signed")
	sign_box.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: sign_requested.emit(adventurer_id))
	row.add_child(sign_box)
	set_foot(column)
	var hint := _error
	if hint.is_empty() and missing.is_empty() and Segments.left_for(view, "sign_up") <= 0:
		hint = "No time slots left today to sign them."
	note(hint)
