extends GutTest
## The tutorial week's rails (onboarding brief 6.4): on days 1 to 7 nobody
## dies, wherever a death is decided; the week's own jobs are safe; a short
## first week is covered. On day 8 the rails are gone.

const O := preload("res://tests/onboarding_helpers.gd")
const H := preload("res://tests/helpers.gd")

## Tiers that kill, by what they do.
const DEADLY: Array[String] = ["some_die", "all_die"]


## Sends the first person at home on the slip above their rank, on the worst
## roll there is. Returns the party.
func _send_on_the_worst_roll(sim: Simulation, quest_id: String) -> Party:
	var member_id := ""
	for row: Dictionary in sim.view()["hall"]:
		if row["available"]:
			member_id = str(row["id"])
			break
	var fit := int(sim.debug_fit_preview(quest_id, [member_id])["fit"])
	var natural := Outcome.tier_for_margin(Outcome.margin(fit, sim.tuning.get_int("roll.max")), sim.tuning)
	assert_true(DEADLY.has(str(natural["harm"])) or not bool(natural["returns"]) or int(natural["death_chance_percent"]) > 0,
		"the roll alone would be deadly (%s)" % natural["id"])
	sim.forced_rolls.append(sim.tuning.get_int("roll.max"))
	sim.offers.clear()
	var before := sim.parties.size()
	var sent := sim.dispatch(quest_id, [member_id])
	if not sent["ok"]:
		# They said no to the offer: the test sends them all the same.
		sim.offer(quest_id, [member_id])
		sim.forced_rolls.clear()
		sim.forced_rolls.append(sim.tuning.get_int("roll.max"))
		sent = sim.dispatch(quest_id, [member_id])
	if sim.parties.size() == before:
		return null
	return sim.parties.back()


## A hard ordinary job on the board, for someone at home to be sent on.
func _hard_slip(sim: Simulation) -> String:
	return str(O.ob(sim).start()["slip_w"])


func test_nobody_can_die_on_days_one_to_seven_and_then_they_can() -> void:
	var sim := O.tutorial()
	var ob := O.ob(sim)
	for day: int in range(1, 8):
		assert_eq(sim.calendar.day, day)
		assert_true(ob.no_deaths(), "day %d" % day)
		sim.end_day()
	assert_eq(sim.calendar.day, 8)
	assert_false(ob.active)
	assert_false(ob.no_deaths())
	assert_eq(O.dead(sim), 0, "an idle week kills nobody")


func test_the_worst_roll_on_a_job_kills_nobody_in_the_week() -> void:
	var sim := O.tutorial()
	var party := _send_on_the_worst_roll(sim, _hard_slip(sim))
	if party == null:
		pending("nobody at home would go on the hard slip")
		return
	assert_true(party.returns, "they come home")
	assert_does_not_have(party.fates.values(), Outcome.FATE_DEAD)
	assert_eq(O.dead(sim), 0)
	for member_id: String in party.member_ids:
		assert_true(sim.find_adventurer(member_id).alive)


func test_every_tier_is_survivable_in_the_week_and_untouched_after() -> void:
	var sim := O.tutorial()
	var ob := O.ob(sim)
	var ordinary: Quest = sim.quests[_hard_slip(sim)]
	for tier: Dictionary in sim.tuning.tiers():
		var got := ob.tier_for(ordinary, tier, 0)
		assert_true(got["returns"], "%s comes home" % tier["id"])
		assert_eq(got["id"], tier["id"], "an ordinary job keeps its tier")
	var fates := {"x": Outcome.FATE_DEAD, "y": Outcome.FATE_HURT, "z": Outcome.FATE_NONE}
	ob.soften(fates)
	assert_eq(fates, {"x": Outcome.FATE_BADLY_HURT, "y": Outcome.FATE_HURT, "z": Outcome.FATE_NONE})
	H.end_days(sim, 7)
	for tier: Dictionary in sim.tuning.tiers():
		assert_eq(ob.tier_for(ordinary, tier, 0), tier, "day 8: %s as rolled" % tier["id"])
	fates = {"x": Outcome.FATE_DEAD}
	ob.soften(fates)
	assert_eq(fates["x"], Outcome.FATE_DEAD, "day 8: a death is a death")


