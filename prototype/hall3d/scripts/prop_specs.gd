@tool
extends RefCounted
## What each prop is: its real-world size in metres, where its origin sits, how
## a generated model is fitted to it, how it snaps, and the placeholder built
## when no model is there yet.
##
## Every prop faces −Z: its front (the side people see in the hall) looks down
## the prop's own −Z axis. Placed props are turned to face the room.
##
## align is the point of the prop's bounding box that sits on its origin, as
## fractions of the box: (0.5, 0, 0.5) is the middle of the bottom. Walls put
## their room-facing face on the origin (z 0); things that hang on a wall put
## their back there (z 1).
##
## fit is how a generated model is made the right size: "stretch" to exactly
## this box (room pieces, which must line up), "box" to fit inside it without
## changing its proportions, "height" or "width" to match that one measure.

const MeshBuilder := preload("res://prototype/hall3d/scripts/mesh_builder.gd")

const ROOM := {"grid": 0.5, "turn": 90.0}
const FITTING := {"grid": 0.05, "turn": 90.0}
const FURNITURE := {"grid": 0.1, "turn": 15.0}
const CLUTTER := {"grid": 0.01, "turn": 15.0}

const SPECS := {
	# Room pieces.
	"floor_tile": {"kind": "room", "size": Vector3(2.0, 0.1, 2.0), "align": Vector3(0.5, 1.0, 0.5), "fit": "stretch"},
	"ceiling_tile": {"kind": "room", "size": Vector3(2.0, 0.25, 2.0), "align": Vector3(0.5, 0.0, 0.5), "fit": "stretch"},
	"wall_plain": {"kind": "room", "size": Vector3(2.0, 4.25, 0.35), "align": Vector3(0.5, 0.0, 0.0), "fit": "stretch"},
	"wall_window": {"kind": "room", "size": Vector3(2.0, 4.25, 0.35), "align": Vector3(0.5, 0.0, 0.0), "fit": "stretch"},
	"wall_door": {"kind": "room", "size": Vector3(2.0, 4.25, 0.35), "align": Vector3(0.5, 0.0, 0.0), "fit": "stretch"},
	"partition": {"kind": "room", "size": Vector3(2.0, 2.4, 0.12), "align": Vector3(0.5, 0.0, 0.5), "fit": "stretch"},
	"beam": {"kind": "room", "size": Vector3(12.0, 0.35, 0.3), "align": Vector3(0.5, 1.0, 0.5), "fit": "stretch"},
	"post": {"kind": "room", "size": Vector3(0.3, 4.0, 0.3), "align": Vector3(0.5, 0.0, 0.5), "fit": "stretch"},
	"window": {"kind": "fitting", "size": Vector3(1.1, 2.1, 0.16), "align": Vector3(0.5, 0.0, 0.0), "fit": "stretch"},
	"door": {"kind": "fitting", "size": Vector3(1.5, 2.55, 0.3), "align": Vector3(0.5, 0.0, 0.0), "fit": "stretch"},
	# Furniture.
	"counter": {"kind": "furniture", "size": Vector3(4.0, 0.85, 0.75), "align": Vector3(0.5, 0.0, 0.5), "fit": "stretch"},
	"table": {"kind": "furniture", "size": Vector3(2.4, 0.76, 0.8), "align": Vector3(0.5, 0.0, 0.5), "fit": "box"},
	"bench": {"kind": "furniture", "size": Vector3(2.2, 0.45, 0.3), "align": Vector3(0.5, 0.0, 0.5), "fit": "box"},
	"hearth": {"kind": "furniture", "size": Vector3(3.0, 4.0, 0.9), "align": Vector3(0.5, 0.0, 1.0), "fit": "box"},
	"quest_board": {"kind": "furniture", "size": Vector3(1.6, 1.25, 0.08), "align": Vector3(0.5, 0.0, 1.0), "fit": "box"},
	"coat_pegs": {"kind": "furniture", "size": Vector3(1.2, 0.12, 0.12), "align": Vector3(0.5, 0.0, 1.0), "fit": "width"},
	"log_pile": {"kind": "furniture", "size": Vector3(0.8, 0.42, 0.4), "align": Vector3(0.5, 0.0, 0.5), "fit": "box"},
	# Clutter.
	"coat": {"kind": "clutter", "size": Vector3(0.44, 1.0, 0.16), "align": Vector3(0.5, 1.0, 1.0), "fit": "height"},
	"hat": {"kind": "clutter", "size": Vector3(0.36, 0.16, 0.36), "align": Vector3(0.5, 0.0, 0.5), "fit": "box"},
	"tankard": {"kind": "clutter", "size": Vector3(0.12, 0.13, 0.1), "align": Vector3(0.5, 0.0, 0.5), "fit": "height"},
	"candle": {"kind": "clutter", "size": Vector3(0.1, 0.1, 0.1), "align": Vector3(0.5, 0.0, 0.5), "fit": "box"},
	"loaf": {"kind": "clutter", "size": Vector3(0.26, 0.11, 0.15), "align": Vector3(0.5, 0.0, 0.5), "fit": "box"},
	"plate": {"kind": "clutter", "size": Vector3(0.24, 0.02, 0.24), "align": Vector3(0.5, 0.0, 0.5), "fit": "width"},
	"bell": {"kind": "clutter", "size": Vector3(0.1, 0.1, 0.1), "align": Vector3(0.5, 0.0, 0.5), "fit": "box"},
	"inkwell": {"kind": "clutter", "size": Vector3(0.1, 0.2, 0.07), "align": Vector3(0.5, 0.0, 0.5), "fit": "height"},
}


