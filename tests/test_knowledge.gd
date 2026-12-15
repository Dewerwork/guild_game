extends GutTest
## What the clerk knows, dispatch puzzle stage K6 (docs/design/dispatch-puzzle-build-brief.md,
## section 11): the stones read attributes exactly; the yard master's bout
## at sign-up and a room trial each prove skills at their true levels; a
## claim stays a claim until something proves it; odd readings; and with
## sheet.knowledge off, none of it.

const H := preload("res://tests/helpers.gd")
## The switch, with the puzzle on as in the game, so the file lists the skills.
const ON := {"sheet.knowledge": true, "resolution.puzzle": true}
const OFF := {"resolution.puzzle": true}
## Everyone does as they are told, and no other desk takes a room's bookings.
const BIDDABLE := {"requests.follow_min": 100, "desks.bookings_per_day": [0, 0]}
const SIX := {"strength": 15, "dexterity": 12, "constitution": 14, "intelligence": 9, "wisdom": 11, "charisma": 8}


## A sim whose applicant "x" comes to the desk on day 1: a Fighter on the
## form, who is a Monk (their Tactics is their best), with the six above.
func _sim(overrides: Dictionary = ON, fields: Dictionary = {}) -> Simulation:
	var all := BIDDABLE.duplicate()
	all.merge(overrides, true)
	var sheet := {"class_claimed": "Fighter", "class_best": "Monk", "attributes": SIX.duplicate(),
		"skill_levels": {"tactics": 3, "weapons": 1, "perception": 2, "stealth": 2},
		"skills_claimed": {"weapons": 3, "shield_work": 2, "perception": 2}}
	sheet.merge(fields, true)
	var others := [H.adventurer("r1", "Rogue", "D", {"skill_levels": {"stealth": 3, "locks_and_devices": 2}})]
	return H.quiet_sim({}, [H.applicant("x", "Fighter", "D", 1, sheet)] + others, all)


func _signed(sim: Simulation) -> Adventurer:
	assert_true(H.sign(sim, "x", "Fighter", "D")["ok"], "signed")
	return sim.find_adventurer("x")


func _row(view: Dictionary, attribute: String) -> Dictionary:
	for row: Dictionary in view.get("attribute_rows", []):
		if str(row["id"]) == attribute:
			return row
	return {}


func _skill_row(view: Dictionary, skill_name: String) -> Dictionary:
	for tag_row: Dictionary in view.get("skills", []):
		for row: Dictionary in tag_row["skills"]:
			if str(row["name"]) == skill_name:
				return row
	return {}


func test_the_content_holds_together() -> void:
	var data := H.content_data()
	assert_eq(SheetKnowledge.validate(data), [] as Array[String])
	assert_eq(SheetKnowledge.sign_up_stone(data).get("id"), "plain_stone")
	for id: String in ["isaura_vell", "nessa_pryce", "bram_oxley"]:
		assert_false(SheetKnowledge.odd_reading(data.adventurer_def(id)).is_empty(), "%s has an odd reading" % id)


func test_with_the_switch_off_nothing_is_read_or_proven() -> void:
	var sim := _sim(OFF)
	var adventurer := _signed(sim)
	assert_eq(adventurer.attribute_knowledge, {}, "no stone at sign-up")
	assert_eq(Skills.state_of(adventurer, "tactics"), "blank", "no bout")
	assert_eq(Skills.state_of(adventurer, "weapons"), Skills.CLAIMED)
	assert_false(sim.read_stone("x", "grey_stone")["ok"])
	assert_false(sim.send_to_room("x", "yard", "trial", "weapons")["ok"])
	assert_eq(sim.trial_options("x"), [] as Array[Dictionary])
	var view := sim.adventurer_view(adventurer)
	assert_false(view.has("attribute_rows"))
	assert_false(view.has("stone_options"))
	assert_false(_skill_row(view, "Weapons").is_empty(), "the skills are on the file")
	assert_false(_skill_row(view, "Weapons").has("since"))


func test_the_plain_stone_reads_the_six_exactly_at_sign_up() -> void:
	var sim := _sim()
	var adventurer := _signed(sim)
	assert_eq(adventurer.attribute_knowledge.size(), 6)
	for attribute: String in SIX:
		var known: Dictionary = adventurer.attribute_knowledge[attribute]
		assert_eq(int(known["score"]), int(SIX[attribute]), attribute)
		assert_eq(int(known["day"]), 1)
		assert_eq(str(known["by"]), "plain_stone")
	var view := sim.adventurer_view(adventurer)
	assert_eq(int(_row(view, "strength")["score"]), 15)
	assert_eq(str(view["attributes_read"]), "Read with the plain stone on day 1.")


