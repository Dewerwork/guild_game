extends GutTest
## The desk's own motion (desk build brief, DS1; desk redesign DR-10 to
## DR-17): things slide and stop, heavy props part and bump, fixtures never
## move, papers never collide or fall, a prop over the front edge falls once,
## and the same pushes give the same places whatever the frame rate. It is
## stepped directly, never by waiting for frames.

const DeskMotion := preload("res://ui/desk/desk_motion.gd")

const THING := Vector2(66, 66)
const SLIP := Vector2(270, 360)
const ONE_TICK := 1.0 / 60.0


func _motion() -> DeskMotion:
	return DeskMotion.new()


func _thing(at: Vector2) -> Rect2:
	return Rect2(at, THING)


func test_a_slide_comes_to_a_stop() -> void:
	var motion := _motion()
	motion.add("item:1", DeskMotion.HEAVY, _thing(Vector2(300, 150)))
	motion.add("slip:q1", DeskMotion.PAPER, Rect2(Vector2(300, 0), SLIP))
	motion.push("item:1", Vector2(900, 0))
	motion.push("slip:q1", Vector2(900, 0))
	assert_false(motion.is_still(), "pushed, they move")
	motion.step(5.0)
	assert_true(motion.is_still(), "and in a while they have stopped")
	assert_eq(motion.velocity("item:1"), Vector2.ZERO)
	var heavy := motion.footprint("item:1").position.x - 300.0
	var paper := motion.footprint("slip:q1").position.x - 300.0
	assert_gt(paper, 0.0, "a paper slides")
	assert_gt(heavy, paper, "and a heavy prop slides further")
	var there := motion.footprint("item:1")
	motion.step(2.0)
	assert_eq(motion.footprint("item:1"), there, "stopped, it stays put")


func test_two_heavy_props_let_go_overlapping_end_apart() -> void:
	var motion := _motion()
	motion.add("item:1", DeskMotion.HEAVY, _thing(Vector2(800, 200)))
	motion.add("item:2", DeskMotion.HEAVY, _thing(Vector2(1200, 200)))
	assert_true(motion.hold("item:2"))
	motion.drag("item:2", Vector2(820, 210), 0.5)
	assert_true(motion.footprint("item:1").intersects(motion.footprint("item:2")), "held, it passes over the other")
	motion.step(0.5)
	assert_eq(motion.footprint("item:1").position, Vector2(800, 200), "and pushes nothing while it is held")
	motion.let_go("item:2", 0.5)
	motion.step(1.0)
	assert_false(motion.footprint("item:1").intersects(motion.footprint("item:2")), "put down, the two part")
	assert_true(motion.is_still())
	var mid_1 := motion.footprint("item:1").get_center()
	var mid_2 := motion.footprint("item:2").get_center()
	assert_lt(absf(mid_2.y - mid_1.y), absf(mid_2.x - mid_1.x), "along the shorter way out, here sideways")
	# Two let go on the very same spot part as well, the same way every time.
	motion.add("item:3", DeskMotion.HEAVY, _thing(Vector2(400, 100)))
	motion.add("item:4", DeskMotion.HEAVY, _thing(Vector2(400, 100)))
	motion.step(1.0)
	assert_false(motion.footprint("item:3").intersects(motion.footprint("item:4")))


func test_a_heavy_prop_slid_into_another_nudges_it() -> void:
	var motion := _motion()
	motion.add("item:1", DeskMotion.HEAVY, _thing(Vector2(300, 200)))
	motion.add("item:2", DeskMotion.HEAVY, _thing(Vector2(500, 200)))
	motion.push("item:1", Vector2(1200, 0))
	motion.step(3.0)
	assert_gt(motion.footprint("item:2").position.x, 500.0, "the one it hit is nudged aside")
	assert_false(motion.footprint("item:1").intersects(motion.footprint("item:2")))