static func has(prop_name: String) -> bool:
	return SPECS.has(prop_name)


static func names() -> Array[String]:
	var out: Array[String] = []
	for prop_name: String in SPECS:
		out.append(prop_name)
	return out


static func spec(prop_name: String) -> Dictionary:
	return SPECS.get(prop_name, {})


static func size_of(prop_name: String) -> Vector3:
	return spec(prop_name).get("size", Vector3.ONE)


static func align_of(prop_name: String) -> Vector3:
	return spec(prop_name).get("align", Vector3(0.5, 0.0, 0.5))


## How far apart the snapping grid's steps are, and how far a turn snaps.
static func snapping_of(prop_name: String) -> Dictionary:
	match str(spec(prop_name).get("kind", "")):
		"room":
			return ROOM
		"fitting":
			return FITTING
		"furniture":
			return FURNITURE
	return CLUTTER


## The placeholder for a prop, or null for a name with no spec. `ramp` is the
## colour ramp of a prop that comes in colours (a coat, a hat).
static func placeholder(prop_name: String, ramp: String = "") -> ArrayMesh:
	var b := MeshBuilder.new()
	match prop_name:
		"floor_tile":
			_floor_tile(b)
		"ceiling_tile":
			_ceiling_tile(b)
		"wall_plain":
			_wall(b, Rect2())
		"wall_window":
			_wall(b, Rect2(-0.5, 1.15, 1.0, 2.0))
		"wall_door":
			_wall(b, Rect2(-0.65, 0.0, 1.3, 2.4))
		"partition":
			_partition(b)
		"beam":
			b.block("wood_1", Vector3(-6.0, -0.35, -0.15), Vector3(6.0, 0.0, 0.15))
			b.block("wood_0", Vector3(-6.0, -0.36, -0.05), Vector3(6.0, -0.34, 0.05))
		"post":
			b.block("wood_1", Vector3(-0.15, 0.0, -0.15), Vector3(0.15, 4.0, 0.15))
			b.block("wood_0", Vector3(-0.15, 0.0, -0.15), Vector3(0.15, 0.12, 0.15))
		"window":
			_window(b)
		"door":
			_door(b)
		"counter":
			_counter(b)
		"table":
			_table(b)
		"bench":
			_bench(b)
		"hearth":
			_hearth(b)
		"quest_board":
			_quest_board(b)
		"coat_pegs":
			_coat_pegs(b)
		"log_pile":
			_log_pile(b)
		"coat":
			_coat(b, ramp if not ramp.is_empty() else "leather")
		"hat":
			_hat(b, ramp if not ramp.is_empty() else "leather")
		"tankard":
			b.cylinder("wood_3", 0.045, 0.13, Vector3(-0.015, 0.065, 0.0))
			b.cylinder("charcoal_1", 0.047, 0.012, Vector3(-0.015, 0.02, 0.0))
			b.cylinder("charcoal_1", 0.047, 0.012, Vector3(-0.015, 0.11, 0.0))
			b.block("wood_2", Vector3(0.03, 0.03, -0.01), Vector3(0.06, 0.11, 0.01))
		"candle":
			b.cylinder("gold_2", 0.05, 0.012, Vector3(0.0, 0.006, 0.0))
			b.cylinder("cream_3", 0.02, 0.075, Vector3(0.0, 0.0495, 0.0))
			b.cylinder("cream_2", 0.024, 0.02, Vector3(0.006, 0.03, 0.004))
			b.block("charcoal_0", Vector3(-0.002, 0.087, -0.002), Vector3(0.002, 0.1, 0.002))
		"loaf":
			b.sphere("wood_4", 0.13, Vector3(0.0, 0.055, 0.0), Vector3(1.0, 0.11 / 0.26, 0.15 / 0.26))
			for x: float in [-0.06, 0.0, 0.06]:
				b.box("mustard_3", Vector3(0.012, 0.01, 0.09), Vector3(x, 0.104, 0.0), Vector3(0.0, 20.0, 0.0))
		"plate":
			b.cylinder("wood_3", 0.12, 0.02, Vector3(0.0, 0.01, 0.0), Vector3.ZERO, 12)
			b.cylinder("wood_4", 0.085, 0.004, Vector3(0.0, 0.019, 0.0), Vector3.ZERO, 12)
		"bell":
			b.cylinder("gold_1", 0.05, 0.012, Vector3(0.0, 0.006, 0.0))
			b.cylinder("gold_1", 0.008, 0.02, Vector3(0.0, 0.022, 0.0))
			b.sphere("gold_3", 0.042, Vector3(0.0, 0.05, 0.0), Vector3(1.0, 0.8, 1.0))
			b.cylinder("gold_2", 0.008, 0.016, Vector3(0.0, 0.092, 0.0))
		"inkwell":
			b.cylinder("blue_1", 0.035, 0.045, Vector3(-0.012, 0.0225, 0.0), Vector3.ZERO, 10, 0.028)
			b.cylinder("steel_3", 0.015, 0.012, Vector3(-0.012, 0.051, 0.0))
			b.box("cream_3", Vector3(0.012, 0.18, 0.025), Vector3(0.018, 0.115, 0.0), Vector3(0.0, 0.0, -20.0))
		_:
			return null
	return b.finish()


