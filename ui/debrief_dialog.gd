extends "res://ui/desk/desk_paper.gd"
## The debrief sheet, lying on the desk (L2). A quest party's debrief is a
## talk: the party stand side by side at the counter and give the gist, and
## the clerk asks what they want to know on the notepad; each answer comes in
## a bubble from whoever says it. The sheet fills in as they answer: what the
## job really was, how each of them did, the pay, and what they brought back,
## which the clerk can tick and haggle over on the haggle bar at its foot.
## Talking is free. File it when done; anything unsold goes elsewhere.
##
## It starts as a blank sheet: the party's names and the job. The guild seal
## pressed on it opens the debrief, as that is when the time slot is spent
## (L3-2).
##
## A news run or a rescue just reports what it found.
##
## Reads only conversation_view() and view().

signal picks_requested(party_id: int, picks: Array)
signal strike_requested(key: String, at: int)
signal buy_loot_requested(party_id: int)
signal file_requested(party_id: int)
## The seal was pressed on the blank sheet.
signal open_requested(party_id: int)

const Figures := preload("res://ui/art/figures.gd")
const BargainBox := preload("res://ui/bargain_box.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")

const BAND_WORDS := {"carried": "carried the party", "held": "held their own", "struggled": "struggled", "froze": "froze"}

## How long a newly told fact glows. Tests may set 0.
var flash_seconds: float = 0.6
var party_id: int = 0
var bargain_box: BargainBox
## Whether a quest party's talk is going on, rather than a report.
var _talking: bool = false

var _loot_button: Button
var _loot_note: Label
var _mood: Label
var _sheet: VBoxContainer
var _error: Label
var _last_sheet: Dictionary = {}


func _init() -> void:
	super(860.0)
	name = "DebriefSheetPaper"