func test_the_stone_proves_no_skill_and_a_claim_stays_a_claim() -> void:
	var adventurer := _signed(_sim())
	assert_eq(Skills.state_of(adventurer, "perception"), Skills.CLAIMED, "a claim outside the bout's tag")
	assert_eq(Skills.state_of(adventurer, "stealth"), "blank", "a skill they never mentioned")


func test_the_bout_proves_every_heavy_combat_skill_at_its_true_level() -> void:
	var adventurer := _signed(_sim())
	# They claimed a Fighter's Weapons 3 and Shield work 2; the bout shows
	# Weapons 1, no Shield work, and the Monk's Tactics 3.
	for pair: Array in [["weapons", 1], ["shield_work", 0], ["tactics", 3]]:
		var known: Dictionary = adventurer.skill_knowledge[pair[0]]
		assert_eq([str(known["state"]), int(known["level"]), str(known["by"]), int(known["day"])],
			[Skills.PROVEN, pair[1], "bout", 1], str(pair[0]))
	var report: Dictionary = adventurer.reports[0]
	assert_eq(str(report["kind"]), "bout")
	assert_eq(report["lines"], ["Weapons 1.", "Tactics 3."], "the bout's report names what showed")


func test_hal_dray_shows_his_tactics_at_the_bout() -> void:
	var data := H.content_data(ON)
	data.tuning = data.tuning.with_overrides(H.QUIET)
	var sim := Simulation.new(data, 1)
	var hal := sim.find_adventurer("hal_dray")
	H.end_days_until(sim, hal.arrives_day)
	assert_eq(Skills.state_of(hal, "tactics"), "blank", "a Fighter's claims say nothing of Tactics")
	assert_true(H.sign(sim, "hal_dray", "Fighter", "D")["ok"])
	assert_eq(Skills.state_of(hal, "tactics"), Skills.PROVEN)
	assert_eq(int(hal.skill_knowledge["tactics"]["level"]), Skills.level(hal, "tactics"))
	assert_gt(Skills.level(hal, "tactics"), 0)


func test_no_bout_when_nobody_keeps_the_yard() -> void:
	var sim := _sim()
	sim.staff[sim._keeper_id("yard")].gone = true
	var adventurer := _signed(sim)
	assert_eq(Skills.state_of(adventurer, "weapons"), Skills.CLAIMED)
	assert_eq(Skills.state_of(adventurer, "tactics"), "blank")
	assert_eq(adventurer.attribute_knowledge.size(), 6, "the stone needs nobody")


func test_the_starting_roster_has_the_plain_stones_reading_and_no_bout() -> void:
	var data := H.content_data(ON)
	var sim := Simulation.new(data, 1)
	var checked := 0
	for adventurer: Adventurer in sim.adventurers:
		if not adventurer.on_roster:
			assert_eq(adventurer.attribute_knowledge, {}, "%s has not signed" % adventurer.id)
			continue
		checked += 1
		assert_eq(adventurer.attribute_knowledge.size(), 6, adventurer.id)
		assert_eq(adventurer.skill_knowledge, Skills.first_knowledge(adventurer.sheet, adventurer.skill_levels, data),
			"%s: what K-3 gives, and no more" % adventurer.id)
	assert_eq(checked, 6, "the starting six")


func test_odd_readings_give_words_where_the_number_would_be() -> void:
	var sim := _sim(ON, {"odd_reading": {"attributes": ["charisma"], "text": "The stone goes dark."}})
	var adventurer := _signed(sim)
	assert_eq(adventurer.attribute_knowledge["charisma"], {"odd": "The stone goes dark.", "day": 1, "by": "plain_stone"})
	assert_eq(int(adventurer.attribute_knowledge["wisdom"]["score"]), 11, "the rest read as ever")
	var row := _row(sim.adventurer_view(adventurer), "charisma")
	assert_eq([int(row["score"]), str(row["odd"])], [-1, "The stone goes dark."])
	assert_true(sim.read_stone("x", "grey_stone")["ok"])
	assert_false(adventurer.attribute_knowledge["charisma"].has("score"), "a better stone reads it no better")


