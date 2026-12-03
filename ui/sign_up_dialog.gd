extends "res://ui/desk/desk_paper.gd"
## Seeing an applicant at the counter (L2): they stand at the talking spot and
## talk in bubbles, the clerk asks on the notepad, and the sign-up form lies on
## the desk and fills itself in as they talk. The clerk's own
## judgement, the class and the rank to put on file, goes on the form directly,
## and the applicant reacts to each. They may sit The Mark, the F exam, here
## (stamped, paid from the desk budget), and the clerk runs it. Sign is stamped
## and needs a class and a rank; the file starts with what is on the form.
##
## Reads only conversation_view() and view().

signal class_requested(adventurer_id: String, cls: String)
signal rating_requested(adventurer_id: String, rating: String)
signal sign_requested(adventurer_id: String)
signal mark_requested(adventurer_id: String)
signal mark_open_requested(run_id: int)
signal closed

const Figures := preload("res://ui/art/figures.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")

var adventurer_id: String = ""
## The sign-up form's paper, where the SIGNED and ORDERED stamps land.
var form_panel: PanelContainer
## How long a newly filled line on the form glows. Tests may set 0.
var flash_seconds: float = 0.6

var _face: TextureRect
var _name: Label
var _about: Label
var _mood: Label
var _form: VBoxContainer
var _error: Label
var _buttons: HBoxContainer
## The two boxes the guild seal goes in: The Mark, and Sign (L3-4).
var _seals: HBoxContainer
var _last_form: Dictionary = {}
var _stamping: bool = false


func _init() -> void:
	super(860.0)
	name = "SignUpFormPaper"
	var header := UiKit.hbox(14)
	head.add_child(header)
	var frame := PanelContainer.new()
	var box := UiKit.style(Color(0.776, 0.690, 0.537), Color(UiKit.INK, 0.55), 3)
	box.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", box)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(frame)
	_face = UiKit.picture(null)
	_face.name = "ApplicantFace"
	frame.add_child(_face)
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(who)
	_name = UiKit.heading("")
	_name.add_theme_font_size_override("font_size", UiKit.fs(22))
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	who.add_child(_name)
	_about = UiKit.wrapped("Wants to sign up with the guild", UiKit.INK_FAINT)
	who.add_child(_about)
	_mood = UiKit.label("", UiKit.INK_FAINT, UiKit.TITLE_SIZE)
	_mood.name = "Mood"
	_mood.add_theme_font_override("font", UiKit.bold_font())
	_mood.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_mood)
	head.add_child(heading_rule())

	# The form scrolls as the paper's middle.
	form_panel = PanelContainer.new()
	var form_box := UiKit.style(Color(1, 1, 1, 0.35), Color(UiKit.INK, 0.45), 12)
	form_box.set_corner_radius_all(2)
	form_panel.add_theme_stylebox_override("panel", form_box)
	form_panel.name = "SignUpForm"
	form_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(form_panel)
	_form = UiKit.vbox(5)
	form_panel.add_child(_form)

	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	foot.add_child(_error)
	_buttons = UiKit.hbox(10)
	foot.add_child(_buttons)
	_seals = UiKit.hbox(10)
	_seals.name = "Seals"
	foot.add_child(_seals)


## Opens on an applicant. The dialog keeps its parts between applicants.
func open_for(talk: Dictionary, view: Dictionary, looks_like: String) -> void:
	var form: Dictionary = talk["form"]
	adventurer_id = str(form["id"])
	_face.texture = Figures.bust(looks_like, Figures.look_for(adventurer_id), "Healthy", 3)
	_last_form = {}
	_error.text = ""
	_stamping = false
	show_view(talk, view)
	visible = true


func show_view(talk: Dictionary, view: Dictionary) -> void:
	var form: Dictionary = talk["form"]
	_name.text = str(form["name"])
	var mood := str(talk.get("mood", ""))
	_mood.text = mood
	_mood.add_theme_color_override("font_color", UiKit.mood_color(mood))
	_show_form(form, talk, view)
	_show_buttons(form, talk, view)
	_last_form = form.duplicate(true)


func show_error(text: String) -> void:
	_error.text = text


## Holds every control still while a stamp shows.
func set_stamping(on: bool) -> void:
	_stamping = on
	for node: Node in find_children("*", "BaseButton", true, false):
		(node as BaseButton).disabled = on or (node as BaseButton).disabled


func close() -> void:
	# The paper is built once and kept between applicants: only put away.
	lift(false)
	visible = false
	adventurer_id = ""


func close_dialog() -> void:
	close()
	closed.emit()


# --- The form ------------------------------------------------------------------


