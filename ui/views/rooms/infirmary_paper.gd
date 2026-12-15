extends "res://ui/paper/paper.gd"
## The papers laid in the Infirmary (R3; ROM-5): at a bedside, the orders
## for whoever lies there; from Sister Thole's table, her order book, with
## everyone in her beds, everyone she is keeping back at home, anyone else
## with something on file, and the assessment order for anyone in town. The
## assessment order, each treatment order (naming the treatment and who pays)
## and the fitness slip over her advice ("Against advice") take the guild
## seal in their box (L3-3); sending someone home, fitting a limb and sitting
## with someone are free, in black. It shows only what is on file.
##
## With the rooms automatic (dispatch puzzle K8; the view's "automatic"), she
## sees to the hurt herself: no assessment order and no order for what she
## gives or the temple replaces, her note at the head instead, and on each
## card the temple order, sealed and paid from the desk, which halves the
## days each hurt on file has left; or why the temple cannot be sent for.

signal assess_requested(adventurer_id: String, look_for: String)
signal treat_requested(adventurer_id: String, condition_uid: int, treatment_id: String)
signal sign_fit_requested(adventurer_id: String)
signal discharge_requested(adventurer_id: String)
signal sit_with_requested(adventurer_id: String)
signal fit_limb_requested(adventurer_id: String, item_uid: int)
signal temple_requested(adventurer_id: String)

const StampBox := preload("res://ui/desk/stamp_box.gd")
const Choices := preload("res://ui/paper/choices.gd")

## What "looking for" offers: a label and what it asks her to look for.
const LOOK_FOR := [["Anything", ""], ["Hurts of the mind", "mind"]]

var _who: Choices
var _look_for: Choices

## Whose bedside this paper lies at, or "" for her order book.
var bedside: String = ""


func _init() -> void:
	super("form")
	name = "InfirmaryPaper"
	outside_puts_down = false


## Lays the paper: her order book, or with `only_id` the orders at that
## person's bedside. A report just written, such as an assessment, shows
## first; then each bed and everyone kept back, a block each.
## `box` names the order the clerk came for at a bedside ("assess", "treat",
## "sign_fit" or "temple_heal"): the paper turns to the page that box is on.
func open_for(view: Dictionary, report: Dictionary = {}, only_id: String = "", box: String = "") -> void:
	clear()
	bedside = only_id
	var room: Dictionary = view["infirmary"]
	add_heading("%s's order book" % StaffNames.short("infirmary_keeper") if only_id.is_empty() else "At the bedside")
	if only_id.is_empty():
		# Her greeting is on her own order book. At a bedside the first page
		# is the person's card.
		var greeting := UiKit.wrapped("%s: %s" % [room["short_name"], UiKit.speech(str(room["greeting"]))], UiKit.INK, SMALL_PRINT)
		greeting.name = "Greeting"
		add_block(greeting)
	if bool(room.get("automatic", false)):
		var said := UiKit.wrapped(str(room.get("note", "")), UiKit.INK_FAINT, SMALL_PRINT)
		said.name = "AutomaticNote"
		add_block(said)
	if not report.is_empty():
		add_report(self, report)
		# It is on the first page: a paper already open turns back to it.
		body.shown = 0
	var beds: Array = room["beds"]
	if not only_id.is_empty():
		# One person's orders, at their bedside (or wherever they are).
		for group: String in ["beds", "held", "on_file"]:
			for adventurer: Dictionary in room[group]:
				if str(adventurer["id"]) == only_id:
					add_block(_card(adventurer, view, group == "beds"))
		if not bool(room.get("automatic", false)):
			_assess_block(view, room, only_id)
		_finish(room)
		if report.is_empty() and not box.is_empty():
			_turn_to_box.call_deferred(box)
		return
	var bed_title := add_section("Beds: %d of %d taken" % [beds.size(), room["bed_count"]])
	bed_title.name = "Beds"
	for i: int in range(int(room["bed_count"])):
		add_block(_card(beds[i] if i < beds.size() else {}, view, true))
	for group: Array in [["held", "Held", "Kept back, resting at home"], ["on_file", "OnFile", "Something on file, not in her care"]]:
		var people: Array = room[group[0]]
		if people.is_empty():
			continue
		var title := add_section(str(group[2]))
		title.name = str(group[1])
		for adventurer: Dictionary in people:
			add_block(_card(adventurer, view, false))
	if not bool(room.get("automatic", false)):
		_assess_block(view, room)
	_finish(room)


