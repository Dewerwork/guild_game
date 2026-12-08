extends RefCounted
## The hallway of doors (L6; HAL-1 to HAL-5), painted in code: one view
## looking down its length, in one-point perspective, with four doors on the
## left, three and a window on the right, and stairs at the far end. Each
## door has a sign hanging over it. Also the three frames of a door opening,
## for the move through a door (VIS-3).
##
## Everything is worked out from one projection, so the doors' places on
## screen (door_rect) match what is painted.

const Pixel := preload("res://ui/art/pixel.gd")
const P := preload("res://ui/art/palette.gd")

const W := 640
const H := 360
## The vanishing point, in art pixels.
const VX := 320.0
const VY := 150.0
## The near plane spans the whole picture: half its width, and how far the
## ceiling is above the eye and the floor below it there.
const HALF := 320.0
const UP := 150.0
const DOWN := 210.0
## The far wall, at this depth.
const FAR_Z := 4.0
## A door's top, as a share of the floor-to-ceiling height.
const DOOR_TOP := 0.7

## The doors in order (keys 1 to 8): which side, and how deep they start
## and end. The stairs are the far wall.
const DOORS := [
	{"room": "armoury", "side": -1, "z": [1.12, 1.5]},
	{"room": "cellar", "side": -1, "z": [1.72, 2.08]},
	{"room": "testing_room", "side": -1, "z": [2.32, 2.66]},
	{"room": "training_yard", "side": -1, "z": [2.92, 3.24]},
	{"room": "magic_room", "side": 1, "z": [1.12, 1.5]},
	{"room": "infirmary", "side": 1, "z": [1.72, 2.08]},
	{"room": "office", "side": 1, "z": [2.32, 2.66]},
	{"room": "stairs", "side": 0, "z": [FAR_Z, FAR_Z]},
]
## A window on the right, opposite the fourth door on the left.
const WINDOW_Z := [2.92, 3.24]

## Each door's paint and its sign's colour.
const DOOR_PAINT := {
	"armoury": P.IRON_1, "cellar": P.WOOD_2, "testing_room": P.BLUE_1, "training_yard": P.GREEN_1,
	"magic_room": P.PURPLE_1, "infirmary": P.CREAM_0, "office": P.RED_1, "stairs": P.WOOD_3,
}

static var _cache: Dictionary = {}


## Screen x of a point on a side wall at depth z (side -1 left, 1 right).
static func wall_x(side: int, z: float) -> float:
	return VX + side * HALF / z


## Screen y of the floor, the ceiling and a door's top at depth z.
static func floor_y(z: float) -> float:
	return VY + DOWN / z


static func ceiling_y(z: float) -> float:
	return VY - UP / z


static func door_top_y(z: float) -> float:
	return VY + (DOWN - DOOR_TOP * (UP + DOWN)) / z


## A door's place on screen, in screen pixels: the box around it.
static func door_rect(index: int) -> Rect2:
	var door: Dictionary = DOORS[index]
	if int(door["side"]) == 0:
		var x0 := wall_x(-1, FAR_Z)
		var x1 := wall_x(1, FAR_Z)
		return Rect2(Vector2(x0, ceiling_y(FAR_Z)) * Pixel.SCALE, Vector2(x1 - x0, floor_y(FAR_Z) - ceiling_y(FAR_Z)) * Pixel.SCALE)
	var za: float = door["z"][0]
	var zb: float = door["z"][1]
	var xa := wall_x(int(door["side"]), za)
	var xb := wall_x(int(door["side"]), zb)
	var left := minf(xa, xb)
	var top := door_top_y(za)
	return Rect2(Vector2(left, top) * Pixel.SCALE, Vector2(absf(xb - xa), floor_y(za) - top) * Pixel.SCALE)


## Where a door's sign hangs, in screen pixels: over the near edge of the door.
static func sign_point(index: int) -> Vector2:
	var door: Dictionary = DOORS[index]
	if int(door["side"]) == 0:
		return Vector2(VX, ceiling_y(FAR_Z) + 9) * Pixel.SCALE
	var z: float = door["z"][0]
	return Vector2(wall_x(int(door["side"]), z) - int(door["side"]) * 6.0 / z, door_top_y(z) - 15.0 / z) * Pixel.SCALE


