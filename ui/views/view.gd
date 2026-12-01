extends Control
## One view the screen can show (SCR-1, SCR-3): the desk now, and later the
## shelf under it, the board, the hallway and the rooms. A view fills the
## picture and reads only the view functions.

## The view Esc steps back to, or "" for none (the desk).
var back_to: String = ""
## The move that steps back there.
var back_move: String = "cut"


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows the simulation's public view.
func show_view(_view: Dictionary) -> void:
	pass


## Called once the view is on screen.
func entered() -> void:
	pass


## Called as the view leaves the screen.
func left() -> void:
	pass
