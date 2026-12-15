extends GutTest
## Downtime (town-build-brief 9): going out by day, the evening, its effects
## and outcomes, debts, and the switch that leaves everything as it was.

const H := preload("res://tests/helpers.gd")
const Golden := preload("res://tools/golden.gd")
const RandomPlayer := preload("res://tools/random_player.gd")

const ON := {"town.downtime": true, "rooms.daily_places": true, "requests.follow_base": 100}


## Two people in town with downtime on, and nobody else at the counter.
func _sim(overrides: Dictionary = {}, people: Array = []) -> Simulation:
	var sheets := people if not people.is_empty() else [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Wizard", "D")]
	return H.quiet_sim({}, sheets, ON.merged(overrides, true))


## A cast member's own sheet, on the roster from the first day.
func _cast(id: String) -> Dictionary:
	var sheet: Dictionary = GameData.read_json("res://data/cast/%s.json" % id)
	sheet["arrives_day"] = 0
	return sheet


func _events_of(sim: Simulation, type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for event: Dictionary in sim.events.events:
		if str(event["type"]) == type:
			out.append(event)
	return out


func _hall_row(sim: Simulation, id: String) -> Dictionary:
	for row: Dictionary in sim.view()["hall"]:
		if row["id"] == id:
			return row
	return {}


func test_everyone_who_stays_in_has_the_room_they_would_have_had() -> void:
	var on := Simulation.new(H.content_data(ON), 5)
	var off := Simulation.new(H.content_data({"rooms.daily_places": true}), 5)
	var went_out := 0
	var moved: Array[String] = []
	for day: int in range(1, 41):
		on.calendar.day = day
		off.calendar.day = day
		on._choose_rooms()
		off._choose_rooms()
		for adventurer: Adventurer in on.adventurers:
			var was := off.find_adventurer(adventurer.id).room_today
			if Downtime.is_out(adventurer):
				went_out += 1
			elif adventurer.room_today != was:
				moved.append("%s on day %d: %s, not %s" % [adventurer.id, day, adventurer.room_today, was])
	assert_eq(moved, [] as Array[String], "going out is a second roll, so nobody else's room moves")
	assert_gt(went_out, 0, "some went out")


func test_the_day_and_the_evening_draw_nothing_from_the_main_generator() -> void:
	var sim := _sim()
	var state := sim.rng.state
	for day: int in range(1, 11):
		sim.calendar.day = day
		sim._choose_rooms()
		Downtime.evening(sim)
	assert_eq(sim.rng.state, state)


func test_someone_out_cannot_be_talked_to_until_an_order_or_a_request_brings_them_back() -> void:
	var sim := _sim()
	var a1 := sim.find_adventurer("a1")
	a1.room_today = Downtime.OUT
	var refused := sim.talk("a1")
	assert_false(refused["ok"])
	assert_eq(str(refused["error"]), "%s has gone out for the day." % a1.name)
	assert_eq(a1.chats, 0, "nothing was started")
	assert_true(sim.send_to_room("a1", "yard", "day", "")["ok"])
	assert_eq(a1.room_today, "yard", "sent to the yard, they come back for it")
	a1.room_today = Downtime.OUT
	DeskVisits.open_request(sim, a1)
	assert_eq(a1.room_today, "hall", "come to the desk with a request, they spend the day in the hall")
	assert_true(sim.talk("a1")["ok"])


func test_nobody_in_bed_badly_hurt_resting_or_away_goes_out_and_staff_never_do() -> void:
	var people := ["bed", "hurt", "rest", "away", "well"].map(func(id: String) -> Dictionary: return H.adventurer(id, "Fighter", "D"))
	var sim := _sim({"town.out_percent": 200, "town.evening_out_percent": 200}, people)
	sim.find_adventurer("bed").in_bed = true
	sim.find_adventurer("hurt").injure(Adventurer.Condition.BADLY_HURT, sim.tuning)
	sim.find_adventurer("rest").resting = true
	sim.find_adventurer("away").place = Adventurer.Place.AWAY
	var who := {}
	for day: int in range(1, 6):
		sim.calendar.day = day
		sim._choose_rooms()
		for adventurer: Adventurer in sim.adventurers:
			if Downtime.is_out(adventurer):
				who[adventurer.id] = true
		for choice: Dictionary in Downtime.evening(sim):
			who[choice["who"].id] = true
	assert_eq(who.keys(), ["well"], "only the one who is well and here goes out")
	for id: Variant in sim.staff:
		assert_false(who.has(id))
	var well := sim.find_adventurer("well")
	assert_false(well.evening_at.is_empty(), "where they spent the evening is kept for the night")
	sim._choose_rooms()
	assert_eq(well.evening_at, "", "and cleared in the morning")


## Over many days and evenings, with kin in town, a couple, a loss and
## people out by day, every activity that can be chosen is done, and
## everyone who stays in rests.
func test_over_many_days_every_activity_is_done() -> void:
	var people := ["hal_dray", "ivo_kesh", "linna_kesh", "edda_quill", "maren_voss"].map(_cast)
	people.append_array([H.adventurer("r1", "Ranger", "D"), H.adventurer("c1", "Cleric", "D")])
	var sim := _sim({}, people)
	sim.relations.pair_of("ivo_kesh", "linna_kesh")["romance"] = "courting"
	sim.relations.pair_of("r1", "c1")["romance"] = "courting"
	var griever := sim.find_adventurer("edda_quill")
	griever.relations["maren_voss"]["liking"] = 40
	var done := {}
	for day: int in range(2, 152):
		sim.calendar.day = day
		if day % 7 == 2:
			sim._write_event("died", 5, {"maren_voss": "died"}, {}, ["edda_quill"])
		for adventurer: Adventurer in sim.adventurers:
			adventurer.coin = 40
			adventurer.fatigue = 0
			adventurer.room_today = Downtime.OUT if day % 2 == 0 else "hall"
		for choice: Dictionary in Downtime.evening(sim):
			done[str(choice["activity"]["id"])] = true
	var expected := []
	for record: Dictionary in Activities.all(sim.data):
		if bool(record.get("chosen", false)) or bool(record.get("stay_in", false)):
			expected.append(str(record["id"]))
	expected.sort()
	var seen := done.keys()
	seen.sort()
	assert_eq(seen, expected)


## Played as the golden master plays, with each night's evening on: what a
## month of evenings moves in a person's coin stays under town.effects_cap,
## and so does their morale. Morale drifts back a point a day
## (morale.daily_drift), so an evening's lift is gone by morning: what a
## month leaves is what it moved beyond that. With the books not learning,
## so every job comes to the desk from day 1: up to day 56 the books' rule
## holds the harder ones back (K-35), and the evenings out that leaves idle
## are the books' doing, not downtime's.
func test_over_a_campaign_downtime_moves_coin_and_morale_a_little() -> void:
	var campaign: Dictionary = Golden.CAMPAIGNS[0]
	var settings := Golden.SETTINGS.duplicate()
	settings["town.downtime"] = false
	settings["books.learning"] = false
	var sim := Simulation.new(H.content_data(settings), int(campaign["sim_seed"]))
	var off := sim.tuning
	var on := off.with_overrides({"town.downtime": true})
	var player := RandomPlayer.new(int(campaign["player_seed"]))
	var months := {}
	while not sim.campaign_over:
		player.play_day(sim)
		sim.tuning = on
		for choice: Dictionary in Downtime.evening(sim):
			var key := "%s in month %d" % [choice["who"].id, sim.calendar.month()]
			var month: Dictionary = months.get(key, {"coin": 0, "morale": 0, "evenings": 0})
			month["coin"] = int(month["coin"]) + int(choice["coin"])
			month["morale"] = int(month["morale"]) + int(choice["morale"])
			month["evenings"] = int(month["evenings"]) + (1 if choice["time"] == "evening" else 0)
			months[key] = month
		sim.tuning = off
	var cap := on.get_int("town.effects_cap")
	var drift := on.get_int("morale.daily_drift")
	assert_gt(months.size(), 0)
	for key: Variant in months:
		var month: Dictionary = months[key]
		assert_lt(absi(int(month["coin"])), cap, "%s: coin %d" % [key, month["coin"]])
		var left := maxi(0, absi(int(month["morale"])) - int(month["evenings"]) * drift)
		assert_lt(left, cap, "%s: morale %d over %d evenings" % [key, month["morale"], month["evenings"]])


func test_an_untold_outcome_lights_the_hall_row_and_is_the_opener() -> void:
	var sim := _sim({"town.evening_out_percent": 200, "town.outcome_percent": 1000, "town.taste_lean": 1000})
	var a1 := sim.find_adventurer("a1")
	a1.downtime_tastes = {"likes": ["gambling"], "avoids": []}
	a1.coin = 40
	sim.calendar.day = 2
	assert_false(bool(_hall_row(sim, "a1")["has_word"]))
	Downtime.evening(sim)
	# At dice, with a brawl as well: the stronger of the two opens.
	var dice := _events_of(sim, "dice_turn")
	assert_eq(dice.size(), 1, "a turn at dice")
	assert_true(bool(_hall_row(sim, "a1")["has_word"]), "the hall marks them")
	var place := str(sim.data.place_def(str(dice[0]["facts"]["where"]))["name"])
	var opening := str(sim.talk("a1")["conversation"]["transcript"][0]["text"])
	assert_string_contains(opening, place.substr(4) if place.begins_with("The ") else place, "they open with it, and where")
	var told := sim.knowledge.told_by("a1").keys()
	assert_eq(told.size(), 1, "and it is told")
	assert_eq(str(sim.events.find(int(told[0]))["facts"]["where"]), str(dice[0]["facts"]["where"]), "something from that evening")


func test_a_brawl_hurts_an_adventurer_hit_and_sours_both() -> void:
	var sim := _sim({"town.evening_out_percent": 200, "town.outcome_percent": 1000, "town.taste_lean": 1000})
	for adventurer: Adventurer in sim.adventurers:
		adventurer.downtime_tastes = {"likes": ["drinking"], "avoids": []}
		adventurer.coin = 40
	sim.calendar.day = 2
	Downtime.evening(sim)
	var brawls := _events_of(sim, "town_brawl")
	assert_gt(brawls.size(), 0)
	for event: Dictionary in brawls:
		var started := ""
		var hit := ""
		for id: Variant in event["people"]:
			if event["people"][id] == "started":
				started = str(id)
			else:
				hit = str(id)
		var was_hit := People.find(sim, hit)
		if was_hit is Adventurer:
			assert_true(was_hit.conditions.any(func(cond: Dictionary) -> bool: return str(cond["source"]).begins_with("brawl:")),
				"%s took a light hurt" % hit)
		assert_false((event["witnesses"] as Array).has(started) or (event["witnesses"] as Array).has(hit))


func test_mending_readies_kit_for_a_job_begun_within_the_days() -> void:
	var sim := _sim({"town.evening_out_percent": 200, "town.taste_lean": 1000})
	var a1 := sim.find_adventurer("a1")
	a1.downtime_tastes = {"likes": ["mending_gear"], "avoids": []}
	a1.coin = 40
	sim.calendar.day = 10
	Downtime.evening(sim)
	assert_eq(a1.kit_tended_day, 10)
	var members: Array[Adventurer] = [a1, sim.find_adventurer("a2")]
	var days := sim.tuning.get_int("town.tended_days")
	assert_eq(Downtime.tended_fit(members, 10 + days, sim.tuning), sim.tuning.get_float("fit.per_tended_member"))
	assert_eq(Downtime.tended_fit(members, 11 + days, sim.tuning), 0.0, "and nothing after")


func test_evenings_of_training_add_up_to_a_day_in_the_yard() -> void:
	var sim := _sim({"town.evening_out_percent": 200, "town.taste_lean": 1000, "training.enabled": true})
	var a1 := sim.find_adventurer("a1")
	a1.downtime_tastes = {"likes": ["training"], "avoids": []}
	var trained := 0
	for day: int in range(2, 5):
		sim.calendar.day = day
		a1.fatigue = 0
		for choice: Dictionary in Downtime.evening(sim):
			if choice["who"] == a1 and choice["activity"]["id"] == "training":
				trained += 1
	assert_eq(trained, 3)
	assert_eq(a1.yard_days, 1, "three evenings are one day")
	assert_eq(int(a1.town_thirds["train"]), 0)


func test_debts_are_paid_from_coin_and_one_unpaid_for_a_fortnight_is_written_once() -> void:
	var sim := _sim()
	var a1 := sim.find_adventurer("a1")
	var creditor := str(sim.town.keys()[0])
	a1.debts.assign([{"to": creditor, "amount": 5, "since": 1}, {"to": creditor, "amount": 4, "since": 2}])
	a1.coin = 3
	a1.morale = 50
	sim.calendar.day = 7
	Downtime.debts_week(sim)
	assert_eq([a1.coin, a1.debts.size(), int(a1.debts[0]["amount"])], [0, 2, 2], "paid from coin, oldest first")
	assert_eq(a1.morale, 50 + sim.tuning.get_int("town.debt_morale"), "a debt that stands weighs on them")
	a1.coin = 3
	sim.calendar.day = 14
	Downtime.debts_week(sim)
	assert_eq([a1.coin, a1.debts.size(), int(a1.debts[0]["amount"])], [0, 1, 3])
	assert_eq(_events_of(sim, "debt_unpaid").size(), 0, "not yet a fortnight")
	for day: int in [21, 28]:
		sim.calendar.day = day
		Downtime.debts_week(sim)
	var unpaid := _events_of(sim, "debt_unpaid")
	assert_eq(unpaid.size(), 1, "written once")
	assert_eq(unpaid[0]["people"], {"a1": "debtor", creditor: "creditor"})
	a1.coin = 10
	sim.calendar.day = 35
	Downtime.debts_week(sim)
	assert_eq([a1.coin, a1.debts.size()], [7, 0], "and paid off at last")


func test_with_downtime_off_nobody_goes_out_and_the_evening_does_nothing() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], {"rooms.daily_places": true, "town.out_percent": 100})
	var a1 := sim.find_adventurer("a1")
	a1.debts.assign([{"to": str(sim.town.keys()[0]), "amount": 5, "since": 1}])
	a1.coin = 9
	sim.calendar.day = 30
	sim._choose_rooms()
	assert_false(Downtime.is_out(a1))
	assert_eq(Downtime.evening(sim), [] as Array[Dictionary])
	Downtime.debts_week(sim)
	assert_eq([a1.coin, a1.evening_at, a1.debts.size()], [9, "", 1])
