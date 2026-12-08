extends SceneTree
## Plays the campaign with random legal actions and prints every weekly,
## monthly and campaign summary. Run it from the project folder:
##
##   godot --headless -s tools/play_month.gd --path . -- --seed=42 --months=3
##
## The seed is optional and defaults to 1. --months overrides the campaign's
## length from tuning.json. --lines adds the line report: lines never said,
## lines heard again too soon, and how much of the cast's talk came from the
## fallbacks. The same seed always prints the same campaign. After the
## summaries come the infirmary's figures and the exams: sat by rank and
## where, passed, deaths in exams, and the examiner's seats filled. Then the
## Infirmary's and the exams' events (step A): how many of each the campaign
## wrote, and how many deaths in town someone grieved.
##
## --tutorial begins the campaign with the outgoing clerk's last week (the
## tutorial), played by the same careless clerk, and adds that week's report:
## the candles used on each of its days, who was hurt, and that nobody died.

const RandomPlayer := preload("res://tools/random_player.gd")
const LineReport := preload("res://tools/line_report.gd")


func _init() -> void:
	var seed_value := 1
	var months := -1
	var lines := false
	var tutorial := false
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--lines":
			lines = true
		if arg == "--tutorial":
			tutorial = true
		if arg.begins_with("--seed="):
			seed_value = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--months="):
			months = int(arg.trim_prefix("--months="))

	var data := GameData.load_default()
	if months > 0:
		data.tuning = data.tuning.with_overrides({"calendar.months_in_campaign": months})
	var problems := data.validate()
	for problem: String in problems:
		push_error(problem)

	var sim := Simulation.new(data, seed_value, true, tutorial)
	var player := RandomPlayer.new(seed_value)
	print("Playing %d months of %d days with seed %d%s." % [
		sim.calendar.months_in_campaign, sim.calendar.days_in_month, seed_value,
		", beginning with the tutorial week" if tutorial else ""])
	var week_one: Array[String] = []
	if tutorial:
		week_one = play_tutorial_week(sim, player)
	player.play_campaign(sim)
	for line: String in week_one:
		print(line)

	for notice: Dictionary in sim.take_notices():
		print("")
		if notice["type"] == "week_summary":
			print("\n".join(PackedStringArray(Summary.week_lines(notice["summary"]))))
		elif notice["type"] == "month_summary":
			print("\n".join(PackedStringArray(Summary.month_lines(notice["summary"]))))
		elif notice["type"] == "campaign_summary":
			print("\n".join(PackedStringArray(Summary.campaign_lines(notice["summary"]))))
	print("")
	var debug := sim.debug_view()
	print("Infirmary: %d bed-nights over %d days (%.1f beds a night), %d deaths in town, %d conditions hidden at debrief." % [
		int(debug["bed_nights"]), sim.calendar.day, float(debug["bed_nights"]) / float(sim.calendar.day),
		int(debug["deaths_in_town"]), int(debug["hidden_at_debrief"])])
	for line: String in exam_lines(sim):
		print(line)
	for line: String in event_lines(sim):
		print(line)
	print("Actions taken: %d" % sim.action_log.size())
	if lines:
		print("")
		print("\n".join(PackedStringArray(LineReport.build(sim))))
	quit(0 if problems.is_empty() else 1)


