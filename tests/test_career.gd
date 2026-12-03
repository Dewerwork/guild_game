extends GutTest
## The clerk's career (design 5, build brief section 10): ranks and what each
## sets, the monthly review's four parts and result, promotions, warnings and
## dismissal, and a mark against.

const H := preload("res://tests/helpers.gd")
const ON := {"career.enabled": true, "calendar.months_in_campaign": 6}


func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	var people: Array = []
	for i: int in range(1, 7):
		people.append(H.adventurer("a%d" % i, ["Fighter", "Cleric", "Rogue", "Monk", "Ranger", "Wizard"][i - 1], "D"))
	return H.quiet_sim({}, people, all)


## Plays on to the last day of the month, before it ends.
func _to_month_end(sim: Simulation) -> void:
	while not sim.calendar.is_month_end():
		sim.end_day()


## Sets this month's figures, on its last day: the weeks the quota was met,
## the desk's money ("good", "fair" or "poor"), and everyone's view of the
## clerk.
func _set_month(sim: Simulation, quota_weeks: int, profit: String, view: int) -> void:
	var month := sim.calendar.month()
	var quota := Career.quota(sim, month)
	var met := 0
	for week: WeekStats in sim.weeks:
		if week.month != month:
			continue
		week.completed = quota if met < quota_weeks else 0
		met += 1
		week.earnings = 0
		week.spending = 0
	var last := sim.weeks[sim.weeks.size() - 1]
	sim.money.desk_budget = -10 if profit == "poor" else 100
	if profit == "good":
		last.earnings = 50
	_set_view(sim, view)


## Everyone's view of the clerk today: each adventurer's, and each member of
## staff's trust that far from where their sheet starts it.
func _set_view(sim: Simulation, view: int) -> void:
	for person: Person in People.everyone(sim):
		if person is Staff:
			var start: Variant = (person as Staff).def.get("start", {})
			person.trust = (int((start as Dictionary).get("trust", 50)) if start is Dictionary else 50) + view
		else:
			person.clerk_view = view
			person.clerk_view_day = sim.calendar.day


## A good month and a poor one, played through their last day.
func _good_month(sim: Simulation) -> void:
	_to_month_end(sim)
	_set_month(sim, 4, "good", 10)
	sim.end_day()


func _poor_month(sim: Simulation) -> void:
	_to_month_end(sim)
	_set_month(sim, 0, "poor", 0)
	sim.end_day()


## Someone died, on this quest or none.
func _death(sim: Simulation, person_id: String, quest_id: String = "") -> void:
	sim._write_event("died", 5, {person_id: "died"}, {}, [], quest_id)


func _quest(sim: Simulation, rated: String, true_rank: String) -> Quest:
	var quest: Quest = sim.quests.values()[0]
	quest.player_rating = sim.data.rank_value(rated)
	quest.true_rank = sim.data.rank_value(true_rank)
	return quest


func test_the_quota_part_follows_its_table() -> void:
	var sim := _sim()
	_to_month_end(sim)
	for case: Array in [[4, "good"], [3, "good"], [2, "fair"], [1, "poor"], [0, "poor"]]:
		_set_month(sim, int(case[0]), "fair", 0)
		assert_eq(Career.marks(sim, 1)["quota"], case[1], "the quota met in %d of 4 weeks" % case[0])


func test_the_deaths_part_follows_its_table() -> void:
	var sim := _sim()
	_to_month_end(sim)
	assert_eq(Career.marks(sim, 1)["deaths"], "good", "nobody died")
	var quest := _quest(sim, "D", "D")
	_death(sim, "a1", quest.id)
	assert_eq(Career.marks(sim, 1)["deaths"], "good", "one death, on a job rated right")
	_death(sim, "a2")
	assert_eq(Career.marks(sim, 1)["deaths"], "fair", "two deaths")
	_death(sim, "a3")
	_death(sim, "a4")
	assert_eq(Career.marks(sim, 1)["deaths"], "poor", "four in all")

	sim = _sim()
	_to_month_end(sim)
	quest = _quest(sim, "E", "D")
	_death(sim, "a1", quest.id)
	assert_eq(Career.deaths_in(sim, 1), {"all": 1, "underrated": 1})
	assert_eq(Career.marks(sim, 1)["deaths"], "fair", "one on a job rated below its true rank")
	sim.inquiry_record.append({"day": sim.calendar.day, "kind": "certified_death", "who": ["a2"], "detail": "", "refs": {}})
	assert_eq(Career.marks(sim, 1)["deaths"], "poor", "two under the clerk's signature: a death at a certified rank counts")
	sim.inquiry_record.append({"day": sim.calendar.day, "kind": "certified_death", "who": ["a1"], "detail": "", "refs": {}})
	assert_eq(int(Career.deaths_in(sim, 1)["underrated"]), 2, "each person once")
	assert_eq(Career.deaths_in(sim, 2), {"all": 0, "underrated": 0}, "only the month's own")


