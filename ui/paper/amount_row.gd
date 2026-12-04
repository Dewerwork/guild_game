extends "res://ui/paper/choices.gd"
## A printed row of amounts on a paper (UXD-7): the clerk rings one. It
## stands where a number box stood: `value` and value_changed() are its.

signal value_changed(value: float)

var value: float:
	get:
		return float(selected_id()) if selected >= 0 else 0.0
	set(amount):
		set_value_no_signal(amount)
var min_value: float = 0.0
var max_value: float = 0.0


## `amounts` are the steps allowed; `unit` is printed after each ("%").
func _init(node_name: String = "", amounts: Array = [], unit: String = "") -> void:
	super(node_name)
	set_amounts(amounts, unit)
	chosen.connect(func(id: Variant) -> void: value_changed.emit(float(id)))


func set_amounts(amounts: Array, unit: String = "") -> void:
	clear()
	for amount: Variant in amounts:
		add_item("%s%s" % [str(amount), unit], float(amount))
	if not amounts.is_empty():
		min_value = float(amounts.min())
		max_value = float(amounts.max())


## Rings the amount nearest to this one, without saying so.
func set_value_no_signal(amount: float) -> void:
	var best := -1
	for i: int in range(item_count):
		if best < 0 or absf(float(get_item_id(i)) - amount) < absf(float(get_item_id(best)) - amount):
			best = i
	select(best)
