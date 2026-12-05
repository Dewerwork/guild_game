extends GutTest
## The tutorial week's start state (onboarding brief 6.1, 6.2): with the
## tutorial on, day 1 opens on the guide's desk as she left it; with it off,
## none of it is there.

const O := preload("res://tests/onboarding_helpers.gd")


func test_two_parties_are_out_with_the_right_people_days_and_ends() -> void:
	var sim := O.tutorial()
	var ob := O.ob(sim)
	var start := ob.start()
	var a := ob.party_of("party_a")
	var b := ob.party_of("party_b")
	assert_not_null(a)
	assert_not_null(b)
	assert_eq(a.member_ids.size(), 2)
	assert_eq(b.member_ids.size(), 2)
	for member_id: String in a.member_ids:
		assert_does_not_have(b.member_ids, member_id, "nobody is in both")
	assert_eq(a.quest_id, str(start["party_a"]["quest"]))
	assert_eq(b.quest_id, str(start["party_b"]["quest"]))
	assert_eq(a.state, Party.State.AWAY)
	assert_eq(b.state, Party.State.AWAY)
	assert_lt(a.depart_day, 1, "sent before day 1")
	assert_lt(b.depart_day, 1)
	assert_eq([a.expected_return_day, a.return_day], [2, 2])
	assert_eq([b.expected_return_day, b.return_day], [3, 5])
	assert_eq(str(a.tier["id"]), "clean_success")
	assert_eq(str(b.tier["id"]), "costly_success")
	assert_true(a.fates.values().all(func(fate: String) -> bool: return fate == Outcome.FATE_NONE), "Party A comes to no harm")
	assert_eq(b.fates.values().count(Outcome.FATE_HURT), 1, "one of Party B is hurt")
	assert_eq(b.fates.values().count(Outcome.FATE_NONE), 1, "and no worse")
	for member_id: String in a.member_ids + b.member_ids:
		var person := sim.find_adventurer(member_id)
		assert_eq(person.place, Adventurer.Place.AWAY)
		assert_true(person.alive)


func test_the_parties_are_picked_by_rule_from_the_starting_roster() -> void:
	var sim := O.tutorial()
	var ob := O.ob(sim)
	var roster: Array[Adventurer] = []
	for person: Adventurer in sim.adventurers:
		if person.on_roster:
			roster.append(person)
	assert_eq(roster.size(), 6, "the starting six")
	var least := ob.pick("two_least_experienced", roster)
	var a := ob.party_of("party_a")
	assert_eq(least.map(func(p: Adventurer) -> String: return p.id), Array(a.member_ids))
	var at_home: Array[String] = []
	for person: Adventurer in roster:
		if person.is_in_town():
			at_home.append(person.id)
	assert_eq(at_home.size(), 2, "two at home")
	# The same seed, the same people; and they are in the tracking book.
	var again := O.tutorial()
	assert_eq(O.ob(again).party_of("party_a").member_ids, a.member_ids)
	var tracked: Array = sim.view()["tracking"].map(func(row: Dictionary) -> int: return int(row["id"]))
	assert_has(tracked, a.id)
	assert_has(tracked, ob.party_of("party_b").id)


func test_the_board_the_counter_and_the_purse_are_as_she_left_them() -> void:
	var sim := O.tutorial()
	var ob := O.ob(sim)
	var start := ob.start()
	var pinned: Array = (start["pinned"] as Array).duplicate()
	pinned.append(start["slip_w"])
	assert_eq(Array(sim.board), pinned, "T1, T3 and W are pinned")
	for quest_id: String in pinned:
		assert_eq((sim.quests[quest_id] as Quest).status, Quest.Status.POSTED)
		assert_gt((sim.quests[quest_id] as Quest).player_rating, 0, "rated, as a posted slip is")
	# W is an ordinary quest, two ranks above the least experienced at home.
	assert_false(ob.is_curated(str(start["slip_w"])))
	var lowest := 99
	for person: Adventurer in sim.adventurers:
		if person.on_roster:
			lowest = mini(lowest, person.rank_on_file)
	assert_gte((sim.quests[str(start["slip_w"])] as Quest).player_rating, lowest + 2)
	# Day 1's client is at the counter, and nothing else came in.
	assert_eq(sim.intake.size(), 1)
	assert_true(ob.is_curated(sim.intake[0]))
	assert_eq(sim.money.purse, sim.tuning.get_int("onboarding.starting_purse"))
	assert_eq(sim.money.purse, 10)
	assert_eq(sim.applicants.size(), 1, "the day's first-timer is waiting to sign")


func test_the_guide_is_at_her_post_and_everyone_knows_she_is_leaving() -> void:
	var sim := O.tutorial()
	var ob := O.ob(sim)
	var guide := ob.guide()
	assert_not_null(guide)
	assert_eq(guide.id, str(ob.start()["guide"]))
	assert_eq(StaffPosts.holder(sim.staff, Onboarding.GUIDE_POST), guide, "she holds the outgoing clerk's post")
	assert_false(guide.gone)
	var view := sim.onboarding_view()
	assert_true(view["active"])
	assert_eq(view["guide"]["id"], guide.id)
	assert_eq(view["guide"]["at"], "desk")
	var leaving := sim.events.events.filter(func(event: Dictionary) -> bool:
		return event["type"] == str(ob.start()["leaving_event"]))
	assert_eq(leaving.size(), 1)
	var people: Dictionary = leaving[0]["people"]
	for person: Adventurer in sim.adventurers:
		if person.on_roster and person.is_in_town():
			assert_true(people.has(person.id), "%s knows" % person.name)
	# Her first words are waiting, and nothing has been taught yet.
	var lines := sim.take_guide_lines()
	assert_eq(lines.size(), 1)
	assert_eq(lines[0]["who"], guide.id)
	assert_eq(sim.take_guide_lines().size(), 0, "taken once")
	assert_eq(ob.mode, "")


func test_without_the_tutorial_none_of_it_is_there() -> void:
	var sim := O.plain()
	assert_null(sim.onboarding)
	assert_eq(sim.onboarding_view(), {})
	assert_eq(sim.take_guide_lines().size(), 0)
	sim.noticed("desk_top")
	assert_eq(sim.parties.size(), 0)
	assert_eq(sim.money.purse, sim.tuning.get_int("money.starting_purse"))
	assert_false(sim.snapshot().has("onboarding"), "nothing of it in the save")
	assert_null(StaffPosts.holder(sim.staff, Onboarding.GUIDE_POST, true), "no guide on the staff")
	for quest_id: String in sim.quests:
		assert_false(quest_id.begins_with("ob_"), "no curated job arrived")
	assert_eq(sim.events.events.filter(func(event: Dictionary) -> bool: return str(event["type"]).begins_with("guide_")).size(), 0)
	# And a campaign begun without a morning has no tutorial to lay out.
	var held := Simulation.new(O.data(), O.SEED, false, true)
	assert_null(held.onboarding)


func test_the_real_records_are_valid() -> void:
	var data := O.data()
	assert_eq(Onboarding.validate(data), [] as Array[String])
	assert_eq(Lessons.validate(data), [] as Array[String])
	assert_gte(Lessons.records(data).size(), 55)
	assert_eq((data.onboarding["quests"] as Dictionary).size(), 25, "17 curated, 2 before day 1, 6 fallbacks")
