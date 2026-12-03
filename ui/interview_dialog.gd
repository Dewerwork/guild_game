extends "res://ui/desk/desk_paper.gd"
## Seeing a client at the counter (L2): the client stands at the talking spot
## and talks in bubbles, the clerk asks on the notepad, and the posting form
## lies on the desk and fills itself in as they talk. The clerk's own
## judgement goes on the form directly: the rank, with a rank stamp pressed
## anywhere on it, and the party size. The client reacts to the rank. The fee
## is settled by talking. The guild seal posts it (L3): it needs a rank, a
## party size and a fee shaken on.
##
## Reads only conversation_view() and view().

signal rating_requested(quest_id: String, rating: String)
signal party_requested(quest_id: String, count: int)
signal post_requested(quest_id: String)
signal closed

const Figures := preload("res://ui/art/figures.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")

var quest_id: String = ""
## The posting form's paper, where the POSTED stamp lands.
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
	super(860.0)
	name = "PostingFormPaper"
	# The client, as they stand at the counter: face, name, trade, and mood.
	var header := UiKit.hbox(14)
	head.add_child(header)
	var frame := PanelContainer.new()
	var box := UiKit.style(Color(0.776, 0.690, 0.537), Color(UiKit.INK, 0.55), 3)
	box.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", box)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(frame)
	_face = UiKit.picture(null)
	_face.name = "ClientFace"
	frame.add_child(_face)
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(who)
	_name = UiKit.heading("")
	_name.add_theme_font_size_override("font_size", UiKit.fs(22))
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	who.add_child(_name)
	_about = UiKit.wrapped("", UiKit.INK_FAINT)
	who.add_child(_about)
	_mood = UiKit.label("", UiKit.INK_FAINT, UiKit.TITLE_SIZE)
	_mood.name = "Mood"
	_mood.add_theme_font_override("font", UiKit.bold_font())
	_mood.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_mood)
	head.add_child(heading_rule())

	# The posting form: a printed form lying on the sheet, ruled in ink. It
	# scrolls as the paper's middle.
	form_panel = PanelContainer.new()
	var form_box := UiKit.style(Color(1, 1, 1, 0.35), Color(UiKit.INK, 0.45), 12)
	form_box.set_corner_radius_all(2)
	form_panel.add_theme_stylebox_override("panel", form_box)
	form_panel.name = "PostingForm"
	form_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(form_panel)
	_form = UiKit.vbox(5)
	form_panel.add_child(_form)

	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	foot.add_child(_error)
	_buttons = UiKit.hbox(10)
	foot.add_child(_buttons)


## Opens on a client. The dialog keeps its parts between clients; only what
## they show changes.
func open_for(talk: Dictionary, view: Dictionary) -> void:
	var form: Dictionary = talk["form"]
	quest_id = str(form["id"])
	_last_form = {}
	_error.text = ""
	_stamping = false
	show_view(talk, view)
	visible = true


func show_view(talk: Dictionary, view: Dictionary) -> void:
	var form: Dictionary = talk["form"]
	_face.texture = Figures.bust(Figures.townsfolk_for(quest_id), Figures.look_for(quest_id), "Healthy", 3)
	_name.text = str(form["client_name"])
	_about.text = str(form["client_about"])
	var mood := str(talk.get("mood", ""))
	_mood.text = mood
	_mood.add_theme_color_override("font_color", UiKit.mood_color(mood))
	_show_form(form, talk, view)
	_show_buttons(form, talk, view)
	_last_form = form.duplicate(true)


func show_error(text: String) -> void:
	_error.text = text


## Holds every control still while the POSTED stamp shows.
func set_stamping(on: bool) -> void:
	_stamping = on
	var post := find_child("PostForm", true, false) as StampBox
	if post != null and on:
		post.set_ready(false, "Posted")
	for node: Node in find_children("*", "BaseButton", true, false):
		(node as BaseButton).disabled = on or (node as BaseButton).disabled


## Closes the dialog. Use close_dialog() to also tell the main screen.
func close() -> void:
	# The paper is built once and kept between clients, so it is only put away.
	lift(false)
	visible = false
	quest_id = ""


func close_dialog() -> void:
	close()
	closed.emit()


# --- The form ------------------------------------------------------------------


