extends "res://ui/desk/desk_paper.gd"
## The order for a room's fixture (R3; RM-7): what it is, what it does, and
## its cost, paid from the desk budget once the guild seal is on it. One
## whose effect belongs to a later phase says so, and can still be bought.

signal buy_requested(fixture_id: String)

const StampBox := preload("res://ui/desk/stamp_box.gd")

var fixture_id: String = ""
var _error: Label


func _init() -> void:
	super(460.0)
	name = "FixtureOrder"


func open_for(fixture: Dictionary, budget: int, campaign_over: bool) -> void:
	clear_sheet()
	fixture_id = str(fixture["id"])
	add_heading("Order: %s" % fixture["name"])
	body.add_child(UiKit.wrapped(str(fixture["does"]), UiKit.INK))
	body.add_child(UiKit.label("%d copper, from the desk budget (%d c in it)." % [fixture["cost"], budget], UiKit.INK_FAINT,
		UiKit.SMALL_SIZE))
	if not fixture["works"]:
		body.add_child(UiKit.wrapped("Bought now, it does nothing until the rooms phase %s builds it." % fixture["phase"],
			UiKit.INK_WARN, UiKit.SMALL_SIZE))
	_error = UiKit.wrapped("", UiKit.INK_DANGER, UiKit.SMALL_SIZE)
	_error.visible = false
	foot.add_child(_error)
	var cancel := UiKit.button("Put away", "CancelFixture")
	cancel.pressed.connect(close)
	var seal := StampBox.new("BuyFixture", ["seal"], "Seal here to buy it")
	seal.custom_minimum_size = Vector2(170, 40)
	seal.area = panel
	seal.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: buy_requested.emit(fixture_id))
	if fixture["bought"]:
		seal.set_ready(false, "The guild has it already.")
	elif campaign_over:
		seal.set_ready(false, "The campaign is over.")
	elif budget < int(fixture["cost"]):
		seal.set_ready(false, "The desk budget cannot cover it.")
	add_buttons([cancel]).add_child(seal)
	open()


func show_error(text: String) -> void:
	_error.text = text
	_error.visible = not text.is_empty()