func test_the_weeks_own_jobs_never_go_below_a_retreat() -> void:
	var sim := O.tutorial()
	var ob := O.ob(sim)
	var tiers := sim.tuning.tiers()
	var ids: Array = tiers.map(func(tier: Dictionary) -> String: return str(tier["id"]))
	var worst := ids.find(str(sim.tuning.value("onboarding.curated_worst_tier")))
	var safe := ids.find(str(sim.tuning.value("onboarding.curated_safe_tier")))
	var fair := sim.tuning.get_int("onboarding.curated_safe_fit")
	assert_eq(ids[worst], "retreat")
	var curated: Quest = sim.quests[str(ob.start()["pinned"][0])]
	assert_true(ob.is_gentle(curated))
	for i: int in range(tiers.size()):
		var poor := ob.tier_for(curated, tiers[i], fair - 1)
		assert_eq(ids.find(str(poor["id"])), mini(i, worst), "a poor match on %s" % ids[i])
		var matched := ob.tier_for(curated, tiers[i], fair)
		assert_eq(ids.find(str(matched["id"])), mini(i, safe), "a fair match on %s" % ids[i])
	# Nobody on one of them is more than lightly hurt.
	var fates := {"x": Outcome.FATE_DEAD, "y": Outcome.FATE_BADLY_HURT}
	ob.soften(fates, curated)
	assert_eq(fates, {"x": Outcome.FATE_HURT, "y": Outcome.FATE_HURT})
	# The guide's own parties keep the ends their records fix.
	var fixed: Quest = sim.quests[str(ob.start()["party_b"]["quest"])]
	assert_false(ob.is_gentle(fixed))
	for tier: Dictionary in tiers:
		assert_eq(ob.tier_for(fixed, tier, 0)["id"], str(ob.start()["party_b"]["tier"]))


func test_a_curated_job_sent_on_the_worst_roll_comes_home() -> void:
	var sim := O.tutorial()
	var quest_id := str(O.ob(sim).start()["pinned"][0])
	var party := _send_curated(sim, quest_id)
	assert_not_null(party)
	var ids: Array = sim.tuning.tiers().map(func(tier: Dictionary) -> String: return str(tier["id"]))
	assert_lte(ids.find(str(party.tier["id"])), ids.find("retreat"))
	assert_true(party.returns)
	assert_eq(party.pressed_on_by, "", "nobody presses on past a retreat")
	for fate: String in party.fates.values():
		assert_has([Outcome.FATE_NONE, Outcome.FATE_HURT], fate)


func _send_curated(sim: Simulation, quest_id: String) -> Party:
	for row: Dictionary in sim.view()["hall"]:
		if not row["available"]:
			continue
		sim.forced_rolls.clear()
		sim.forced_rolls.append(sim.tuning.get_int("roll.max"))
		var offered := sim.offer(quest_id, [str(row["id"])])
		if offered["ok"] and offered["all_agree"] and sim.dispatch(quest_id, [str(row["id"])])["ok"]:
			return sim.parties.back()
	return null


func test_a_grave_wound_left_untreated_kills_nobody_until_day_eight() -> void:
	var sim := O.tutorial(O.SEED, {"conditions.grave_untreated_death_percent": 100})
	var person: Adventurer = null
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.on_roster and adventurer.is_in_town():
			person = adventurer
			break
	var grave := {}
	for def: Dictionary in sim.data.conditions.values():
		if int(def.get("severity", 0)) >= 4 and def.get("untreated") is Dictionary:
			grave = def
			break
	assert_false(grave.is_empty(), "the content has a grave condition that can kill untreated")
	person.add_condition(grave, "body", 1, "test")
	H.end_days(sim, 6)
	assert_eq(sim.calendar.day, 7)
	assert_true(person.alive, "alive through the week, whatever the roll")
	H.end_days(sim, 3)
	assert_false(person.alive, "after it, the wound does what it does")


func test_an_exam_or_an_accident_in_the_magic_room_kills_nobody_in_the_week() -> void:
	var sim := O.tutorial(O.SEED, {"wards.lapsed_death_percent": 100})
	var person: Adventurer = null
	for row: Dictionary in sim.view()["hall"]:
		if row["available"]:
			person = sim.find_adventurer(str(row["id"]))
			break
	# An exam's worst harm is the one that kills (3): in the week it is a bad hurt.
	var booked := sim.order_exam(person.id, sim.data.rank_letter(1))
	assert_true(booked["ok"], str(booked.get("error", "")))
	var run := sim.find_run(int(booked["run"]["id"]))
	sim._exam_harm(run, person, 3, sim._exam_parts(run)[run.part])
	assert_eq(run.worst_harm, 2)
	assert_true(person.alive)
	# The wards lapsed and the worst drawn: a burn, not a death.
	sim.ward_state = "lapsed"
	var picker := RandomNumberGenerator.new()
	picker.seed = 1
	var accident := sim._magic_accident(person, picker, 100, "test")
	assert_false(accident.is_empty(), "there was an accident")
	assert_false(bool(accident.get("died", false)))
	assert_true(person.alive)
	# After the week the same exam harm stands as drawn.
	H.end_days(sim, 7)
	var later := TestRun.new()
	later.rng = RandomNumberGenerator.new()
	sim._exam_harm(later, person, 3, {})
	assert_eq(later.worst_harm, 3)
	picker.seed = 1
	sim.ward_state = "lapsed"
	assert_true(bool(sim._magic_accident(person, picker, 100, "test").get("died", false)), "day 8: the wards kill")


