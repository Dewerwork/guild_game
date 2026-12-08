extends "res://ui/paper/paper.gd"
## Your strongbox, opened (L7; OWN-5): the purse, what the week's room and
## board cost and when they are due, and any arrears, with a Pay button.
## Paying is your own business: free, a black button, not the seal.

signal pay_requested


func _init() -> void:
	super("order")
	name = "StrongboxPaper"


## living: the simulation's living view.
func open_for(living: Dictionary, campaign_over: bool) -> void:
	clear()
	add_heading("Your strongbox")
	var purse := int(living.get("purse", 0))
	var due := int(living.get("due", 0))
	var arrears := int(living.get("arrears", 0))
	var lines := UiKit.vbox(4)
	lines.name = "StrongboxLines"
	lines.add_child(_line("Purse", "%d copper" % purse, "Purse"))
	lines.add_child(_line("Room and board", "%d c a week: %d rent, %d food" % [int(living.get("weekly", 0)),
		int(living.get("rent", 0)), int(living.get("food", 0))], "Weekly"))
	if bool(living.get("paid", false)) and arrears == 0:
		lines.add_child(_line("Due", "Paid for this week", "Due"))
	else:
		lines.add_child(_line("Due", "%d c by the end of day %d" % [due, int(living.get("due_day", 0))], "Due"))
	if arrears > 0:
		lines.add_child(_line("Arrears", "%d c owed from weeks gone" % arrears, "Arrears"))
	add_block(lines)
	add_text("Unpaid at the week's end, it is taken from your purse; what the purse cannot cover is owed. Paying is free: it takes no time.", "faint")
	var pay := UiKit.button("Pay %d c" % due if due > 0 else "Nothing due", "PayLiving")
	pay.disabled = campaign_over or due <= 0 or purse < due
	pay.pressed.connect(func() -> void: pay_requested.emit())
	add_buttons([pay])
	if due > 0 and purse < due:
		note("Your purse cannot cover it.")
	open()


func show_error(text: String) -> void:
	note(text)


func _line(what: String, value: String, node_name: String) -> Control:
	var row := UiKit.vbox(0)
	row.add_child(UiKit.label(what, UiKit.INK_FAINT, SMALL_PRINT))
	var said := UiKit.wrapped(value, UiKit.HAND_INK, PRINT_SIZE)
	said.add_theme_font_override("font", UiKit.hand_font())
	said.name = node_name
	row.add_child(said)
	return row
