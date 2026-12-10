extends GutTest
## The visiting examiner (EXM-19, EXM-20, PLY-7): her visits and notices,
## nominations, the other desks, seniority and seats, exams at the quarry and
## coming home, her rules, arguing, petitions, and the campaign's end.

const H := preload("res://tests/helpers.gd")

## A six-month campaign (the fixture's is one), every request followed.
const SIX := {"calendar.months_in_campaign": 6, "requests.follow_base": 100}
## Every round won, or every round lost, and no harm at the quarry.
const WIN := {"exams.base": 1000, "exams.chance_max": 100}
const LOSE := {"exams.base": -1000, "exams.chance_min": 0,
	"exams.harm_away": [[0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]]}


func _sim(people: Array, overrides: Dictionary = {}) -> Simulation:
	var all := SIX.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim({}, people, all)


func test_she_comes_at_the_end_of_month_3_announced_a_month_ahead() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	H.end_days_until(sim, 49)
	assert_false(sim.view()["examiner"]["announced"])
	sim.take_notices()
	sim.end_day()
	var examiner: Dictionary = sim.view()["examiner"]
	assert_true(examiner["announced"])
	assert_eq(examiner["start_day"], 78)
	assert_eq(examiner["end_day"], 84)
	assert_eq(examiner["start_day_of_month"], 22)
	assert_eq(examiner["close_day"], 77)
	assert_true(examiner["open"])
	assert_true(sim.take_notices().any(func(notice: Dictionary) -> bool: return notice["type"] == "examiner_visit"))


func test_nominating_is_stamped_once_each_for_c_b_or_a_while_open() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")])
	assert_false(sim.nominate("a1", "C")["ok"], "not before the notice")
	H.end_days_until(sim, 52)
	var slots := sim.calendar.slots_left
	assert_false(sim.nominate("a1", "D")["ok"], "D is sat in the guild")
	assert_false(sim.nominate("a1", "S")["ok"], "S is by petition")
	assert_true(sim.nominate("a1", "C")["ok"])
	assert_eq(sim.calendar.slots_left, slots - 1)
	assert_false(sim.nominate("a1", "B")["ok"], "one nomination each per visit")
	assert_eq(sim.view()["examiner"]["nominations"].size(), 1)
	H.end_days_until(sim, 78)
	assert_false(sim.nominate("a1", "C")["ok"], "closed the day before she comes")


func test_seniority_counts_quests_weeks_and_years_before() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D", {"years_adventuring": 2})])
	var adventurer := sim.find_adventurer("a1")
	adventurer.completed_quests = 3
	H.end_days_until(sim, 15)
	assert_eq(sim.seniority(adventurer), 3 * 4 + 2 + 2 * 2)


func test_the_seat_list_puts_a_first_then_c_and_b_by_seniority() -> void:
	var people: Array = []
	for i: int in range(1, 6):
		people.append(H.adventurer("a%d" % i, "Fighter", "B"))
	var sim := _sim(people, {"desks.nominees_min": 0, "desks.nominees_max": 0})
	H.end_days_until(sim, 52)
	sim.nominate("a1", "A")
	for i: int in range(2, 6):
		sim.find_adventurer("a%d" % i).completed_quests = i
		sim.nominate("a%d" % i, "C")
	sim.take_notices()
	H.end_days_until(sim, 78)
	var visit: Dictionary = sim.visits[78]
	assert_eq((visit["seats"][78] as Array).size(), 1, "an A exam has the day to itself")
	assert_eq(visit["seats"][78][0]["id"], "a1")
	assert_eq((visit["seats"][79] as Array).map(func(row: Dictionary) -> String: return row["id"]), ["a5", "a4", "a3"],
		"three a day, most senior first")
	assert_eq(visit["seats"][80][0]["id"], "a2")
	var list := sim.take_notices().filter(func(notice: Dictionary) -> bool: return notice["type"] == "seat_list")
	assert_eq(list.size(), 1)


func test_ties_go_to_the_earliest_nomination() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "C"), H.adventurer("a2", "Fighter", "C"),
		H.adventurer("a3", "Fighter", "C"), H.adventurer("a4", "Fighter", "C")],
		{"desks.nominees_min": 0, "desks.nominees_max": 0, "examiner.seats_per_day": 1, "examiner.visit_days": 3})
	H.end_days_until(sim, 54)
	for id: String in ["a3", "a1", "a2"]:
		sim.nominate(id, "B")
	H.end_days_until(sim, 82)
	var seats: Dictionary = sim.visits[82]["seats"]
	assert_eq([seats[82][0]["id"], seats[83][0]["id"], seats[84][0]["id"]], ["a3", "a1", "a2"])


