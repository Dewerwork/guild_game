extends GutTest
## Training in the yard (R5; TRN-1 to TRN-7, INF-15, R5-1, R5-2): a week
## with days enough in the yard trains a focus once, faster with Jory; gains
## stop at 20 and 3 and never touch experience; a class focus held six
## weeks retrains; the desk pays Jory for a focus the clerk set, and others
## pay their own coin or decline; overwork strains; sparring moves feelings
## and can start a mentorship; the yard log tells the truth; and a month of
## it replays exactly.

const H := preload("res://tests/helpers.gd")

## Training on, everyone follows a request, and a three-month campaign.
const ON := {"training.enabled": true, "requests.follow_base": 100, "calendar.months_in_campaign": 3}


func _sim(sheets: Array, overrides: Dictionary = {}, classes: Array = [], ranks: Array = []) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	var list: Array = []
	for i: int in range(sheets.size()):
		var full := {"attributes": {"strength": 12, "dexterity": 12, "constitution": 12, "intelligence": 12, "wisdom": 12,
			"charisma": 12}}
		for key: String in sheets[i]:
			if key == "attributes":
				(full["attributes"] as Dictionary).merge(sheets[i]["attributes"], true)
			else:
				full[key] = sheets[i][key]
		list.append(H.adventurer("a%d" % (i + 1), classes[i] if i < classes.size() else "Fighter",
			ranks[i] if i < ranks.size() else "D", full))
	return H.with_reactions(H.quiet_sim({}, list, all))


## Ends days until the end of the current week has been played.
func _to_week_end(sim: Simulation) -> void:
	var week := sim.calendar.week()
	while sim.calendar.week() == week and not sim.campaign_over:
		sim.end_day()


func _train(sim: Simulation, id: String, focus: String) -> Dictionary:
	var out := sim.send_to_room(id, "yard", "train", focus)
	assert_true(out["ok"], str(out))
	return out


func _sure(attribute_name: String, score: int = 12) -> Dictionary:
	return {"attributes": {attribute_name: {"score": score, "growth": 200}}}


func test_a_week_in_the_yard_trains_the_focus_once() -> void:
	var sim := _sim([_sure("dexterity")])
	var adventurer := sim.find_adventurer("a1")
	_train(sim, "a1", "attribute:dexterity")
	assert_eq(sim.room_of(adventurer), "yard", "to the yard today")
	_to_week_end(sim)
	assert_eq(int(adventurer.attributes["dexterity"]), 13, "once in the week, however many days")
	assert_eq(adventurer.yard_days, 0, "counted afresh each week")
	var events := sim.events.events.filter(func(event: Dictionary) -> bool: return event["type"] == "trained_week")
	assert_eq(events.size(), 1)
	assert_eq(str(events[0]["facts"]["instructor"]), "jory_brask")
	assert_eq(str(events[0]["people"]["a1"]), "trained")


func test_the_focus_puts_them_in_the_yard_on_enough_days() -> void:
	var sim := _sim([{}], {"rooms.daily_places": false})
	var adventurer := sim.find_adventurer("a1")
	_train(sim, "a1", "attribute:strength")
	var places: Array[String] = []
	for i: int in range(6):
		sim.end_day()
		places.append(sim.room_of(adventurer))
	assert_eq(places.count("yard"), 2, "three days in all with the first, then back to their own choice: %s" % str(places))
	var off := _sim([{}], {"training.enabled": false})
	assert_false(off.send_to_room("a1", "yard", "train", "attribute:strength")["ok"], "behind training.enabled (G5)")


func test_jory_doubles_the_chance_of_an_attribute_gain() -> void:
	var sim := _sim([{"attributes": {"dexterity": {"score": 12, "growth": 40}}}])
	var adventurer := sim.find_adventurer("a1")
	adventurer.training_focus = {"focus": "attribute:dexterity", "until_week": 9, "by": "clerk"}
	var taught := sim._train_one(adventurer, 1)
	assert_eq(int(taught["chance"]), 20, "growth 40 times attribute_factor_instructed 0.5")
	assert_eq(str(taught["instructor"]), "jory_brask")
	adventurer.training_focus = {"focus": "attribute:dexterity", "until_week": 9, "by": "self"}
	adventurer.coin = 0
	var alone := sim._train_one(adventurer, 2)
	assert_eq(int(alone["chance"]), 10, "times attribute_factor 0.25 alone")
	assert_eq(str(alone["instructor"]), "")