## Opens on a quest party's debrief, just stamped.
func open_debrief(talk: Dictionary, view: Dictionary) -> void:
	clear_sheet()
	var sheet: Dictionary = talk["sheet"]
	party_id = int(sheet["party_id"])
	_last_sheet = {}
	_talking = true

	var header := UiKit.hbox(14)
	head.add_child(header)
	header.add_child(_faces(sheet["members"]))
	var titles := UiKit.vbox(0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(titles)
	var heading := UiKit.heading("Debrief")
	heading.add_theme_font_size_override("font_size", UiKit.fs(22))
	titles.add_child(heading)
	titles.add_child(UiKit.wrapped("%s  ·  %s" % [sheet["quest_title"], sheet["outcome"]], UiKit.INK, 16))
	_mood = UiKit.label("", UiKit.INK_FAINT, UiKit.TITLE_SIZE)
	_mood.name = "Mood"
	_mood.add_theme_font_override("font", UiKit.bold_font())
	_mood.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_mood)
	head.add_child(heading_rule())

	# The sheet scrolls as the paper's middle; the haggle bar is at its foot.
	var paper := PanelContainer.new()
	var paper_box := UiKit.style(Color(1, 1, 1, 0.35), Color(UiKit.INK, 0.45), 12)
	paper_box.set_corner_radius_all(2)
	paper.add_theme_stylebox_override("panel", paper_box)
	paper.name = "DebriefSheet"
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(paper)
	_sheet = UiKit.vbox(4)
	paper.add_child(_sheet)
	bargain_box = BargainBox.new()
	bargain_box.struck.connect(func(at: int) -> void: strike_requested.emit(Simulation.debrief_key(party_id), at))
	foot.add_child(bargain_box)

	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	foot.add_child(_error)
	var buttons := UiKit.hbox(10)
	foot.add_child(buttons)
	buttons.add_child(UiKit.wrapped("Questions are free. Anything you have not bought goes elsewhere once you file it.",
		UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	var done := UiKit.button("File it", "CloseDebrief")
	done.custom_minimum_size = Vector2(110, 0)
	done.pressed.connect(func() -> void: file_requested.emit(party_id))
	buttons.add_child(done)
	show_debrief(talk, view)
	open()


## Shows the talk and the sheet as they stand now.
func show_debrief(talk: Dictionary, view: Dictionary) -> void:
	var sheet: Dictionary = talk.get("sheet", {})
	if sheet.is_empty() or not _talking:
		return
	var mood := str(talk.get("mood", ""))
	_mood.text = mood
	_mood.add_theme_color_override("font_color", UiKit.mood_color(mood))
	var scrolled := middle.keep_place()
	_show_sheet(sheet, int(view.get("desk_budget", 0)), bool(talk["ended"]))
	middle.restore_place(scrolled)
	var haggle: Dictionary = sheet.get("bargain", {})
	var price_text := ""
	if not haggle.is_empty():
		price_text = "Their price: %d copper" % int(haggle["price"])
		if int(haggle["price"]) != int(haggle["opening"]):
			price_text += "  (they asked %d)" % int(haggle["opening"])
	bargain_box.show_bargain(haggle if str(sheet["loot_state"]) == "haggling" else {}, price_text)
	_last_sheet = sheet.duplicate(true)


func show_error(text: String) -> void:
	if _error != null:
		_error.text = text


## After the loot is bought, or if buying it was refused.
func show_loot_result(ok: bool, text: String) -> void:
	if _loot_button == null:
		return
	if ok:
		_loot_button.text = "Bought"
		_loot_button.disabled = true
	_loot_note.text = text


## The blank debrief sheet for a party back at the counter: who they are and
## the job. The guild seal pressed anywhere on it opens the debrief.
func open_blank(party: Dictionary, campaign_over: bool) -> void:
	clear_sheet()
	_talking = false
	bargain_box = null
	_loot_button = null
	_loot_note = null
	party_id = int(party["id"])
	add_heading("Debrief")
	var heading := "Back from \"%s\"" % party["quest_title"]
	if str(party.get("kind", "quest")) != "quest":
		heading = "Back from going after the party on \"%s\"" % party["quest_title"]
	body.add_child(UiKit.wrapped(heading, UiKit.INK, 17))
	body.add_child(UiKit.wrapped(", ".join(PackedStringArray(party["members"])), UiKit.INK_FAINT))
	body.add_child(UiKit.wrapped("The sheet is blank until you open the debrief. Questions are free once it is open.",
		UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	var seal := StampBox.new("OpenDebrief", ["seal"], "Seal here to open the debrief")
	seal.area = panel
	seal.custom_minimum_size = Vector2(200, 40)
	if campaign_over:
		seal.set_ready(false, "The campaign is over.")
	seal.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: open_requested.emit(party_id))
	var later := UiKit.button("Not now", "CloseBlankDebrief")
	later.pressed.connect(close)
	add_buttons([later]).add_child(seal)
	open()


## True while the blank sheet waits for the seal.
func is_blank() -> bool:
	return visible and find_child("OpenDebrief", true, false) != null


## Opens on a news run's or a rescue's report.
func open_report(report: Dictionary, members: Array = [], _budget: int = 0) -> void:
	clear_sheet()
	_talking = false
	bargain_box = null
	_loot_button = null
	_loot_note = null
	add_heading("Debrief")
	body.add_child(UiKit.title("%s  ·  %s" % [report["quest_title"], report["outcome"]], UiKit.INK, 18))
	if not members.is_empty():
		body.add_child(_faces(members))
	# Their words, set off like a quotation.
	var voice := PanelContainer.new()
	var quote := StyleBoxFlat.new()
	quote.bg_color = Color(1, 1, 1, 0.35)
	quote.border_color = Color(UiKit.STAMP_RED, 0.7)
	quote.border_width_left = 4
	quote.content_margin_left = 14
	quote.content_margin_right = 10
	quote.content_margin_top = 8
	quote.content_margin_bottom = 8
	voice.add_theme_stylebox_override("panel", quote)
	voice.add_child(UiKit.wrapped(str(report["text"]), UiKit.INK))
	body.add_child(voice)
	var facts := UiKit.vbox(3)
	body.add_child(facts)
	var injuries: Array = report["injuries"]
	if not injuries.is_empty():
		facts.add_child(UiKit.wrapped("Injured: %s" % _hurt_list(injuries), UiKit.INK_WARN))
	var deaths: Array = report["deaths"]
	if not deaths.is_empty():
		facts.add_child(UiKit.wrapped("Dead: %s" % ", ".join(PackedStringArray(deaths)), UiKit.INK_DANGER))
	facts.add_child(UiKit.wrapped(str(report["result_text"]), UiKit.INK_FAINT))
	var done := UiKit.button("File it", "CloseDebrief")
	done.custom_minimum_size = Vector2(110, 0)
	done.pressed.connect(close)
	add_buttons([done])
	open()


func close() -> void:
	super()
	_talking = false
	bargain_box = null
	_loot_button = null
	_loot_note = null


## True while a quest party's talk is on screen.
func is_talking() -> bool:
	return visible and _talking


# --- The sheet -----------------------------------------------------------------


func _show_sheet(sheet: Dictionary, budget: int, ended: bool) -> void:
	UiKit.clear(_sheet)
	_sheet.add_child(UiKit.caption("The job"))
	var slip := "The slip said %s-rank" % sheet["claimed_rank"]
	if not str(sheet["rating"]).is_empty():
		slip += "; you rated it %s" % sheet["rating"]
	if int(sheet["recommended_party_size"]) > 0:
		slip += ", for a party of %d" % int(sheet["recommended_party_size"])
	_sheet.add_child(UiKit.wrapped(slip + ".", UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	_fact("True rank", str(sheet["true_rank"]) if sheet.has("true_rank") else "", "true_rank")
	_fact("Party it needed", str(sheet["true_party_size"]) if sheet.has("true_party_size") else "", "true_party_size")
	var hazard := ""
	if sheet.has("hidden_hazards"):
		var hazards: Array = sheet["hidden_hazards"]
		if not sheet.get("hazards_reported", true):
			hazard = "nothing said"
		elif hazards.is_empty():
			hazard = "none"
		else:
			hazard = ", ".join(PackedStringArray(hazards))
	_fact("Hidden hazard", hazard, "hidden_hazards")

	_sheet.add_child(UiKit.caption("The party"))
	for member: Dictionary in sheet["members"]:
		var said := str(member["said"])
		var text := "%s  ·  %s" % [member["name"], str(member["condition"]).to_lower()]
		if not said.is_empty():
			text += "  ·  %s, they say" % BAND_WORDS.get(said, said)
		var color := UiKit.INK_DANGER if member["condition"] == "Dead" else UiKit.INK
		var row := UiKit.wrapped(text, color, UiKit.SMALL_SIZE)
		_sheet.add_child(row)
		if not _last_sheet.is_empty() and not said.is_empty() and _said_before(member) != said:
			_flash(row)

	_sheet.add_child(UiKit.caption("Pay"))
	var result := str(sheet["result_text"])
	if int(sheet["commission"]) > 0:
		result += " Your commission is %d copper." % int(sheet["commission"])
	_sheet.add_child(UiKit.wrapped(result, UiKit.INK, UiKit.SMALL_SIZE))
	if int(sheet["share"]) > 0:
		_sheet.add_child(UiKit.wrapped("%d copper each to the party." % int(sheet["share"]), UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	var injuries: Array = sheet["injuries"]
	if not injuries.is_empty():
		_sheet.add_child(UiKit.wrapped("Injured: %s" % _hurt_list(injuries), UiKit.INK_WARN, UiKit.SMALL_SIZE))
	var deaths: Array = sheet["deaths"]
	if not deaths.is_empty():
		_sheet.add_child(UiKit.wrapped("Dead: %s" % ", ".join(PackedStringArray(deaths)), UiKit.INK_DANGER, UiKit.SMALL_SIZE))
	var kit: Array = sheet["kit"]
	if not kit.is_empty():
		_sheet.add_child(UiKit.wrapped("Kit sent: %s" % ", ".join(PackedStringArray(kit)), UiKit.INK_FAINT, UiKit.SMALL_SIZE))

	var notes: Array = sheet["notes"]
	if not notes.is_empty():
		_sheet.add_child(UiKit.caption("Noted"))
		var old_notes: Array = _last_sheet.get("notes", [])
		for i: int in range(notes.size()):
			var note := UiKit.wrapped(UiKit.speech(str(notes[i])), UiKit.INK, UiKit.SMALL_SIZE)
			_sheet.add_child(note)
			if not _last_sheet.is_empty() and i >= old_notes.size():
				_flash(note)

	_show_loot(sheet, budget, ended)


## A fact about the job: "ask them" until it has been told.
func _fact(label: String, value: String, key: String) -> void:
	var known := not value.is_empty()
	var row := UiKit.wrapped("%s: %s" % [label, value if known else "ask them"],
		UiKit.INK if known else UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	row.name = "Fact_%s" % key
	_sheet.add_child(row)
	if known and not _last_sheet.is_empty() and not _last_sheet.has(key):
		_flash(row)


func _show_loot(sheet: Dictionary, budget: int, ended: bool) -> void:
	_loot_button = null
	_loot_note = null
	var loot: Array = sheet["loot"]
	if loot.is_empty():
		return
	_sheet.add_child(UiKit.caption("Brought back"))
	var state := str(sheet["loot_state"])
	var can_pick: bool = sheet["can_pick"] and not ended
	for row: Dictionary in loot:
		var index := int(row["index"])
		var text := "%s  ·  %s" % [row["name"], row["category"]]
		if not str(row["said"]).is_empty():
			text += "  ·  they say it's %s" % row["said"]
		var box := UiKit.tick(text, "Pick_%d" % index)
		box.button_pressed = bool(row["picked"])
		box.disabled = not can_pick
		box.toggled.connect(func(_on: bool) -> void: picks_requested.emit(party_id, _picked()))
		_sheet.add_child(box)
	var price := int(sheet["asking"])
	var haggle: Dictionary = sheet.get("bargain", {})
	if not haggle.is_empty():
		price = int(haggle["price"])
	var note := ""
	match state:
		"offered":
			note = "They ask %d copper for what is ticked." % price
		"haggling":
			note = "Their price for what is ticked: %d copper." % price
		"bought":
			note = "Bought for %d copper. It is in the armoury." % price
		"declined":
			note = "You turned it down. They will sell it elsewhere."
		_:
			note = "They have taken it elsewhere."
	var row := UiKit.hbox(10)
	_loot_note = UiKit.wrapped(note, UiKit.INK, UiKit.SMALL_SIZE)
	row.add_child(_loot_note)
	var on_offer: bool = (state == "offered" or state == "haggling") and not ended
	_loot_button = UiKit.button("Bought" if state == "bought" else "Buy it (%d c)" % price, "BuyLoot")
	_loot_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_loot_button.disabled = not on_offer or budget < price or _picked().is_empty()
	_loot_button.tooltip_text = "Free: it uses no time. Paid from the desk budget. It goes to the armoury, to sell or keep."
	_loot_button.pressed.connect(func() -> void: buy_loot_requested.emit(party_id))
	row.add_child(_loot_button)
	_sheet.add_child(row)


func _picked() -> Array:
	var out: Array = []
	for box: Node in _sheet.find_children("Pick_*", "CheckBox", true, false):
		if (box as CheckBox).button_pressed:
			out.append(int(str(box.name).trim_prefix("Pick_")))
	out.sort()
	return out


func _said_before(member: Dictionary) -> String:
	for old: Dictionary in _last_sheet.get("members", []):
		if old["id"] == member["id"]:
			return str(old["said"])
	return ""


## A brief amber glow on a line that has just been filled in.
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


# --- Helpers -------------------------------------------------------------------


## The party's faces, as the hall shows them; the dead are faded.
func _faces(members: Array) -> HBoxContainer:
	var faces := UiKit.hbox(10)
	for member: Dictionary in members:
		var id := str(member["id"])
		var condition := str(member["condition"])
		var face := UiKit.vbox(0)
		var drawn := "Badly hurt" if condition == "Dead" else condition
		var picture := UiKit.picture(Figures.bust(str(member["class"]), Figures.look_for(id), drawn, 3))
		picture.tooltip_text = "%s, %s" % [member["name"], condition.to_lower()]
		picture.mouse_filter = Control.MOUSE_FILTER_PASS
		if condition == "Dead":
			picture.modulate = Color(1, 1, 1, 0.35)
		face.add_child(picture)
		var name_label := UiKit.label(str(member["name"]).get_slice(" ", 0), UiKit.INK_FAINT, 12)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		face.add_child(name_label)
		faces.add_child(face)
	return faces


static func _hurt_list(injuries: Array) -> String:
	var parts: Array[String] = []
	for injury: Dictionary in injuries:
		var named: Array = injury.get("conditions", [])
		parts.append("%s (%s)" % [injury["name"], ", ".join(PackedStringArray(named)) if not named.is_empty() else injury["condition"]])
	return ", ".join(PackedStringArray(parts))
