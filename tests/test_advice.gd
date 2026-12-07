extends GutTest
## Advice (town-build-brief 11): the clerk advises someone how to spend
## their free time, it moves their choice by how far they trust the clerk,
## and how it turned out is remembered once.

const H := preload("res://tests/helpers.gd")
const Golden := preload("res://tools/golden.gd")
const RandomPlayer := preload("res://tools/random_player.gd")

const ON := {"town.downtime": true, "advice.enabled": true, "rooms.daily_places": true}


## Two people in town with downtime and advice on, and nobody else at the counter.
func _sim(overrides: Dictionary = {}) -> Simulation:
	return H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Wizard", "D")],
		ON.merged(overrides, true))


func _events_of(sim: Simulation, type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for event: Dictionary in sim.events.events:
		if str(event["type"]) == type:
			out.append(event)
	return out


func _advised(sim: Simulation, id: String, activity: String, against: bool, trust: int, discipline: int = 50) -> Adventurer:
	var adventurer := sim.find_adventurer(id)
	adventurer.trust = trust
	adventurer.temperament_overrides["discipline"] = discipline
	Advice.give(sim, adventurer, activity, against, "warm")
	return adventurer


func test_the_choices_offered_are_the_same_for_everyone() -> void:
	var sim := _sim()
	var offered := {}
	for id: String in ["a1", "a2"]:
		sim.talk(id)
		var ids: Array = []
		for choice: Dictionary in sim.conversation_view("adventurer:" + id)["choices"]:
			if str(choice["id"]).begins_with("advice:"):
				ids.append(choice["id"])
				assert_eq(choice["heading"], "Free time")
		offered[id] = ids
	assert_eq(offered["a1"], offered["a2"])
	assert_eq((offered["a1"] as Array).size(), 10, "eight to recommend and two to warn against")
	assert_true((offered["a1"] as Array).has("advice:visiting_family:for"), "whether or not they have family in town")
	assert_true((offered["a1"] as Array).has("advice:drinking:against"))
	for off: Dictionary in [{"advice.enabled": false}, {"town.downtime": false}]:
		var without := _sim(off)
		without.talk("a1")
		assert_false((without.conversation_view("adventurer:a1")["choices"] as Array).any(
			func(choice: Dictionary) -> bool: return str(choice["id"]).begins_with("advice:")), "none with %s" % off)


func test_advice_given_in_the_chat_is_held_and_answered() -> void:
	var sim := _sim()
	var a1 := sim.find_adventurer("a1")
	a1.trust = 70
	sim.talk("a1")
	var result := sim.ask("adventurer:a1", "advice:drinking:against", "warm")
	assert_true(result["ok"])
	var transcript: Array = result["conversation"]["transcript"]
	assert_string_contains(str(transcript[-2]["text"]), "drinking", "the clerk names it")
	assert_eq_deep(a1.advice, {"activity": "drinking", "against": true, "until": sim.calendar.day + 6, "made": sim.calendar.day,
		"approach": "warm", "done": false})
	var said := str(transcript[-1]["text"])
	assert_true(said.contains("keep off") or said.contains("overdoing"), "they mean to take it: " + said)
	# New advice replaces old.
	var pressed := sim.ask("adventurer:a1", "advice:training:for", "pressing")
	assert_true(pressed["ok"])
	assert_eq(a1.advice["activity"], "training")
	assert_false(sim.ask("adventurer:a1", "advice:drinking:for", "warm")["ok"], "nobody is advised to drink more")


func test_advice_moves_the_choice_by_trust_and_does_nothing_at_or_below_the_floor() -> void:
	var sim := _sim()
	var a1 := _advised(sim, "a1", "training", false, 40)
	assert_eq(Advice.factor(sim, a1), 1.0, "nothing at the floor")
	assert_eq(Advice.weigh(sim, a1, "training", 10), 10)
	a1.trust = 20
	assert_eq(Advice.weigh(sim, a1, "training", 10), 10, "nor below it")
	a1.trust = 70
	assert_almost_eq(Advice.factor(sim, a1), 1.5, 0.001, "at 70, half as likely again")
	assert_eq(Advice.weigh(sim, a1, "training", 10), 15)
	assert_eq(Advice.weigh(sim, a1, "drinking", 10), 10, "only what they were advised on")
	a1.trust = 100
	assert_almost_eq(Advice.factor(sim, a1), 2.0, 0.001, "double at 100")
	a1.temperament_overrides["discipline"] = 100
	assert_almost_eq(Advice.factor(sim, a1), 3.0, 0.001, "the disciplined take advice to do something hard")
	_advised(sim, "a1", "visiting_family", false, 100, 100)
	assert_almost_eq(Advice.factor(sim, a1), 1.0, 0.001, "and not advice to enjoy themselves")
	_advised(sim, "a1", "drinking", true, 70)
	assert_eq(Advice.weigh(sim, a1, "drinking", 10), 7, "against: a third less likely")
	assert_eq(Advice.weigh(sim, a1, "drinking", 1), 1, "never under 1")
	a1.downtime_tastes = {"likes": ["drinking"], "avoids": []}
	assert_almost_eq(Advice.factor(sim, a1), 1.25, 0.001, "against something they like: half strength")
	var liking := a1.liking
	Advice.give(sim, a1, "drinking", true, "pressing")
	assert_almost_eq(Advice.factor(sim, a1), 1.125, 0.001, "pressed: half again")
	assert_eq(a1.liking, liking + sim.tuning.get_int("advice.pressed_liking"), "and a point of liking")
	sim.calendar.day = int(a1.advice["until"]) + 1
	assert_eq(Advice.weigh(sim, a1, "drinking", 10), 10, "run out")


func test_over_many_evenings_advice_from_someone_trusted_is_followed() -> void:
	var counts := {}
	for trust: int in [40, 100]:
		var sim := _sim({"town.evening_out_percent": 200})
		var a1 := _advised(sim, "a1", "praying", false, trust, 0)
		a1.advice["until"] = 1000
		var prayed := 0
		for day: int in range(2, 62):
			sim.calendar.day = day
			for adventurer: Adventurer in sim.adventurers:
				adventurer.coin = 40
				adventurer.fatigue = 0
			for choice: Dictionary in Downtime.evening(sim):
				if choice["who"] == a1 and choice["activity"]["id"] == "praying":
					prayed += 1
		counts[trust] = prayed
	assert_gt(int(counts[100]), int(counts[40]) * 3 / 2, "at trust 100 they pray far more often: %s" % counts)


func test_a_good_outcome_gives_trust_once() -> void:
	var sim := _sim({"town.evening_out_percent": 200, "town.outcome_percent": 1000, "town.taste_lean": 100000})
	var a1 := _advised(sim, "a1", "hunting", false, 60)
	a1.downtime_tastes = {"likes": ["hunting"], "avoids": []}
	sim.calendar.day = 2
	Downtime.evening(sim)
	var took := _events_of(sim, "took_advice")
	assert_eq(took.size(), 1)
	assert_eq(took[0]["facts"]["went"], "well", "a good catch")
	assert_eq(took[0]["facts"]["proved"], "right")
	assert_eq_deep(took[0]["people"], {"a1": "advised", EventLog.CLERK: "advised_them"})
	assert_eq(a1.trust, 60 + sim.tuning.get_int("advice.went_well_trust"))
	assert_false(sim.knowledge.knows_event(int(took[0]["id"])), "the clerk hears of it only when told")
	sim.calendar.day = 3
	Downtime.evening(sim)
	assert_eq(_events_of(sim, "took_advice").size(), 1, "judged once")
	assert_eq(a1.trust, 60 + sim.tuning.get_int("advice.went_well_trust"))


func test_a_bad_outcome_costs_trust_once_and_a_warning_borne_out_gives_a_little() -> void:
	var sim := _sim()
	var a1 := _advised(sim, "a1", "visiting_family", false, 60)
	var fell_out := sim._write_event("family_visit", 1, {"a1": "visitor"}, {"where": "home", "went": "fell_out"}, [], "", false)
	var choice := {"who": a1, "activity": Activities.def(sim.data, "visiting_family"), "place": "home", "events": [fell_out]}
	Advice.judge(sim, [choice] as Array[Dictionary])
	assert_eq(a1.trust, 60 + sim.tuning.get_int("advice.went_badly_trust"))
	Advice.judge(sim, [choice] as Array[Dictionary])
	assert_eq(a1.trust, 60 + sim.tuning.get_int("advice.went_badly_trust"), "once")
	var took := _events_of(sim, "took_advice")
	assert_eq([took.size(), took[0]["facts"]["went"], took[0]["facts"]["proved"]], [1, "badly", "wrong"])
	# Warned off the dice, they gambled anyway and lost.
	var a2 := _advised(sim, "a2", "gambling", true, 60)
	var lost := sim._write_event("dice_turn", 1, {"a2": "gambler"}, {"where": "barley_mow", "result": "lost"}, [], "", false)
	Advice.judge(sim, [{"who": a2, "activity": Activities.def(sim.data, "gambling"), "place": "barley_mow",
		"events": [lost]}] as Array[Dictionary])
	assert_eq(a2.trust, 60 + sim.tuning.get_int("advice.warned_trust"), "you did warn me")
	assert_eq(_events_of(sim, "took_advice")[1]["facts"]["proved"], "right")
	# Warned off the dice again, they won: no trust moves, but they can say so.
	a2 = _advised(sim, "a2", "gambling", true, 60)
	var won := sim._write_event("dice_turn", 1, {"a2": "gambler"}, {"where": "barley_mow", "result": "won"}, [], "", false)
	Advice.judge(sim, [{"who": a2, "activity": Activities.def(sim.data, "gambling"), "place": "barley_mow",
		"events": [won]}] as Array[Dictionary])
	assert_eq(a2.trust, 60)
	assert_eq(_events_of(sim, "took_advice")[2]["facts"]["proved"], "wrong")


func test_advice_never_acted_on_or_with_nothing_come_of_it_costs_nothing_and_lapses() -> void:
	var sim := _sim({"town.evening_out_percent": -100, "town.outcome_percent": 0})
	var a1 := _advised(sim, "a1", "studying", false, 80)
	var a2 := _advised(sim, "a2", "resting", false, 80)
	var until := int(a1.advice["until"])
	for day: int in range(sim.calendar.day, until + 1):
		sim.calendar.day = day
		Downtime.evening(sim)
		if day < until:
			assert_false(a1.advice.is_empty(), "held through day %d" % until)
	assert_eq([a1.trust, a2.trust], [80, 80])
	assert_eq(_events_of(sim, "took_advice").size(), 0)
	assert_true(a1.advice.is_empty() and a2.advice.is_empty(), "let go once its days are done")


func test_how_it_turned_out_comes_up_when_they_next_talk() -> void:
	var sim := _sim()
	var a2 := _advised(sim, "a2", "gambling", true, 60)
	var lost := sim._write_event("dice_turn", 1, {"a2": "gambler"}, {"where": "barley_mow", "result": "lost"}, [], "", false)
	Advice.judge(sim, [{"who": a2, "activity": Activities.def(sim.data, "gambling"), "place": "barley_mow",
		"events": [lost]}] as Array[Dictionary])
	var said: Array[String] = []
	for memory: Dictionary in a2.memories:
		said.append(str(sim.events.find(int(memory["event"]))["type"]))
	assert_true(said.has("took_advice"), "remembered")
	# The loss at dice is stronger, so it is told first; then the advice.
	sim.talk("a2")
	sim.talk("a2")
	var told := sim.knowledge.told_by("a2").keys().map(func(id: Variant) -> String: return str(sim.events.find(int(id))["type"]))
	assert_true(told.has("took_advice"), "told to the clerk: %s" % [told])


## Played with advice on but never given, a campaign ends exactly as it does
## with advice off.
func test_with_advice_on_and_unused_the_campaign_ends_the_same() -> void:
	var campaign: Dictionary = Golden.CAMPAIGNS[0]
	var settings := Golden.SETTINGS.duplicate()
	settings["calendar.months_in_campaign"] = 1
	settings["advice.enabled"] = false
	var off := Simulation.new(H.content_data(settings), int(campaign["sim_seed"]))
	RandomPlayer.new(int(campaign["player_seed"])).play_campaign(off)
	settings["advice.enabled"] = true
	var on := Simulation.new(H.content_data(settings), int(campaign["sim_seed"]))
	for action: Dictionary in off.action_log:
		on.apply_action(action)
	assert_true(off.campaign_over and on.campaign_over)
	assert_eq(Golden.changed_parts(Golden.digests(off), Golden.digests(on)), [] as Array[String])