func test_left_alone_they_train_what_they_enjoy() -> void:
	var sim := _sim([{"attributes": {"constitution": 16}, "field_skills": {}}], {"training.enjoy_skill_percent": 0})
	var adventurer := sim.find_adventurer("a1")
	adventurer.yard_days = 3
	adventurer.coin = 0
	_to_week_end(sim)
	var event: Dictionary = sim.events.events.filter(func(row: Dictionary) -> bool: return row["type"] == "trained_week")[0]
	assert_eq(str(event["facts"]["focus"]), "constitution", "their best attribute (TRN-2)")
	assert_string_contains(str(_yard(sim, adventurer.id)[0]["line"]), "Worked alone", "nobody paid for Jory")


func test_gains_stop_at_twenty_and_three_and_never_touch_experience() -> void:
	var sim := _sim([_sure("strength", 20), {"field_skills": {"athletics": 3}}, {"field_skills": {"athletics": 1}}],
		{"calendar.months_in_campaign": 1})
	_train(sim, "a1", "attribute:strength")
	_train(sim, "a2", "field:athletics")
	_train(sim, "a3", "field:athletics")
	var xp := sim.find_adventurer("a1").xp
	var rank := sim.find_adventurer("a1").true_rank
	_to_week_end(sim)
	assert_eq(int(sim.find_adventurer("a1").attributes["strength"]), 20)
	assert_string_contains(str(_yard(sim, "a1")[0]["line"]), "as good as it gets")
	assert_eq(FieldSkills.rating(sim.find_adventurer("a2"), "athletics"), 3)
	assert_eq(sim.find_adventurer("a1").xp, xp, "no experience (R5-2)")
	assert_eq(sim.find_adventurer("a1").true_rank, rank)
	# Athletics at 1: two points a week and Jory's 3 with a fighter make 5,
	# and 10 make a rating.
	var a3 := sim.find_adventurer("a3")
	assert_eq(int(a3.training_progress["field:athletics"]), 5)
	assert_string_contains(str(_yard(sim, a3.id)[0]["line"]), "coming on at athletics")
	_train(sim, "a3", "field:athletics")
	_to_week_end(sim)
	assert_eq(FieldSkills.rating(a3, "athletics"), 2, "a rating up after two weeks")
	assert_string_contains(str(_yard(sim, a3.id)[0]["line"]), "got athletics now")


func test_a_tag_skill_trains_toward_its_next_rating() -> void:
	var sim := _sim([{"skills": {"beasts": 2}}], {"training.skill_points_to_rise": 5})
	var adventurer := sim.find_adventurer("a1")
	_train(sim, "a1", "skill:beasts")
	_to_week_end(sim)
	assert_eq(adventurer.skill("beasts"), 3)


func test_six_weeks_retraining_makes_the_class_on_file_their_best() -> void:
	var sim := _sim([{"class_best": "Druid"}], {}, ["Barbarian"])
	var adventurer := sim.find_adventurer("a1")
	assert_true(adventurer.is_misfiled())
	assert_false(sim.send_to_room("a1", "yard", "train", "class:Druid")["ok"], "toward the class on file only")
	for week: int in range(6):
		if adventurer.training_focus.is_empty():
			_train(sim, "a1", "class:Barbarian")
		_to_week_end(sim)
		if week < 5:
			assert_true(adventurer.is_misfiled(), "still misfiled after %d weeks" % (week + 1))
	assert_false(adventurer.is_misfiled(), "a Barbarian now (R5-1)")
	assert_eq(adventurer.class_best, "Barbarian")
	assert_string_contains(str(_yard(sim, adventurer.id)[0]["line"]), "The file's right at last")
	assert_string_contains(str(_yard(sim, adventurer.id)[1]["line"]), "Week 5 of 6")


