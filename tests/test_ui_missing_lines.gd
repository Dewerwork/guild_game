extends GutTest
## The screens for facts and missing lines, stage K5
## (docs/design/dispatch-puzzle-build-brief.md, 10): with the switch on, the
## job's slip on the desk (desk build brief DS6, DR-9; the dispatch form
## until then) shows an empty line with a short form under it, a tag and a
## level to ring; ringing both writes the line on the slip and on the form,
## and the gauge at the desk (quest slip brief QS5) reads it; "none" rubs it
## out. The Bestiary,
## a book of its own since K5b (test_ui_books.gd), has the creature's page.
## Like test_ui.gd, these press the real buttons.

const MainScene := preload("res://ui/main.tscn")
const Main := preload("res://ui/main.gd")
const H := preload("res://tests/helpers.gd")
const ON := {"resolution.puzzle": true, "interview.facts": true}
const BOOKS := preload("res://tests/book_fixtures.gd")
const QUEST := {"true_rank": "E", "claimed_rank": "E", "visible_tags": ["beasts"], "distance_days": 0,
	"facts": {"creature": "rat", "count": "pack", "signs": ["sacks_chewed"], "described": "Sacks chewed through."}}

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
		"skills_proven": {"tracking": "card"}})], overrides, BOOKS.extras()))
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


func test_an_empty_line_is_written_on_the_jobs_slip_and_the_gauge_reads_it() -> void:
	_use()
	main._open_dispatch("q1", ["a1"])
	await wait_process_frames(2)
	var slip: Control = main.desk_view.job_slip
	assert_true(slip.visible, "the job's slip lies on the desk")
	assert_null(main.dispatch_form.find_child("LineForm0", true, false), "the short form is no longer on the form")
	var line := slip.find_child("PuzzleLine0", true, false) as Label
	assert_not_null(line)
	assert_string_contains(line.text, "________")
	assert_not_null(slip.find_child("LineForm0", true, false), "a short form under the empty line")
	_ring(slip, "LineTag0", "Tag_beasts")
	assert_true(main.sim.quests["q1"].written_lines.is_empty(), "nothing written until a level is ringed too")
	_ring(slip, "LineLevel0", "Level_3")
	assert_eq_deep(main.sim.quests["q1"].written_lines, {"0": {"tag": "beasts", "level": 3}})
	await wait_process_frames(1)
	line = slip.find_child("PuzzleLine0", true, false) as Label
	assert_string_contains(line.text, "%s 3" % main.sim.data.tag_label("beasts"))
	assert_string_contains(main.desk_view.gauge.window_key(0), ":beasts:short:1:",
		"the gauge's window reads it: the ranger's Tracking 2 against the Beasts 3 written, one short")
	var on_form := main.dispatch_form.find_child("PuzzleLine0", true, false) as Label
	assert_string_contains(on_form.text, "%s 3" % main.sim.data.tag_label("beasts"), "the form at the counter has the line as written")
	_ring(slip, "LineTag0", "Tag_none")
	assert_true(main.sim.quests["q1"].written_lines.is_empty(), "rubbed out")


func test_with_the_facts_off_there_is_no_short_form() -> void:
	_use({"resolution.puzzle": true})
	main._open_dispatch("q1", ["a1"])
	await wait_process_frames(2)
	assert_null(main.desk_view.job_slip.find_child("LineForm0", true, false))
	assert_null(main.dispatch_form.find_child("LineForm0", true, false))


func test_the_bestiary_has_the_creatures_page() -> void:
	_use()
	main._open_clerk_book("bestiary")
	await wait_process_frames(1)
	var book: Control = main.clerk_books["bestiary"]
	assert_not_null(book.find_child("Entry_rat", true, false), "the rat's page")
	var texts: Array[String] = []
	for label: Node in book.find_children("Row_rat_*", "", true, false):
		for said: Node in label.find_children("*", "Label", true, false):
			texts.append((said as Label).text)
	assert_string_contains("\n".join(PackedStringArray(texts)), "sacks chewed")
	book.call("close")
