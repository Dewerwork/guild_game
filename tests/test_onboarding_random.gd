extends GutTest
## A careless clerk in the tutorial week (onboarding build brief, 11): a
## random six-month campaign that begins with it plays to its end, nobody
## dies in the first week whatever the clerk does, the guide leaves on time,
## and the week's report gives the candles used on each of its days.

const O := preload("res://tests/onboarding_helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")
const PlayMonth := preload("res://tools/play_month.gd")


func test_a_random_six_month_campaign_with_the_tutorial_completes() -> void:
	var sim := O.tutorial(42, {"calendar.months_in_campaign": 6})
	var player := RandomPlayer.new(42)
	var report := PlayMonth.play_tutorial_week(sim, player)
	assert_eq(sim.calendar.day, 8, "the week is played")
	assert_eq(O.dead(sim), 0, "nobody dies in it, however the desk is run")
	assert_false(O.ob(sim).active, "and it is over")
	assert_eq(O.ob(sim).guide_at, "gone", "the guide has left")
	assert_eq(report.size(), 2)
	assert_string_contains(report[0], "candles used: day 1: ")
	for day: int in range(1, 8):
		assert_string_contains(report[0], "day %d: %d of %d" % [day, int(O.ob(sim).days_used[day]), sim.calendar.slots_per_day])
	player.play_campaign(sim)
	assert_true(sim.campaign_over, "the campaign plays to its end")
	assert_eq(sim.calendar.day, 6 * sim.calendar.days_in_month, "on its last day")


func test_the_report_is_empty_without_the_tutorial() -> void:
	var sim := O.plain(42)
	assert_eq(PlayMonth.play_tutorial_week(sim, RandomPlayer.new(42)), [] as Array[String])
	assert_eq(sim.calendar.day, 1, "and nothing is played")
