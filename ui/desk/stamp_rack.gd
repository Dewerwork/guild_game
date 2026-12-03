extends Control
## The stamp rack at the front of the desk (L3; STP-1, STP-8): the guild seal,
## the seven rank stamps F to S, and the ink pad. Clicking a stamp picks it up
## (stamp_hand.gd). The pad looks dry once no time slot is left today; the
## rank stamps still work then, as they spend nothing.
##
## The rack lies along the front edge of the desk, where no paper or dialog
## reaches, so it is always in reach; it sits over any dialog that is open.
## The Missing and Deceased stamps are kept in the drawer under the desk.

signal stamp_chosen(stamp: String)

const UiKit := preload("res://ui/ui_kit.gd")
const DeskArt := preload("res://ui/art/desk_art.gd")
const Pixel := preload("res://ui/art/pixel.gd")

## Where the rack lies: the front strip of the desk, which papers and
## dialogs leave clear.
const RECT := Rect2(1480, 1002, 424, 62)
const S := Pixel.SCALE
const RANKS := ["F", "E", "D", "C", "B", "A", "S"]

var _pad: TextureRect
var _dry: bool = false


func _init() -> void:
	name = "StampRack"
	position = RECT.position
	size = RECT.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var board := TextureRect.new()
	board.texture = DeskArt.stamp_rack(int(RECT.size.x / S) - 22)
	board.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	board.position = Vector2(66, RECT.size.y - 18)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)
	_pad = TextureRect.new()
	_pad.name = "InkPad"
	_pad.texture = DeskArt.ink_pad(false)
	_pad.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pad.position = Vector2(0, RECT.size.y - 30)
	_pad.mouse_filter = Control.MOUSE_FILTER_PASS
	_pad.tooltip_text = "The ink pad."
	add_child(_pad)
	var x := 72.0
	for kind: String in ["seal"] + RANKS:
		var button := _stamp_button(kind)
		button.position = Vector2(x, 0)
		add_child(button)
		x += button.custom_minimum_size.x + 2.0


## The pad goes dry when no time slot is left today (STP-8).
func show_slots(slots_left: int) -> void:
	_dry = slots_left <= 0
	_pad.texture = DeskArt.ink_pad(_dry)
	_pad.tooltip_text = "The ink pad is dry: no time slots are left today. The seal will leave only a faint ring." \
		if _dry else "The ink pad. Each press of the seal uses a time slot."


func is_dry() -> bool:
	return _dry


## A stamp on the rack, by its kind: "seal" or a rank letter.
func stamp_for(kind: String) -> BaseButton:
	return get_node_or_null("Stamp_%s" % kind) as BaseButton


func _stamp_button(kind: String) -> Button:
	var button := Button.new()
	button.name = "Stamp_%s" % kind
	button.icon = DeskArt.stamp(kind)
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.expand_icon = false
	var art := button.icon.get_size()
	button.custom_minimum_size = Vector2(art.x + 4, art.y + 2)
	button.size = button.custom_minimum_size
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.tooltip_text = "The guild seal. Press it on a paper to post, sign, send or order; each press uses a time slot." \
		if kind == "seal" else "The %s rank stamp. Press it on a form or a file to put %s on it. Free." % [kind, kind]
	button.pressed.connect(func() -> void: stamp_chosen.emit(kind))
	if kind != "seal":
		var letter := UiKit.label(kind, UiKit.TEXT, 12)
		letter.add_theme_font_override("font", UiKit.bold_font())
		letter.position = Vector2(art.x / 2.0 - 2.0, 31)
		letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(letter)
	return button