static func _floor_tile(b: MeshBuilder) -> void:
	b.block("wood_2", Vector3(-1.0, -0.1, -1.0), Vector3(1.0, 0.0, 1.0))
	# Seams between eight planks running away from the desk, and one butt
	# joint along each plank.
	for i: int in range(1, 8):
		var x := -1.0 + 0.25 * i
		b.block("wood_1", Vector3(x - 0.008, -0.02, -1.0), Vector3(x + 0.008, 0.001, 1.0))
	var joints := [-0.6, 0.3, -0.2, 0.7, -0.8, 0.1, 0.5, -0.4]
	for i: int in 8:
		var x := -1.0 + 0.25 * i
		var z: float = joints[i]
		b.block("wood_1", Vector3(x, -0.02, z - 0.008), Vector3(x + 0.25, 0.001, z + 0.008))


static func _ceiling_tile(b: MeshBuilder) -> void:
	b.block("wgrey_4", Vector3(-1.0, 0.12, -1.0), Vector3(1.0, 0.25, 1.0))
	b.block("wood_1", Vector3(-1.0, 0.0, -0.08), Vector3(1.0, 0.12, 0.08))


## A 2 m wall piece: whitewashed plaster over a dark panelled wainscot, with
## an opening (in the wall's own x and y) when `hole` has a size. It stands
## 4.25 m, up past the ceiling tiles' plaster (4.12 to 4.25 m on a 4 m
## ceiling), so no daylight slips in where wall and ceiling meet.
static func _wall(b: MeshBuilder, hole: Rect2) -> void:
	var top := 4.25
	var rail := 1.1
	var spans: Array[Vector2] = [Vector2(-1.0, 1.0)]
	if hole.size.x > 0.0:
		spans = [Vector2(-1.0, hole.position.x), Vector2(hole.end.x, 1.0)]
		b.block("wgrey_5", Vector3(hole.position.x, hole.end.y, 0.05), Vector3(hole.end.x, top, 0.35))
		if hole.position.y > 0.0:
			# Under a window the wainscot runs on, and its rail is the sill.
			b.block("wood_1", Vector3(hole.position.x, 0.0, 0.03), Vector3(hole.end.x, rail, 0.35))
			b.block("wood_2", Vector3(hole.position.x, rail - 0.04, 0.0), Vector3(hole.end.x, hole.position.y, 0.35))
			b.block("wood_2", Vector3(hole.position.x, 0.0, 0.015), Vector3(hole.end.x, 0.14, 0.035))
			for x: float in [-0.25, 0.25]:
				if x > hole.position.x and x < hole.end.x:
					b.block("wood_2", Vector3(x - 0.04, 0.14, 0.015), Vector3(x + 0.04, rail - 0.04, 0.035))
	for span: Vector2 in spans:
		b.block("wgrey_5", Vector3(span.x, rail, 0.05), Vector3(span.y, top, 0.35))
		b.block("wood_1", Vector3(span.x, 0.0, 0.03), Vector3(span.y, rail, 0.35))
		b.block("wood_2", Vector3(span.x, 0.0, 0.015), Vector3(span.y, 0.14, 0.035))
		b.block("wood_2", Vector3(span.x, rail - 0.04, 0.0), Vector3(span.y, rail + 0.06, 0.05))
		for x: float in [-0.75, -0.25, 0.25, 0.75]:
			if x - 0.04 >= span.x and x + 0.04 <= span.y:
				b.block("wood_2", Vector3(x - 0.04, 0.14, 0.015), Vector3(x + 0.04, rail - 0.04, 0.035))