## Plays the tutorial week with a random player and returns its report: the
## candles used on each day of it, how the week left the roster, and whether
## the guide has gone.
static func play_tutorial_week(sim: Simulation, player: RandomPlayer) -> Array[String]:
	var ob: Onboarding = sim.onboarding
	var lines: Array[String] = []
	if ob == null:
		return lines
	var used := PackedStringArray()
	while ob.active and not sim.campaign_over:
		var day := sim.calendar.day
		player.play_day(sim)
		# The candles left as the day ended are in the week's own record.
		used.append("day %d: %d of %d" % [day, int(ob.days_used.get(day, 0)), sim.calendar.slots_per_day])
	var dead := 0
	var hurt := 0
	for adventurer: Adventurer in sim.adventurers:
		dead += 0 if adventurer.alive else 1
		hurt += 1 if adventurer.alive and adventurer.condition != Adventurer.Condition.HEALTHY else 0
	var settled := {}
	for lesson_id: String in ob.lesson_state:
		var state := Lessons.state_of(ob, lesson_id)
		settled[state] = int(settled.get(state, 0)) + 1
	lines.append("Tutorial week, candles used: %s." % ", ".join(used))
	lines.append("Tutorial week, mode %s: %d dead, %d hurt, %d pages in the crib book, lessons %s; the guide %s." % [
		ob.mode if not ob.mode.is_empty() else "not chosen", dead, hurt, ob.crib.size(), settled,
		"has gone" if ob.guide_at == "gone" else "is still here"])
	return lines


## The events of the Infirmary and exams: each new type by where it
## happened, how many the clerk does not know of, the deaths in town by where,
## the hurts in exams, and how many deaths in town left someone grieving.
static func event_lines(sim: Simulation) -> Array[String]:
	var counts := {}
	var unknown := 0
	for event: Dictionary in sim.events.events:
		var type := str(event["type"])
		var where := str((event["facts"] as Dictionary).get("where", ""))
		if ["condition_found", "treated", "overruled_infirmary", "condition_worsened"].has(type) \
				or (["died", "hurt"].has(type) and not where.is_empty()):
			var key := "%s|%s" % [type, where]
			counts[key] = int(counts.get(key, 0)) + 1
			if not sim.knowledge.knows_event(int(event["id"])):
				unknown += 1
	var by_where := func(type: String) -> String:
		var total := 0
		var parts := PackedStringArray()
		for key: Variant in counts:
			if str(key).get_slice("|", 0) == type:
				total += int(counts[key])
				if not str(key).get_slice("|", 1).is_empty():
					parts.append("%s %d" % [str(key).get_slice("|", 1), int(counts[key])])
		parts.sort()
		return "%d%s" % [total, " (%s)" % ", ".join(parts) if not parts.is_empty() else ""]
	var debug := sim.debug_view()
	var lines: Array[String] = []
	lines.append("Events: %s conditions found, %s treated, %s signed fit over her advice, %s worse, %d of them unknown to you." % [
		by_where.call("condition_found"), by_where.call("treated"), by_where.call("overruled_infirmary"),
		by_where.call("condition_worsened"), unknown])
	lines.append("Deaths in town: %s, %d of them grieved. Hurt in exams: %s." % [by_where.call("died"),
		int(debug.get("grieved_in_town", 0)), by_where.call("hurt")])
	return lines


## The staff's stories (R8): each member's beats in the order they came,
## the scene still waiting, the bias rules their story switched off, and the
## retired taken on as staff.
static func staff_lines(sim: Simulation) -> Array[String]:
	var lines: Array[String] = []
	for id: String in ["margery_thole", "jory_brask", "hugh_tallis", "mirabel_lune", "thava_sorn"]:
		var member: Staff = sim.staff.get(id)
		if member == null:
			continue
		var titles := PackedStringArray()
		for fired: String in member.fired_beats:
			titles.append(str(StaffStory.beat_of(member.def, fired.get_slice("|", 0)).get("title", fired)))
		var off := PackedStringArray(member.bias_off)
		for rule: Variant in member.bias_off_for:
			off.append("%s for %s" % [rule, ", ".join(PackedStringArray(member.bias_off_for[rule]))])
		lines.append("%s: %s%s%s%s." % [member.short_name, ", ".join(titles) if not titles.is_empty() else "no beats",
			"; waiting: %s" % member.scene.get("title", "") if not member.scene.is_empty() else "",
			"; bias off: %s" % ", ".join(off) if not off.is_empty() else "", "; gone" if member.gone else ""])
	for row: Dictionary in sim.successors:
		lines.append("Successor: %s, %s." % [sim.staff[str(row["id"])].name, str(row["kind"]).replace("_", " ")])
	var linna := sim.find_adventurer("linna_kesh")
	if linna != null:
		lines.append("Linna Kesh ended at %s (Mirabel's patronage waits for C); Jory's bouts called right: %d." % [
			sim.data.rank_letter(linna.true_rank), sim.staff["jory_brask"].count("bouts_called_right")])
	return lines


