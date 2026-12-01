extends "res://ui/modal.gd"
## The infirmary: Sister Thole's beds and who is in them, who she is keeping
## back at home, and what the clerk can order. The assessment order, each
## treatment order (naming the treatment and who pays) and the fitness slip
## over her advice ("Against advice") lie in the room, and the guild seal
## pressed in its box orders it (L3-3); sending someone home, fitting a limb
## and sitting with someone are free, in black. It shows only what is on file.

signal assess_requested(adventurer_id: String, look_for: String)
signal treat_requested(adventurer_id: String, condition_uid: int, treatment_id: String)
signal sign_fit_requested(adventurer_id: String)
signal discharge_requested(adventurer_id: String)
signal sit_with_requested(adventurer_id: String)
signal fit_limb_requested(adventurer_id: String, item_uid: int)

const Figures := preload("res://ui/art/figures.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")

## What the "look for" picker offers: a label and what it asks her to look for.
const LOOK_FOR := [["Anything", ""], ["Hurts of the mind", "mind"]]

var _error: Label
var _who: OptionButton
var _look_for: OptionButton


func _init() -> void:
	super(920.0)


## Opens the room. A report just written, such as an assessment, shows first,
## above the beds; the beds and everyone kept back scroll beneath it.
func open_for(view: Dictionary, report: Dictionary = {}) -> void:
	clear_sheet()
	var room: Dictionary = view["infirmary"]
	add_heading("Infirmary")
	var greeting := UiKit.wrapped("%s: %s" % [room["short_name"], UiKit.speech(str(room["greeting"]))], UiKit.INK)
	greeting.name = "Greeting"
	head.add_child(greeting)

	# The beds and everyone kept back are the sheet's scrolling middle.
	var list := body
	if not report.is_empty():
		list.add_child(_report(report))
	var beds: Array = room["beds"]
	list.add_child(UiKit.caption("Beds: %d of %d taken" % [beds.size(), room["bed_count"]]))
	var grid := _grid("Beds")
	for i: int in range(int(room["bed_count"])):
		grid.add_child(_card(beds[i] if i < beds.size() else {}, view, true))
	list.add_child(grid)

	for group: Array in [["held", "Held", "Kept back, resting at home"], ["on_file", "OnFile", "Something on file, not in her care"]]:
		var people: Array = room[group[0]]
		if people.is_empty():
			continue
		list.add_child(UiKit.caption(str(group[2])))
		var cards := _grid(str(group[1]))
		for adventurer: Dictionary in people:
			cards.add_child(_card(adventurer, view, false))
		list.add_child(cards)

	foot.add_child(_assess_row(view, room))
	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	foot.add_child(_error)
	var costs := PackedStringArray(["A bed is %d c a night" % room["bed_cost"]])
	for treatment: Dictionary in room["treatments"]:
		if treatment["enabled"]:
			costs.append("%s %s" % [str(treatment["name"]).to_lower(), treatment["cost"]])
	foot.add_child(UiKit.wrapped(", ".join(costs) + ". The desk pays for what a quest did; they pay for the rest.",
		UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	var done := UiKit.button("Close", "CloseInfirmary")
	done.custom_minimum_size = Vector2(100, 0)
	done.pressed.connect(close)
	add_buttons([done])
	open()


func _grid(node_name: String) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = node_name
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	return grid


func show_error(text: String) -> void:
	if _error != null:
		_error.text = text


## One bed, or one person kept back at home: who, what is on file, when she
## will sign them fit, and what can be done.
func _card(adventurer: Dictionary, view: Dictionary, in_bed: bool) -> Control:
	var card := UiKit.paper(8)
	card.custom_minimum_size = Vector2(416, 0)
	var column := UiKit.vbox(3)
	card.add_child(column)
	if adventurer.is_empty():
		column.add_child(UiKit.label("An empty bed, made up tight.", UiKit.INK_FAINT))
		return card
	var id := str(adventurer["id"])
	card.name = "Card_%s" % id
	var top := UiKit.hbox(8)
	var drawn := str(adventurer.get("look", ""))
	top.add_child(UiKit.picture(Figures.bust(str(adventurer["class"]), Figures.look_for(id),
		drawn if not drawn.is_empty() else str(adventurer["condition"]))))
	var who := UiKit.vbox(0)
	who.add_child(UiKit.title(str(adventurer["name"]), UiKit.INK, 15))
	who.add_child(UiKit.label(clearance_text(adventurer), UiKit.INK_WARN if adventurer["held"] else UiKit.INK_FAINT, 12))
	top.add_child(who)
	column.add_child(top)
	for cond: Dictionary in adventurer["conditions"]:
		column.add_child(UiKit.wrapped(condition_text(cond), UiKit.INK, 13))

	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 6)
	actions.add_theme_constant_override("v_separation", 4)
	var offered := {}
	for treatment: Dictionary in view["infirmary"]["treatments"]:
		offered[str(treatment["id"])] = treatment
	for cond: Dictionary in adventurer["conditions"]:
		for treatment_id: String in cond["treatments"]:
			var treatment: Dictionary = offered.get(treatment_id, {})
			if treatment.is_empty() or not treatment["enabled"] or (cond["treated"] as Array).has(treatment_id):
				continue
			# A treatment order, naming the treatment and who pays: sealed, it is done.
			var label := "Treatment order: %s, %s. %s" % [treatment["name"], str(cond["name"]).to_lower(), treatment["cost"]]
			var treat := StampBox.new("Treat_%s_%d_%s" % [id, cond["uid"], treatment_id], ["seal"], label)
			treat.custom_minimum_size = Vector2(190, 34)
			treat.tooltip_text = "%s. %s" % [treatment["cost"], treatment["text"]]
			if view["campaign_over"]:
				treat.set_ready(false, "The campaign is over.")
			var uid := int(cond["uid"])
			treat.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: treat_requested.emit(id, uid, treatment_id))
			actions.add_child(treat)
		for entry: Dictionary in view["armoury"]:
			if entry["in_store"] and (entry.get("restores", []) as Array).has(str(cond["id"])) and str(cond["fitted"]).is_empty():
				var item_uid := int(entry["uid"])
				var fit := _small(UiKit.button("Fit the %s" % str(entry["name"]).to_lower(), "Fit_%s_%d" % [id, item_uid]))
				fit.pressed.connect(func() -> void: fit_limb_requested.emit(id, item_uid))
				actions.add_child(fit)
	if adventurer["conditions"].any(func(cond: Dictionary) -> bool: return cond["kind"] == "mind"):
		var sit := _small(UiKit.button("Sit with them", "SitWith_%s" % id))
		sit.tooltip_text = "Free, once a day. Eases a hurt of the mind a step."
		sit.pressed.connect(func() -> void: sit_with_requested.emit(id))
		actions.add_child(sit)
	if adventurer["held"] and not adventurer["signed_fit"]:
		# The fitness slip carries her note: sealed, they are fit over her advice.
		var sign := StampBox.new("SignFit_%s" % id, ["seal"], "Fitness slip. Against advice. Seal here")
		sign.custom_minimum_size = Vector2(190, 34)
		sign.tooltip_text = "Sign them fit for duty over Sister Thole's advice. It goes on record."
		if view["campaign_over"]:
			sign.set_ready(false, "The campaign is over.")
		sign.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: sign_fit_requested.emit(id))
		actions.add_child(sign)
	if in_bed:
		var home := _small(UiKit.button("Send home", "SendHome_%s" % id))
		home.tooltip_text = "Free the bed. They rest at home."
		home.pressed.connect(func() -> void: discharge_requested.emit(id))
		actions.add_child(home)
	column.add_child(actions)
	return card