static func _partition(b: MeshBuilder) -> void:
	b.block("wood_1", Vector3(-0.92, 0.16, -0.035), Vector3(0.92, 2.28, 0.035))
	for x: float in [-0.96, 0.96]:
		b.block("wood_2", Vector3(x - 0.04, 0.0, -0.06), Vector3(x + 0.04, 2.4, 0.06))
	b.block("wood_2", Vector3(-0.04, 0.0, -0.05), Vector3(0.04, 2.4, 0.05))
	b.block("wood_2", Vector3(-1.0, 0.0, -0.06), Vector3(1.0, 0.16, 0.06))
	b.block("wood_2", Vector3(-1.0, 1.0, -0.05), Vector3(1.0, 1.08, 0.05))
	b.block("wood_2", Vector3(-1.0, 2.28, -0.06), Vector3(1.0, 2.4, 0.06))


static func _window(b: MeshBuilder) -> void:
	# The front face is at z 0; the frame sits in the front of the opening.
	for x: float in [-0.51, 0.51]:
		b.block("wood_1", Vector3(x - 0.04, 0.0, 0.0), Vector3(x + 0.04, 2.1, 0.16))
	b.block("wood_1", Vector3(-0.55, 0.0, 0.0), Vector3(0.55, 0.08, 0.16))
	b.block("wood_1", Vector3(-0.55, 2.02, 0.0), Vector3(0.55, 2.1, 0.16))
	# One mullion and one transom make four lights; lead cames cross them.
	b.block("wood_1", Vector3(-0.03, 0.08, 0.03), Vector3(0.03, 2.02, 0.13))
	b.block("wood_1", Vector3(-0.47, 1.42, 0.03), Vector3(0.47, 1.48, 0.13))
	for y: float in [0.36, 0.64, 0.92, 1.2, 1.75]:
		b.block("charcoal_1", Vector3(-0.47, y - 0.01, 0.068), Vector3(0.47, y + 0.01, 0.092))
	for x: float in [-0.25, 0.25]:
		b.block("charcoal_1", Vector3(x - 0.01, 0.08, 0.068), Vector3(x + 0.01, 2.02, 0.092))