func test_a_better_stone_reads_them_again_for_its_fee() -> void:
	var sim := _sim()
	var adventurer := _signed(sim)
	adventurer.attributes["strength"] = 17
	H.end_days(sim, 1)
	var before := sim.money.desk_budget
	var read := sim.read_stone("x", "grey_stone")
	assert_true(read["ok"], str(read.get("error", "")))
	assert_eq(sim.money.desk_budget, before - 20)
	assert_eq(adventurer.attribute_knowledge["strength"], {"score": 17, "day": 2, "by": "grey_stone"})
	assert_eq(str(sim.adventurer_view(adventurer)["attributes_read"]), "Read with the grey stone on day 2.")


func test_the_lodestone_is_for_a_senior_clerk_and_the_plain_stone_only_at_sign_up() -> void:
	var sim := _sim()
	_signed(sim)
	sim.clerk_rank = 1
	var refused := sim.read_stone("x", "lodestone")
	assert_false(refused["ok"])
	assert_eq(str(refused["error"]), "Only a Senior clerk or above may use the guild lodestone.")
	var options := (sim.adventurer_view(sim.find_adventurer("x"))["stone_options"] as Array)
	assert_eq(options.map(func(row: Dictionary) -> Array: return [row["id"], row["ready"]]),
		[["grey_stone", true], ["lodestone", false]])
	sim.clerk_rank = 2
	var before := sim.money.desk_budget
	assert_true(sim.read_stone("x", "lodestone")["ok"])
	assert_eq(sim.money.desk_budget, before, "free")
	assert_false(sim.read_stone("x", "plain_stone")["ok"])
	assert_false(sim.read_stone("x", "moonstone")["ok"])
	assert_false(sim.read_stone("nobody", "grey_stone")["ok"])


func test_a_trial_proves_a_chosen_skill_the_night_it_ends() -> void:
	var sim := _sim()
	var adventurer := _signed(sim)
	var before := sim.money.desk_budget
	var sent := sim.send_to_room("x", "testing", "trial", "perception")
	assert_true(sent["ok"], str(sent.get("error", "")))
	assert_eq(sim.money.desk_budget, before - 10, "trials.fee")
	assert_false(adventurer.is_offered(sim.knowledge), "in the room for the day")
	assert_eq(adventurer.room_today, "testing")
	assert_eq(Skills.state_of(adventurer, "perception"), Skills.CLAIMED, "nothing filed until the trial ends")
	H.end_days(sim, 1)
	var known: Dictionary = adventurer.skill_knowledge["perception"]
	assert_eq([str(known["state"]), int(known["level"]), str(known["by"]), int(known["day"])], [Skills.PROVEN, 2, "trial", 1])
	assert_eq(adventurer.trial, {})
	assert_eq(str(adventurer.reports[0]["kind"]), "trial")
	assert_eq(adventurer.reports[0]["lines"], ["Perception 2. Seen in the Testing Room."])
	assert_true(adventurer.is_offered(sim.knowledge), "free again the next morning")
	assert_eq(str(_skill_row(sim.adventurer_view(adventurer), "Perception")["since"]), "day 1, a trial")


func test_a_trial_of_a_skill_they_lack_proves_it_at_nothing() -> void:
	var sim := _sim()
	var adventurer := _signed(sim)
	assert_true(sim.send_to_room("x", "magic", "trial", "warding")["ok"])
	H.end_days(sim, 1)
	assert_eq([Skills.state_of(adventurer, "warding"), int(adventurer.skill_knowledge["warding"]["level"])], [Skills.PROVEN, 0])


func test_a_longer_trial_keeps_them_in_the_room() -> void:
	var sim := _sim({"sheet.knowledge": true, "resolution.puzzle": true, "trials.days": 2})
	var adventurer := _signed(sim)
	assert_true(sim.send_to_room("x", "testing", "trial", "stealth")["ok"])
	H.end_days(sim, 1)
	assert_eq(Skills.state_of(adventurer, "stealth"), "blank", "one night of two")
	assert_eq(adventurer.room_today, "testing")
	assert_false(adventurer.is_offered(sim.knowledge))
	H.end_days(sim, 1)
	assert_eq(Skills.state_of(adventurer, "stealth"), Skills.PROVEN)
	assert_eq(int(adventurer.skill_knowledge["stealth"]["day"]), 2)