## How near a door is, 0 (far) to 1 (near): for its sign's size.
static func nearness(index: int) -> float:
	return clampf(1.0 / float(DOORS[index]["z"][0]), 0.25, 1.0)


## The hallway, painted once.
static func hallway() -> Texture2D:
	if not _cache.has("hallway"):
		_cache["hallway"] = Pixel.texture(Pixel.scaled(_paint()))
	return _cache["hallway"]


static func _paint() -> Image:
	var img := Pixel.blank(W, H)
	var far_l := wall_x(-1, FAR_Z)
	var far_r := wall_x(1, FAR_Z)
	var far_top := ceiling_y(FAR_Z)
	var far_bottom := floor_y(FAR_Z)
	# Walls, ceiling and floor, column by column.
	for x: int in range(W):
		var fx := float(x) + 0.5
		var on_left := fx < far_l
		var on_right := fx > far_r
		var z := FAR_Z
		if on_left:
			z = HALF / (VX - fx)
		elif on_right:
			z = HALF / (fx - VX)
		var top := ceiling_y(z)
		var bottom := floor_y(z)
		for y: int in range(H):
			var fy := float(y) + 0.5
			var colour: Color
			if fy < top:
				# The ceiling, with beams across it.
				var depth := UP / (VY - fy)
				colour = P.WOOD_1 if fmod(depth, 0.5) < 0.08 else P.WOOD_0
			elif fy > bottom:
				# The floor: boards running away from the eye.
				var depth := DOWN / (fy - VY)
				var across := (fx - VX) * depth / HALF
				colour = P.WOOD_3 if fmod(absf(across) * 6.0, 1.0) < 0.12 else (P.WOOD_4 if fmod(depth, 0.9) < 0.45 else P.WOOD_3)
				if fmod(absf(across) * 6.0, 1.0) < 0.06:
					colour = P.WOOD_2
			elif on_left or on_right:
				# Plaster above a wainscot of panelled wood.
				var wainscot := VY + (DOWN - 0.3 * (UP + DOWN)) / z
				colour = P.PLASTER_2 if fy < wainscot else P.WOOD_2
				if absf(fy - wainscot) < 0.8:
					colour = P.WOOD_4
			else:
				colour = P.PLASTER_1
			Pixel.px(img, x, y, colour)
		# Light falls off down the hall.
		var shade := clampf((z - 1.0) / (FAR_Z - 1.0), 0.0, 1.0) * 0.35
		if shade > 0.0:
			for y: int in range(int(top), int(bottom)):
				Pixel.blend_px(img, x, y, Color(0.08, 0.05, 0.03, shade))
	_paint_stairs(img, int(far_l), int(far_top), int(far_r), int(far_bottom))
	for i: int in range(DOORS.size() - 1):
		_paint_door(img, i)
	_paint_window(img)
	return img


## The stairs at the far end, going up to the left, with a door at the top.
static func _paint_stairs(img: Image, x0: int, y0: int, x1: int, y1: int) -> void:
	Pixel.rect(img, x0, y0, x1 - x0, y1 - y0, P.PLASTER_0)
	var steps := 7
	var step_w := (x1 - x0) / (steps + 2)
	var step_h := (y1 - y0) / (steps + 3)
	for s: int in range(steps):
		var sx := x1 - (s + 1) * step_w - step_w
		var sy := y1 - (s + 1) * step_h
		Pixel.rect(img, sx, sy, x1 - sx, step_h, P.WOOD_3)
		Pixel.hline(img, sx, sy, x1 - sx, P.WOOD_5)
	# A shut door at the top of the stairs.
	var dx := x0 + step_w
	Pixel.rect(img, dx, y0 + 6, step_w * 2, y1 - y0 - steps * step_h - 9, DOOR_PAINT["stairs"])
	Pixel.frame(img, dx, y0 + 6, step_w * 2, y1 - y0 - steps * step_h - 9, P.WOOD_0)
	Pixel.vline(img, x1 - 2, y0, y1 - y0, P.WOOD_1)