## The Magic Room (R7): readings by kind and those refused, things
## appraised and found cursed, curses lent out, accidents in readings and
## training and the deaths among them, magic training weeks, and the week
## the wards lapsed, if they did.
static func magic_lines(sim: Simulation) -> Array[String]:
	var lines: Array[String] = []
	if not bool(sim.tuning.value("magic.enabled")):
		return lines
	var readings := {"font": 0, "circle": 0, "lantern": 0}
	var accidents := 0
	var deaths := 0
	for run: TestRun in sim.runs:
		if run.kind != "reading":
			continue
		readings[run.def_id] = int(readings[run.def_id]) + 1
		var accident: Dictionary = run.result.get("accident", {})
		if not accident.is_empty():
			accidents += 1
			if bool(accident.get("died", false)):
				deaths += 1
	var refused := 0
	var magic_weeks := 0
	for event: Dictionary in sim.events.events:
		var facts: Dictionary = event["facts"]
		if event["type"] == "refused_room" and str(facts.get("purpose", "")) == "reading":
			refused += 1
		if event["type"] == "trained_week" and str(facts.get("room", "")) == "magic":
			magic_weeks += 1
			if str(facts["result"]).begins_with("accident"):
				accidents += 1
				if str(facts["result"]) == "accident_death":
					deaths += 1
	var appraised := 0
	var cursed := 0
	for entry: Dictionary in sim.armoury:
		if bool(entry.get("appraised", false)):
			appraised += 1
			if bool(sim.data.item_def(str(entry["item"])).get("cursed", false)):
				cursed += 1
	var curses_lent := 0
	for adventurer: Adventurer in sim.adventurers:
		for cond: Dictionary in adventurer.conditions:
			if cond["id"] == "curse" and str(cond.get("source", "")).begins_with("item:"):
				curses_lent += 1
	var lapsed := ""
	for row: Dictionary in sim.ward_ledger:
		if not bool(row["held"]):
			lapsed = ", the wards lapsed in week %d (month %d)" % [int(row["week"]), sim.calendar.month_of_week(int(row["week"]))]
			break
	lines.append("Magic Room: %d readings (Font %d, Circle %d, Lantern %d), %d refused, %d appraised (%d cursed), %d curses lent out, %d magic training weeks, %d accidents (%d deaths)%s." % [
		int(readings["font"]) + int(readings["circle"]) + int(readings["lantern"]), readings["font"], readings["circle"],
		readings["lantern"], refused, appraised, cursed, curses_lent, magic_weeks, accidents, deaths,
		lapsed if not lapsed.is_empty() else ", the wards held"])
	return lines


