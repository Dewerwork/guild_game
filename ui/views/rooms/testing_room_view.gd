extends "res://ui/views/room_view.gd"
## The Testing Room (R3; ROM-1, ROM-3): Hugh Tallis at the long table, or
## Thava Sorn during her visit; the F exam is played here, with the margin
## chalked on the slate. Its fixture: the oral exam table (RM-7).

const RoomArt := preload("res://ui/art/room_art.gd")


func _init() -> void:
	super("testing_room", RoomArt.testing_room(), "Testing Room")
	sim_room = "testing"
	fixture_spots = {"oral_table": Vector2(120, 470)}


func staff_place() -> Vector2:
	return Vector2(570, 420)