func test_a_short_first_week_is_covered_and_counts_as_met() -> void:
	var sim := O.tutorial()
	H.end_days(sim, 7)
	var ob := O.ob(sim)
	assert_eq(ob.covered_week, 1, "an idle week is short, and the guide covers it")
	var weeks: Array = Summary.month_figures(sim, 1)["weeks"]
	assert_true(weeks[0]["quota_met"])
	assert_true(weeks[0]["covered_by_guide"])
	assert_lt(int(weeks[0]["completed"]), int(weeks[0]["quota"]), "though the count itself is short")
	var told := sim.take_notices().filter(func(notice: Dictionary) -> bool: return notice["type"] == "guide_left")
	assert_eq(told.size(), 1)
	assert_true(told[0]["covered"], "her farewell says so")
	assert_eq(sim.warnings, 0)
	# The same idle week without her is a week missed.
	var plain := O.plain()
	H.end_days(plain, 7)
	assert_false(Summary.month_figures(plain, 1)["weeks"][0]["quota_met"])
	assert_false(Summary.month_figures(plain, 1)["weeks"][0].has("covered_by_guide"))


func test_a_week_that_met_its_quota_is_not_covered() -> void:
	var sim := O.tutorial()
	O.play_to(sim, 8)
	var ob := O.ob(sim)
	assert_eq(ob.covered_week, 0)
	var week: Dictionary = Summary.month_figures(sim, 1)["weeks"][0]
	assert_true(week["quota_met"])
	assert_false(week.has("covered_by_guide"))
	assert_gte(int(week["completed"]), int(week["quota"]))


## With layers on (quest resolution B43).
const LAYERS := {"resolution.layers": true, "roll.max_drops_tier": true}


func test_the_guides_parties_go_out_and_come_home_by_a_smooth_road() -> void:
	var sim := O.tutorial(O.SEED, LAYERS)
	var ob := O.ob(sim)
	var off := O.tutorial()
	assert_eq(ob.party_ids.size(), 2)
	for role: String in ["party_a", "party_b"]:
		var party := sim.find_party(int(ob.party_ids[role]))
		var scripted := off.find_party(int(O.ob(off).party_ids[role]))
		var quest: Quest = sim.quests[party.quest_id]
		if quest.distance_days <= 0:
			assert_eq(party.layers, [] as Array[Dictionary], "%s: a job in town has no road" % role)
			continue
		var names: Array = party.layers.map(func(layer: Dictionary) -> String: return str(layer["layer"]))
		assert_eq(names, ["travel", "main", "return"], role)
		for layer: Dictionary in [party.layers[0], party.layers[2]]:
			assert_eq(str(layer["tier"]["id"]), "smooth", "%s's %s" % [role, layer["layer"]])
		assert_true(party.reached_work)
		assert_false(party.road_id.is_empty())
		assert_eq(party.return_day, scripted.return_day, "%s keeps the scripted day" % role)


func test_nobody_dies_on_any_layer_in_the_week() -> void:
	var sim := O.tutorial(O.SEED, LAYERS)
	var slip := _hard_slip(sim)
	var party := _send_on_the_worst_roll(sim, slip)
	if party == null:
		pending("nobody at home would go on the hard slip")
		return
	assert_true(party.returns, "they come home")
	for layer: Dictionary in party.layers:
		assert_true(bool(layer["tier"]["returns"]), "%s: every layer brings them home" % layer["layer"])
		assert_does_not_have((layer["harm"] as Dictionary).values(), Outcome.FATE_DEAD, str(layer["layer"]))
	assert_does_not_have(party.fates.values(), Outcome.FATE_DEAD)
	for road: String in ["travel", "return"]:
		var worst := {}
		worst[road] = 300
		var again := O.tutorial(O.SEED, LAYERS)
		var member_id := ""
		for row: Dictionary in again.view()["hall"]:
			if row["available"]:
				member_id = str(row["id"])
				break
		H.force_layer_rolls(again, worst)
		again.offers.clear()
		var went := again.dispatch(slip, [member_id])
		if not went["ok"]:
			again.offer(slip, [member_id])
			went = again.dispatch(slip, [member_id])
		assert_true(bool(went["ok"]), str(went.get("error", "")))
		var sent := again.find_party(int(went.get("party_id", 0)))
		if sent == null:
			return
		assert_true(sent.returns, "the worst %s road brings them home in the week" % road)
		assert_does_not_have(sent.fates.values(), Outcome.FATE_DEAD, road)