func test_the_other_desks_field_nominees_who_compete_for_seats() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")], {"desks.nominees_min": 2, "desks.nominees_max": 2})
	H.end_days_until(sim, 78)
	var visit: Dictionary = sim.visits[78]
	var nominees: Array = visit["desk_nominees"]
	assert_eq(nominees.size(), 6, "two from each of three desks")
	assert_true(nominees.any(func(row: Dictionary) -> bool: return row["desk"] == "Fenn Odo"))
	var names := {}
	for row: Dictionary in nominees:
		names[row["name"]] = true
	assert_eq(names.size(), 6, "no two the same")


func test_a_candidate_sits_at_the_quarry_and_comes_home_certified() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")], WIN.merged({"desks.nominees_min": 0, "desks.nominees_max": 0}))
	H.end_days_until(sim, 52)
	var budget := sim.money.desk_budget
	sim.nominate("a1", "C")
	H.end_days_until(sim, 78)
	var adventurer := sim.find_adventurer("a1")
	assert_eq(adventurer.place, Adventurer.Place.AWAY, "off to the quarry")
	assert_eq(sim.money.desk_budget, budget - 40, "the desk pays on the day")
	var away: Array = sim.view()["examiner"]["away"]
	assert_eq(away.size(), 1)
	assert_eq(away[0]["return_day"], 80)
	assert_eq(sim.data.rank_letter(adventurer.rank_on_file), "D", "nothing on file until she reports")
	sim.take_notices()
	H.end_days_until(sim, 80)
	assert_eq(adventurer.place, Adventurer.Place.IN_TOWN)
	assert_eq(sim.adventurer_view(adventurer)["rank_line"], "C, certified day 80, signed T. Sorn")
	assert_true(sim.take_notices().any(func(notice: Dictionary) -> bool: return notice["type"] == "exam_report"))


func test_someone_away_on_their_seat_day_misses_it() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")], {"desks.nominees_min": 0, "desks.nominees_max": 0})
	H.end_days_until(sim, 52)
	sim.nominate("a1", "C")
	H.end_days_until(sim, 77)
	sim.find_adventurer("a1").place = Adventurer.Place.AWAY
	sim.end_day()
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.contains("was not here for their seat")))


func test_runs_away_at_the_campaigns_end_come_home_on_the_last_day() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")], WIN.merged({"desks.nominees_min": 0, "desks.nominees_max": 0,
		"examiner.visit_days": 1}))
	H.end_days_until(sim, 165)
	sim.nominate("a1", "C")
	H.end_days_until(sim, 168)
	assert_eq(sim.find_adventurer("a1").place, Adventurer.Place.AWAY, "sat it on the last day, due back after")
	sim.end_day()
	assert_true(sim.campaign_over)
	assert_eq(sim.find_adventurer("a1").place, Adventurer.Place.IN_TOWN)
	assert_true(sim.find_adventurer("a1").is_examined())


func test_her_nerve_and_no_excuses_rules() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D", {"temperament": {"courage": 80}}),
		H.adventurer("a2", "Wizard", "D", {"explains": true})])
	for id: String in ["a1", "a2"]:
		var run := sim._book_exam(sim.find_adventurer(id), "C", "clerk", "desk")
		run.state = "running"
		run.in_part = 5
		run.set_won = [3] as Array[int]
		sim._score_run(run)
		if id == "a1":
			assert_eq(run.result["margin"], 1, "nerve gains a step")
			assert_true((run.result["reasons"] as Array).has("Nerve."))
		else:
			assert_eq(run.result["margin"], -1, "explaining loses one")