## The prices, in small print at the end, and the paper is laid.
func _finish(room: Dictionary) -> void:
	var costs := PackedStringArray(["A bed is %d c a night" % room["bed_cost"]])
	for treatment: Dictionary in room["treatments"]:
		if treatment["enabled"]:
			costs.append("%s %s" % [str(treatment["name"]).to_lower(), treatment["cost"]])
	var temple: Dictionary = room.get("temple_heal", {})
	if not temple.is_empty():
		costs.append("the temple %d copper" % int(temple["cost"]))
	add_text(", ".join(costs) + ". The desk pays for what a quest did; they pay for the rest.", "faint")
	open()


## Turns to the page holding the box for the order the clerk came for.
func _turn_to_box(box: String) -> void:
	if not visible:
		return
	# A card too long for a page is unrolled over the next frames.
	for i: int in range(3):
		await get_tree().process_frame
	if not visible:
		return
	body.lay_out()
	var pattern: String = {"assess": "Assess", "treat": "Treat_*", "sign_fit": "SignFit_*", "temple_heal": "Temple_*"}.get(box, "")
	if pattern.is_empty():
		return
	var found := body.find_children(pattern, "", true, false)
	if found.is_empty():
		return
	# The block of the page the box lies in: the box itself, or what holds it.
	var block := found[0] as Control
	while block != null and block.get_parent() != body:
		block = block.get_parent() as Control
	if block != null and body.page_of(block) >= 0:
		turn_to(body.page_of(block))


func show_error(text: String) -> void:
	note(text)