func test_who_pays_for_jory() -> void:
	var sim := _sim([{"temperament": {"ambition": 70}}, {"temperament": {"ambition": 70}}, {"temperament": {"ambition": 20}}])
	_train(sim, "a1", "attribute:strength")
	for id: String in ["a2", "a3"]:
		var adventurer := sim.find_adventurer(id)
		adventurer.coin = 30
		adventurer.yard_days = 3
	var budget := sim.money.desk_budget
	_to_week_end(sim)
	assert_eq(budget - sim.money.desk_budget, 10, "the desk, for the focus it set")
	assert_eq(sim.find_adventurer("a2").coin, 20, "their own coin, for their own")
	assert_eq(sim.find_adventurer("a3").coin, 30, "or they decline")
	assert_string_contains(str(_yard(sim, "a3")[0]["line"]), "Worked alone")
	assert_false(str(_yard(sim, "a2")[0]["line"]).contains("Worked alone"))


func test_training_worn_out_risks_a_strain() -> void:
	var sim := _sim([_sure("strength")], {"training.strain_percent": 100})
	var adventurer := sim.find_adventurer("a1")
	_train(sim, "a1", "attribute:strength")
	while sim.calendar.day_of_week() < sim.calendar.days_per_week:
		sim.end_day()
	adventurer.fatigue = 95
	sim.end_day()
	assert_eq(int(adventurer.attributes["strength"]), 12, "worn out at the week's end: no gain")
	var strained := adventurer.conditions.filter(func(cond: Dictionary) -> bool: return str(cond["source"]).begins_with("training:"))
	assert_eq(strained.size(), 1)
	assert_true(sim.knowledge.knows_condition(strained[0]), "Jory saw it")
	assert_true(Simulation.STRAINS.has(str(strained[0]["id"])))
	assert_string_contains(str(_yard(sim, adventurer.id)[0]["line"]), "pulled something")
	var rested := _sim([_sure("strength")], {"training.strain_percent": 100})
	_train(rested, "a1", "attribute:strength")
	_to_week_end(rested)
	assert_eq(int(rested.find_adventurer("a1").attributes["strength"]), 13, "rested, no strain")


func test_each_yard_day_tires_them() -> void:
	var sim := _sim([{}], {"fatigue.recover_per_day": 0})
	_train(sim, "a1", "attribute:strength")
	sim.end_day()
	assert_eq(sim.find_adventurer("a1").fatigue, 5, "fatigue.per_training_day")


func test_sparring_moves_feelings_and_can_start_a_mentorship() -> void:
	var sim := _sim([{"talents": ["mentor"]}, {}], {}, ["Paladin", "Fighter"], ["B", "D"])
	var elder := sim.find_adventurer("a1")
	var younger := sim.find_adventurer("a2")
	sim._ensure_relations(elder)
	var respect := int(younger.relations["a1"]["respect"])
	var out := _train(sim, "a1", "attribute:strength|a2")
	assert_eq(str(out["partner"]), "a2")
	assert_eq(sim.room_of(younger), "yard", "the partner comes too")
	for week: int in range(4):
		if elder.training_focus.is_empty():
			_train(sim, "a1", "attribute:strength|a2")
		_to_week_end(sim)
	assert_gt(int(younger.relations["a1"]["respect"]), respect, "respect up")
	assert_eq(int(sim.spar_weeks[Chemistry.pair_key("a1", "a2")]), 4)
	assert_eq(sim.relations.kind_of("a1", "a2"), "mentor", "a mentorship, from weeks together (TRN-6)")
	var changed := sim.events.events.filter(func(event: Dictionary) -> bool:
		return event["type"] == "relation_changed" and str(event["facts"]["to"]) == "mentor")
	assert_eq(changed.size(), 1, "written as relation_changed")
	assert_string_contains(str(_yard(sim, elder.id)[0]["line"]), "Spars with Adventurer")
	var sparred := sim.events.events.filter(func(event: Dictionary) -> bool:
		return event["type"] == "trained_week" and (event["people"] as Dictionary).get("a2", "") == "sparred")
	assert_false(sparred.is_empty(), "the partner sparred")


