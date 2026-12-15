extends GutTest
## The screens for the rooms that run themselves, stage K8
## (docs/design/dispatch-puzzle-build-brief.md, 13): with the switch on,
## Sister Thole's order book has no assessment order and no order for what
## she gives herself, her note at its head, and the temple order on each
## card; the bedside tags offer the temple in place of Assess and Treat; the
## Send to chit offers a skill to train a level in place of a focus, and its
## seal sends them; the file says what they are training; and the appraisal
## order says why Mirabel will not appraise something. With it off, none of
## it. Like test_ui.gd, these press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const C := preload("res://tests/test_conditions.gd")
const OptionTags := preload("res://ui/option_tags.gd")

const ON := {"rooms.automatic": true, "resolution.puzzle": true, "training.enabled": true, "requests.follow_min": 100,
	"desks.bookings_per_day": [0, 0]}
const OFF := {"resolution.puzzle": true, "training.enabled": true, "requests.follow_min": 100,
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


## Two Fighters, a1 and a2, with the switch on or off.
func _use(overrides: Dictionary = ON) -> void:
	var sheet := {"skill_levels": {"weapons": 3, "shield_work": 2}, "skills_claimed": {"weapons": 3, "perception": 2}}
	main.use_simulation(H.quiet_sim({"visible_tags": ["heavy_combat"]},
		[H.adventurer("a1", "Fighter", "D", sheet), H.adventurer("a2", "Fighter", "D", sheet)], overrides))
	main.refresh()


## A wound from a guild quest, on file, so the desk pays.
func _wound(adventurer_id: String, cond_id: String = "broken_arm") -> Dictionary:
	var cond := C.give(main.sim, adventurer_id, cond_id)
	cond["source"] = "quest:99"
	main.sim.changed()
	return cond


## Into the Infirmary, with her order book open. A scene of her story
## waiting there is heard out first.
func _order_book() -> void:
	await main._on_infirmary()
	await wait_process_frames(2)
	for i: int in range(4):
		if main.counter().is_empty():
			break
		main.leave_counter()
		await wait_process_frames(2)
	main.open_infirmary_paper()
	await wait_process_frames(2)


func _labels(root: Node) -> String:
	var out := PackedStringArray()
	for node: Node in root.find_children("*", "Label", true, false):
		out.append((node as Label).text)
	return "\n".join(out)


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


func _option_ids(kind: String, id: String) -> Array:
	return OptionTags.options_for(kind, id, main.sim.view()).map(func(option: Dictionary) -> String: return str(option["id"]))


# --- The order book ---------------------------------------------------------------


func test_her_order_book_has_no_assessment_and_her_note_at_its_head() -> void:
	_use()
	_wound("a1")
	await _order_book()
	var paper := main.infirmary_paper
	assert_true(paper.visible)
	assert_null(paper.find_child("Assess", true, false), "no assessment order")
	assert_null(paper.find_child("AssessWho", true, false))
	var note := paper.find_child("AutomaticNote", true, false) as Label
	assert_not_null(note, "her note")
	if note != null:
		assert_string_contains(note.text, "sees to it herself")
	assert_eq(paper.find_children("Treat_a1_*_rest", "", true, false).size(), 0, "no order for bed rest")
	assert_eq(paper.find_children("Treat_a1_*_care", "", true, false).size(), 0, "nor for care")
	assert_eq(paper.find_children("Treat_a1_*_temple", "", true, false).size(), 0, "nor the old temple")
	assert_not_null(paper.find_child("Temple_a1", true, false), "the temple order on a1's card")
	assert_string_contains(_labels(paper), "the temple 30 copper", "its price in the small print")


func test_the_seal_on_the_temple_order_pays_and_halves_the_days() -> void:
	_use()
	var arm := _wound("a1")
	await _order_book()
	var budget := main.sim.money.desk_budget
	var before := Infirmary.days_left(arm)
	_press("Temple_a1", main.infirmary_paper)
	await wait_process_frames(2)
	assert_eq(main.sim.money.desk_budget, budget - 30)
	assert_eq(Infirmary.days_left(arm), ceili(float(before) / 2.0))
	assert_true(main.infirmary_paper.visible, "the book opens again")
	assert_null(main.infirmary_paper.find_child("Temple_a1", true, false), "once a hurt")
	assert_not_null(main.infirmary_paper.find_child("TempleWhy_a1", true, false), "and says why not")


func test_with_the_switch_off_her_order_book_is_as_it_was() -> void:
	_use(OFF)
	_wound("a1")
	await _order_book()
	var paper := main.infirmary_paper
	assert_not_null(paper.find_child("Assess", true, false), "the assessment order")
	assert_null(paper.find_child("AutomaticNote", true, false))
	assert_null(paper.find_child("Temple_a1", true, false))
	assert_gt(paper.find_children("Treat_a1_*", "", true, false).size(), 0, "the treatment orders")


func test_the_bedside_tags_offer_the_temple_in_place_of_assess_and_treat() -> void:
	_use()
	_wound("a1")
	var tags := _option_ids("bed", "a1")
	assert_does_not_have(tags, "bed_assess")
	assert_does_not_have(tags, "bed_treat")
	assert_has(tags, "bed_temple_heal")
	assert_has(tags, "sit_with", "the rest as before")
	assert_does_not_have(_option_ids("bed", "a2"), "bed_temple_heal", "nothing on a2's file for the temple")
	_use(OFF)
	_wound("a1")
	assert_has(_option_ids("bed", "a1"), "bed_assess", "with the switch off, as before")


# --- Training -----------------------------------------------------------------------


func test_the_send_chit_offers_a_skill_to_train_and_its_seal_sends_them() -> void:
	_use()
	main.open_send_chit("a1")
	await wait_process_frames(2)
	var chit := main.send_chit
	assert_true(chit.visible)
	assert_eq(chit.training_foci(), [], "no training at a focus")
	assert_has(chit.training_skills(), "perception")
	chit.choose_skill_training("perception")
	assert_string_contains((chit.find_child("ChitDetail", true, false) as Label).text, "for 5 days")
	var budget := main.sim.money.desk_budget
	_press("SendSeal", chit)
	await wait_process_frames(2)
	var a1 := main.sim.find_adventurer("a1")
	assert_eq(str(a1.skill_training.get("skill", "")), "perception", "sent")
	assert_eq(main.sim.money.desk_budget, budget, "free")


func test_with_the_switch_off_the_chit_offers_a_focus_and_no_skill() -> void:
	_use(OFF)
	main.open_send_chit("a1")
	await wait_process_frames(2)
	assert_eq(main.send_chit.training_skills(), [])
	assert_gt(main.send_chit.training_foci().size(), 0)


func test_the_file_says_what_they_are_training() -> void:
	_use()
	assert_true(main.sim.train("a1", "perception")["ok"])
	main._on_open_file("a1")
	await wait_process_frames(2)
	var said := main.file_dialog.find_child("SkillTraining", true, false) as Label
	assert_not_null(said)
	if said != null:
		assert_string_contains(said.text, "back on day %d" % (main.sim.calendar.day + 5))


# --- Appraisal ----------------------------------------------------------------------


func test_the_appraisal_order_says_why_she_will_not_and_its_seal_is_shut() -> void:
	_use()
	var uid := H.stock(main.sim, "guild_shield")
	main.refresh()
	main.open_appraisal_order(uid)
	await wait_process_frames(2)
	var order := main.appraisal_order
	assert_string_contains(_labels(order), "nothing in that for")
	var seal := order.find_child("AppraiseSeal", true, false)
	assert_not_null(seal)
	if seal != null:
		assert_true(bool(seal.get("disabled")), "shut")


func test_grave_goods_are_still_appraised() -> void:
	_use()
	var uid := H.stock(main.sim, "grave_goods")
	main.refresh()
	main.open_appraisal_order(uid)
	await wait_process_frames(2)
	assert_false(_labels(main.appraisal_order).contains("nothing in that for"))