## One bed, or one person kept back at home: who, what is on file, when she
## will sign them fit, and what can be done.
func _card(adventurer: Dictionary, view: Dictionary, in_bed: bool) -> Control:
	var card := UiKit.vbox(0)
	if adventurer.is_empty():
		card.add_child(UiKit.label("An empty bed, made up tight.", UiKit.INK_FAINT, SMALL_PRINT))
		card.add_child(rule())
		return card
	var id := str(adventurer["id"])
	card.name = "Card_%s" % id
	card.add_child(UiKit.title(str(adventurer["name"]), UiKit.INK, 13))
	card.add_child(UiKit.wrapped(clearance_text(adventurer), UiKit.INK_WARN if adventurer["held"] else UiKit.INK_FAINT, SMALL_PRINT))
	for cond: Dictionary in adventurer["conditions"]:
		card.add_child(UiKit.wrapped(condition_text(cond), UiKit.INK, SMALL_PRINT))

	var offered := {}
	for treatment: Dictionary in view["infirmary"]["treatments"]:
		offered[str(treatment["id"])] = treatment
	for cond: Dictionary in adventurer["conditions"]:
		for treatment_id: String in cond["treatments"]:
			var treatment: Dictionary = offered.get(treatment_id, {})
			if treatment.is_empty() or not treatment["enabled"] or (cond["treated"] as Array).has(treatment_id):
				continue
			# A treatment order, naming the treatment and who pays: sealed, it is done.
			# The order's words and its box are one piece: on a long card
			# that runs over the page, the two are never parted.
			var order := UiKit.vbox(0)
			order.add_child(UiKit.wrapped("Treatment order: %s, %s. %s" % [treatment["name"], str(cond["name"]).to_lower(), treatment["cost"]],
				UiKit.PRINT_FADED, SMALL_PRINT))
			var treat := StampBox.new("Treat_%s_%d_%s" % [id, cond["uid"], treatment_id], ["seal"], "Guild seal")
			if view["campaign_over"]:
				treat.set_ready(false, "The campaign is over.")
			var uid := int(cond["uid"])
			treat.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: treat_requested.emit(id, uid, treatment_id))
			order.add_child(treat)
			card.add_child(order)
		for entry: Dictionary in view["armoury"]:
			if entry["in_store"] and (entry.get("restores", []) as Array).has(str(cond["id"])) and str(cond["fitted"]).is_empty():
				var item_uid := int(entry["uid"])
				var fit := _small(UiKit.button("Fit the %s" % str(entry["name"]).to_lower(), "Fit_%s_%d" % [id, item_uid]))
				fit.pressed.connect(func() -> void: fit_limb_requested.emit(id, item_uid))
				card.add_child(fit)
				# It must lie on her table first (CAR-10).
				if str(entry.get("room", "")) != "infirmary":
					card.add_child(UiKit.wrapped("%s: carry it to her table first." % UiKit.room_name(str(entry.get("room", ""))),
						UiKit.INK_FAINT, SMALL_PRINT))
	_temple_order(card, id, view)
	var free := HFlowContainer.new()
	free.add_theme_constant_override("h_separation", 12)
	if adventurer["conditions"].any(func(cond: Dictionary) -> bool: return cond["kind"] == "mind"):
		var sit := _small(UiKit.button("Sit with them", "SitWith_%s" % id))
		sit.pressed.connect(func() -> void: sit_with_requested.emit(id))
		free.add_child(sit)
	if in_bed:
		var home := _small(UiKit.button("Send home", "SendHome_%s" % id))
		home.pressed.connect(func() -> void: discharge_requested.emit(id))
		free.add_child(home)
	if free.get_child_count() > 0:
		card.add_child(free)
	else:
		free.free()
	if adventurer["held"] and not adventurer["signed_fit"]:
		# The fitness slip carries her note: sealed, they are fit over her advice.
		var slip := UiKit.vbox(0)
		slip.add_child(UiKit.wrapped("Fitness slip. Against advice.", UiKit.PRINT_FADED, SMALL_PRINT))
		var sign := StampBox.new("SignFit_%s" % id, ["seal"], "Guild seal")
		if view["campaign_over"]:
			sign.set_ready(false, "The campaign is over.")
		sign.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: sign_fit_requested.emit(id))
		slip.add_child(sign)
		card.add_child(slip)
	card.add_child(rule())
	return card


## The temple order on a card, with the rooms automatic (K8): what it does
## and its price, and the guild seal in its box sends for the priest; or, in
## faint ink, why the temple cannot be sent for. Nothing for someone the
## view does not list.
func _temple_order(card: Control, id: String, view: Dictionary) -> void:
	var temple: Dictionary = view["infirmary"].get("temple_heal", {})
	var people: Dictionary = temple.get("people", {})
	if not people.has(id):
		return
	var why := str(people[id])
	if not why.is_empty():
		var said := UiKit.wrapped(why, UiKit.INK_FAINT, SMALL_PRINT)
		said.name = "TempleWhy_%s" % id
		card.add_child(said)
		return
	# The order's words and its box are one piece, as a treatment order's.
	var order := UiKit.vbox(0)
	order.add_child(UiKit.wrapped("Temple order. %s" % temple["text"], UiKit.PRINT_FADED, SMALL_PRINT))
	var send := StampBox.new("Temple_%s" % id, ["seal"], "Guild seal")
	if view["campaign_over"]:
		send.set_ready(false, "The campaign is over.")
	send.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: temple_requested.emit(id))
	order.add_child(send)
	card.add_child(order)


