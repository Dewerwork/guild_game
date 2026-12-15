extends GutTest
## Missing lines, stage K5 (docs/design/dispatch-puzzle-build-brief.md, 10):
## a blank line is an empty one on the slip, its stake printed and never
## its tag or level; the clerk writes a tag and a level on it, and the slip
## takes whatever is written; the cover and the gauge count it; the party
## still meets the truth; the debrief shows the true line; what was written
## is saved and replayed. Off, a blank line is not on the slip at all.

const H := preload("res://tests/helpers.gd")
const ON := {"resolution.puzzle": true, "interview.facts": true, "debrief.beats": true, "stake.gap_death_percent": 0}
const BESTIARY := [
	{"id": "rat", "name": "Rat", "signs": ["sacks chewed"], "tags": [{"tag": "beasts", "level": 1}], "pack_adds": 1},
]
## Rats, many of them: one line, Beasts 2, blank. The client thinks it an E job, and so it is.
const QUEST := {"true_rank": "E", "claimed_rank": "E", "visible_tags": ["beasts"], "distance_days": 0,
	"facts": {"creature": "rat", "count": "many", "signs": ["sacks chewed"], "described": "Sacks chewed through."}}


func _sim(overrides: Dictionary = ON) -> Simulation:
	var sim := H.quiet_sim(QUEST, [
		H.adventurer("a1", "Fighter", "D", {"name": "Tamsin Ferrow", "skill_levels": {"hunting": 1}, "skills_proven": {"hunting": "card"}}),
		H.adventurer("a2", "Ranger", "D", {"name": "Bryn Holt", "skill_levels": {"tracking": 3}, "skills_proven": {"tracking": "card"}}),
	], overrides, {"bestiary": BESTIARY.duplicate(true)})
	H.post(sim, "q1", "E", 1)
	return sim


func _slip_lines(sim: Simulation) -> Array:
	return sim.quest_view(sim.quests["q1"])["puzzle"]["lines"]


func test_a_blank_line_is_an_empty_line_with_its_stake_and_nothing_else() -> void:
	var sim := _sim()
	var lines := _slip_lines(sim)
	assert_eq(lines.size(), 1)
	var line: Dictionary = lines[0]
	assert_true(bool(line["empty"]))
	assert_eq(int(line["index"]), 0)
	assert_eq(str(line["tag"]), "")
	assert_eq(int(line["level"]), -1)
	assert_eq(str(line["stake"]), "the job")
	assert_eq(str(line["text"]), "________, best, for the job")
	var view := sim.quest_view(sim.quests["q1"])
	assert_eq(view["visible_tags"], [], "the slip lists no tag the clerk is to write")
	var write: Dictionary = view["puzzle"]["write"]
	var without_form := view.duplicate(true)
	without_form["puzzle"].erase("write")
	assert_false(str(without_form).contains(sim.data.tag_label("beasts")), "the rats' tag is nowhere on the slip but the form's choices")
	assert_eq((write["tags"] as Array).size(), sim.data.tags.size(), "the short form offers every tag")
	assert_eq(int(write["top"]), sim.tuning.get_int("skills.max_level"))


func test_off_a_blank_line_is_not_on_the_slip() -> void:
	var off := ON.duplicate()
	off["interview.facts"] = false
	var sim := _sim(off)
	var lines := _slip_lines(sim)
	assert_eq(lines.size(), 1, "without facts the rats are the client's visible line, as K1 made it")
	assert_false(lines[0].has("empty"))
	assert_false(sim.quest_view(sim.quests["q1"])["puzzle"].has("write"))
	assert_false(sim.write_line("q1", 0, "beasts", 2)["ok"])


func test_the_slip_takes_whatever_the_clerk_writes() -> void:
	var sim := _sim()
	assert_true(sim.write_line("q1", 0, "flying", 1)["ok"], "a wrong guess is taken as readily as a right one")
	var line: Dictionary = _slip_lines(sim)[0]
	assert_true(bool(line["written"]))
	assert_eq(str(line["tag_id"]), "flying")
	assert_eq(str(line["text"]), "%s 1, best, for the job" % sim.data.tag_label("flying"))
	var truth: Dictionary = Puzzle.of(sim.quests["q1"], sim.data)["tags"][0]
	assert_eq([str(truth["tag"]), int(truth["level"]), str(truth["shown"])], ["beasts", 2, "blank"], "the truth is unchanged")


