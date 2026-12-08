extends "res://ui/paper/paper.gd"
## The order for a room's fixture (R3; RM-7): what it is, what it does, and
## its cost, paid from the desk budget once the guild seal is on it. One
## whose effect belongs to a later phase says so, and can still be bought.

signal buy_requested(fixture_id: String)

const StampBox := preload("res://ui/desk/stamp_box.gd")

var fixture_id: String = ""


func _init() -> void:
	super("order")
	name = "FixtureOrder"


func open_for(fixture: Dictionary, budget: int, campaign_over: bool) -> void:
	clear()
	fixture_id = str(fixture["id"])
	add_heading("Order")
	add_block(UiKit.hand(str(fixture["name"]), PRINT_SIZE + 2))
	add_text(str(fixture["does"]))
	add_text("%d copper, from the desk budget (%d c in it)." % [fixture["cost"], budget], "faint")
	if not fixture["works"]:
		add_block(UiKit.wrapped("Bought now, it does nothing until the rooms phase %s builds it." % fixture["phase"],
			UiKit.INK_WARN, SMALL_PRINT))
	var seal := StampBox.new("BuyFixture", ["seal"], "Guild seal")
	seal.area = self
	seal.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: buy_requested.emit(fixture_id))
	if fixture["bought"]:
		seal.set_ready(false, "The guild has it already.")
	elif campaign_over:
		seal.set_ready(false, "The campaign is over.")
	elif budget < int(fixture["cost"]):
		seal.set_ready(false, "The desk budget cannot cover it.")
	set_foot(seal)
	open()


func show_error(text: String) -> void:
	note(text)