## The exams sat by rank and venue, how many passed and died, and for each of
## the examiner's visits the seats filled, how many were yours, and who waited.
static func exam_lines(sim: Simulation) -> Array[String]:
	var by_rank := {}
	var passed := 0
	var deaths := 0
	var called := 0
	var exams := 0
	var tests := 0
	var tests_hurt := 0
	var tests_by := {}
	for run: TestRun in sim.runs:
		if run.kind == "test":
			tests += 1
			tests_by[run.attribute] = int(tests_by.get(run.attribute, 0)) + 1
			if run.worst_harm > 0:
				tests_hurt += 1
			continue
		if run.kind != "exam":
			continue
		exams += 1
		var key := "%s %s" % [sim.data.rank_letter(run.rank), run.venue]
		by_rank[key] = int(by_rank.get(key, 0)) + 1
		if run.result.is_empty():
			continue
		if bool(run.result["passed"]) and not bool(run.result["called"]):
			passed += 1
		if bool(run.result["called"]):
			called += 1
		if run.worst_harm >= 3:
			deaths += 1
	var sat := PackedStringArray()
	for letter: String in sim.data.ranks:
		for venue: String in ["guild", "away"]:
			var key := "%s %s" % [letter, venue]
			if by_rank.has(key):
				sat.append("%s %d%s" % [letter, by_rank[key], " (quarry)" if venue == "away" else ""])
	var lines: Array[String] = []
	lines.append("Exams: %d sat (%s), %d passed, %d stopped, %d deaths in exams." % [exams,
		", ".join(sat) if not sat.is_empty() else "none", passed, called, deaths])
	var by_attribute := PackedStringArray()
	for attribute_name: String in Attributes.NAMES:
		if tests_by.has(attribute_name):
			by_attribute.append("%s %d" % [attribute_name.capitalize(), tests_by[attribute_name]])
	lines.append("Attribute tests: %d sat (%s), %d hurt in them." % [tests,
		", ".join(by_attribute) if not by_attribute.is_empty() else "none", tests_hurt])
	var weeks := 0
	var gains := 0
	var strains := 0
	var retrained := 0
	for event: Dictionary in sim.events.events:
		if event["type"] != "trained_week":
			continue
		weeks += 1
		match str(event["facts"]["result"]):
			"up", "skill_up":
				gains += 1
			"strained":
				strains += 1
			"retrained":
				retrained += 1
	lines.append("Training: %d trainee-weeks, %d gains, %d strains, %d retrained, %d sparring pairs." % [weeks, gains,
		strains, retrained, sim.spar_weeks.size()])
	var drills := 0
	var party_exams := 0
	var suppers := 0
	var drill_hurt := 0
	for run: TestRun in sim.runs:
		if run.kind == "drill":
			drills += 1
		elif run.kind == "party_exam":
			party_exams += 1
		if run.kind in ["drill", "party_exam"] and run.worst_harm > 0:
			drill_hurt += 1
	for event: Dictionary in sim.events.events:
		if event["type"] == "drill_run" and str(event["facts"].get("drill", "")) == "Supper":
			suppers += 1
	lines.append("Drills: %d drilled, %d hurt in them, %d suppers watched, %d party exams, %d chartered%s." % [drills,
		drill_hurt, suppers, party_exams, sim.charters.size(),
		" (%s)" % ", ".join(PackedStringArray(sim.charters.map(func(charter: Dictionary) -> String: return str(charter["name"]))))
			if not sim.charters.is_empty() else ""])
	lines.append_array(magic_lines(sim))
	lines.append_array(staff_lines(sim))
	if bool(sim.tuning.value("living.enabled")):
		# Your room (L7): the purse at the end, what is owed, and what was bought.
		var bought := PackedStringArray(sim.furnishings.map(func(owned: Dictionary) -> String:
			var name := str(sim.data.furnishings[str(owned["id"])]["name"])
			return name.left(1).to_lower() + name.substr(1)))
		lines.append("Your room: purse %d copper at the end, %d owed in arrears; furnishings: %s." % [sim.money.purse,
			sim.arrears, ", ".join(bought) if not bought.is_empty() else "none"])
	for start: Variant in sim.visits:
		var visit: Dictionary = sim.visits[start]
		var seats := 0
		var yours := 0
		for day: Variant in visit["seats"]:
			for row: Dictionary in visit["seats"][day]:
				seats += 1
				if row["desk"] == "you":
					yours += 1
		lines.append("Examiner, days %d to %d: %d seats filled, %d of them yours, %d waiting for her next visit." % [
			visit["start_day"], visit["end_day"], seats, yours, (visit["waiting"] as Array).size()])
	return lines
