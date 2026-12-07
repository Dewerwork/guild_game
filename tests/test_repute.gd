extends GutTest
## The guild's standing (town-build-brief 13): each townsperson's view of the
## guild, the town's figure, what it does to the work, the slips and the
## tradespeople, and the month's summary in words. Switch: repute.enabled.

const H := preload("res://tests/helpers.gd")
## No slips come in by themselves, so no job is in play when the pool is refilled.
const ON := {"repute.enabled": true, "clients.enabled": true, "calendar.months_in_campaign": 12,
	"trade.visit_chance_percent": 0, "work_requests.chance_percent": 0, "intake.min_slips_per_day": 0,
	"intake.max_slips_per_day": 0}
## Two town clients and a country client, each with a job of their own.
const FAILED := "aurelian_gold"
const NEVER_FAILED := "cedric_vane"
const COUNTRY := "hob_fenner"
const JOBS := {"q1": FAILED, "q2": NEVER_FAILED, "q3": COUNTRY}
## Months the refill is watched over.
const MONTHS := 12


func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	var quests: Array = []
	for id: String in JOBS:
		quests.append(H.quest(id, {"client": JOBS[id]}))
	return Simulation.new(H.custom_data(quests, [H.adventurer("a1", "Fighter", "D")], all), 1)


## A job came home at this tier with these townspeople as its client, as the
## debrief writes it.
func _went(sim: Simulation, ids: Array, tier: String) -> void:
	var people := {}
	for id: Variant in ids:
		people[str(id)] = Clients.PART
	sim._write_event("quest_returned", 3, people, {"tier": tier})


## Everyone in town, by id.
func _townsfolk(sim: Simulation) -> Array:
	var ids: Array = []
	for person: Townsperson in sim.town.values():
		if person.alive and person.reach == "town":
			ids.append(person.id)
	return ids


## The town's figure worked out afresh from everyone's memories, as the brief
## defines it.
func _recomputed(sim: Simulation) -> int:
	var total := 0
	var count := 0
	for person: Townsperson in sim.town.values():
		if not person.alive or person.reach != "town":
			continue
		var memories := Repute.guild_memories_of(sim, person)
		var copy := Townsperson.new()
		copy.memories = person.memories
		copy.guild_memories = memories
		var weight := 2 if person.roles.has("client") or person.roles.has("tradesperson") else 1
		total += Repute.worked_out(copy, sim.calendar.day, 50) * weight
		count += weight
	return roundi(float(total) / float(count))


## Which months, from the first, the job goes back into the pool at the refill.
func _months_offered(sim: Simulation, quest_id: String) -> Array[int]:
	var out: Array[int] = []
	for month: int in range(1, MONTHS + 1):
		sim.calendar.day = (month - 1) * sim.calendar.days_in_month + 1
		sim._refill_quest_pool()
		if sim.quest_pool.has(quest_id):
			out.append(month)
	return out


func test_the_figure_is_a_total_from_memories_and_survives_a_save_and_a_load() -> void:
	var sim := _sim()
	_went(sim, _townsfolk(sim), "disaster")
	_went(sim, [FAILED, "agnes_loom"], "disaster")
	_went(sim, [NEVER_FAILED], "triumph")
	sim._write_event("town_brawl", 2, {"a1": "started", "nan_ostry": "hit"}, {"where": "barley_mow"}, [], "", false)
	sim._write_event("helped_out", 1, {"a1": "helped", "hilde_vorn": "was_helped"}, {"where": "market_square"}, [], "",
		false)
	var figure := Repute.town(sim)
	assert_ne(figure, 0, "the town has an opinion")
	assert_eq(figure, _recomputed(sim), "the figure is the weighted average of views worked out from memories")
	assert_eq(Repute.of(sim, sim.town["nan_ostry"]), -7, "the disaster, and hit in a brawl an adventurer started")
	assert_eq(Repute.of(sim, sim.town["hilde_vorn"]), -4, "the disaster, and helped by one")
	var loaded := Simulation.from_save(sim.data, SaveFile.unpack(SaveFile.pack(sim.snapshot(), {}, "x"), "x")["game"])
	assert_eq(Repute.town(loaded), figure, "and the same after a save and a load")