func test_a_fixture_never_moves() -> void:
	var motion := _motion()
	var rack := Rect2(Vector2(1500, 250), Vector2(240, 150))
	motion.add("prop:stamp_rack", DeskMotion.FIXTURE, rack)
	motion.add("item:1", DeskMotion.HEAVY, _thing(Vector2(1200, 290)))
	motion.push("prop:stamp_rack", Vector2(500, 0))
	assert_false(motion.hold("prop:stamp_rack"), "a fixture cannot be lifted")
	motion.move_to("prop:stamp_rack", Vector2(0, 0))
	motion.push("item:1", Vector2(1500, 0))
	motion.step(3.0)
	assert_eq(motion.footprint("prop:stamp_rack"), rack, "pushed, lifted, moved or hit, it stays")
	assert_false(motion.footprint("item:1").intersects(rack), "a prop thrown at it bumps off")
	assert_lt(motion.footprint("item:1").end.x, rack.position.x + 1.0, "on the side it came from")
	# One let go on top of it is pushed clear.
	motion.add("item:2", DeskMotion.HEAVY, _thing(Vector2(1520, 260)))
	motion.step(0.5)
	assert_false(motion.footprint("item:2").intersects(rack))
	assert_eq(motion.footprint("prop:stamp_rack"), rack)
	assert_false(motion.places().has("prop:stamp_rack"), "a fixture has no place to keep")


func test_a_paper_never_collides_and_never_falls() -> void:
	var motion := _motion()
	motion.add("item:1", DeskMotion.HEAVY, _thing(Vector2(700, 100)))
	motion.add("slip:q1", DeskMotion.PAPER, Rect2(Vector2(650, 40), SLIP))
	motion.add("slip:q2", DeskMotion.PAPER, Rect2(Vector2(680, 50), SLIP))
	var fallen: Array[String] = []
	motion.fell.connect(func(key: String) -> void: fallen.append(key))
	motion.step(1.0)
	assert_eq(motion.footprint("item:1").position, Vector2(700, 100), "a paper over a prop pushes nothing")
	assert_eq(motion.footprint("slip:q1").position, Vector2(650, 40), "and a paper over a paper pushes nothing")
	assert_eq(motion.in_layers(), ["item:1", "slip:q1", "slip:q2"] as Array[String], "the last put down lies on top")
	motion.hold("slip:q1")
	motion.let_go("slip:q1")
	assert_eq(motion.in_layers().back(), "slip:q1", "and the last lifted")
	motion.push("slip:q2", Vector2(0, 2400))
	motion.step(3.0)
	assert_eq(fallen, [] as Array[String], "flicked at the front edge, a paper never falls")
	assert_eq(motion.under("slip:q2"), "")
	assert_eq(motion.footprint("slip:q2").end.y, DeskMotion.DESK.end.y, "it stops at the edge")


func test_a_heavy_prop_over_the_front_edge_falls_once() -> void:
	var motion := _motion()
	motion.add("item:1", DeskMotion.HEAVY, _thing(Vector2(900, 300)))
	motion.add("item:2", DeskMotion.HEAVY, _thing(Vector2(1300, 380)))
	var fallen: Array[String] = []
	motion.fell.connect(func(key: String) -> void: fallen.append(key))
	motion.push("item:1", Vector2(0, 1500))
	motion.step(1.0)
	assert_eq(fallen, ["item:1"] as Array[String], "pushed off the front, it falls")
	assert_eq(motion.under("item:1"), "floor", "to the floor under the desk")
	assert_false(motion.in_layers().has("item:1"), "and is no longer on the desk")
	assert_eq(motion.places()["item:1"]["under"], "floor", "which its place keeps")
	motion.push("item:1", Vector2(0, 1500))
	motion.step(3.0)
	assert_eq(fallen, ["item:1"] as Array[String], "once")
	assert_eq(motion.under("item:2"), "", "one hanging over the edge, its middle on the desk, stays")
	# Let go with its middle past the edge, a prop falls too.
	motion.hold("item:2")
	motion.drag("item:2", Vector2(1300, 400), 0.5)
	motion.let_go("item:2", 0.5)
	motion.step(ONE_TICK)
	assert_eq(fallen, ["item:1", "item:2"] as Array[String])