func _show_form(form: Dictionary, talk: Dictionary, view: Dictionary) -> void:
	UiKit.clear(_form)
	_form.add_child(_caption("Posting form"))
	if not form["open"]:
		_form.add_child(UiKit.wrapped("Hear the client out first.", UiKit.INK_FAINT))
		return
	_line(UiKit.title(str(form["title"]), UiKit.INK, 17), "title", form)
	_form.add_child(UiKit.wrapped("Client: %s, %s" % [form["client_name"], form["client_about"]], UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	_form.add_child(UiKit.wrapped("%s each way  ·  %s of work  ·  back in about %s" % [
		UiKit.days(int(form["distance_days"])), UiKit.days(int(form["work_days"])), UiKit.days(int(form["trip_days"]))],
		UiKit.INK, UiKit.SMALL_SIZE))
	_form.add_child(UiKit.wrapped(UiKit.deadline_text(form, int(view["day"])), UiKit.INK, UiKit.SMALL_SIZE))
	_form.add_child(UiKit.wrapped("Tags: %s" % ", ".join(PackedStringArray(form["visible_tags"])), UiKit.INK, UiKit.SMALL_SIZE))
	_form.add_child(UiKit.wrapped("Client's estimate: %s-rank" % form["claimed_rank"], UiKit.INK, UiKit.SMALL_SIZE))

	_form.add_child(_caption("Notes"))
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
	_form.add_child(_rank_row(form, view, can_edit))
	_form.add_child(_party_row(form, view, can_edit))
	var fee_text := "Fee: not yet discussed"
	var fee_color := UiKit.INK_FAINT
	if int(form["agreed_reward"]) > 0:
		fee_text = "Fee: %d copper, agreed" % form["agreed_reward"]
		fee_color = UiKit.INK
	elif form.has("offer"):
		fee_text = "Fee: they offer %d copper" % form["offer"]
		fee_color = UiKit.INK_WARN
	var fee := UiKit.label(fee_text, fee_color, UiKit.TITLE_SIZE)
	fee.name = "Fee"
	_line(fee, "fee", form)


## The rank: a box where a rank stamp goes, though a press anywhere on the
## form counts. It shows the rank stamped, in red.
func _rank_row(form: Dictionary, _view: Dictionary, can_edit: bool) -> Control:
	var row := UiKit.hbox(8)
	var label := UiKit.label("Rank", UiKit.INK)
	label.custom_minimum_size = Vector2(56, 0)
	row.add_child(label)
	var locked: bool = form["rating_locked"]
	var rated := str(form["rating"])
	var box := StampBox.new("FormRank", StampBox.rank_stamps(),
		"Stamp the rank" if rated.is_empty() else "%s-rank  ·  stamp again to change it" % rated)
	box.area = panel
	box.custom_minimum_size = Vector2(170, 34)
	if locked:
		box.set_ready(false, "%s-rank, settled with the fee" % rated)
	elif not can_edit:
		box.set_ready(false, "%s-rank" % rated if not rated.is_empty() else "Not rated")
	box.pressed_with.connect(func(stamp: String, _at: Vector2) -> void: rating_requested.emit(quest_id, stamp))
	row.add_child(box)
	if _changed(form, "rating"):
		_flash(row)
	return row


func _party_row(form: Dictionary, view: Dictionary, can_edit: bool) -> Control:
	var row := UiKit.hbox(4)
	var label := UiKit.label("Party", UiKit.INK)
	label.custom_minimum_size = Vector2(56, 0)
	row.add_child(label)
	for count: int in range(int(view["party_min"]), int(view["party_max"]) + 1):
		var button := _toggle(str(count), "FormParty_%d" % count, int(form["party_size"]) == count)
		button.disabled = not can_edit
		button.pressed.connect(func() -> void: party_requested.emit(quest_id, count))
		row.add_child(button)
	row.add_child(UiKit.label("recommended", UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	return row


## A small square that shows whether it is the one chosen. It never toggles
## itself: the form is redrawn from the simulation after every click.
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


## True if a field has just been filled or changed since the form was last shown.
func _changed(form: Dictionary, key: String) -> bool:
	if _last_form.is_empty() or not _last_form.get("open", false):
		return false
	match key:
		"fee":
			return form.get("offer", 0) != _last_form.get("offer", 0) or form["agreed_reward"] != _last_form["agreed_reward"]
		"title":
			return false
	return form.get(key) != _last_form.get(key)


## A brief amber glow on a line of the form that has just changed.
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
		var done := UiKit.button("Close", "CloseInterview")
		done.custom_minimum_size = Vector2(110, 0)
		done.pressed.connect(close_dialog)
		_buttons.add_child(done)
		return
	var missing: Array[String] = []
	if str(form["rating"]).is_empty():
		missing.append("a rank")
	if int(form["party_size"]) == 0:
		missing.append("a party size")
	if int(form["agreed_reward"]) == 0:
		missing.append("an agreed fee")
	var hint := "Ready to post." if missing.is_empty() else "The form needs %s." % _list(missing)
	if missing.is_empty() and int(view["slots_left"]) <= 0:
		hint = "No time slots left today to post it."
	# The hint wraps, so the form fits half the desk beside a file.
	var said := UiKit.wrapped(hint, UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	said.name = "FormHint"
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buttons.add_child(said)
	var away := UiKit.button("Step away", "StepAway")
	away.tooltip_text = "Come back to them later. They will wait, for a while."
	away.pressed.connect(close_dialog)
	_buttons.add_child(away)
	# The guild seal posts it, pressed anywhere on the form; it uses a time slot.
	var post := StampBox.new("PostForm", ["seal"], "Seal here to post")
	post.area = panel
	post.custom_minimum_size = Vector2(130, 40)
	if view["campaign_over"]:
		post.set_ready(false, "The campaign is over.")
	elif not missing.is_empty() or _stamping:
		post.set_ready(false, "Not ready to post")
	post.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: post_requested.emit(quest_id))
	_buttons.add_child(post)


static func _list(items: Array[String]) -> String:
	if items.size() == 1:
		return items[0]
	return "%s and %s" % [", ".join(PackedStringArray(items.slice(0, items.size() - 1))), items[items.size() - 1]]
