extends GutTest
## Talk portraits (UXD-14): every character has a face from the first day, a
## stand-in built from the hall figure, and a drawn file is used when there
## is one.

const Portraits := preload("res://ui/art/portraits.gd")
const Figures := preload("res://ui/art/figures.gd")
const H := preload("res://tests/helpers.gd")

const FIXTURES := "res://tests/fixtures/portraits/"


func after_each() -> void:
	Portraits.folder = Portraits.FOLDER


func _has_paint(image: Image) -> bool:
	for y: int in range(0, image.get_height(), 2):
		for x: int in range(0, image.get_width(), 2):
			if image.get_pixel(x, y).a > 0.5:
				return true
	return false


func _check_stand_in(id: String, figure: String) -> void:
	var look := Figures.look_for(id)
	var talk := Portraits.talk(id, look, "Healthy", figure)
	assert_eq(Vector2i(talk.get_size()), Portraits.SIZE, "%s: the talk portrait is 128 by 160" % id)
	assert_true(_has_paint(talk.get_image()), "%s: something is drawn" % id)
	var bust := Portraits.bust(id, look, "Healthy", figure)
	assert_eq(Vector2i(bust.get_size()), Portraits.BUST, "%s: the bust is 64 by 64" % id)
	assert_true(_has_paint(bust.get_image()), "%s: the bust shows the head" % id)


func _ids_in(folder: String) -> Array[String]:
	var out: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".json"):
			out.append(file.get_basename())
	return out


func test_every_cast_member_has_a_stand_in() -> void:
	var data := H.content_data()
	var seen := 0
	for adventurer: Dictionary in data.adventurers:
		_check_stand_in(str(adventurer["id"]), str(adventurer.get("class", "Fighter")))
		seen += 1
	for id: String in _ids_in("res://data/cast/"):
		_check_stand_in(id, "Fighter")
		seen += 1
	assert_gt(seen, 0)


func test_every_staff_member_and_townsperson_has_a_stand_in() -> void:
	var data := H.content_data()
	assert_gt(data.staff_defs.size(), 0)
	for staff: Dictionary in data.staff_defs:
		_check_stand_in(str(staff["id"]), Figures.townsfolk_for(str(staff["id"])))
	for figure: String in Figures.TOWNSFOLK:
		_check_stand_in("someone_" + figure, figure)


func test_a_generated_adventurer_has_a_stand_in() -> void:
	var data := H.content_data()
	for cls: String in data.classes:
		_check_stand_in("gen_%s_17" % cls.to_lower(), cls)


func test_a_stand_in_is_the_figures_top_rows_at_a_whole_number_scale() -> void:
	var image := Portraits.talk_image("nobody", 0, "Healthy", "Fighter")
	var rows := mini(Portraits.STAND_IN_ROWS, Figures.HEIGHT)
	var factor := mini(Portraits.SIZE.x / Figures.WIDTH, Portraits.SIZE.y / rows)
	assert_gt(factor, 1)
	var used := image.get_used_rect()
	assert_true(used.size.x <= Figures.WIDTH * factor and used.size.y <= rows * factor, "no bigger than the scaled figure")
	assert_eq(used.end.y, Portraits.SIZE.y, "it stands on the foot of the frame")
	# Each block of `factor` pixels is one colour: nothing was smoothed.
	var sprite := Figures.image("Fighter", 0, "Healthy")
	var left := (Portraits.SIZE.x - Figures.WIDTH * factor) / 2
	var top := Portraits.SIZE.y - rows * factor
	var wrong := 0
	for y: int in rows:
		for x: int in Figures.WIDTH:
			var want := sprite.get_pixel(x, y)
			if not (image.get_pixel(left + x * factor, top + y * factor).is_equal_approx(want)
					and image.get_pixel(left + x * factor + factor - 1, top + y * factor + factor - 1).is_equal_approx(want)):
				wrong += 1
	assert_eq(wrong, 0, "every art pixel is one whole block of the figure's colour")


func test_the_same_inputs_give_the_same_picture() -> void:
	var one := Portraits.talk_image("x", 3, "Healthy", "Mage")
	var two := Portraits.talk_image("x", 3, "Healthy", "Mage")
	assert_eq(one.get_data(), two.get_data())
	assert_false(Portraits.has_drawn("x"))
	assert_false(Portraits.has_drawn(""))


func test_a_drawn_file_is_loaded_when_there_is_one() -> void:
	Portraits.folder = FIXTURES
	assert_true(Portraits.has_drawn("fixture_face"))
	var talk := Portraits.talk("fixture_face", 0, "Healthy", "Fighter")
	assert_eq(Vector2i(talk.get_size()), Portraits.SIZE)
	var image := talk.get_image()
	assert_true(image.get_pixel(64, 120).is_equal_approx(Color8(40, 60, 200)), "the file's own paint, not the stand-in's")
	assert_true(image.get_pixel(60, 40).is_equal_approx(Color8(200, 40, 40)))
	assert_false(Portraits.has_drawn("nobody_at_all"))
	var other := Portraits.talk("nobody_at_all", 0, "Healthy", "Fighter").get_image()
	assert_false(other.get_pixel(64, 120).is_equal_approx(Color8(40, 60, 200)), "someone with no file still gets a stand-in")


func test_the_json_bust_rectangle_is_the_cut() -> void:
	Portraits.folder = FIXTURES
	var bust := Portraits.bust("fixture_face", 0, "Healthy", "Fighter").get_image()
	assert_eq(bust.get_size(), Portraits.BUST)
	# The json's square is the red one, all of it.
	for at: Vector2i in [Vector2i(0, 0), Vector2i(63, 0), Vector2i(0, 63), Vector2i(63, 63), Vector2i(31, 31)]:
		assert_true(bust.get_pixelv(at).is_equal_approx(Color8(200, 40, 40)), "red at %s" % at)


func test_without_a_json_the_bust_is_the_default_cut() -> void:
	Portraits.folder = FIXTURES
	var bust := Portraits.bust("plain_face", 0, "Healthy", "Fighter").get_image()
	# [32, 8, 64, 64] of the fixture: clear above y 20, clear left of x 40.
	assert_eq(bust.get_pixel(0, 0).a, 0.0)
	assert_eq(bust.get_pixel(4, 30).a, 0.0, "x 36 of the file is clear")
	assert_true(bust.get_pixel(20, 30).is_equal_approx(Color8(200, 40, 40)), "x 52, y 38 of the file is red")


func test_a_bandage_is_drawn_over_a_drawn_portrait_at_its_head() -> void:
	Portraits.folder = FIXTURES
	var well := Portraits.talk_image("fixture_face", 0, "Healthy", "Fighter")
	var hurt := Portraits.talk_image("fixture_face", 0, "Badly hurt", "Fighter")
	assert_true(well.get_pixel(72, 26).is_equal_approx(Color8(200, 40, 40)))
	assert_false(hurt.get_pixel(72, 26).is_equal_approx(Color8(200, 40, 40)), "the bandage covers the head")
	var plain := Portraits.talk_image("plain_face", 0, "Badly hurt", "Fighter")
	assert_true(plain.get_pixel(72, 26).is_equal_approx(Color8(200, 40, 40)), "no head in the json: no overlay")
