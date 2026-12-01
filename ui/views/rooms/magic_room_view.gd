extends "res://ui/views/room_view.gd"
## The Magic Room (R3; ROM-1): Hester Lune by her lectern, and whoever is
## reading, each with a word for what they are doing. Its fixtures: the
## scrying mirror and new chalk lines (RM-7); both wait for R7.

const RoomArt := preload("res://ui/art/room_art.gd")


func _init() -> void:
	super("magic_room", RoomArt.magic_room(), "Magic Room")
	sim_room = "magic"
	fixture_spots = {"scrying_mirror": Vector2(1000, 120), "new_chalk_lines": Vector2(560, 120)}


func staff_place() -> Vector2:
	return Vector2(640, 500)
