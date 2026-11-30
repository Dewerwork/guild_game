extends GutTest
## The haggle engine on its own: cases, zones, strikes, temper and the limit.

const H := preload("res://tests/helpers.gd")

var tuning: Tuning


func before_each() -> void:
	tuning = H.brief_tuning()


func _bargain(limit: int = 40, temper: int = 5, shrink: float = 0.0) -> Bargain:
	return Bargain.new("test", limit, temper, shrink, "seed", tuning)


func test_a_case_lays_out_the_bar_the_same_way_every_time() -> void:
	var first := _bargain()
	var second := _bargain()
	first.argue("halfway", "fair", tuning)
	second.argue("halfway", "fair", tuning)
	assert_eq(first.phase, Bargain.STRIKE)
	assert_eq_deep(first.zones, second.zones)
	var kinds: Array = first.zones.map(func(zone: Dictionary) -> String: return zone["kind"])
	assert_eq(kinds.count("big"), 1, "one big zone")
	assert_eq(kinds.count("small"), 2, "two small zones")


func test_zones_never_touch_and_stay_on_the_bar() -> void:
	for seed_number: int in range(40):
		var bargain := Bargain.new("test", 40, 5, 0.0, "seed %d" % seed_number, tuning)
		bargain.argue("halfway", "strong", tuning)
		for i: int in range(bargain.zones.size()):
			var zone: Dictionary = bargain.zones[i]
			assert_between(int(zone["from"]), 0, Bargain.BAR)
			assert_between(int(zone["to"]), 0, Bargain.BAR)
			if i > 0:
				assert_gt(int(zone["from"]), int(bargain.zones[i - 1]["to"]), "sorted and apart")


func test_a_better_case_gives_wider_zones_and_a_sharp_haggler_narrows_them() -> void:
	var strong := Bargain.widths("strong", 0.0, tuning)
	var fair := Bargain.widths("fair", 0.0, tuning)
	var weak := Bargain.widths("weak", 0.0, tuning)
	assert_gt(int(strong["big"]), int(fair["big"]))
	assert_gt(int(fair["big"]), int(weak["big"]))
	assert_gt(int(fair["small"]), int(weak["small"]))
	var narrowed := Bargain.widths("fair", 20.0, tuning)
	assert_eq(int(narrowed["big"]), roundi(float(fair["big"]) * 0.8))


func test_a_case_that_backfires_leaves_no_big_zone_and_tries_their_temper() -> void:
	var bargain := _bargain()
	bargain.argue("guild", "backfire", tuning)
	for zone: Dictionary in bargain.zones:
		assert_eq(zone["kind"], "small")
	assert_eq(bargain.temper, 5 - tuning.get_int("bargain.temper_cost.backfire"))


func test_a_big_zone_wins_more_than_a_small_one_and_a_miss_wins_nothing() -> void:
	var big := _bargain()
	big.argue("halfway", "fair", tuning)
	assert_eq(big.strike(big.middle_of("big"), tuning), "big")
	assert_eq(big.terms, tuning.get_int("bargain.big_terms"))
	var small := _bargain()
	small.argue("halfway", "fair", tuning)
	assert_eq(small.strike(small.middle_of("small"), tuning), "small")
	assert_eq(small.terms, tuning.get_int("bargain.small_terms"))
	assert_lt(small.terms, big.terms)
	var miss := _bargain()
	miss.argue("halfway", "fair", tuning)
	assert_eq(miss.strike(miss.gap(), tuning), "miss")
	assert_eq(miss.terms, 0)
	assert_eq(miss.temper, 5 - tuning.get_int("bargain.temper_cost.miss"))
	assert_eq(miss.phase, Bargain.ARGUE, "on to the next round")


func test_they_never_give_more_than_their_limit() -> void:
	var bargain := _bargain(10)
	bargain.argue("halfway", "fair", tuning)
	assert_eq(bargain.strike(bargain.middle_of("big"), tuning), "limit")
	assert_eq(bargain.terms, 10)
	assert_eq(bargain.phase, Bargain.FINAL, "that's their last word")
	assert_eq(bargain.strike(500, tuning), "", "no more strikes")


func test_running_out_of_temper_sends_them_back_to_their_first_price() -> void:
	var bargain := _bargain(40, 3)
	bargain.argue("halfway", "fair", tuning)
	bargain.strike(bargain.middle_of("big"), tuning)
	assert_gt(bargain.terms, 0)
	bargain.argue("guild", "backfire", tuning)
	assert_eq(bargain.phase, Bargain.STRIKE, "still haggling, just")
	assert_eq(bargain.strike(bargain.gap(), tuning), "walked")
	assert_true(bargain.walked)
	assert_eq(bargain.terms, 0, "back to where they started")
	assert_eq(bargain.phase, Bargain.FINAL)
	assert_eq(bargain.mood(tuning), "Fed up")


func test_the_rounds_run_out_and_the_needle_speeds_up() -> void:
	var bargain := _bargain()
	var sweeps: Array[int] = []
	for i: int in range(tuning.get_int("bargain.rounds")):
		assert_eq(bargain.phase, Bargain.ARGUE)
		sweeps.append(bargain.sweep_ms(tuning))
		bargain.argue("halfway", "fair", tuning)
		bargain.strike(bargain.middle_of("small"), tuning)
	assert_eq(bargain.phase, Bargain.FINAL, "three rounds and done")
	assert_eq(bargain.public_view(tuning)["rounds_left"], 0)
	for i: int in range(1, sweeps.size()):
		assert_lt(sweeps[i], sweeps[i - 1], "faster each round")


func test_their_mood_follows_their_temper() -> void:
	var bargain := _bargain(40, 5)
	assert_eq(bargain.mood(tuning), "Easy")
	bargain.temper = 2
	assert_eq(bargain.mood(tuning), "Prickly")
	bargain.temper = 1
	assert_eq(bargain.mood(tuning), "Fed up")


func test_accepting_or_declining_closes_it() -> void:
	var bargain := _bargain()
	assert_true(bargain.accept())
	assert_false(bargain.is_open())
	assert_false(bargain.decline(), "too late")
	var other := _bargain()
	assert_true(other.decline())
	assert_eq(other.phase, Bargain.DECLINED)


func test_the_screen_never_sees_the_limit_or_the_temper() -> void:
	var bargain := _bargain()
	bargain.argue("halfway", "strong", tuning)
	var shown := bargain.public_view(tuning)
	for hidden: String in ["limit", "temper", "temper_start", "strength", "shrink_percent", "seed_text"]:
		assert_false(shown.has(hidden), hidden)
