extends "res://ui/paper/paper.gd"
## The debrief sheet (L2; UXD-7), a guild form. A quest party's debrief is a
## talk: the party stand in the talk view's left half and give the gist, and
## the clerk asks from the question sheet; each answer comes in a bubble from
## whoever says it. The sheet fills in as they answer: what the
## job really was, how each of them did, the pay, and what the clerk noted.
## What they brought back is on a loose sheet of its own beside this one, the
## loot bill (ui/desk/loot_bill.gd), with its ticks, Buy and the haggle bar;
## it comes out and is put away with this sheet.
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

const BargainBox := preload("res://ui/bargain_box.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")
const LootBill := preload("res://ui/desk/loot_bill.gd")

const BAND_WORDS := {"carried": "carried the party", "held": "held their own", "struggled": "struggled", "froze": "froze"}

## How long a newly told fact glows. Tests may set 0.
var flash_seconds: float = 0.6
var party_id: int = 0
## The loose sheet with what the party brought back. Whoever lays this sheet
## on a desk lays that one there too.
var loot_bill: LootBill
## The haggle box, which is on the loot bill.
var bargain_box: BargainBox:
	get:
		return loot_bill.bargain_box
## Whether a quest party's talk is going on, rather than a report.
var _talking: bool = false

var _last_sheet: Dictionary = {}
## The newest line under "Noted", to turn to.
var _new_note: Control


func _init() -> void:
	# No letterhead: the sheet is cut short to leave the loot bill room under it.
	super("debrief")
	name = "DebriefSheetPaper"
	outside_puts_down = false
	loot_bill = LootBill.new()
	loot_bill.picks_requested.connect(func(id: int, picks: Array) -> void: picks_requested.emit(id, picks))
	loot_bill.buy_requested.connect(func(id: int) -> void: buy_loot_requested.emit(id))
	loot_bill.strike_requested.connect(func(key: String, at: int) -> void: strike_requested.emit(key, at))


## Opens on a quest party's debrief, just stamped.
func open_debrief(talk: Dictionary, view: Dictionary) -> void:
	clear()
	var sheet: Dictionary = talk["sheet"]
	party_id = int(sheet["party_id"])
	_last_sheet = {}
	_talking = true
	var done := UiKit.button("File it", "CloseDebrief")
	done.pressed.connect(func() -> void: file_requested.emit(party_id))
	add_buttons([done])
	show_debrief(talk, view)
	open()


## Shows the sheet as it stands now.
func show_debrief(talk: Dictionary, view: Dictionary) -> void:
	var sheet: Dictionary = talk.get("sheet", {})
	if sheet.is_empty() or not _talking:
		return
	UiKit.clear(body)
	var heading := add_heading("Debrief")
	heading.get_parent().name = "DebriefSheet"
	add_block(UiKit.wrapped("%s: %s" % [sheet["quest_title"], sheet["outcome"]], UiKit.INK, PRINT_SIZE))
	_new_note = null
	_show_sheet(sheet)
	# What they brought back is on the loot bill, beside this sheet.
	loot_bill.show_loot(sheet, int(view.get("desk_budget", 0)), bool(talk["ended"]))
	_last_sheet = sheet.duplicate(true)
	if _new_note != null:
		_turn_to_note.call_deferred()


## Turns to the page where the newest thing noted has landed.
func _turn_to_note() -> void:
	if not visible or _new_note == null or not is_instance_valid(_new_note):
		return
	await get_tree().process_frame
	if not visible or _new_note == null or not is_instance_valid(_new_note) or _new_note.get_parent() != body:
		return
	body.lay_out()
	var on := body.page_of(_new_note)
	if on >= 0 and on != page:
		turn_to(on)


func show_error(text: String) -> void:
	note(text)


## After the loot is bought, or if buying it was refused.
func show_loot_result(ok: bool, text: String) -> void:
	loot_bill.show_result(ok, text)


## The blank debrief sheet for a party back at the counter: who they are and
## the job. The guild seal pressed anywhere on it opens the debrief.
func open_blank(party: Dictionary, campaign_over: bool) -> void:
	clear()
	_talking = false
	loot_bill.close()
	party_id = int(party["id"])
	add_heading("Debrief")
	var heading := "Back from \"%s\"" % party["quest_title"]
	if str(party.get("kind", "quest")) != "quest":
		heading = "Back from going after the party on \"%s\"" % party["quest_title"]
	add_block(UiKit.wrapped(heading, UiKit.INK, PRINT_SIZE))
	add_block(UiKit.wrapped(", ".join(PackedStringArray(party["members"])), UiKit.INK_FAINT, SMALL_PRINT))
	add_text("The sheet is blank until you open the debrief. Questions are free once it is open.", "faint")
	var seal := StampBox.new("OpenDebrief", ["seal"], "Guild seal")
	seal.area = self
	if campaign_over:
		seal.set_ready(false, "The campaign is over.")
	seal.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: open_requested.emit(party_id))
	set_foot(seal)
	open()


## True while the blank sheet waits for the seal.
func is_blank() -> bool:
	return visible and find_child("OpenDebrief", true, false) != null


