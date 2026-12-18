extends GutTest
## A quest's slip read in full (quest slip brief QS3): one sheet of two
## sides. The front is what the clerk dispatches by: the title and the
## rating, the fee, when it is due and the party, the lines with their marks
## and the key, and the trip. The back is the client's own words, the notes
## from the counter and both ratings. What a debrief told is printed in
## amber beside what it corrects.

const UiKit := preload("res://ui/ui_kit.gd")
const Paper := preload("res://ui/paper/paper.gd")
const QuestSlip := preload("res://ui/desk/quest_slip.gd")

var paper: Paper


func before_each() -> void:
	paper = Paper.new("quest")
	paper.theme = UiKit.make_theme()
	add_child_autofree(paper)


## A slip as the simulation's quest_view gives it, with the puzzle on.
func _slip(changes: Dictionary = {}) -> Dictionary:
	var slip := {"id": "q1", "title": "Wisps on the Marsh Path", "client_text": "Wisps have been leading travellers off the path.",
		"claimed_rank": "E", "visible_tags": ["Arcane", "Wilderness"], "tag_ids": ["arcane", "wilderness"],
		"client_name": "Mags Reedy", "recommended_party_size": 2, "distance_days": 6, "road": "By the low road",
		"work_days": 1, "reward": 210, "notes": ["Two, I'd say."], "deadline_day": 20, "rating": "D", "attempts": 0,
		"trip_days": 13, "puzzle": {"lines": [
			_line("Arcane", "arcane", 2, "one member", "best", "risks the job"),
			_line("Wilderness", "wilderness", 2, "party total", "sum", "risks injury"),
			_line("Arcane", "arcane", 1, "one member", "best", "risks delay")],
			"key": ["One member: the highest level counts.", "Party total: all levels added up."],
			"party_min": 1, "party_max": 4, "party_text": "A party of 1 to 4."}}
	slip.merge(changes, true)
	return slip


func _line(tag: String, tag_id: String, level: int, rule: String, rule_id: String, risk: String) -> Dictionary:
	var head := "%s %d, %s" % [tag, level, rule]
	return {"tag": tag, "tag_id": tag_id, "level": level, "rule": rule, "rule_id": rule_id, "stake": "the job",
		"stake_id": "job", "head": head, "risk": "if short, %s" % risk, "text": "%s; if short, %s" % [head, risk]}


func _fill(slip: Dictionary, today: int = 8, grey: bool = false) -> void:
	QuestSlip.fill(paper, slip, today, grey)
	paper.open()
	await wait_process_frames(2)
	paper.lay_out()


func _text(node_name: String) -> String:
	var found := paper.find_child(node_name, true, false) as Label
	return found.text if found != null else "(no %s)" % node_name


func _ink(node_name: String) -> Color:
	return (paper.find_child(node_name, true, false) as Label).get_theme_color("font_color")


func _page_of(node_name: String) -> int:
	var node := paper.find_child(node_name, true, false) as Control
	while node != null and node.get_parent() != paper.body:
		node = node.get_parent() as Control
	return paper.body.page_of(node) if node != null else -1


func _labels() -> Array:
	return paper.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)


func test_one_sheet_of_two_sides() -> void:
	await _fill(_slip())
	assert_eq(paper.page_count(), 2, "front and back")
	assert_eq(_page_of("Heading"), 0, "the title on the front")
	assert_eq(_page_of("PuzzleLines"), 0, "the lines on the front")
	assert_eq(_page_of("Trip"), 0, "the trip on the front")
	assert_eq(_page_of("Asks"), 1, "the client's words overleaf")
	assert_eq(_page_of("Ratings"), 1, "both ratings overleaf")
	paper.turn_to(1)
	assert_eq(paper.page, 1, "turned over")


func test_the_front_reads_as_the_canvas_drew_it() -> void:
	await _fill(_slip())
	assert_eq(_text("HeadingText"), "Wisps on the Marsh Path")
	assert_not_null(paper.find_child("Heading", true, false).find_child("RatingStamp", true, false), "the clerk's rating at the title")
	assert_eq(_text("Fee"), "210")
	assert_eq(_text("FeeUnder"), "copper")
	assert_eq(_text("Due"), "day 20")
	assert_eq(_text("DueUnder"), "12 days left")
	assert_eq(_text("Party"), "2")
	assert_eq(_text("PartyUnder"), "allows 1 to 4")
	assert_eq(_text("PuzzleLine0"), "Arcane 2, one member")
	assert_eq(_text("PuzzleRisk0"), "if short, risks the job")
	assert_eq(_ink("PuzzleRisk0"), UiKit.INK_FAINT)
	assert_eq((paper.find_child("Line0", true, false) as Control).find_child("Mark", true, false).tooltip_text, "Arcane",
		"each line its tag's mark")
	var labels := _labels()
	assert_does_not_have(labels, "Rated", "no form fields")
	assert_has(labels, "By the low road")
	assert_has(labels, "6 days there")
	assert_has(labels, "1 day's work")
	assert_has(labels, "6 back")
	assert_has(labels, "Home in about 13 days.")
	assert_null(paper.find_child("SentBefore", true, false), "never sent out")


func test_the_key_holds_the_rules_the_slip_uses() -> void:
	await _fill(_slip())
	var key := paper.find_child("Key", true, false)
	var said := key.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text)
	assert_eq(said, ["One member: the highest level counts.", "Party total: all levels added up."])