func test_the_profit_part_follows_its_table() -> void:
	var sim := _sim()
	_to_month_end(sim)
	_set_month(sim, 2, "good", 0)
	assert_eq(Career.marks(sim, 1)["profit"], "good", "the desk ended the month above where it began")
	_set_month(sim, 2, "fair", 0)
	assert_eq(Career.marks(sim, 1)["profit"], "fair", "no better")
	_set_month(sim, 2, "good", 0)
	sim.money.desk_budget = -1
	assert_eq(Career.marks(sim, 1)["profit"], "poor", "in debt at the month's end, however it got there")


func test_the_reputation_part_follows_its_table() -> void:
	var sim := _sim()
	_to_month_end(sim)
	for case: Array in [[5, "good"], [4, "fair"], [-4, "fair"], [-5, "poor"]]:
		_set_view(sim, int(case[0]))
		assert_eq(Career.marks(sim, 1)["reputation"], case[1], "an average view of %d" % case[0])


func test_the_result_follows_its_table() -> void:
	var tuning := H.brief_tuning()
	var cases := [
		[["good", "good", "fair", "fair"], "good"],
		[["good", "good", "good", "good"], "good"],
		[["good", "fair", "fair", "fair"], "fair"],
		[["good", "good", "good", "poor"], "fair"],
		[["good", "good", "poor", "poor"], "poor"],
		[["fair", "fair", "fair", "fair"], "fair"],
	]
	for case: Array in cases:
		var parts := {}
		for i: int in range(4):
			parts[Career.PARTS[i]] = case[0][i]
		assert_eq(Career.result_of(parts, tuning), case[1], str(case[0]))


func test_a_mark_against_lowers_one_part_at_the_next_review_only() -> void:
	var parts := {"quota": "good", "deaths": "good", "profit": "fair", "reputation": "fair"}
	assert_eq(Career.lowered(parts), "profit", "the first fair")
	assert_eq(parts["profit"], "poor")
	parts = {"quota": "good", "deaths": "good", "profit": "good", "reputation": "good"}
	assert_eq(Career.lowered(parts), "quota", "else the first good")
	assert_eq(parts["quota"], "fair")
	parts = {"quota": "poor", "deaths": "poor", "profit": "poor", "reputation": "poor"}
	assert_eq(Career.lowered(parts), "", "nothing lower than poor")

	var sim := _sim()
	_to_month_end(sim)
	_set_month(sim, 4, "good", 0)
	sim.marks_against = 2
	sim.end_day()
	var first: Dictionary = sim.reviews[0]
	assert_eq(first["marked"], "reputation", "the one fair part, however many marks")
	assert_eq(first["parts"]["reputation"], "poor")
	assert_eq(first["result"], "fair", "good without the mark")
	assert_eq(sim.marks_against, 0, "cleared at the review")
	_to_month_end(sim)
	_set_month(sim, 4, "good", 0)
	sim.end_day()
	assert_eq(sim.reviews[1]["marked"], "")
	assert_eq(sim.reviews[1]["result"], "good", "the next review is not touched")


func test_good_months_earn_a_rank_and_what_the_rank_sets_follows() -> void:
	var sim := _sim()
	assert_eq([sim.clerk_rank, Career.title(sim), Career.authority(sim), Career.quota(sim), Career.commission(sim, 5),
		Honesty.read_score(sim)], [0, "Junior clerk", "F", 3, 5, 0])
	_good_month(sim)
	assert_eq(sim.clerk_rank, 0, "one good review is not enough")
	assert_eq(sim.good_reviews, 1)
	_good_month(sim)
	assert_eq(sim.clerk_rank, 1, "promoted after career.goods_to_rise good reviews")
	assert_eq(sim.good_reviews, 0, "counted again from the change of rank")
	assert_eq([Career.title(sim), Career.authority(sim), Career.quota(sim), Career.commission(sim, 5),
		Honesty.read_score(sim)], ["Clerk", "E", 3, 6, 12])
	assert_true(sim.reviews[1]["promoted"])
	_good_month(sim)
	_poor_month(sim)
	assert_eq(sim.clerk_rank, 1, "good reviews need not be in a row")
	_good_month(sim)
	assert_eq(sim.clerk_rank, 2)
	assert_eq([Career.title(sim), Career.authority(sim), Career.quota(sim), Career.commission(sim, 5),
		Honesty.read_score(sim)], ["Senior clerk", "D", 4, 6, 14])
	assert_eq(int(sim.week_summary(1)["quota"]), 3, "a week keeps the quota of the rank held that month")
	assert_eq(int(sim.week_summary(sim.weeks.size() - 1)["quota"]), 3, "and the month just reviewed too")
	assert_eq(int(sim.week_summary(sim.weeks.size())["quota"]), 4, "a new month's week has the new rank's")
	assert_eq(int(sim.month_summary(3)["weeks"][0]["quota"]), 3)
	assert_eq(sim.events.of_type(Career.PROMOTED).size(), 2)