## Opens on a news run's or a rescue's report.
func open_report(report: Dictionary, members: Array = [], _budget: int = 0) -> void:
	clear()
	_talking = false
	loot_bill.close()
	add_heading("Debrief")
	add_block(UiKit.wrapped("%s: %s" % [report["quest_title"], report["outcome"]], UiKit.INK, PRINT_SIZE))
	if not members.is_empty():
		add_block(UiKit.wrapped(", ".join(PackedStringArray(members.map(func(member: Dictionary) -> String:
			return str(member["name"])))), UiKit.INK_FAINT, SMALL_PRINT))
	# Their words.
	add_text(UiKit.speech(str(report["text"])))
	var injuries: Array = report["injuries"]
	if not injuries.is_empty():
		add_block(UiKit.wrapped("Injured: %s" % _hurt_list(injuries), UiKit.INK_WARN, SMALL_PRINT))
	var deaths: Array = report["deaths"]
	if not deaths.is_empty():
		add_block(UiKit.wrapped("Dead: %s" % ", ".join(PackedStringArray(deaths)), UiKit.INK_DANGER, SMALL_PRINT))
	add_block(UiKit.wrapped(str(report["result_text"]), UiKit.INK_FAINT, SMALL_PRINT))
	var done := UiKit.button("File it", "CloseDebrief")
	done.pressed.connect(close)
	add_buttons([done])
	open()


func close() -> void:
	super()
	_talking = false
	_new_note = null
	if loot_bill != null and loot_bill.visible:
		loot_bill.close()


## True while a quest party's talk is on screen.
func is_talking() -> bool:
	return visible and _talking


# --- The sheet -----------------------------------------------------------------


func _show_sheet(sheet: Dictionary) -> void:
	add_section("The job")
	var slip := "The slip said %s-rank" % sheet["claimed_rank"]
	if not str(sheet["rating"]).is_empty():
		slip += "; you rated it %s" % sheet["rating"]
	if int(sheet["recommended_party_size"]) > 0:
		slip += ", for a party of %d" % int(sheet["recommended_party_size"])
	add_block(UiKit.wrapped(slip + ".", UiKit.INK_FAINT, SMALL_PRINT))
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

	# The party is one piece under its heading: a name is not left alone
	# on the next page.
	var party := UiKit.vbox(9)
	party.name = "Party"
	var party_title := UiKit.title("The party", UiKit.INK, 14)
	party.add_child(party_title)
	add_block(party)
	for member: Dictionary in sheet["members"]:
		var said := str(member["said"])
		var text := "%s, %s" % [member["name"], str(member["condition"]).to_lower()]
		if not said.is_empty():
			text += ", %s, they say" % BAND_WORDS.get(said, said)
		var color := UiKit.INK_DANGER if member["condition"] == "Dead" else UiKit.INK
		var row := UiKit.wrapped(text, color, SMALL_PRINT)
		party.add_child(row)
		if not _last_sheet.is_empty() and not said.is_empty() and _said_before(member) != said:
			_flash(row)

	add_section("Pay")
	var result := str(sheet["result_text"])
	if int(sheet["commission"]) > 0:
		result += " Your commission is %d copper." % int(sheet["commission"])
	add_block(UiKit.wrapped(result, UiKit.INK, SMALL_PRINT))
	if int(sheet["share"]) > 0:
		add_block(UiKit.wrapped("%d copper each to the party." % int(sheet["share"]), UiKit.INK_FAINT, SMALL_PRINT))
	var injuries: Array = sheet["injuries"]
	if not injuries.is_empty():
		add_block(UiKit.wrapped("Injured: %s" % _hurt_list(injuries), UiKit.INK_WARN, SMALL_PRINT))
	var deaths: Array = sheet["deaths"]
	if not deaths.is_empty():
		add_block(UiKit.wrapped("Dead: %s" % ", ".join(PackedStringArray(deaths)), UiKit.INK_DANGER, SMALL_PRINT))
	var kit: Array = sheet["kit"]
	if not kit.is_empty():
		add_block(UiKit.wrapped("Kit sent: %s" % ", ".join(PackedStringArray(kit)), UiKit.INK_FAINT, SMALL_PRINT))

	var notes: Array = sheet["notes"]
	if not notes.is_empty():
		add_section("Noted")
		var old_notes: Array = _last_sheet.get("notes", [])
		for i: int in range(notes.size()):
			var line := UiKit.wrapped(UiKit.speech(str(notes[i])), UiKit.INK, SMALL_PRINT)
			add_block(line)
			if not _last_sheet.is_empty() and i >= old_notes.size():
				_flash(line)
				_new_note = line


## A fact about the job: "ask them" until it has been told.
func _fact(label: String, value: String, key: String) -> void:
	var known := not value.is_empty()
	var row := UiKit.wrapped("%s: %s" % [label, value if known else "ask them"],
		UiKit.INK if known else UiKit.INK_FAINT, SMALL_PRINT)
	row.name = "Fact_%s" % key
	add_block(row)
	if known and not _last_sheet.is_empty() and not _last_sheet.has(key):
		_flash(row)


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


static func _hurt_list(injuries: Array) -> String:
	var parts: Array[String] = []
	for injury: Dictionary in injuries:
		var named: Array = injury.get("conditions", [])
		parts.append("%s (%s)" % [injury["name"], ", ".join(PackedStringArray(named)) if not named.is_empty() else injury["condition"]])
	return ", ".join(PackedStringArray(parts))