static func _door(b: MeshBuilder) -> void:
	# The front face is at z 0, the room's side of the wall; the door fills
	# the opening behind it.
	for x: float in [-0.685, 0.685]:
		b.block("wood_1", Vector3(x - 0.065, 0.0, 0.0), Vector3(x + 0.065, 2.55, 0.3))
	b.block("wood_1", Vector3(-0.75, 2.4, 0.0), Vector3(0.75, 2.55, 0.3))
	var plank := 1.24 / 5.0
	for i: int in 5:
		var x := -0.62 + plank * i
		b.block("wood_2" if i % 2 == 0 else "wood_3", Vector3(x, 0.0, 0.1), Vector3(x + plank, 2.4, 0.18))
	# Iron straps, hung from the right, with nail heads.
	for y: float in [0.35, 1.15, 1.95]:
		b.block("charcoal_1", Vector3(-0.58, y, 0.088), Vector3(0.62, y + 0.07, 0.1))
		for x: float in [-0.5, -0.2, 0.1, 0.4]:
			b.block("steel_1", Vector3(x - 0.012, y + 0.023, 0.082), Vector3(x + 0.012, y + 0.047, 0.09))
	b.cylinder("charcoal_2", 0.07, 0.015, Vector3(-0.42, 1.05, 0.085), Vector3(90.0, 0.0, 0.0), 10)
	b.cylinder("steel_1", 0.045, 0.012, Vector3(-0.42, 1.05, 0.074), Vector3(90.0, 0.0, 0.0), 10)


static func _counter(b: MeshBuilder) -> void:
	b.block("wood_2", Vector3(-2.0, 0.8, -0.375), Vector3(2.0, 0.85, 0.35))
	# The clerk's side is worn paler where arms and papers rest.
	b.cylinder("wood_2", 0.025, 4.0, Vector3(0.0, 0.825, 0.35), Vector3(0.0, 0.0, 90.0), 8)
	b.block("wood_3", Vector3(-0.95, 0.849, 0.1), Vector3(-0.2, 0.852, 0.32))
	b.block("wood_3", Vector3(0.3, 0.849, 0.05), Vector3(1.15, 0.852, 0.3))
	b.block("wood_0", Vector3(-2.0, 0.0, -0.36), Vector3(2.0, 0.8, -0.31))
	for x: float in [-1.97, 1.97]:
		b.block("wood_0", Vector3(x - 0.03, 0.0, -0.375), Vector3(x + 0.03, 0.8, 0.3))
	b.block("wood_0", Vector3(-2.0, 0.4, -0.32), Vector3(2.0, 0.44, 0.3))
	for x: float in [-1.5, -0.5, 0.5, 1.5]:
		b.block("wood_1", Vector3(x - 0.4, 0.08, -0.375), Vector3(x + 0.4, 0.72, -0.36))


static func _table(b: MeshBuilder) -> void:
	b.block("wood_3", Vector3(-1.2, 0.69, -0.4), Vector3(1.2, 0.76, 0.4))
	for x: float in [-0.85, 0.85]:
		b.box("wood_2", Vector3(0.07, 0.72, 0.07), Vector3(x, 0.35, 0.13), Vector3(-17.0, 0.0, 0.0))
		b.box("wood_2", Vector3(0.07, 0.72, 0.07), Vector3(x, 0.35, -0.13), Vector3(17.0, 0.0, 0.0))
		b.block("wood_2", Vector3(x - 0.05, 0.0, -0.32), Vector3(x + 0.05, 0.07, 0.32))
		b.block("wood_2", Vector3(x - 0.05, 0.62, -0.36), Vector3(x + 0.05, 0.69, 0.36))
	b.block("wood_2", Vector3(-0.85, 0.32, -0.035), Vector3(0.85, 0.4, 0.035))


