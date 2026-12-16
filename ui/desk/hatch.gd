extends Control
## The hatch in the middle of the desk (desk build brief DS5; DR-28): a
## panel of the desk's boards inside a brass ring, flush with the desk top.
## The lever opens it for a kit to rise through, and shuts it again at Desk.
##
## It only shows the lid: before it opens, the desk view pushes what lies on
## it off to the sides (DeskView.clear_hatch), and while it is open it is a
## fixture in the desk's motion. Nothing in the simulation hears of it.

const KitArt := preload("res://ui/art/kit_art.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const S := Pixel.SCALE

## How long the lid takes to drop away, or come back.
const LID_SECONDS := 0.2
## How far the lid drops as it opens, in art pixels.
const DROP := 2

var is_open: bool = false
## Moves at once, as everywhere with moves skipped (SCR-7).
var skip_moves: bool = false

var _well: TextureRect
var _lid: TextureRect
var _move: Tween


func _init() -> void:
	name = "Hatch"
	size = Vector2(KitArt.HATCH) * S
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_well = _picture("Well", KitArt.hatch(true))
	_lid = _picture("Lid", KitArt.hatch(false))


func _picture(node_name: String, texture: Texture2D) -> TextureRect:
	var out := TextureRect.new()
	out.name = node_name
	out.texture = texture
	out.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(out)
	return out


## Opens the lid: it drops a little and is gone, and the well shows; `cut`
## at once. Returns once open.
func open_lid(cut: bool = false) -> void:
	is_open = true
	await _lid_to(1.0, cut)


## Shuts the lid again; `cut` at once. Returns once shut.
func close_lid(cut: bool = false) -> void:
	is_open = false
	await _lid_to(0.0, cut)


## The lid from shut (0) to gone (1).
var _opened: float = 0.0:
	set(value):
		_opened = value
		_lid.position.y = roundf(DROP * value) * S
		_lid.modulate.a = 1.0 - value
		_lid.visible = value < 1.0


func _lid_to(amount: float, cut: bool = false) -> void:
	if _move != null and _move.is_valid():
		_move.kill()
	if cut or skip_moves or Input.is_key_pressed(KEY_SHIFT) or not is_inside_tree():
		_opened = amount
		return
	_move = create_tween()
	_move.tween_property(self, "_opened", amount, LID_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	while _move != null and _move.is_valid() and _move.is_running() and is_inside_tree():
		await get_tree().process_frame