func test_poor_months_give_warnings_then_end_the_campaign() -> void:
	var sim := _sim()
	_poor_month(sim)
	assert_eq(sim.warnings, 1)
	assert_true(sim.reviews[0]["warned"])
	assert_false(sim.campaign_over)
	_poor_month(sim)
	assert_eq(sim.warnings, 2)
	assert_true(sim.month_summary(2)["review"]["follows"].has(sim.data.reports["review"]["follows"]["notice"]),
		"two warnings standing is formal notice")
	assert_false(sim.campaign_over)
	sim.take_notices()
	_poor_month(sim)
	assert_true(sim.reviews[2]["dismissed"])
	assert_true(sim.campaign_over, "a third warning is dismissal, which ends the campaign")
	assert_eq(sim.calendar.month(), 3, "three months into six")
	var types: Array = sim.take_notices().map(func(notice: Dictionary) -> String: return str(notice["type"]))
	assert_true(types.has("month_summary") and types.has("campaign_summary"))
	assert_eq(sim.end_day()["ok"], false, "nothing more happens")
	assert_eq(sim.events.of_type(Career.WARNED).size(), 3)


func test_a_good_review_strikes_off_a_warning() -> void:
	var sim := _sim()
	_poor_month(sim)
	_poor_month(sim)
	_good_month(sim)
	assert_eq(sim.warnings, 1)
	assert_true(sim.reviews[2]["cleared"])
	_poor_month(sim)
	assert_eq(sim.warnings, 2)
	assert_false(sim.campaign_over, "struck off, so two stand, not three")


func test_a_promotion_and_a_warning_are_news_in_the_hall() -> void:
	var sim := _sim({"gossip.enabled": true})
	_good_month(sim)
	_good_month(sim)
	var promoted: Dictionary = sim.events.of_type(Career.PROMOTED)[0]
	assert_eq(promoted["facts"], {"title": "Clerk"})
	assert_eq(promoted["people"][EventLog.CLERK], "promoted")
	assert_true(EventLog.is_tellable(Career.PROMOTED) and EventLog.is_tellable(Career.WARNED))
	assert_true(sim.knowledge.knows_event(int(promoted["id"])), "on the clerk's file")
	var hall: Array = []
	for id: Variant in promoted["people"]:
		if promoted["people"][id] == "in_hall":
			hall.append(str(id))
	assert_gt(hall.size(), 0, "everyone in town heard it in the hall")
	var someone := sim.find_adventurer(str(hall[0]))
	assert_true(someone.memories.any(func(memory: Dictionary) -> bool: return int(memory["event"]) == int(promoted["id"])))
	assert_eq(int(EventLog.reputation_of(Career.PROMOTED, {})["others"]), 1)
	assert_eq(int(EventLog.reputation_of(Career.WARNED, {})["others"]), -1)
	assert_false(EventLog.reputation_moves(Career.PROMOTED), "it counts toward the view, and moves no trust")


func test_the_month_summary_shows_the_review_in_words() -> void:
	var sim := _sim()
	_to_month_end(sim)
	_set_month(sim, 4, "good", -10)
	sim.end_day()
	var notice: Dictionary = {}
	for each: Dictionary in sim.take_notices():
		if each["type"] == "month_summary":
			notice = each
	var review: Dictionary = notice["summary"]["review"]
	var words: Dictionary = sim.data.reports["review"]
	assert_eq(review["result"], "fair")
	assert_eq(review["result_words"], words["results"]["fair"])
	assert_eq(review["parts"].map(func(part: Dictionary) -> String: return part["mark"]), ["good", "good", "good", "poor"])
	assert_eq(review["parts"][3]["words"], words["parts"]["reputation"]["poor"])
	assert_eq(review["follows"], ["Your rank: Junior clerk."])
	assert_false(JSON.stringify(review).contains("-10"), "the view is shown as a mark, never a number")
	var text := "\n".join(PackedStringArray(Summary.month_lines(notice["summary"])))
	assert_string_contains(text, words["parts"]["reputation"]["poor"])


func test_with_the_career_off_there_is_no_review_and_the_rank_holds() -> void:
	var sim := _sim({"career.enabled": false, "clerk.start_rank": 2})
	_good_month(sim)
	_good_month(sim)
	assert_eq(sim.reviews, [] as Array[Dictionary])
	assert_eq(sim.clerk_rank, 2)
	assert_false(sim.month_summary(1).has("review"), "a month's summary is as it was")
	assert_eq([Career.authority(sim), Career.quota(sim), Career.commission(sim, 5)], ["D", 4, 6],
		"the rank still sets the authority, the quota and the commission")


func test_the_career_is_saved() -> void:
	var sim := _sim()
	_good_month(sim)
	_poor_month(sim)
	var loaded := Simulation.from_save(sim.data, bytes_to_var(var_to_bytes(sim.snapshot())))
	assert_eq([loaded.good_reviews, loaded.warnings, loaded.clerk_rank], [1, 1, 0])
	assert_eq(loaded.reviews, sim.reviews)
	assert_eq(loaded.month_summary(2)["review"], sim.month_summary(2)["review"])
