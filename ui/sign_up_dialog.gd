extends "res://ui/modal.gd"
## Seeing an applicant at the front desk. The conversation runs down the left;
## the sign-up form on the right fills itself in as they talk. The clerk's own
## judgement, the class and the rank to put on file, goes on the form directly,
## and the applicant reacts to each. They may sit The Mark, the F exam, here
## (stamped, paid from the desk budget), and the clerk runs it. Sign is stamped
## and needs a class and a rank; the file starts with what is on the form.
##
## Reads only conversation_view() and view().

signal choice_requested(key: String, choice_id: String)
signal class_requested(adventurer_id: String, cls: String)
signal rating_requested(adventurer_id: String, rating: String)
signal sign_requested(adventurer_id: String)
signal mark_requested(adventurer_id: String)
signal mark_open_requested(run_id: int)
signal closed

const ConversationView := preload("res://ui/conversation_view.gd")
const Figures := preload("res://ui/art/figures.gd")

var adventurer_id: String = ""
var conversation: ConversationView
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
var _last_form: Dictionary = {}
var _stamping: bool = false


func _init() -> void:
	super(1180.0)
	panel.custom_minimum_size = Vector2(1180.0, 680.0)
	var header := UiKit.hbox(14)
	body.add_child(header)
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
	_name.add_theme_font_size_override("font_size", 26)
	who.add_child(_name)
	_about = UiKit.label("Wants to sign up with the guild", UiKit.INK_FAINT)
	who.add_child(_about)
	_mood = UiKit.label("", UiKit.INK_FAINT, UiKit.TITLE_SIZE)
	_mood.name = "Mood"
	_mood.add_theme_font_override("font", UiKit.bold_font())
	_mood.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_mood)
	var line := UiKit.rule()
	line.color = Color(UiKit.INK, 0.35)
	line.custom_minimum_size = Vector2(0, 2)
	body.add_child(line)

	var columns := UiKit.hbox(14)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(columns)
	conversation = ConversationView.new(180.0)
	conversation.name = "Conversation"
	conversation.size_flags_stretch_ratio = 1.2
	conversation.choice_pressed.connect(func(choice_id: String) -> void:
		choice_requested.emit(Simulation.sign_up_key(adventurer_id), choice_id))
	columns.add_child(conversation)

	form_panel = PanelContainer.new()
	var form_box := UiKit.style(Color(1, 1, 1, 0.35), Color(UiKit.INK, 0.45), 12)
	form_box.set_corner_radius_all(2)
	form_panel.add_theme_stylebox_override("panel", form_box)
	form_panel.name = "SignUpForm"
	form_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(form_panel)
	_form = UiKit.vbox(5)
	form_panel.add_child(_form)

	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	body.add_child(_error)
	_buttons = UiKit.hbox(10)
	body.add_child(_buttons)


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
	conversation.show_conversation(talk)
	conversation.set_choices_enabled(not _stamping)
	_show_form(form, talk, view)
	_show_buttons(form, talk, view)
	_last_form = form.duplicate(true)


func show_error(text: String) -> void:
	_error.text = text


## Holds every control still while a stamp shows.
func set_stamping(on: bool) -> void:
	_stamping = on
	conversation.set_choices_enabled(not on)
	for node: Node in find_children("*", "BaseButton", true, false):
		(node as BaseButton).disabled = on or (node as BaseButton).disabled


func close() -> void:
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
		button.add_theme_font_size_override("font_size", UiKit.SMALL_SIZE)
		button.disabled = not can_edit
		button.pressed.connect(func() -> void: class_requested.emit(adventurer_id, cls))
		grid.add_child(button)
	box.add_child(grid)
	if _changed(form, "class"):
		_flash(grid)
	return box


func _rank_row(form: Dictionary, view: Dictionary, can_edit: bool) -> Control:
	var row := UiKit.hbox(4)
	var label := UiKit.label("Rank", UiKit.INK)
	label.custom_minimum_size = Vector2(56, 0)
	row.add_child(label)
	for letter: String in view["ranks"]:
		var button := _toggle(letter, "FormRank_%s" % letter, form["rating"] == letter)
		button.disabled = not can_edit
		button.pressed.connect(func() -> void: rating_requested.emit(adventurer_id, letter))
		row.add_child(button)
	row.add_child(UiKit.label("on file", UiKit.INK_FAINT, UiKit.SMALL_SIZE))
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
	_buttons.add_child(UiKit.label(hint, UiKit.INK_FAINT))
	_buttons.add_child(UiKit.spacer())
	if int(form["mark_run"]) > 0:
		var back := UiKit.button("Back to The Mark", "BackToMark")
		back.pressed.connect(func() -> void: mark_open_requested.emit(int(form["mark_run"])))
		_buttons.add_child(back)
	elif form["open"] and str(form["mark_result"]).is_empty():
		var cost := int(form["mark_cost"])
		var mark := UiKit.stamp_button("The Mark (%d c)" % cost, "SitMark")
		mark.tooltip_text = "Have them sit The Mark, the F exam, before you sign them. You run it."
		mark.disabled = int(view["slots_left"]) <= 0 or int(view["desk_budget"]) < cost or view["campaign_over"] or _stamping
		mark.pressed.connect(func() -> void: mark_requested.emit(adventurer_id))
		_buttons.add_child(mark)
	var away := UiKit.button("Step away", "StepAwaySignUp")
	away.tooltip_text = "Come back to them later. They will wait, for a while."
	away.pressed.connect(close_dialog)
	_buttons.add_child(away)
	# Signing is stamped and uses a time slot, so it is in red ink.
	var sign_button := UiKit.stamp_button("Sign", "SignForm")
	sign_button.custom_minimum_size = Vector2(110, 0)
	sign_button.disabled = not form["open"] or not missing.is_empty() or int(view["slots_left"]) <= 0 \
		or view["campaign_over"] or _stamping
	sign_button.pressed.connect(func() -> void: sign_requested.emit(adventurer_id))
	_buttons.add_child(sign_button)
