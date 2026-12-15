extends GutTest
## The screens for what the clerk knows, stage K6
## (docs/design/dispatch-puzzle-build-brief.md, 11): with the switch on, the
## file shows the attributes as the stones read them, an odd reading in the
## clerk's hand, and beside a proven skill the day and the way it was proven;
## the guild seal on the stone order reads them again; the Send to chit lists
## the skills a trial could prove and sends them to one. Like test_ui.gd,
## these press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const ON := {"resolution.puzzle": true, "sheet.knowledge": true, "requests.follow_min": 100,
	"desks.bookings_per_day": [0, 0]}

var main: Main


func before_each() -> void:
	main = MainScene.instantiate() as Main
	main.start_seed = 11
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	add_child_autofree(main)


func after_each() -> void:
	await wait_process_frames(2)


## A sim whose applicant "x" has signed: a Fighter on file with Tactics 3,
## the stone's reading on file and their Charisma read odd.
func _use(overrides: Dictionary = ON) -> void:
	var sheet := {"class_claimed": "Fighter", "class_best": "Monk",
		"attributes": {"strength": 15, "dexterity": 12, "constitution": 14, "intelligence": 9, "wisdom": 11, "charisma": 8},
		"skill_levels": {"tactics": 3, "weapons": 1, "perception": 2},
		"odd_reading": {"attributes": ["charisma"], "text": "The stone goes dark."}}
	main.use_simulation(H.quiet_sim({}, [H.applicant("x", "Fighter", "D", 1, sheet)], overrides))
	assert_true(H.sign(main.sim, "x", "Fighter", "D")["ok"])
	main.refresh()


func _labels(root: Node) -> Array[String]:
	var out: Array[String] = []
	for node: Node in root.find_children("*", "Label", true, false):
		out.append((node as Label).text)
	return out


func _press(node_name: String, root: Node) -> void:
	var box := root.find_child(node_name, true, false)
	assert_not_null(box, "%s is there" % node_name)
	if box == null:
		return
	H.turn_to_see(box)
	assert_true((box as Control).is_visible_in_tree() and not bool(box.get("disabled")), "%s can be pressed" % node_name)
	if H.is_box(box):
		main.press_stamp(H.stamp_for(box, node_name), box)
	else:
		(box as BaseButton).pressed.emit()


func test_the_file_shows_the_stones_reading_and_how_each_skill_was_proven() -> void:
	_use()
	main._on_open_file("x")
	await wait_process_frames(2)
	var block := main.file_dialog.find_child("Attributes", true, false)
	assert_not_null(block, "the file has the attributes")
	if block == null:
		return
	var words := _labels(block)
	for shown: String in ["Strength 15", "Wisdom 11", "Charisma ?", "Charisma: The stone goes dark.",
			"Read with the plain stone on day 1."]:
		assert_has(words, shown)
	assert_false(words.has("Charisma 8"), "an odd reading gives no number")
	var skills := _labels(main.file_dialog.find_child("Skills", true, false))
	assert_has(skills, "Tactics 3")
	assert_has(skills, "(day 1, the bout)")


func test_with_the_switch_off_the_file_has_no_attributes_and_no_stone_order() -> void:
	_use({"resolution.puzzle": true})
	main._on_open_file("x")
	await wait_process_frames(2)
	assert_null(main.file_dialog.find_child("Attributes", true, false))
	assert_null(main.file_dialog.find_child("StoneRow", true, false))
	assert_false(_labels(main.file_dialog).has("(day 1, the bout)"))


func test_the_seal_on_the_stone_order_reads_them_again() -> void:
	_use()
	main.sim.find_adventurer("x").attributes["strength"] = 17
	main._on_open_file("x")
	await wait_process_frames(2)
	var budget := main.sim.money.desk_budget
	_press("ReadStone", main.file_dialog)
	await wait_process_frames(2)
	assert_eq(main.sim.money.desk_budget, budget - 20, "the grey stone, ringed first")
	assert_eq(int(main.sim.find_adventurer("x").attribute_knowledge["strength"]["score"]), 17)
	assert_has(_labels(main.file_dialog.find_child("Attributes", true, false)), "Strength 17", "the file opens again with it")


func test_the_lodestone_cannot_be_sealed_below_its_rank() -> void:
	_use()
	main.sim.clerk_rank = 0
	main._on_open_file("x")
	await wait_process_frames(2)
	var picker := main.file_dialog.find_child("StonePick", true, false)
	(picker.find_child("Stone_lodestone", true, false) as BaseButton).pressed.emit()
	await wait_process_frames(1)
	var order := main.file_dialog.find_child("ReadStone", true, false)
	assert_false(bool(order.get("can_press")), "the seal will not take")
	assert_eq(str(order.get("why")), "Only a Senior clerk or above may use the guild lodestone.")


func test_the_send_chit_offers_trials_and_its_seal_sends_them() -> void:
	_use()
	main.open_send_chit("x")
	await wait_process_frames(2)
	var chit := main.send_chit
	assert_true(chit.visible)
	assert_has(chit.trial_skills(), "perception", "a claim not yet proven")
	assert_does_not_have(chit.trial_skills(), "tactics", "proven by the bout")
	chit.choose_trial("perception")
	assert_string_contains((chit.find_child("ChitDetail", true, false) as Label).text, "A trial of Perception in the Testing Room")
	_press("SendSeal", chit)
	var adventurer := main.sim.find_adventurer("x")
	assert_eq(str(adventurer.trial.get("skill", "")), "perception", "sent")
	H.end_days(main.sim, 1)
	assert_eq(Skills.state_of(adventurer, "perception"), Skills.PROVEN)