func test_she_stops_c_only_at_badly_hurt_and_a_never() -> void:
	var hurt := LOSE.duplicate()
	hurt["exams.harm_away"] = [[100, 0, 0], [100, 0, 0], [100, 0, 0], [100, 0, 0]]
	var sim := _sim([H.adventurer("a1", "Fighter", "C")], hurt)
	var run := sim._book_exam(sim.find_adventurer("a1"), "C", "clerk", "desk")
	for i: int in range(3):
		sim._step(run, false)
	assert_true(run.is_open(), "hurt three times, and still going")
	var badly := LOSE.duplicate()
	badly["exams.harm_away"] = [[0, 100, 0], [0, 100, 0], [0, 100, 0], [0, 100, 0]]
	var second := _sim([H.adventurer("a1", "Fighter", "C"), H.adventurer("a2", "Fighter", "A")], badly)
	var c_run := second._book_exam(second.find_adventurer("a1"), "C", "clerk", "desk")
	second._step(c_run, false)
	assert_eq(c_run.called_by, "thava_sorn")
	var a_run := second._book_exam(second.find_adventurer("a2"), "A", "clerk", "desk")
	for i: int in range(6):
		second._step(a_run, false)
	assert_eq(a_run.called_by, "", "she never stops an A exam")


func test_arguing_a_result_costs_her_trust_and_changes_nothing() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D")], LOSE.merged({"desks.nominees_min": 0, "desks.nominees_max": 0}))
	H.end_days_until(sim, 52)
	sim.nominate("a1", "C")
	H.end_days_until(sim, 80)
	var results: Array = sim.view()["examiner"]["results"]
	assert_eq(results.size(), 1)
	var examiner: Staff = sim.staff["thava_sorn"]
	var trust := examiner.trust
	var argued := sim.argue_result(int(results[0]["run_id"]))
	assert_true(argued["ok"])
	assert_eq(argued["line"], "You weren't there. I was.")
	assert_eq(examiner.trust, trust - 5)
	assert_eq(sim.data.rank_letter(sim.find_adventurer("a1").certified_rank), "D", "the result stands")
	assert_false(sim.argue_result(int(results[0]["run_id"]))["ok"], "once")


func test_a_petition_needs_an_a_certificate_and_seats_an_s_exam_alone() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "A"), H.adventurer("a2", "Fighter", "B")],
		{"desks.nominees_min": 0, "desks.nominees_max": 0})
	assert_false(sim.petition("a2")["ok"], "B is not enough")
	sim.find_adventurer("a1").completed_at_rank = {"A": 3}
	assert_true(sim.petition("a1")["ok"])
	H.end_days_until(sim, 52)
	sim.nominate("a2", "C")
	H.end_days_until(sim, 78)
	var seats: Dictionary = sim.visits[78]["seats"]
	assert_eq(seats[78].size(), 1)
	assert_eq(seats[78][0]["rank"], "S")
	assert_eq(seats[79][0]["id"], "a2")


func test_someone_ambitious_asks_to_be_put_forward_while_nominations_are_open() -> void:
	var sim := _sim([H.adventurer("a1", "Fighter", "D", {"temperament": {"ambition": 90},
		"inventory": [{"item": "Coin", "value": 100}]})],
		{"work_requests.chance_percent": 100, "exams.ask_percent": 100, "work_requests.cooldown_days": 1})
	H.end_days_until(sim, 53)
	var key := Simulation.request_key("a1")
	assert_eq(sim.request_exams.get("a1", ""), "C")
	sim.choose(key, "grant_exam")
	var mine: Array = sim.view()["examiner"]["nominations"]
	assert_eq(mine.size(), 1)
	assert_eq(mine[0]["by"], "self")


## The game's own tuning (The Drive's records, P-3): her second visit moves to
## days 120 to 126, when the proving ground job has her arrive, and there is
## none in the week of the Drive's night (day 164). With visit_end_days empty
## she comes at the end of every third month, as the brief's tuning has it.
func test_the_game_lists_her_visits_for_the_drive() -> void:
	var game := Tuning.from_file("res://data/tuning.json")
	var visits := []
	for month: int in range(1, 8):
		var visit := Exams.visit_in_month(game, 28, month)
		if not visit.is_empty():
			visits.append([visit["month"], visit["start_day"], visit["end_day"], visit["notice_day"]])
	assert_eq(visits, [[3, 78, 84, 50], [5, 120, 126, 92]])
	assert_eq(game.get_int("calendar.months_in_campaign"), 7, "seven months, with the Drive's night on day 164 (PB66)")
	var listless := game.with_overrides({"examiner.visit_end_days": []})
	assert_eq(Exams.visit_in_month(listless, 28, 6)["start_day"], 162)
	assert_true(Exams.visit_in_month(listless, 28, 5).is_empty())