## Assess anyone in town: who, and what to ask her to look for.
func _assess_row(view: Dictionary, room: Dictionary) -> Control:
	var row := UiKit.hbox(8)
	row.add_child(UiKit.label("Have assessed:", UiKit.INK))
	_who = OptionButton.new()
	_who.name = "AssessWho"
	_who.focus_mode = Control.FOCUS_NONE
	for adventurer: Dictionary in view["hall"]:
		_who.add_item(str(adventurer["name"]))
		_who.set_item_metadata(_who.item_count - 1, str(adventurer["id"]))
	row.add_child(_who)
	row.add_child(UiKit.label("looking for", UiKit.INK))
	_look_for = OptionButton.new()
	_look_for.name = "LookFor"
	_look_for.focus_mode = Control.FOCUS_NONE
	for option: Array in LOOK_FOR:
		_look_for.add_item(str(option[0]))
	_look_for.tooltip_text = "Name a hurt of the mind, or she writes it down as low spirits."
	row.add_child(_look_for)
	var cost := int(room["assess_cost"])
	# The assessment order: the guild seal in its box sends them to her.
	var assess := StampBox.new("Assess", ["seal"], "Assessment order (%d c): seal here" % cost)
	assess.custom_minimum_size = Vector2(200, 36)
	if view["campaign_over"]:
		assess.set_ready(false, "The campaign is over.")
	elif _who.item_count == 0:
		assess.set_ready(false, "Nobody in town to assess.")
	elif int(view["desk_budget"]) < cost:
		assess.set_ready(false, "The desk budget cannot cover it.")
	assess.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void:
		assess_requested.emit(str(_who.get_item_metadata(_who.selected)), str(LOOK_FOR[_look_for.selected][1])))
	row.add_child(assess)
	return row


func select_for_assessment(adventurer_id: String) -> void:
	for i: int in range(_who.item_count):
		if str(_who.get_item_metadata(i)) == adventurer_id:
			_who.select(i)


## A written report, as filed: its title and lines.
static func report_panel(report: Dictionary) -> Control:
	var box := UiKit.paper(10)
	box.name = "Report"
	var column := UiKit.vbox(2)
	box.add_child(column)
	column.add_child(UiKit.title("%s, day %d" % [report["title"], report["day"]], UiKit.INK, 15))
	for line: String in report["lines"]:
		column.add_child(UiKit.wrapped(line, UiKit.INK, 13))
	return box


func _report(report: Dictionary) -> Control:
	return report_panel(report)


## "Sister Thole will sign them fit on day 9", or why she will not need to.
static func clearance_text(adventurer: Dictionary) -> String:
	if adventurer["signed_fit"]:
		return "Signed fit over Sister Thole's advice"
	if adventurer["held"]:
		return "Sister Thole will sign them fit on day %d" % adventurer["clear_day"]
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
	UiKit.slim(target)
	target.add_theme_font_size_override("font_size", 13)
	return target
