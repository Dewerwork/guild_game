extends GutTest
## The screens for facts and missing lines, stage K5
## (docs/design/dispatch-puzzle-build-brief.md, 10): with the switch on, the
## dispatch form shows an empty line with a short form under it, a tag and a
## level to ring; ringing both writes the line on the slip, and the form's
## cover reads it; "none" rubs it out. The tracking book's last page is the
## bestiary. Like test_ui.gd, these press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const ON := {"resolution.puzzle": true, "interview.facts": true}
const BESTIARY := [
	{"id": "rat", "name": "Rat", "signs": ["sacks chewed"], "tags": [{"tag": "beasts", "level": 1}], "pack_adds": 1},
]
const QUEST := {"true_rank": "E", "claimed_rank": "E", "visible_tags": ["beasts"], "distance_days": 0,
	"facts": {"creature": "rat", "count": "many", "signs": ["sacks chewed"], "described": "Sacks chewed through."}}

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


func _use(overrides: Dictionary = ON) -> void:
	main.use_simulation(H.quiet_sim(QUEST, [H.adventurer("a1", "Ranger", "D", {"skill_levels": {"tracking": 2},
		"skills_proven": {"tracking": "card"}})], overrides, {"bestiary": BESTIARY.duplicate(true)}))
	H.post(main.sim, "q1", "E")
	main.refresh()


func _ring(form: Node, choices: String, option: String) -> void:
	var picker := form.find_child(choices, true, false)
	assert_not_null(picker, "a %s on the form" % choices)
	if picker == null:
		return
	var button := picker.find_child(option, true, false) as BaseButton
	assert_not_null(button, "%s offers %s" % [choices, option])
	if button != null:
		button.pressed.emit()


func test_an_empty_line_is_written_from_the_short_form_and_the_cover_reads_it() -> void:
	_use()
	main._open_dispatch("q1", ["a1"])
	await wait_process_frames(2)
	var form := main.dispatch_form
	var line := form.find_child("PuzzleLine0", true, false) as Label
	assert_not_null(line)
	assert_string_contains(line.text, "________")
	assert_not_null(form.find_child("LineForm0", true, false), "a short form under the empty line")
	_ring(form, "LineTag0", "Tag_beasts")
	assert_true(main.sim.quests["q1"].written_lines.is_empty(), "nothing written until a level is ringed too")
	_ring(form, "LineLevel0", "Level_3")
	assert_eq_deep(main.sim.quests["q1"].written_lines, {"0": {"tag": "beasts", "level": 3}})
	await wait_process_frames(1)
	assert_string_contains(line.text, "%s 3" % main.sim.data.tag_label("beasts"))
	assert_string_contains(line.text, "short 1", "the ranger's Tracking 2 against the Beasts 3 written")
	_ring(form, "LineTag0", "Tag_none")
	assert_true(main.sim.quests["q1"].written_lines.is_empty(), "rubbed out")


func test_with_the_facts_off_there_is_no_short_form() -> void:
	_use({"resolution.puzzle": true})
	main._open_dispatch("q1", ["a1"])
	await wait_process_frames(2)
	assert_null(main.dispatch_form.find_child("LineForm0", true, false))


func test_the_tracking_books_last_page_is_the_bestiary() -> void:
	_use()
	main._on_tracking_book()
	await wait_process_frames(1)
	var entry := main.tracking_book.find_child("Creature_rat", true, false)
	assert_not_null(entry, "the rat's entry")
	if entry != null:
		var texts: Array[String] = []
		for label: Node in entry.find_children("*", "Label", true, false):
			texts.append((label as Label).text)
		assert_string_contains("\n".join(PackedStringArray(texts)), "sacks chewed")
	main.tracking_book.close()