static func _bench(b: MeshBuilder) -> void:
	b.block("wood_3", Vector3(-1.1, 0.39, -0.15), Vector3(1.1, 0.45, 0.15))
	for x: float in [-0.8, 0.8]:
		b.block("wood_2", Vector3(x - 0.03, 0.0, -0.12), Vector3(x + 0.03, 0.39, 0.12))
	b.block("wood_2", Vector3(-0.8, 0.12, -0.025), Vector3(0.8, 0.18, 0.025))


## A stone hearth against a wall: hearthstone, jambs, lintel, a wide timber
## mantel and the chimney breast up to the ceiling, with logs in the firebox.
static func _hearth(b: MeshBuilder) -> void:
	b.block("wgrey_1", Vector3(-1.5, 0.0, -0.9), Vector3(1.5, 0.05, 0.0))
	b.block("charcoal_0", Vector3(-0.7, 0.05, -0.2), Vector3(0.7, 1.3, 0.0))
	for side: float in [-1.0, 1.0]:
		b.block("wgrey_3", Vector3(side * 0.7, 0.05, -0.7), Vector3(side * 1.4, 1.3, 0.0))
		for i: int in 5:
			var y := 0.05 + i * 0.25
			b.block("wgrey_2" if i % 2 == 0 else "wgrey_4",
				Vector3(side * (1.4 if i % 2 == 0 else 1.2), y + 0.02, -0.71), Vector3(side * 0.7, y + 0.2, -0.69))
	b.block("wgrey_2", Vector3(-1.4, 1.3, -0.7), Vector3(1.4, 1.62, 0.0))
	b.block("wood_1", Vector3(-1.5, 1.62, -0.9), Vector3(1.5, 1.74, 0.0))
	for x: float in [-1.35, 1.35]:
		b.block("wood_1", Vector3(x - 0.06, 1.48, -0.86), Vector3(x + 0.06, 1.62, -0.7))
	b.block("wgrey_3", Vector3(-1.1, 1.74, -0.5), Vector3(1.1, 4.0, 0.0))
	var stones := [Vector4(-0.9, 2.0, 0.5, 0.22), Vector4(0.2, 2.3, 0.6, 0.2), Vector4(-0.4, 2.7, 0.55, 0.22),
		Vector4(0.45, 3.1, 0.45, 0.2), Vector4(-0.95, 3.4, 0.5, 0.2), Vector4(0.1, 3.65, 0.5, 0.2)]
	for i: int in stones.size():
		var s: Vector4 = stones[i]
		b.block("wgrey_2" if i % 2 == 0 else "wgrey_4", Vector3(s.x, s.y, -0.51), Vector3(s.x + s.z, s.y + s.w, -0.49))
	b.cylinder("wood_1", 0.07, 0.8, Vector3(0.0, 0.12, -0.32), Vector3(0.0, 0.0, 90.0), 7)
	b.cylinder("wood_1", 0.065, 0.75, Vector3(0.05, 0.12, -0.48), Vector3(0.0, 15.0, 90.0), 7)
	b.cylinder("rust_1", 0.06, 0.7, Vector3(0.0, 0.24, -0.4), Vector3(0.0, -10.0, 90.0), 7)
	for x: float in [-0.4, 0.4]:
		b.block("charcoal_1", Vector3(x - 0.02, 0.05, -0.62), Vector3(x + 0.02, 0.22, -0.25))


