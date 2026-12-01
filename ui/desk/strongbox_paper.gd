extends "res://ui/desk/desk_paper.gd"
## Your strongbox, opened (L7; OWN-5): the purse, what the week's room and
## board cost and when they are due, and any arrears, with a Pay button.
## Paying is your own business: free, a black button, not the seal.

signal pay_requested

var _error: Label


func _init() -> void:
	super(420.0)
	name = "StrongboxPaper"


## living: the simulation's living view.
func open_for(living: Dictionary, campaign_over: bool) -> void:
	clear_sheet()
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
	body.add_child(lines)
	body.add_child(UiKit.wrapped("Unpaid at the week's end, it is taken from your purse; what the purse cannot cover is owed.",
		UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	_error = UiKit.wrapped("", UiKit.INK_DANGER, UiKit.SMALL_SIZE)
	_error.visible = false
	foot.add_child(_error)
	var close_button := UiKit.button("Close the lid", "CloseStrongbox")
	close_button.pressed.connect(close)
	var pay := UiKit.button("Pay %d c" % due if due > 0 else "Nothing due", "PayLiving")
	pay.disabled = campaign_over or due <= 0 or purse < due
	pay.tooltip_text = "Your purse cannot cover it." if purse < due else "Free: it takes no time."
	pay.pressed.connect(func() -> void: pay_requested.emit())
	add_buttons([close_button, pay])
	open()


func show_error(text: String) -> void:
	_error.text = text
	_error.visible = not text.is_empty()


func _line(what: String, value: String, node_name: String) -> Control:
	var row := UiKit.hbox(10)
	var label := UiKit.label(what, UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	label.custom_minimum_size = Vector2(120, 0)
	row.add_child(label)
	var said := UiKit.wrapped(value, UiKit.INK)
	said.name = node_name
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(said)
	return row