## The assessment order, for anyone in town (or only `only_id`): who, and
## what to ask her to look for, each ringed; then the seal.
func _assess_block(view: Dictionary, room: Dictionary, only_id: String = "") -> void:
	start_page()
	add_section("Assessment order")
	_who = Choices.new("AssessWho")
	for adventurer: Dictionary in view["hall"]:
		if not only_id.is_empty() and str(adventurer["id"]) != only_id:
			continue
		_who.add_item(str(adventurer["name"]), null, "Who_%s" % adventurer["id"])
		_who.set_item_metadata(_who.item_count - 1, str(adventurer["id"]))
	if _who.item_count > 0:
		_who.select(0)
	var who_block := UiKit.vbox(0)
	who_block.add_child(UiKit.label("Have assessed", UiKit.PRINT_FADED, SMALL_PRINT))
	who_block.add_child(_who)
	add_block(who_block)
	_look_for = Choices.new("LookFor")
	for option: Array in LOOK_FOR:
		_look_for.add_item(str(option[0]))
	_look_for.select(0)
	var look_block := UiKit.vbox(0)
	look_block.add_child(UiKit.label("Looking for", UiKit.PRINT_FADED, SMALL_PRINT))
	look_block.add_child(_look_for)
	look_block.add_child(UiKit.wrapped("Name a hurt of the mind, or she writes it down as low spirits.", UiKit.INK_FAINT, SMALL_PRINT))
	add_block(look_block)
	var cost := int(room["assess_cost"])
	# The assessment order: the guild seal in its box sends them to her.
	var seal_block := UiKit.vbox(0)
	var assess := StampBox.new("Assess", ["seal"], "Guild seal")
	if view["campaign_over"]:
		assess.set_ready(false, "The campaign is over.")
	elif _who.item_count == 0:
		assess.set_ready(false, "Nobody in town to assess.")
	elif int(view["desk_budget"]) < cost:
		assess.set_ready(false, "The desk budget cannot cover it.")
	assess.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void:
		assess_requested.emit(str(_who.get_item_metadata(_who.selected)), str(LOOK_FOR[_look_for.selected][1])))
	seal_block.add_child(assess)
	seal_block.add_child(UiKit.label("Fee for the assessment: %d c" % cost, UiKit.PRINT_FADED, SMALL_PRINT))
	add_block(seal_block)


func select_for_assessment(adventurer_id: String) -> void:
	if _who == null or not is_instance_valid(_who):
		return
	for i: int in range(_who.item_count):
		if str(_who.get_item_metadata(i)) == adventurer_id:
			_who.select(i)


## A written report, as filed: its title and lines, as one block.
static func report_panel(report: Dictionary) -> Control:
	var column := UiKit.vbox(0)
	column.name = "Report"
	column.add_child(UiKit.title("%s, day %d" % [report["title"], report["day"]], UiKit.INK, 13))
	for line: String in report["lines"]:
		column.add_child(UiKit.wrapped(line, UiKit.INK, SMALL_PRINT))
	return column


## A written report on a paper: its title, then each line a block of its
## own, so a long report runs on to the next page.
static func add_report(paper: Control, report: Dictionary) -> void:
	var title := UiKit.title("%s, day %d" % [report["title"], report["day"]], UiKit.INK, 13)
	title.name = "Report"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	paper.call("add_block", title)
	for line: String in report["lines"]:
		paper.call("add_block", UiKit.wrapped(line, UiKit.INK, SMALL_PRINT))


## "Sister Thole will sign them fit on day 9", or why she will not need to.
static func clearance_text(adventurer: Dictionary) -> String:
	if adventurer["signed_fit"]:
		return "Signed fit over %s's advice" % StaffNames.short("infirmary_keeper")
	if adventurer["held"]:
		return "%s will sign them fit on day %d" % [StaffNames.short("infirmary_keeper"), adventurer["clear_day"]]
	return "Fit for duty"


## "Cracked ribs (torso), moderate, nursing care"
static func condition_text(cond: Dictionary) -> String:
	var parts := PackedStringArray([str(cond["name"])])
	if not str(cond["severity"]).is_empty():
		parts.append(str(cond["severity"]).to_lower())
	if cond["lasting"]:
		parts.append("for good")
	if not str(cond["fitted"]).is_empty():
		parts.append("fitted")
	var treated: Array = cond["treated"]
	if not treated.is_empty():
		parts.append("being treated: %s" % ", ".join(PackedStringArray(treated)))
	return ", ".join(parts)


func _small(target: Button) -> Button:
	target.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return target