func test_a_throw_keeps_the_last_tenth_of_a_second_of_the_drag_up_to_a_cap() -> void:
	var motion := _motion()
	motion.add("item:1", DeskMotion.HEAVY, _thing(Vector2(200, 200)))
	motion.hold("item:1")
	# Slowly at first, then 60 pixels a sixtieth: 3600 a second, over the cap.
	for i: int in range(10):
		motion.drag("item:1", Vector2(200 + 2 * i, 200), 1.0 / 60.0)
	for i: int in range(10):
		motion.drag("item:1", Vector2(220 + 60 * i, 200), 1.0 / 60.0)
	motion.let_go("item:1")
	assert_almost_eq(motion.velocity("item:1").length(), DeskMotion.THROW_CAP, 0.01, "capped")
	assert_gt(motion.velocity("item:1").x, 0.0, "the way it was going")
	# Held still a moment before letting go, it is simply put down.
	motion.hold("item:1")
	motion.drag("item:1", Vector2(600, 200), 1.0 / 60.0)
	motion.drag("item:1", Vector2(700, 200), 1.0 / 60.0)
	motion.let_go("item:1", 0.2)
	assert_eq(motion.velocity("item:1"), Vector2.ZERO, "a still hand throws nothing")


func test_the_side_and_back_edges_stop_everything() -> void:
	var motion := _motion()
	motion.add("item:1", DeskMotion.HEAVY, _thing(Vector2(100, 200)))
	motion.add("item:2", DeskMotion.HEAVY, _thing(Vector2(1700, 200)))
	motion.add("item:3", DeskMotion.HEAVY, _thing(Vector2(900, 50)))
	motion.add("slip:q1", DeskMotion.PAPER, Rect2(Vector2(500, 20), SLIP))
	motion.push("item:1", Vector2(-2000, 0))
	motion.push("item:2", Vector2(2000, 0))
	motion.push("item:3", Vector2(0, -2000))
	motion.push("slip:q1", Vector2(-300, -2000))
	motion.step(3.0)
	assert_eq(motion.footprint("item:1").position.x, 0.0)
	assert_eq(motion.footprint("item:2").end.x, DeskMotion.DESK.end.x)
	assert_eq(motion.footprint("item:3").position.y, 0.0)
	assert_eq(motion.footprint("slip:q1").position.y, 0.0)
	for key: String in motion.keys():
		assert_eq(motion.under(key), "", "%s is still on the desk" % key)


func test_the_same_pushes_give_the_same_places() -> void:
	# Once in whole seconds, once a sixtieth at a time, once at a ragged frame
	# rate: the same pushes end in the same places, to the pixel and beyond.
	var whole := _played([1.0, 1.0, 1.0] as Array[float])
	var ticks: Array[float] = []
	for i: int in range(180):
		ticks.append(1.0 / 60.0)
	var ragged: Array[float] = []
	var left := 3.0
	var sizes: Array[float] = [0.007, 0.031, 0.016, 0.05, 0.0, 0.023]
	var i := 0
	while left > 0.0:
		var size := minf(sizes[i % sizes.size()], left)
		ragged.append(size)
		left -= size
		i += 1
	assert_eq(_played(ticks), whole, "a sixtieth at a time")
	assert_eq(_played(ragged), whole, "at a ragged frame rate")
	assert_eq(_played([3.0] as Array[float]), whole, "and all at once")


## A desk of props, papers and a fixture, pushed and thrown the same way,
## stepped by the given frames, and where everything ended.
func _played(frames: Array[float]) -> Dictionary:
	var motion := _motion()
	motion.add("prop:stamp_rack", DeskMotion.FIXTURE, Rect2(Vector2(1500, 250), Vector2(240, 150)))
	for n: int in range(6):
		motion.add("item:%d" % n, DeskMotion.HEAVY, _thing(Vector2(300 + 90 * n, 150 + 20 * (n % 3))))
	motion.add("slip:q1", DeskMotion.PAPER, Rect2(Vector2(600, 10), SLIP))
	motion.push("item:0", Vector2(1800, 60))
	motion.push("item:5", Vector2(-700, 400))
	motion.push("slip:q1", Vector2(500, 900))
	motion.hold("item:3")
	motion.drag("item:3", Vector2(560, 160), 0.05)
	motion.let_go("item:3")
	for frame: float in frames:
		motion.step(frame)
	return motion.places()