func test_a_written_line_can_be_rubbed_out() -> void:
	var sim := _sim()
	sim.write_line("q1", 0, "beasts", 2)
	assert_true(sim.write_line("q1", 0, "", 0)["ok"])
	assert_true(bool(_slip_lines(sim)[0]["empty"]))
	assert_true(sim.quests["q1"].written_lines.is_empty())


func test_the_cover_and_the_gauge_count_what_is_written_and_not_an_empty_line() -> void:
	var sim := _sim()
	var before := sim.cover_view("q1", ["a1"])
	assert_eq(str(before["lines"][0]["state"]), "empty")
	assert_eq(int(before["gauge"]["empty"]), 1)
	assert_eq(int(before["gauge"]["short"]), 0, "a line not written is not counted short")
	assert_string_contains(str(before["gauge"]["text"]), "One line not written.")
	sim.write_line("q1", 0, "beasts", 3)
	var after := sim.cover_view("q1", ["a1"])
	assert_eq(str(after["lines"][0]["state"]), "short")
	assert_eq(int(after["gauge"]["short"]), 2, "Tamsin's Hunting 1 against the Beasts 3 written")
	assert_eq(int(after["gauge"]["empty"]), 0)
	assert_eq(str(sim.cover_view("q1", ["a2"])["lines"][0]["state"]), "covered")


func test_only_an_empty_line_of_a_slip_at_the_desk_or_on_the_board_is_written() -> void:
	var sim := _sim()
	assert_false(sim.write_line("q9", 0, "beasts", 2)["ok"], "no such slip")
	assert_false(sim.write_line("q1", 5, "beasts", 2)["ok"], "no such line")
	assert_false(sim.write_line("q1", 0, "dragons", 2)["ok"], "no such tag")
	assert_false(sim.write_line("q1", 0, "beasts", 0)["ok"])
	assert_false(sim.write_line("q1", 0, "beasts", sim.tuning.get_int("skills.max_level") + 1)["ok"])
	var sent := H.send(sim, "q1", ["a2"])
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	assert_false(sim.write_line("q1", 0, "beasts", 2)["ok"], "not once the party is away")


func test_the_party_meets_the_truth_whatever_was_written() -> void:
	var sim := _sim()
	sim.write_line("q1", 0, "beasts", 1)
	var sent := H.send(sim, "q1", ["a1"])
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	var party := sim.find_party(int(sent["party_id"]))
	var seen: Dictionary = party.puzzle["seen"][0]
	assert_eq([str(seen["tag"]), int(seen["level"]), int(seen["short"])], ["beasts", 1, 0], "the clerk saw it covered")
	var rolled: Dictionary = party.puzzle["rolled"][0]
	assert_eq([str(rolled["tag"]), int(rolled["level"]), int(rolled["short"])], ["beasts", 2, 1], "the party met the truth")


func test_the_debrief_shows_the_true_line() -> void:
	var sim := _sim()
	sim.write_line("q1", 0, "flying", 1)
	var sent := H.send(sim, "q1", ["a2"])
	var party := sim.find_party(int(sent["party_id"]))
	H.end_days_until(sim, party.return_day)
	assert_true(bool(sim.debrief(party.id)["ok"]))
	var puzzle: Dictionary = sim.quest_view(sim.quests["q1"])["puzzle"]
	assert_eq(str(puzzle["heading"]), str(sim.data.reports["puzzle"]["found"]))
	assert_eq(str(puzzle["lines"][0]["text"]), "%s 2, best, for the job" % sim.data.tag_label("beasts"))
	assert_false(puzzle["lines"][0].has("written"))
	assert_false(puzzle.has("write"), "nothing left to write")
	assert_false(sim.write_line("q1", 0, "beasts", 2)["ok"])


func test_what_was_written_is_saved_and_replayed() -> void:
	var sim := _sim()
	var plain := SaveState.write(sim.quests["q1"])
	assert_false(plain.has("lines_written"), "a slip with nothing written saves as it did")
	sim.write_line("q1", 0, "beasts", 2)
	var saved := SaveState.write(sim.quests["q1"])
	assert_eq_deep(saved["lines_written"], {"0": {"tag": "beasts", "level": 2}})
	var loaded := Simulation.from_save(sim.data, bytes_to_var(var_to_bytes(sim.snapshot())))
	assert_eq_deep(loaded.quests["q1"].written_lines, {"0": {"tag": "beasts", "level": 2}})
	var again := _sim()
	for action: Dictionary in sim.action_log.slice(again.action_log.size()):
		again.apply_action(action)
	assert_eq_deep(again.quests["q1"].written_lines, sim.quests["q1"].written_lines)
