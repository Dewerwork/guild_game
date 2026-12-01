extends "res://ui/views/room_view.gd"
## The Training Yard (R3; ROM-1, ROM-3): Jory Brask by the weapon rack, and
## whoever is training, each with a word for what they are doing. The D exam
## is played here. Its fixture: the Long March route (RM-7).

const RoomArt := preload("res://ui/art/room_art.gd")


func _init() -> void:
	super("training_yard", RoomArt.yard(), "Training Yard")
	sim_room = "yard"
	fixture_spots = {"long_march_route": Vector2(1000, 120)}


func staff_place() -> Vector2:
	return Vector2(230, 560)