static func _quest_board(b: MeshBuilder) -> void:
	b.block("cork_2", Vector3(-0.72, 0.08, -0.05), Vector3(0.72, 1.04, 0.0))
	for x: float in [-0.76, 0.76]:
		b.block("wood_2", Vector3(x - 0.04, 0.0, -0.08), Vector3(x + 0.04, 1.12, 0.0))
	b.block("wood_2", Vector3(-0.8, 0.0, -0.08), Vector3(0.8, 0.08, 0.0))
	b.block("wood_2", Vector3(-0.8, 1.04, -0.08), Vector3(0.8, 1.12, 0.0))
	b.block("gold_3", Vector3(-0.16, 1.12, -0.06), Vector3(0.16, 1.25, -0.02))
	b.block("gold_1", Vector3(-0.13, 1.16, -0.062), Vector3(0.13, 1.2, -0.06))
	# Slips pinned up, too far off to read: pale flecks with red pins.
	var slips := [Vector4(-0.62, 0.62, 0.18, 0.24), Vector4(-0.38, 0.7, 0.16, 0.22), Vector4(-0.12, 0.58, 0.2, 0.26),
		Vector4(0.16, 0.66, 0.16, 0.2), Vector4(0.4, 0.6, 0.2, 0.24), Vector4(-0.55, 0.2, 0.2, 0.22),
		Vector4(-0.25, 0.16, 0.16, 0.24), Vector4(0.1, 0.22, 0.18, 0.2), Vector4(0.42, 0.18, 0.16, 0.22)]
	for i: int in slips.size():
		var s: Vector4 = slips[i]
		var paper: String = ["cream_3", "wgrey_5", "cream_2", "mustard_3"][i % 4]
		b.block(paper, Vector3(s.x, s.y, -0.056), Vector3(s.x + s.z, s.y + s.w, -0.05))
		b.block("red_2", Vector3(s.x + s.z * 0.5 - 0.01, s.y + s.w - 0.04, -0.066), Vector3(s.x + s.z * 0.5 + 0.01, s.y + s.w - 0.02, -0.056))


static func _coat_pegs(b: MeshBuilder) -> void:
	b.block("wood_2", Vector3(-0.6, 0.0, -0.03), Vector3(0.6, 0.12, 0.0))
	for x: float in [-0.45, -0.15, 0.15, 0.45]:
		b.cylinder("wood_1", 0.015, 0.09, Vector3(x, 0.065, -0.074), Vector3(-80.0, 0.0, 0.0), 6)


static func _log_pile(b: MeshBuilder) -> void:
	var rows := [[-0.32, -0.16, 0.0, 0.16, 0.32], [-0.24, -0.08, 0.08, 0.24], [-0.16, 0.0, 0.16]]
	for row: int in rows.size():
		for i: int in (rows[row] as Array).size():
			var x: float = rows[row][i]
			b.cylinder("wood_2" if (row + i) % 2 == 0 else "wood_3", 0.075, 0.4,
				Vector3(x, 0.075 + row * 0.135, 0.0), Vector3(90.0, 0.0, 0.0), 7)


## A coat hung from a peg: the origin is where it hangs, at the top of its back.
static func _coat(b: MeshBuilder, ramp: String) -> void:
	b.box(ramp + "_2", Vector3(0.44, 0.16, 0.16), Vector3(0.0, -0.12, -0.08))
	b.box(ramp + "_2", Vector3(0.4, 0.84, 0.13), Vector3(0.0, -0.58, -0.075))
	b.box(ramp + "_1", Vector3(0.12, 0.8, 0.012), Vector3(0.0, -0.58, -0.145))
	b.box(ramp + "_1", Vector3(0.2, 0.06, 0.1), Vector3(0.0, -0.03, -0.07))


static func _hat(b: MeshBuilder, ramp: String) -> void:
	b.cylinder(ramp + "_1", 0.18, 0.02, Vector3(0.0, 0.01, 0.0), Vector3.ZERO, 12)
	b.cylinder(ramp + "_2", 0.1, 0.14, Vector3(0.0, 0.09, 0.0), Vector3.ZERO, 10, 0.08)
	b.cylinder(ramp + "_0", 0.103, 0.025, Vector3(0.0, 0.035, 0.0), Vector3.ZERO, 10)