func _show_form(form: Dictionary, talk: Dictionary, view: Dictionary) -> void:
	UiKit.clear(_form)
	_form.add_child(_caption("Sign-up form"))
	if not form["open"]:
		_form.add_child(UiKit.wrapped("Hear them out first.", UiKit.INK_FAINT))
		return
	_form.add_child(UiKit.title(str(form["name"]), UiKit.INK, 17))
	_form.add_child(UiKit.wrapped("%s, aged %d" % [form["people"], form["age"]], UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	_form.add_child(UiKit.wrapped("Says they are: %s, %s-rank" % [form["claimed_class"], form["claimed_rank"]],
		UiKit.INK, UiKit.SMALL_SIZE))

	_form.add_child(_caption("In their own words"))
	var notes: Array = form["notes"]
	if notes.is_empty():
		_form.add_child(UiKit.wrapped("Nothing noted yet.", UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	var old_notes: Array = _last_form.get("notes", [])
	for i: int in range(notes.size()):
		var note := UiKit.wrapped("“%s”" % notes[i], UiKit.INK, UiKit.SMALL_SIZE)
		_form.add_child(note)
		if not _last_form.is_empty() and i >= old_notes.size():
			_flash(note)

	_form.add_child(UiKit.rule())
	var can_edit: bool = not talk["ended"] and not view["campaign_over"]
	_form.add_child(_class_grid(form, can_edit))
	_form.add_child(_rank_row(form, view, can_edit))
	if not str(form["mark_result"]).is_empty():
		var mark := UiKit.label("The Mark: %s" % form["mark_result"], UiKit.STAMP_RED, UiKit.SMALL_SIZE)
		mark.name = "MarkResult"
		mark.add_theme_font_override("font", UiKit.bold_font())
		_line(mark, "mark_result", form)


## The twelve classes in a small grid, the one on the form marked.
func _class_grid(form: Dictionary, can_edit: bool) -> Control:
	var box := UiKit.vbox(3)
	box.add_child(UiKit.label("Class on file", UiKit.INK))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 3)
	for cls: String in form["classes"]:
		var button := _toggle(cls, "FormClass_%s" % cls, form["class"] == cls)
		button.add_theme_font_size_override("font_size", UiKit.fs(UiKit.SMALL_SIZE))
		button.disabled = not can_edit
		button.pressed.connect(func() -> void: class_requested.emit(adventurer_id, cls))
		grid.add_child(button)
	box.add_child(grid)
	if _changed(form, "class"):
		_flash(grid)
	return box


## The rank on file: a box where a rank stamp goes, though a press anywhere on
## the form counts. It shows the rank stamped, in red.
func _rank_row(form: Dictionary, _view: Dictionary, can_edit: bool) -> Control:
	var row := UiKit.hbox(8)
	var label := UiKit.label("Rank", UiKit.INK)
	label.custom_minimum_size = Vector2(56, 0)
	row.add_child(label)
	var rated := str(form["rating"])
	var box := StampBox.new("FormRank", StampBox.rank_stamps(),
		"Stamp the rank on file" if rated.is_empty() else "%s on file  ·  stamp again to change it" % rated)
	box.area = panel
	box.custom_minimum_size = Vector2(170, 34)
	if not can_edit:
		box.set_ready(false, "%s on file" % rated if not rated.is_empty() else "Not rated")
	box.pressed_with.connect(func(stamp: String, _at: Vector2) -> void: rating_requested.emit(adventurer_id, stamp))
	row.add_child(box)
	if _changed(form, "rating"):
		_flash(row)
	return row


func _toggle(text: String, node_name: String, chosen: bool) -> Button:
	var button := UiKit.button(text, node_name)
	UiKit.rank_box(button, chosen)
	return button


func _caption(text: String) -> Label:
	var out := UiKit.label(text, UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	out.add_theme_font_override("font", UiKit.bold_font())
	return out


func _line(control: Control, key: String, form: Dictionary) -> void:
	_form.add_child(control)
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


# --- The buttons ---------------------------------------------------------------


func _show_buttons(form: Dictionary, talk: Dictionary, view: Dictionary) -> void:
	UiKit.clear(_buttons)
	UiKit.clear(_seals)
	if talk["ended"]:
		_buttons.add_child(UiKit.spacer())
		var done := UiKit.button("Close", "CloseSignUp")
		done.custom_minimum_size = Vector2(110, 0)
		done.pressed.connect(close_dialog)
		_buttons.add_child(done)
		return
	var missing: Array[String] = []
	if str(form["class"]).is_empty():
		missing.append("a class")
	if str(form["rating"]).is_empty():
		missing.append("a rank")
	var hint := "Ready to sign." if missing.is_empty() else "The form needs %s." % " and ".join(PackedStringArray(missing))
	if not form["open"]:
		hint = "Hear them out first."
	elif missing.is_empty() and int(view["slots_left"]) <= 0:
		hint = "No time slots left today to sign them."
	# The hint wraps, so the form fits half the desk beside a file.
	var said := UiKit.wrapped(hint, UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	said.name = "FormHint"
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buttons.add_child(said)
	if int(form["mark_run"]) > 0:
		var back := UiKit.button("Back to The Mark", "BackToMark")
		back.pressed.connect(func() -> void: mark_open_requested.emit(int(form["mark_run"])))
		_buttons.add_child(back)
	elif form["open"] and str(form["mark_result"]).is_empty():
		# The Mark's box: the seal here has them sit the F exam now (L3-4).
		var cost := int(form["mark_cost"])
		var mark := StampBox.new("SitMark", ["seal"], "Seal here: The Mark (%d c)" % cost)
		mark.tooltip_text = "Have them sit The Mark, the F exam, before you sign them. You run it."
		mark.custom_minimum_size = Vector2(150, 40)
		mark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if view["campaign_over"]:
			mark.set_ready(false, "The campaign is over.")
		elif int(view["desk_budget"]) < cost:
			mark.set_ready(false, "The desk budget cannot cover The Mark.")
		elif _stamping:
			mark.set_ready(false, "Stamped")
		mark.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: mark_requested.emit(adventurer_id))
		_seals.add_child(mark)
	var away := UiKit.button("Step away", "StepAwaySignUp")
	away.tooltip_text = "Come back to them later. They will wait, for a while."
	away.pressed.connect(close_dialog)
	_buttons.add_child(away)
	# The Sign box: the seal here signs them; it uses a time slot.
	var sign_box := StampBox.new("SignForm", ["seal"], "Seal here to sign")
	sign_box.custom_minimum_size = Vector2(150, 40)
	sign_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if view["campaign_over"]:
		sign_box.set_ready(false, "The campaign is over.")
	elif not form["open"] or not missing.is_empty() or _stamping:
		sign_box.set_ready(false, "Not ready to sign" if not _stamping else "Signed")
	sign_box.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: sign_requested.emit(adventurer_id))
	_seals.add_child(sign_box)
