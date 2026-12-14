extends "res://ui/paper/paper.gd"
## The posting form (UXD-7): a guild form that fills itself in as the client
## talks. The client stands in the talk view's left half and the clerk asks
## from the question sheet; this paper lies between them on the desk. The
## clerk's own judgement goes on the form directly: the rank, with a rank
## stamp pressed anywhere on it, and the party size, ringed. The client
## reacts to the rank. The fee is settled by talking. The guild seal posts
## it (L3): it needs a rank, a party size and a fee shaken on.
##
## Reads only conversation_view() and view().

signal rating_requested(quest_id: String, rating: String)
signal party_requested(quest_id: String, count: int)
signal post_requested(quest_id: String)
signal closed

const StampBox := preload("res://ui/desk/stamp_box.gd")
const Choices := preload("res://ui/paper/choices.gd")

var quest_id: String = ""
## The posting form's paper, where the POSTED stamp lands.
var form_panel: Control
## How long a newly filled line on the form glows. Tests may set 0.
var flash_seconds: float = 0.6

var _error: String = ""
var _last_form: Dictionary = {}
var _stamping: bool = false


func _init() -> void:
	super("form", true)
	name = "PostingFormPaper"
	outside_puts_down = false
	form_panel = self
	put_down.connect(func() -> void: closed.emit())


## Opens on a client.
func open_for(talk: Dictionary, view: Dictionary) -> void:
	var form: Dictionary = talk["form"]
	quest_id = str(form["id"])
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


## Holds every control still while the POSTED stamp shows.
func set_stamping(on: bool) -> void:
	_stamping = on
	var post := find_child("PostForm", true, false) as StampBox
	if post != null and on:
		post.set_ready(false, "Posted")
	for node: Node in find_children("*", "BaseButton", true, false):
		(node as BaseButton).disabled = on or (node as BaseButton).disabled


func close() -> void:
	super()
	quest_id = ""


## Puts the form away and tells the main screen.
func close_dialog() -> void:
	close()
	closed.emit()


# --- The form ------------------------------------------------------------------


func _show_form(form: Dictionary, talk: Dictionary, view: Dictionary) -> void:
	var heading := add_heading("Posting form")
	heading.get_parent().name = "PostingForm"
	if not form["open"]:
		add_text("Hear the client out first.", "faint")
		return
	var title := UiKit.title(str(form["title"]), UiKit.INK, 15)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line(title, "title", form)
	add_block(field("Client", UiKit.wrapped("%s, %s" % [form["client_name"], form["client_about"]], UiKit.INK, SMALL_PRINT)))
	add_block(field("Travel", UiKit.wrapped("%s each way, %s of work, back in about %s" % [
		UiKit.days(int(form["distance_days"])), UiKit.days(int(form["work_days"])), UiKit.days(int(form["trip_days"]))],
		UiKit.INK, SMALL_PRINT)))
	add_block(field("Due", UiKit.wrapped(UiKit.deadline_text(form, int(view["day"])), UiKit.INK, SMALL_PRINT)))
	add_block(field("Tags", UiKit.wrapped(", ".join(PackedStringArray(form["visible_tags"])), UiKit.INK, SMALL_PRINT)))
	add_block(field("Client's estimate", UiKit.label("%s-rank" % form["claimed_rank"], UiKit.INK, SMALL_PRINT)))

	var can_edit: bool = not talk["ended"] and not view["campaign_over"]
	add_block(_party_row(form, view, can_edit))
	var fee_text := "not yet discussed"
	var fee_color := UiKit.INK_FAINT
	if int(form["agreed_reward"]) > 0:
		fee_text = "%d copper, agreed" % form["agreed_reward"]
		fee_color = UiKit.HAND_INK
	elif form.has("offer"):
		fee_text = "they offer %d copper" % form["offer"]
		fee_color = UiKit.INK_WARN
	var fee := UiKit.hand(fee_text, PRINT_SIZE) if int(form["agreed_reward"]) > 0 else UiKit.label(fee_text, fee_color, PRINT_SIZE)
	fee.name = "Fee"
	_line(field("Fee", fee), "fee", form)

	add_section("Notes")
	var notes: Array = form["notes"]
	if notes.is_empty():
		add_text("Nothing noted yet.", "faint")
	var old_notes: Array = _last_form.get("notes", [])
	for i: int in range(notes.size()):
		var written := UiKit.wrapped("“%s”" % notes[i], UiKit.INK, SMALL_PRINT)
		add_block(written)
		if not _last_form.is_empty() and i >= old_notes.size():
			_flash(written)


