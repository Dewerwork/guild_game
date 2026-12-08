extends GutTest
## The Magic Room's readings (R7; MAG-1 to MAG-3, MAG-6): consent and
## refusal; the Font names a source and a class, and finds a spark; the
## Circle reads arcane work, reserve and control, cast by cast, and Mirabel
## stops it when the chalk warms; the Lantern catches what it should at her
## skill; her four rules, each with its reason or margin; and caster
## training in the room, slower and under Mirabel.

const H := preload("res://tests/helpers.gd")

## Magic on, everyone follows a request, no accidents unless asked for.
const ON := {"magic.enabled": true, "training.enabled": true, "requests.follow_base": 100, "wards.accident_percent": 0,
	"calendar.months_in_campaign": 3}


func _cast_sim(ids: Array, overrides: Dictionary = {}) -> Simulation:
	var cast: Array = []
	for sheet: Dictionary in GameData.read_cast("res://data/cast"):
		if ids.has(str(sheet["id"])):
			var copy := sheet.duplicate(true)
			copy["arrives_day"] = 0
			cast.append(copy)
	var all := ON.duplicate()
	all.merge(overrides, true)
	return H.with_reactions(H.quiet_sim({}, cast, all))


func _sim(sheets: Array, classes: Array, overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	var list: Array = []
	for i: int in range(sheets.size()):
		list.append(H.adventurer("a%d" % (i + 1), classes[i], "D", sheets[i]))
	return H.quiet_sim({}, list, all)


## Takes a reading through to its end with Mirabel's own pace. Returns the run.
func _read(sim: Simulation, id: String, which: String) -> TestRun:
	var out := sim.send_to_room(id, "magic", "reading", which)
	assert_true(out["ok"], str(out))
	var run := sim.find_run(int(out["run"]["id"]))
	var guard := 0
	while run.is_open() and guard < 12:
		sim.test_move(run.id, "hold")
		guard += 1
	return run


func _has(lines: Array, text: String) -> bool:
	return lines.any(func(line: Variant) -> bool: return str(line).contains(text))


func test_the_font_tells_you_isaura_is_a_sorcerer_in_mirabels_margin() -> void:
	var sim := _cast_sim(["isaura_vell"])
	var run := _read(sim, "isaura_vell", "font")
	assert_true(_has(run.report["lines"], "The water answers to blood."))
	assert_true(_has(run.report["lines"], "A Sorcerer by the water, whatever the file says."))
	assert_true(_has(run.report["lines"], "Margin: untutored blood-casting."), "her cruel margin (untutored_blood)")
	assert_eq(str(sim.adventurer_view(sim.find_adventurer("isaura_vell"))["font"]["class"]), "Sorcerer", "on file now")


func test_the_font_finds_a_spark_in_someone_who_never_cast() -> void:
	var sim := _cast_sim(["bram_oxley"])
	var run := _read(sim, "bram_oxley", "font")
	assert_true(_has(run.report["lines"], "a spark in them nobody has fanned: nature"))
	var plain := _sim([{}], ["Fighter"])
	assert_true(_has(_read(plain, "a1", "font").report["lines"], "The water lay still."))


func test_the_font_and_the_lantern_need_consent() -> void:
	var sim := _cast_sim(["nessa_pryce"])
	var out := sim.send_to_room("nessa_pryce", "magic", "reading", "font")
	assert_false(out["ok"])
	assert_eq(str(out["line"]), "No. Not the basin. Whatever's in me isn't for her to look at.", "in her own words (MAG-3)")
	var refused := sim.events.events.filter(func(event: Dictionary) -> bool: return event["type"] == "refused_room")
	assert_eq(str(refused[0]["facts"]["purpose"]), "reading", "filed as an answer")
	sim.find_adventurer("nessa_pryce").trust = 80
	assert_true(sim.send_to_room("nessa_pryce", "magic", "reading", "font")["ok"], "with trust enough she sits for it")
	# Someone hiding something, who trusts you little, will not sit for the Lantern.
	var wary := _sim([{"trust": 10}], ["Fighter"])
	var hidden := wary.find_adventurer("a1").add_condition(wary.data.condition_def("curse"), "body", 0, "own")
	sim.knowledge.unfile_condition(hidden)
	hidden["hidden"] = true
	hidden["aware"] = true
	assert_false(wary.send_to_room("a1", "magic", "reading", "lantern")["ok"])
	assert_true(wary.send_to_room("a1", "magic", "reading", "circle")["ok"], "the Circle needs no consent")


func test_the_circle_reads_cast_by_cast_and_mirabel_stops_at_the_warm_chalk() -> void:
	var sim := _cast_sim(["linna_kesh"])
	var out := sim.send_to_room("linna_kesh", "magic", "reading", "circle")
	var run := sim.find_run(int(out["run"]["id"]))
	sim.test_move(run.id, "hold")
	var warm := int(sim._circle_scores(sim.find_adventurer("linna_kesh"))["warm"])
	while run.is_open():
		sim.test_move(run.id, "hold")
	assert_eq(run.step, warm, "she stops the moment the chalk warms")
	assert_eq(run.called_by, "mirabel_lune")
	for heading: String in ["Arcane work:", "Reserve:", "Control:"]:
		assert_true(_has(run.report["lines"], heading), heading)
	var short := _cast_sim(["linna_kesh"])
	var cut := short.find_run(int(short.send_to_room("linna_kesh", "magic", "reading", "circle")["run"]["id"]))
	short.test_move(cut.id, "hold")
	short.test_move(cut.id, "call")
	assert_true(_has(cut.report["lines"], "Stopped before I could see it all."))
	assert_false(_has(cut.report["lines"], "Control:"))


func test_with_the_wards_lapsed_she_stops_too_late() -> void:
	var sim := _cast_sim(["linna_kesh"])
	var linna := sim.find_adventurer("linna_kesh")
	var warm := int(sim._circle_scores(linna)["warm"])
	sim.ward_state = "lapsed"
	assert_eq(int(sim._circle_scores(linna)["warm"]), warm + 1)


func test_the_lantern_catches_grave_cold_and_curses() -> void:
	var sim := _sim([{}], ["Fighter"])
	var adventurer := sim.find_adventurer("a1")
	for id: String in ["grave_cold", "curse"]:
		var cond := adventurer.add_condition(sim.data.condition_def(id), "body", 0, "quest:1")
		sim.knowledge.unfile_condition(cond)
		cond["hidden"] = false
		cond["aware"] = false
	var run := _read(sim, "a1", "lantern")
	assert_true(_has(run.report["lines"], "grave-cold"), str(run.report["lines"]))
	assert_true(_has(run.report["lines"], "curse"))
	assert_true(adventurer.conditions.all(func(cond: Dictionary) -> bool: return sim.knowledge.knows_condition(cond)), "known now")
	var found := sim.events.events.filter(func(event: Dictionary) -> bool: return event["type"] == "condition_found")
	assert_eq(found.size(), 2)
	assert_eq(str(found[0]["facts"]["where"]), "lantern")
	var lines := sim.knowledge.entries.map(func(entry: Dictionary) -> String: return str(entry["words"]))
	assert_true(lines.has("The Lantern showed grave-cold on Adventurer a1."), str(lines))


func test_the_lantern_finds_grave_cold_on_someone_back_from_the_barrows() -> void:
	# The plan's done-when: back from undead work, grave-cold on them that
	# nobody knows of, and the signs of where they have been (R7-1).
	var sim := _sim([{}], ["Fighter"])
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	(sim.quests["q1"] as Quest).hidden_hazards.assign(["undead"])
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	sim.debrief(party_id)
	H.end_days(sim, 1)
	var adventurer := sim.find_adventurer("a1")
	var cold := adventurer.add_condition(sim.data.condition_def("grave_cold"), "body", sim.calendar.day, "quest:q1")
	assert_false(sim.knowledge.knows_condition(cold), "nobody knows")
	var run := _read(sim, "a1", "lantern")
	assert_true(_has(run.report["lines"], "grave-cold"), str(run.report["lines"]))
	assert_true(_has(run.report["lines"], "the cold of the barrows is still on them"), "R7-1")
	assert_true(sim.knowledge.knows_condition(cold))


func test_a_bargain_mark_is_a_danger_and_every_warlock_reading_borrowed() -> void:
	# Her skill at bargain-marks is 2: three times in four. Here, always.
	var sim := _cast_sim(["nessa_pryce"], {"magic.lantern_by_skill": [100, 100, 100, 100]})
	var run := _read(sim, "nessa_pryce", "lantern")
	assert_true(_has(run.report["lines"], "Danger: a bargain-mark."), "written as a danger (borrowed_power)")
	assert_true(_has(run.report["lines"], "Margin: borrowed; unreliable."))
	sim.end_day()
	var circle := _read(sim, "nessa_pryce", "circle")
	assert_true(_has(circle.report["lines"], "Margin: borrowed; unreliable."), "on every reading of a warlock")
	assert_true(_has(circle.report["lines"], "Borrowed power. Control read a band low."))


func test_the_scrying_mirror_raises_her_skill_at_bargain_marks() -> void:
	var sim := _cast_sim(["nessa_pryce"])
	var marks := {"id": "lantern_bargain_marks", "attribute": ""}
	assert_eq(sim._test_skill("mirabel_lune", marks), 2)
	sim.money.desk_budget = 500
	assert_true(sim.buy_fixture("scrying_mirror")["ok"])
	assert_eq(sim._test_skill("mirabel_lune", marks), 3, "RM-7")
	assert_eq(sim._test_skill("mirabel_lune", {"id": "lantern", "attribute": ""}), 3)


func test_mirabels_rules_move_the_circle_with_their_reasons() -> void:
	var sim := _sim([{"collegium": true}, {}, {}], ["Wizard", "Warlock", "Druid"])
	var mirabel: Staff = sim.staff["mirabel_lune"]
	var collegium := Bias.circle_shift(mirabel, sim.find_adventurer("a1"))
	assert_eq(int(collegium["reserve"]), 1)
	assert_true((collegium["reasons"] as Array).has("Collegium-taught. Reserve read a band high."))
	var warlock := Bias.circle_shift(mirabel, sim.find_adventurer("a2"))
	assert_eq(int(warlock["control"]), -1)
	assert_eq(Bias.reading_margins(mirabel, sim.find_adventurer("a3"), false), ["folk working; sound enough."] as Array[String],
		"folk_working changes no reading")
	assert_eq(int(Bias.circle_shift(mirabel, sim.find_adventurer("a3"))["control"]), 0)
	for rule: String in ["borrowed_power", "untutored_blood", "collegium", "folk_working"]:
		assert_true(Bias.has(mirabel, rule), rule)


func test_readings_are_booked_and_paid_and_written_up() -> void:
	var off := _sim([{}], ["Wizard"], {"magic.enabled": false})
	assert_false(off.send_to_room("a1", "magic", "reading", "font")["ok"], "behind magic.enabled (G5)")
	var sim := _sim([{}], ["Wizard"])
	assert_false(sim.send_to_room("a1", "yard", "reading", "font")["ok"])
	assert_false(sim.send_to_room("a1", "magic", "reading", "palm")["ok"])
	var budget := sim.money.desk_budget
	var run := _read(sim, "a1", "font")
	assert_eq(budget - sim.money.desk_budget, 25, "money.font_cost")
	var events := sim.events.events.filter(func(event: Dictionary) -> bool: return event["type"] == "reading_taken")
	assert_eq(events[0]["people"], {"a1": "read", "clerk": "ordered_reading"})
	assert_eq(int(events[0]["size"]), 2)
	sim.end_day()
	assert_true(sim.take_notices().any(func(notice: Dictionary) -> bool: return notice["type"] == "test_report"),
		"her report on the desk the next morning")
	assert_eq(sim.find_adventurer("a1").reports[0]["kind"], "reading")
	assert_false(run.is_open())


func test_caster_training_is_slower_and_under_mirabel() -> void:
	var sim := _sim([{"attributes": {"intelligence": {"score": 12, "growth": 100}}}, {}], ["Wizard", "Fighter"])
	assert_false(sim.send_to_room("a2", "magic", "train", "attribute:strength")["ok"], "casters only")
	assert_true(sim.send_to_room("a1", "magic", "train", "attribute:intelligence")["ok"])
	var adventurer := sim.find_adventurer("a1")
	assert_eq(sim.room_of(adventurer), "magic")
	var week := sim._train_one(adventurer, 1)
	assert_eq(str(week["instructor"]), "mirabel_lune")
	assert_eq(int(week["skill"]), 3, "wizards at training_wizards")
	assert_eq(int(week["chance"]), 30, "growth 100, times 0.5 with her, times training.magic_factor 0.6")


func test_mirabel_trains_a_warlock_only_when_the_clerk_asks() -> void:
	var sim := _sim([{}], ["Warlock"])
	var mirabel: Staff = sim.staff["mirabel_lune"]
	var trust := mirabel.trust
	var warlock := sim.find_adventurer("a1")
	warlock.training_focus = {"focus": "attribute:charisma", "until_week": 3, "by": "self", "room": "magic"}
	assert_eq(str(sim._instructor_for(warlock, false, "magic")["id"]), "", "not on their own")
	assert_true(sim.send_to_room("a1", "magic", "train", "attribute:charisma")["ok"])
	assert_lt(mirabel.trust, trust, "she minds the request")
	assert_eq(int(sim._instructor_for(warlock, true, "magic")["skill"]), 1, "and then at skill 1")


func test_wardwork_lifts_a_curse_found_at_the_lantern() -> void:
	var sim := _sim([{}], ["Fighter"])
	var adventurer := sim.find_adventurer("a1")
	var cond := adventurer.add_condition(sim.data.condition_def("curse"), "body", 0, "quest:1")
	sim.knowledge.unfile_condition(cond)
	cond["hidden"] = false
	cond["aware"] = false
	_read(sim, "a1", "lantern")
	sim.end_day()
	var mirabel: Staff = sim.staff["mirabel_lune"]
	var morale := mirabel.morale
	var out := sim.treat("a1", int(cond["uid"]), "wardwork")
	assert_true(out["ok"], str(out))
	assert_gt(mirabel.morale, morale, "a curse she found, lifted in time")