## A door on a side wall: its frame, its leaves and handle, and the sign
## hanging out into the hall above it.
static func _paint_door(img: Image, index: int) -> void:
	var door: Dictionary = DOORS[index]
	var side := int(door["side"])
	var za: float = door["z"][0]
	var zb: float = door["z"][1]
	var paint: Color = DOOR_PAINT[str(door["room"])]
	var xa := wall_x(side, za)
	var xb := wall_x(side, zb)
	var from := int(minf(xa, xb))
	var to := int(maxf(xa, xb))
	for x: int in range(from, to + 1):
		var fx := float(x) + 0.5
		var z := HALF / absf(fx - VX)
		var t := clampf((z - za) / (zb - za), 0.0, 1.0)
		var top := int(door_top_y(z))
		var bottom := int(floor_y(z))
		var edge := t < 0.08 or t > 0.92
		for y: int in range(top, bottom):
			var colour := P.WOOD_1 if edge or y == top else paint
			# Planks, and a band of iron across.
			if not edge and int(t * 6.0) != int(clampf((z + 0.02 - za) / (zb - za), 0.0, 1.0) * 6.0):
				colour = colour.darkened(0.25)
			if not edge and absf(float(y) - (top + (bottom - top) * 0.3)) < 1.0:
				colour = P.IRON_0
			Pixel.px(img, x, y, colour)
		# The handle, near the far edge.
		if absf(t - 0.8) < 0.06:
			var hy := int(top + (bottom - top) * 0.55)
			Pixel.px(img, x, hy, P.BRASS_2)
			Pixel.px(img, x, hy + 1, P.BRASS_1)
	# The sign: a plank on two chains, out from the wall over the door.
	var near := 1.0 / za
	var sx := int(wall_x(side, za) - side * 6.0 * near)
	var sy := int(door_top_y(za) - 15.0 * near)
	var sw := maxi(6, int(33.0 * near))
	var sh := maxi(5, int(13.5 * near))
	var left := sx - (sw if side > 0 else 0)
	Pixel.vline(img, left + 1, sy - int(7.5 * near), int(7.5 * near), P.IRON_2)
	Pixel.vline(img, left + sw - 2, sy - int(7.5 * near), int(7.5 * near), P.IRON_2)
	Pixel.rect(img, left, sy, sw, sh, paint.lightened(0.15))
	Pixel.frame(img, left, sy, sw, sh, P.WOOD_0)


## A window on the right wall, with the day outside.
static func _paint_window(img: Image) -> void:
	var za: float = WINDOW_Z[0]
	var zb: float = WINDOW_Z[1]
	for x: int in range(int(wall_x(1, zb)), int(wall_x(1, za)) + 1):
		var z := HALF / absf(float(x) + 0.5 - VX)
		var t := clampf((z - za) / (zb - za), 0.0, 1.0)
		var top := int(VY - 60.0 / z)
		var bottom := int(VY + 15.0 / z)
		for y: int in range(top, bottom):
			var colour := P.SKY_1 if y < (top + bottom) / 2 else P.SKY_0
			if t < 0.1 or t > 0.9 or y == top or y == bottom - 1 or absf(t - 0.5) < 0.05:
				colour = P.WOOD_1
			Pixel.px(img, x, y, colour)


## One frame of a door opening, seen straight on (VIS-3): 0 shut, 1 half
## open, 2 open on the room's light. Painted the door's colour.
static func door_frame(room: String, frame: int) -> Texture2D:
	var key := "door|%s|%d" % [room, frame]
	if not _cache.has(key):
		var img := Pixel.blank(W, H)
		var paint: Color = DOOR_PAINT.get(room, P.WOOD_3)
		Pixel.rect(img, 0, 0, W, H, P.PLASTER_1)
		var dx := 200
		var dy := 30
		var dw := 240
		var dh := 330
		Pixel.rect(img, dx - 12, dy - 12, dw + 24, dh + 12, P.WOOD_1)
		Pixel.rect(img, dx, dy, dw, dh, Color(1.0, 0.86, 0.6) if frame == 2 else P.WOOD_0)
		# The leaf swings in, narrowing as it turns.
		var leaf := [dw, dw / 2, 15][clampi(frame, 0, 2)] as int
		Pixel.rect(img, dx, dy, leaf, dh, paint)
		for p: int in range(1, 5):
			Pixel.vline(img, dx + leaf * p / 8, dy, dh, paint.darkened(0.25))
		if frame == 0:
			Pixel.rect(img, dx + dw - 33, dy + dh / 2, 9, 9, P.BRASS_2)
		_cache[key] = Pixel.texture(Pixel.scaled(img))
	return _cache[key]