func _party_row(form: Dictionary, view: Dictionary, can_edit: bool) -> Control:
	var picks := Choices.new("FormParty")
	for count: int in range(int(view["party_min"]), int(view["party_max"]) + 1):
		picks.add_item(str(count), count, "FormParty_%d" % count)
	picks.select_id(int(form["party_size"]))
	picks.disabled = not can_edit
	picks.chosen.connect(func(count: Variant) -> void: party_requested.emit(quest_id, int(count)))
	return field("Party recommended", picks)


func _line(control: Control, key: String, form: Dictionary) -> void:
	add_block(control)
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


# --- The foot: the rank box and the seal ---------------------------------------


func _show_foot(form: Dictionary, talk: Dictionary, view: Dictionary) -> void:
	if not form["open"]:
		note(_error)
		return
	# Once the talk has ended the boxes stay printed, though nothing more is
	# pressed in them: the POSTED mark lands on a foot that is still there.
	var over: bool = talk["ended"]
	var can_edit: bool = not view["campaign_over"] and not over
	var row := UiKit.hbox(18)
	row.name = "Boxes"
	# The rank: a box where a rank stamp goes, though a press anywhere on the
	# form counts. The rank stamped is written beside it.
	var locked: bool = form["rating_locked"]
	var rated := str(form["rating"])
	var rank := StampBox.new("FormRank", StampBox.rank_stamps(), "Rank" if rated.is_empty() else "Rank: %s" % rated)
	rank.show_mark(rated)
	rank.area = self
	if locked:
		rank.set_ready(false, "Settled with the fee")
	elif not can_edit:
		rank.set_ready(false)
	rank.pressed_with.connect(func(stamp: String, _at: Vector2) -> void: rating_requested.emit(quest_id, stamp))
	row.add_child(rank)
	if _changed(form, "rating"):
		_flash(rank)
	var missing: Array[String] = []
	if rated.is_empty():
		missing.append("a rank")
	if int(form["party_size"]) == 0:
		missing.append("a party size")
	if int(form["agreed_reward"]) == 0:
		missing.append("an agreed fee")
	# The guild seal posts it, pressed in its box; it uses a time slot.
	var post := StampBox.new("PostForm", ["seal"], "Guild seal")
	# The form's one seal action: a press anywhere on it counts (STP-3).
	post.area = self
	if view["campaign_over"]:
		post.set_ready(false, "The campaign is over.")
	elif over:
		post.set_ready(false, "Posted" if _stamping else "The talk is over.")
	elif not missing.is_empty():
		post.set_ready(false, "Needs %s" % _list(missing))
	elif _stamping:
		post.set_ready(false, "Posted")
	elif Segments.left_for(view, "post_quest") <= 0:
		post.set_ready(true)
	post.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: post_requested.emit(quest_id))
	row.add_child(post)
	set_foot(row)
	var hint := _error
	if hint.is_empty() and missing.is_empty() and not over and Segments.left_for(view, "post_quest") <= 0:
		hint = "No time slots left today to post it."
	note(hint)


static func _list(items: Array[String]) -> String:
	if items.size() == 1:
		return items[0]
	return "%s and %s" % [", ".join(PackedStringArray(items.slice(0, items.size() - 1))), items[items.size() - 1]]