func test_the_back_holds_the_client_s_words_and_both_ratings() -> void:
	await _fill(_slip({"claimed_rank": "E", "rating": "C", "notes": ["Two, I'd say.", "The miller's girl nearly sorted it."]}))
	assert_eq(_text("Asks"), "Mags Reedy asks")
	assert_eq(_text("Request"), "“Wisps have been leading travellers off the path.”")
	assert_eq(_text("Noted"), "Noted at the counter")
	assert_has(_labels(), "“Two, I'd say.”")
	assert_has(_labels(), "“The miller's girl nearly sorted it.”")
	assert_not_null(paper.find_child("ClientRating", true, false).find_child("RatingStamp", true, false))
	assert_not_null(paper.find_child("YourRating", true, false).find_child("RatingStamp", true, false))


func test_no_notes_leaves_their_heading_off() -> void:
	await _fill(_slip({"notes": []}))
	assert_null(paper.find_child("Noted", true, false))


func test_when_it_is_due() -> void:
	await _fill(_slip({"deadline_day": 9}))
	assert_eq(_text("DueUnder"), "1 day left")
	await _fill(_slip({"deadline_day": 8}))
	assert_eq(_text("DueUnder"), "due today")
	await _fill(_slip({"deadline_day": null}))
	assert_eq(_text("Due"), "none")
	assert_null(paper.find_child("DueUnder", true, false))
	await _fill(_slip(), 30, true)
	assert_eq(_text("Due"), "lapsed", "a lapsed slip on the board")


func test_sent_out_before() -> void:
	assert_eq(QuestSlip.sent_before(1), "Sent out once before.")
	assert_eq(QuestSlip.sent_before(2), "Sent out twice before.")
	assert_eq(QuestSlip.sent_before(4), "Sent out 4 times before.")
	await _fill(_slip({"attempts": 2}))
	assert_eq(_text("SentBefore"), "Sent out twice before.")


func test_after_a_debrief_the_truth_is_amber_beside_what_it_corrects() -> void:
	var slip := _slip({"true_rank": "B", "true_party_size": 3, "hidden_hazards": ["Undead"], "hazards_reported": true})
	var lines: Array = slip["puzzle"]["lines"]
	lines[2]["risk"] = "was hidden, risks delay"
	lines[2]["was_hidden"] = true
	slip["puzzle"]["heading"] = "As the party found it"
	await _fill(slip)
	assert_eq(_text("ReallyRank"), "really B-rank")
	assert_eq(_ink("ReallyRank"), UiKit.INK_WARN)
	assert_eq(paper.find_child("ReallyRank", true, false).get_parent(), paper.find_child("RatingStamp", true, false).get_parent(),
		"under the rating it corrects")
	assert_eq(_text("JobFor"), "a job for 3")
	assert_eq(_ink("JobFor"), UiKit.INK_WARN)
	assert_eq(paper.find_child("JobFor", true, false).get_parent().name, "PartyBox", "under the party")
	assert_eq(_ink("PuzzleRisk2"), UiKit.INK_WARN, "the line the debrief found")
	assert_eq(_ink("PuzzleRisk0"), UiKit.INK_FAINT)
	assert_has(_labels(), "As the party found it")
	assert_null(paper.find_child("KnownHazards", true, false), "the hazard found is a line of its own")


func test_no_hidden_hazard_is_said_under_the_lines() -> void:
	await _fill(_slip({"hidden_hazards": [], "hazards_reported": true}))
	assert_eq(_text("KnownHazards"), "No hidden hazard.")
	assert_eq(_ink("KnownHazards"), UiKit.INK_WARN)
	await _fill(_slip({"hidden_hazards": [], "hazards_reported": false}))
	assert_eq(_text("KnownHazards"), "Nothing said about any hazard.")


func test_with_the_puzzle_off_the_tags_take_the_lines_place() -> void:
	var slip := _slip({"hidden_hazards": ["Undead"], "hazards_reported": true})
	slip.erase("puzzle")
	await _fill(slip)
	assert_null(paper.find_child("PuzzleLines", true, false))
	assert_null(paper.find_child("Key", true, false))
	var tags := paper.find_child("Tags", true, false)
	var marks := tags.find_children("Mark", "TextureRect", true, false).map(func(m: Node) -> String: return (m as Control).tooltip_text)
	assert_eq(marks, ["Arcane", "Wilderness"], "each tag its mark")
	assert_has(_labels(), "Wilderness")
	assert_eq(_text("KnownHazards"), "Hidden hazard: Undead.", "a hazard found, under the tags")
	assert_null(paper.find_child("PartyUnder", true, false), "no party's range without the puzzle")


func test_a_written_line_is_in_the_clerk_s_hand() -> void:
	var slip := _slip()
	slip["puzzle"]["lines"][1]["written"] = true
	await _fill(slip)
	assert_eq((paper.find_child("PuzzleLine1", true, false) as Label).get_theme_font("font"), UiKit.hand_font())
	slip["puzzle"]["lines"][1] = {"tag": "", "tag_id": "", "head": "________, party total", "risk": "if short, risks injury",
		"text": "________, party total; if short, risks injury"}
	await _fill(slip)
	assert_null((paper.find_child("Line1", true, false) as Control).find_child("Mark", true, false), "an empty line has no mark")


func test_the_words_follow_the_sheet() -> void:
	var words := QuestSlip.words(_slip(), 8)
	var order := ["Wisps on the Marsh Path", "Fee 210 copper", "Due: 12 days left", "Party: 2, allows 1 to 4",
		"Arcane 2, one member; if short, risks the job", "One member: the highest level counts.", "By the low road",
		"Mags Reedy asks", "“Wisps have been leading travellers off the path.”", "Client's rating: E"]
	var at := -1
	for said: String in order:
		var found := words.find(said)
		assert_gt(found, at, "%s, in the order printed" % said)
		at = found
