extends VBoxContainer
## A haggle on a form: the price as it stands, how the haggle is going, and
## the bar to strike. Used by the debrief and by the bill of sale. Reads only
## the haggle's public view; the dialog says what the price means in copper.

signal struck(at: int)

const UiKit := preload("res://ui/ui_kit.gd")
const HaggleBar := preload("res://ui/haggle_bar.gd")

var bar: HaggleBar
var _price: Label
var _status: Label


func _init() -> void:
	name = "BargainBox"
	add_theme_constant_override("separation", 4)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(UiKit.caption("Haggling"))
	_price = UiKit.wrapped("", UiKit.INK, 13)
	_price.name = "HagglePrice"
	_price.add_theme_font_override("font", UiKit.bold_font())
	add_child(_price)
	bar = HaggleBar.new()
	bar.struck.connect(func(at: int) -> void: struck.emit(at))
	add_child(bar)
	_status = UiKit.wrapped("", UiKit.INK_FAINT, 12)
	_status.name = "HaggleStatus"
	add_child(_status)
	visible = false


## Shows a haggle, or hides the box when there is none. price_text says what
## the terms come to, such as "Their price: 37 copper (they asked 43)".
func show_bargain(haggle: Dictionary, price_text: String) -> void:
	visible = not haggle.is_empty()
	if not visible:
		bar.show_haggle({})
		return
	_price.text = price_text
	var phase := str(haggle.get("phase", ""))
	var rounds_left := int(haggle.get("rounds_left", 0))
	var rounds := "%d round%s left" % [rounds_left, "" if rounds_left == 1 else "s"]
	var how := ""
	match phase:
		"argue":
			how = "Make your case, then stop the needle on the bar."
		"strike":
			how = "Click the bar, or press Space, to stop the needle."
		"final":
			how = "They've had enough of haggling." if haggle.get("walked", false) \
				else "That's as far as it goes. Shake on it, or let it go."
		"accepted":
			how = "Agreed."
		"declined":
			how = "Let go."
	# A sentence, not a title: "3 rounds left.", not "3 Rounds Left."
	_status.text = "%s %s." % [how, rounds] if phase == "argue" or phase == "strike" else how
	bar.show_haggle(haggle)
