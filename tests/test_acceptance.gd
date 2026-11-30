extends GutTest
## The stage 1 brief's "done when" scenario, played without a screen.
##
## Bram is sent on a heavy-combat quest. He comes back, the hall shows his
## mark, and he opens with it. Asking about the quest warmly gets a different
## answer from asking it pressingly. In a second run where nobody talks to
## him, the mark is gone a fortnight later and he does not raise the quest,
## but still answers when asked. Recall on his line lists the debrief and
## what he said before.

const H := preload("res://tests/helpers.gd")
const KEY := "adventurer:bram_oxley"


## Bram, on the roster from day 1, with the real defaults, and back from a
## heavy-combat job. Returns the sim on the day of his debrief.
func _bram_back() -> Simulation:
	var bram: Dictionary = GameData.read_json("res://data/cast/bram_oxley.json")
	bram["arrives_day"] = 0
	var data := H.custom_data([H.quest("q1", {"title": "The Ridge Bandits", "visible_tags": ["heavy_combat"]})], [bram],
		H.QUIET.merged({"calendar.months_in_campaign": 2}))
	var defaults: Dictionary = GameData.read_json("res://data/adventurers.json")
	data.default_reactions = defaults["default_reactions"]
	data.default_voice = defaults["default_voice"]
	data.injury_lines = defaults["injury_lines"]
	var sim := Simulation.new(data, 7)
	var party_id := H.post_and_dispatch(sim, ["bram_oxley"], 20)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	return sim


func _has_word(sim: Simulation) -> bool:
	for row: Dictionary in sim.view()["hall"]:
		if row["id"] == "bram_oxley":
			return row["has_word"]
	return false


func _last_said(view: Dictionary) -> Dictionary:
	var transcript: Array = view["transcript"]
	return transcript[transcript.size() - 1]


func test_bram_comes_back_shows_his_mark_and_opens_with_the_quest() -> void:
	var sim := _bram_back()
	assert_true(_has_word(sim), "the hall marks him")
	var opening: Dictionary = sim.talk("bram_oxley")["conversation"]["transcript"][0]
	assert_string_contains(str(opening["text"]), "The Ridge Bandits", "he opens with it")
	assert_false(_has_word(sim), "told, so the mark goes")


func test_asking_warmly_and_pressingly_get_different_answers() -> void:
	var warm := _bram_back()
	var pressed := _bram_back()
	warm.talk("bram_oxley")
	pressed.talk("bram_oxley")
	var warm_answer := str(_last_said(warm.ask(KEY, "quest:q1", "warm")["conversation"])["text"])
	var pressed_answer := str(_last_said(pressed.ask(KEY, "quest:q1", "pressing")["conversation"])["text"])
	assert_ne(warm_answer, pressed_answer)
	gut.p("Warm: %s" % warm_answer)
	gut.p("Pressing: %s" % pressed_answer)


func test_left_alone_the_mark_is_gone_in_a_fortnight_but_he_still_answers() -> void:
	var sim := _bram_back()
	H.end_days(sim, 14)
	assert_false(_has_word(sim), "a fortnight on, nothing to raise")
	var bram := sim.find_adventurer("bram_oxley")
	var opening: Dictionary = sim.talk("bram_oxley")["conversation"]["transcript"][0]
	assert_true(bram.greetings.has(str(opening["text"])), "a plain greeting, not the quest: %s" % opening["text"])
	var answer := _last_said(sim.ask(KEY, "quest:q1", "warm")["conversation"])
	assert_eq(answer["speaker"], "adventurer", "still answers when asked")
	assert_ne(str(answer["text"]), "")


func test_recall_on_his_line_lists_the_debrief_and_what_he_said_before() -> void:
	var sim := _bram_back()
	var opening := str(sim.talk("bram_oxley")["conversation"]["transcript"][0]["text"])
	var answer := _last_said(sim.ask(KEY, "quest:q1", "warm")["conversation"])
	var entries: Array = sim.recall(KEY, int(answer["index"]))["entries"]
	assert_true(entries.any(func(e: Dictionary) -> bool: return e["how"] == "report"), "the debrief: %s" % str(entries))
	assert_true(entries.any(func(e: Dictionary) -> bool: return e["how"] == "heard" and e["words"] == opening),
		"what he said before: %s" % str(entries))