func test_what_a_trial_is_refused_for() -> void:
	var sim := _sim()
	_signed(sim)
	var refusal := func(room: String, skill: String) -> String:
		var result := sim.send_to_room("x", room, "trial", skill)
		return "" if result["ok"] else str(result["error"])
	assert_eq(refusal.call("yard", "perception"), "Perception is tried in the Testing Room.")
	assert_eq(refusal.call("yard", "juggling"), "There is no such skill.")
	sim.money.desk_budget = 5
	assert_eq(refusal.call("testing", "perception"), "The desk budget cannot cover a trial.")
	sim.money.desk_budget = 500
	assert_eq(refusal.call("testing", "perception"), "")
	assert_eq(refusal.call("yard", "weapons"), "Adventurer x is not free today.")


func test_the_trial_options_are_the_skills_not_yet_proven_claims_first() -> void:
	var sim := _sim()
	_signed(sim)
	var options := sim.trial_options("x")
	assert_eq(str(options[0]["skill"]), "perception", "the one claim left")
	assert_eq(str(options[0]["text"]), "Perception (claimed)")
	assert_eq(str(options[-1]["text"]), str(options[-1]["name"]), "a blank one is its name alone")
	var listed := options.map(func(row: Dictionary) -> String: return str(row["skill"]))
	for proven: String in ["weapons", "shield_work", "tactics"]:
		assert_false(listed.has(proven), "%s is proven by the bout" % proven)
	assert_eq(listed.size(), 24 - 3)


func test_someone_gone_by_the_end_of_their_trial_has_nothing_filed() -> void:
	var sim := _sim()
	var adventurer := _signed(sim)
	assert_true(sim.send_to_room("x", "testing", "trial", "perception")["ok"])
	adventurer.on_roster = false
	H.end_days(sim, 1)
	assert_eq(Skills.state_of(adventurer, "perception"), Skills.CLAIMED)
	assert_eq(adventurer.trial, {})


func test_how_a_skill_was_proven_is_on_the_file() -> void:
	var data := H.content_data(ON)
	assert_eq(SheetKnowledge.since_words(Skills.entry(Skills.PROVEN, 2, 9, "card"), data), "day 9, the guild card")
	assert_eq(SheetKnowledge.since_words(Skills.entry(Skills.CLAIMED, 2, 9, "claim"), data), "")
	var sim := _sim()
	var adventurer := _signed(sim)
	var view := sim.adventurer_view(adventurer)
	assert_eq(str(_skill_row(view, "Tactics")["since"]), "day 1, the bout")
	assert_eq(str(_skill_row(view, "Perception")["since"]), "", "claimed")


func test_what_the_stones_read_and_a_trial_under_way_are_saved() -> void:
	var sim := _sim()
	_signed(sim)
	assert_true(sim.send_to_room("x", "testing", "trial", "perception")["ok"])
	var loaded := Simulation.from_save(sim.data, bytes_to_var(var_to_bytes(sim.snapshot())))
	var back := loaded.find_adventurer("x")
	assert_eq(back.attribute_knowledge, sim.find_adventurer("x").attribute_knowledge)
	assert_eq(back.trial, sim.find_adventurer("x").trial)
	H.end_days(loaded, 1)
	assert_eq(Skills.state_of(back, "perception"), Skills.PROVEN, "the trial ends after a load")


func test_a_save_with_the_switch_off_holds_nothing_new() -> void:
	var sim := _sim(OFF)
	_signed(sim)
	for row: Variant in sim.snapshot()["adventurers"]:
		assert_false((row as Dictionary).has("attribute_knowledge"))
		assert_false((row as Dictionary).has("trial"))


func test_a_bad_stone_or_trial_room_or_odd_reading_is_named() -> void:
	var data := H.content_data()
	data.appraisal_stones = {"appraisal_stones": [{"id": "a", "name": "A", "text": "A.", "reads": ["luck"], "cost": -1, "rank_needed": 9}]}
	data.trials = {"bout": {"tag": "juggling", "room": "yard"}, "rooms": {"beasts": "cellar"}}
	data.adventurers.append({"id": "odd", "odd_reading": {"attributes": ["charisma"], "text": "Reads 7."}})
	var problems := " ".join(PackedStringArray(SheetKnowledge.validate(data)))
	for words: String in ["unknown attribute: luck", "costs less than nothing", "rank that career.ranks does not have",
			"one stone held at sign-up, not 0", "bout should name a known tag", "no room to try heavy_combat",
			"beasts in cellar", "has a number in its words"]:
		assert_string_contains(problems, words)