func test_a_client_failed_again_and_again_sits_out_months_and_one_never_failed_never_does() -> void:
	var sim := _sim()
	for i: int in range(10):
		_went(sim, [FAILED], "disaster")
	assert_eq(Repute.of(sim, sim.town[FAILED]), -50)
	var failed := _months_offered(sim, "q1")
	assert_lt(failed.size(), MONTHS, "the failed client takes their work elsewhere some months")
	assert_gt(failed.size(), 0, "and still brings it now and then")
	assert_eq(_months_offered(sim, "q2").size(), MONTHS, "a client never failed never sits a month out")


func test_the_refill_falls_in_a_straight_line_from_its_full_mark() -> void:
	var tuning := _sim().tuning
	assert_eq(Repute.refill_percent(0, tuning), 100.0)
	assert_eq(Repute.refill_percent(-10, tuning), 100.0, "always at repute.refill_full_at")
	assert_eq(Repute.refill_percent(-30, tuning), 62.5, "halfway down")
	assert_eq(Repute.refill_percent(-50, tuning), 25.0, "repute.refill_least at the bottom")


func test_the_figure_falls_with_a_run_of_failures_and_rises_with_a_run_of_good_work() -> void:
	var sim := _sim()
	var clients := ["agnes_loom", "amos_weir", FAILED, "brother_cuthbert", NEVER_FAILED, "dunstan_hale"]
	var before := Repute.town(sim)
	for i: int in range(3):
		_went(sim, clients, "bad_failure")
	var after_failures := Repute.town(sim)
	assert_lt(after_failures, before, "a run of failures")
	for i: int in range(8):
		_went(sim, clients, "clean_success")
	assert_gt(Repute.town(sim), after_failures, "a run of good work")


func test_country_clients_are_not_in_the_figure_but_sit_out_months_by_their_own_view() -> void:
	var sim := _sim()
	for i: int in range(10):
		_went(sim, [COUNTRY], "disaster")
	assert_eq(Repute.of(sim, sim.town[COUNTRY]), -50)
	assert_eq(Repute.town(sim), 0, "the town has heard nothing")
	assert_lt(_months_offered(sim, "q3").size(), MONTHS, "but their work goes elsewhere some months")


func test_below_the_low_mark_at_the_months_end_one_slip_fewer_a_day_never_under_one() -> void:
	var sim := _sim()
	assert_eq(Repute.slips(sim, 2), 2)
	for i: int in range(10):
		_went(sim, _townsfolk(sim), "disaster")
	assert_lt(Repute.town(sim), sim.tuning.get_int("repute.slips_below"))
	assert_eq(Repute.slips(sim, 2), 2, "not until the month's end, when the summary says so")
	Repute.month_end(sim)
	assert_eq(Repute.last_figure(sim), Repute.town(sim))
	assert_eq(Repute.slips(sim, 2), 1, "one fewer")
	assert_eq(Repute.slips(sim, 1), 1, "never under one")
	for i: int in range(12):
		_went(sim, _townsfolk(sim), "triumph")
	assert_gte(Repute.town(sim), sim.tuning.get_int("repute.slips_below"))
	assert_eq(Repute.slips(sim, 2), 1, "and until the next")
	Repute.month_end(sim)
	assert_eq(Repute.slips(sim, 2), 2, "when the town has come round")


func test_traders_settle_toward_the_figure_by_the_step() -> void:
	var sim := _sim()
	for i: int in range(6):
		_went(sim, _townsfolk(sim), "clean_success")
	var figure := Repute.town(sim)
	var target := 35 + figure
	assert_gt(sim.traders.size(), 1)
	sim.traders[0].standing = 0
	sim.traders[1].standing = 100
	var expected: Array[int] = []
	for trader: Market.Trader in sim.traders:
		expected.append(trader.standing + clampi(target - trader.standing, -5, 5))
	Repute.month_end(sim)
	var now: Array[int] = []
	for trader: Market.Trader in sim.traders:
		now.append(trader.standing)
	assert_eq(now, expected, "each a step of 5 toward 35 plus the figure")
	assert_eq(now[0], 5)
	assert_eq(now[1], 95)
	assert_eq(sim.town_figures, [{"month": 1, "figure": figure}] as Array[Dictionary], "the month's figure is kept")