func test_sparring_cuts_both_ways() -> void:
	var sim := _sim([{"temperament": {"honesty": 95, "discipline": 95, "sociability": 5, "ambition": 5}},
		{"temperament": {"honesty": 5, "discipline": 5, "sociability": 95, "ambition": 95}}])
	var a := sim.find_adventurer("a1")
	sim._ensure_relations(a)
	var liking := int(a.relations["a2"]["liking"])
	_train(sim, "a1", "attribute:strength|a2")
	_to_week_end(sim)
	assert_lt(int(a.relations["a2"]["liking"]), liking, "an ill-suited pair like each other less")


func test_the_yard_log_tells_the_truth() -> void:
	var sim := _sim([_sure("dexterity"), {"attributes": {"strength": {"score": 12, "growth": 0}}}])
	_train(sim, "a1", "attribute:dexterity")
	_train(sim, "a2", "attribute:strength")
	_to_week_end(sim)
	var up := sim.find_adventurer("a1")
	assert_eq(int(up.attributes["dexterity"]), 13)
	assert_eq(str(_yard(sim, up.id)[0]["line"]), "Adventurer's hands are quicker. Won't thank me for saying it.")
	assert_string_contains(str(_yard(sim, "a2")[0]["line"]), "Nothing to show for it yet")
	var board: Dictionary = sim.view()["training"]
	assert_eq(board["log"].size(), 2, "a line per trainee on the board")
	assert_eq(int(board["week"]), 1)
	var file := sim.adventurer_view(up)
	assert_eq(str(file["yard_log"][0]["line"]), str(_yard(sim, up.id)[0]["line"]), "copied to the file")
	var lines := sim.knowledge.entries.map(func(entry: Dictionary) -> String: return str(entry["words"]))
	assert_true(lines.any(func(line: String) -> bool: return line.begins_with("Adventurer a1 trained in the yard.")),
		"the clerk knows, through the yard log")


func test_a_month_of_training_replays_exactly() -> void:
	var sim := _sim([{}, {}, {"talents": ["mentor"]}], {"rooms.daily_places": true}, ["Fighter", "Wizard", "Paladin"])
	_train(sim, "a1", "attribute:dexterity|a2")
	_train(sim, "a3", "field:athletics")
	H.end_days(sim, 8)
	_train(sim, "a3", "class:Paladin")
	H.end_days(sim, 14)
	var replay := _sim([{}, {}, {"talents": ["mentor"]}], {"rooms.daily_places": true}, ["Fighter", "Wizard", "Paladin"])
	for action: Dictionary in sim.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(sim.snapshot()))
	assert_false(JournalLookups.yard_lines(sim).is_empty())


func test_the_options_offer_retraining_once_the_font_has_shown_another_class() -> void:
	var sim := _sim([{"class_best": "Druid"}, {}], {}, ["Barbarian", "Fighter"])
	var unread := sim.training_options("a1").map(func(row: Dictionary) -> String: return str(row["focus"]))
	assert_false(unread.any(func(focus: String) -> bool: return focus.begins_with("class:")), "nothing has told the clerk")
	sim.find_adventurer("a1").font_found = {"source": "", "class": "Druid"}
	var misfiled := sim.training_options("a1").map(func(row: Dictionary) -> String: return str(row["focus"]))
	assert_true(misfiled.has("class:Barbarian"))
	assert_true(misfiled.has("attribute:dexterity"))
	assert_true(misfiled.has("field:athletics"))
	var filed := sim.training_options("a2").map(func(row: Dictionary) -> String: return str(row["focus"]))
	assert_false(filed.any(func(focus: String) -> bool: return focus.begins_with("class:")))


## Someone's yard log, newest first, as their file shows it.
func _yard(sim: Simulation, adventurer_id: String) -> Array:
	return sim.file_view(adventurer_id)["yard_log"]
