extends GutTest
## Certification: the starting roster is certified at the rank on file,
## anyone signed at the desk goes on file unexamined, and only an exam changes
## a certified rank (D6, D7, EXM-4). Sending people far above their file is
## recorded (EXM-18).

const H := preload("res://tests/helpers.gd")


func test_the_starting_roster_begins_certified_at_the_rank_on_file() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
	var adventurer := sim.find_adventurer("a1")
	assert_true(adventurer.is_examined())
	assert_eq(adventurer.first_certified_rank, sim.data.rank_value("D"))
	var file := sim.adventurer_view(adventurer)
	assert_true(file["examined"])
	assert_eq(file["rank_line"], "D, certified")


func test_someone_signed_at_the_desk_goes_on_file_unexamined() -> void:
	var sim := H.quiet_sim({}, [H.applicant("n1", "Wizard", "D")])
	H.sign(sim, "n1", "Wizard", "E")
	var adventurer := sim.find_adventurer("n1")
	assert_false(adventurer.is_examined())
	assert_eq(adventurer.certified_rank, 0)
	assert_eq(sim.adventurer_view(adventurer)["rank_line"], "E, unexamined")


func test_an_unexamined_rank_can_be_changed_on_file_but_a_certified_one_cannot() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.applicant("n1", "Wizard", "D")])
	H.sign(sim, "n1", "Wizard", "E")
	assert_true(sim.set_file("n1", "rank", "D")["ok"])
	assert_eq(sim.data.rank_letter(sim.find_adventurer("n1").rank_on_file), "D")
	var refused := sim.set_file("a1", "rank", "C")
	assert_false(refused["ok"])
	assert_eq(refused["error"], "Only an exam changes a certified rank.")
	assert_true(sim.set_file("a1", "class", "Barbarian")["ok"], "the class can still be changed")


func test_the_view_never_shows_a_true_rank() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", {"true_rank": "B"})])
	assert_false(JSON.stringify(sim.adventurer_view(sim.find_adventurer("a1"))).contains("\"B\""))


func test_a_dispatch_records_how_far_above_each_file_the_quest_was_rated() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "F")])
	H.post(sim, "q1", "C", 2)
	H.force_margin(sim, "q1", ["a1", "a2"], 20)
	var party := sim.find_party(int(sim.dispatch("q1", ["a1", "a2"])["party_id"]))
	assert_eq(party.above_file_by, {"a1": 1, "a2": 3})
	assert_eq(sim.inquiry_record.size(), 1, "three above the file is on record")
	assert_eq(sim.inquiry_record[0]["kind"], "above_file")
	assert_eq(sim.inquiry_record[0]["who"], ["a2"] as Array[String])


func test_one_rank_above_the_file_is_not_on_record() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
	H.post(sim, "q1", "C")
	H.force_margin(sim, "q1", ["a1"], 20)
	sim.dispatch("q1", ["a1"])
	assert_eq(sim.inquiry_record.size(), 0)