func test_the_month_summary_words_the_town_in_its_band_and_never_the_number() -> void:
	var sim := _sim()
	for i: int in range(10):
		_went(sim, _townsfolk(sim), "disaster")
	H.end_days_until(sim, sim.calendar.days_in_month + 1)
	var summary := sim.month_summary(1)
	var words: Dictionary = sim.data.reports["repute"]
	assert_eq(summary["repute"]["band"], "low")
	assert_eq(summary["repute"]["words"], words["bands"]["low"])
	assert_has(Summary.month_lines(summary), "%s: %s" % [words["name"], words["bands"]["low"]])
	assert_false(str(summary["repute"]).contains(str(sim.town_figures[0]["figure"])), "never the number")
	var tuning := sim.tuning
	assert_eq([Repute.band(25, tuning), Repute.band(10, tuning), Repute.band(-10, tuning), Repute.band(-25, tuning),
		Repute.band(-26, tuning)], ["high", "good", "fair", "poor", "low"])


func test_each_week_in_arrears_the_landlady_is_owed() -> void:
	var sim := _sim({"living.enabled": true})
	sim.money.purse = 0
	H.end_days_until(sim, sim.calendar.days_per_week * 2 + 1)
	var owed := sim.events.with("prue_hatchard", "rent_owed")
	assert_eq(owed.size(), 2, "one a week")
	assert_eq(int(owed[1]["facts"]["arrears"]), sim.arrears)
	assert_true((owed[0]["people"] as Dictionary).has(EventLog.CLERK), "the clerk owes")
	assert_lte(Repute.of(sim, sim.town["prue_hatchard"]), -3, "and she thinks less of the guild for it")


func test_being_caught_retiring_and_a_warning_count_as_the_brief_says() -> void:
	assert_eq(Repute.amount_for("clerk_caught", {"kind": "favourable"}, "caught_them"), -4, "whatever its kind")
	assert_eq(Repute.amount_for("clerk_caught", {"kind": "unkind"}, EventLog.HEARD_PART), -1)
	assert_eq(Repute.amount_for("debt_unpaid", {}, "creditor"), -3)
	assert_eq(Repute.amount_for("town_brawl", {}, "saw"), -1, "those who saw it")
	assert_eq(Repute.amount_for("helped_out", {}, "was_helped"), 1)
	assert_eq(Repute.amount_for("rent_owed", {"arrears": 10}, "owed"), -2)
	assert_eq(Repute.amount_for("retired", {}, EventLog.HEARD_PART), 1, "a member retires into town life")
	assert_eq(Repute.amount_for("clerk_warned", {}, EventLog.HEARD_PART), -2)


func test_with_repute_off_nothing_new_counts_and_the_work_is_as_it_was() -> void:
	var sim := _sim({"repute.enabled": false, "living.enabled": true})
	sim._write_event("town_brawl", 2, {"a1": "started", "nan_ostry": "hit"}, {"where": "barley_mow"}, [], "", false)
	assert_eq(Repute.of(sim, sim.town["nan_ostry"]), 0, "a brawl counts for nothing")
	for i: int in range(10):
		_went(sim, _townsfolk(sim) + [COUNTRY], "disaster")
	assert_eq(Repute.of(sim, sim.town[FAILED]), -50, "a client's job counts as it did")
	assert_eq(_months_offered(sim, "q1").size(), MONTHS, "but the work always comes back")
	assert_eq(Repute.slips(sim, 2), 2, "and the slips are as many")
	sim.calendar.day = 1
	sim.money.purse = 0
	H.end_days_until(sim, sim.calendar.days_in_month + 1)
	assert_eq(sim.events.with("prue_hatchard", "rent_owed"), [] as Array[Dictionary], "nobody is owed")
	assert_eq(sim.town_figures, [] as Array[Dictionary])
	assert_false(sim.month_summary(1).has("repute"))
