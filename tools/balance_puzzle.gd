extends RefCounted
## The balance tool's dispatch puzzle (K1; docs/design/dispatch-puzzle-build-brief.md,
## 6.6), run by tools/balance_sim.gd for "--rules puzzle". The roster's
## parties mean nothing under the puzzle: their kinds are built from the old
## tag ratings. So for every quest this builds three parties of people made
## for the run, each a member per slot of the slip's party size (within its
## limits), with nothing but skill levels to their names:
##
##   fair   every line covered at its level, the slip's own and the road's
##   thin   as fair, the first line that stakes the job one level short
##   weak   as fair, a gap where the first line that stakes blood was (the
##          job's line if none does), its tag held by nobody
##
## and resolves each the options' number of times through Resolver. It
## reports, for each kind: completed, each stake failed, hurt, deaths and
## days away; and the brief's targets against today's figures: a fair party
## completes every time, a thin one within 8 points of today's fair, and a
## weak one dies no more often than today's weak.

const KINDS: Array[String] = ["fair", "thin", "weak"]
const KIND_ABOUT := {
	"fair": "every line covered at its level, the road's included",
	"thin": "as fair, the first line that stakes the job one level short",
	"weak": "as fair, a gap where the first line that stakes blood was (the job's if none)",
}
## How many points below today's fair a thin party may complete.
const THIN_POINTS := 8.0


## Plays every quest's three parties. data.tuning: the puzzle rule set's.
## Returns {"rows": {kind: row}, "quests": count}.
static func run(options: Dictionary, data: GameData, quest_list: Array[Quest]) -> Dictionary:
	var rows := {}
	for kind: String in KINDS:
		rows[kind] = _empty_row()
	for quest: Quest in quest_list:
		for kind: String in KINDS:
			var members := party(quest, kind, data)
			if members.is_empty():
				continue
			var talents := Talents.combine(members, data)
			for run_index: int in range(int(options["runs"])):
				var rng := RandomNumberGenerator.new()
				rng.seed = ("%d|puzzle|%s|%s|%d" % [int(options["seed"]), quest.id, kind, run_index]).hash()
				var result := Resolver.resolve({
					"quest": quest, "members": members, "kit": [], "talents": talents, "extras": {},
					"rival_pairs": 0, "day": 1, "seed": int(options["seed"]), "party_id": run_index + 1,
					"main_roll": rng.randi_range(data.tuning.get_int("roll.min"), data.tuning.get_int("roll.max")),
					"rng": rng, "onboarding": null, "data": data, "route": {},
				})
				_count(rows[kind], result)
	return {"rows": rows, "quests": quest_list.size()}


## Every line a party meets on a quest: the slip's, then the road's out and
## home (none for a quest with no road).
static func lines_of(quest: Quest, data: GameData) -> Array:
	var out: Array = (Puzzle.of(quest, data)["tags"] as Array).duplicate(true)
	var road := Roads.for_quest(quest, data)
	if quest.distance_days > 0 and not road.is_empty():
		out.append_array(Puzzle.route_lines(LayerFit.TRAVEL, road, data))
		out.append_array(Puzzle.route_lines(LayerFit.RETURN, Roads.home_of(road), data))
	return out


## The party of a kind for a quest: [] if the quest has no line to weaken.
static func party(quest: Quest, kind: String, data: GameData) -> Array[Adventurer]:
	var block := Puzzle.of(quest, data)
	var lines := lines_of(quest, data)
	var weakened := weakened(lines, kind)
	if kind != "fair" and weakened < 0:
		return []
	var held_tag := str(lines[weakened]["tag"]) if weakened >= 0 else ""
	var size := clampi(quest.party_size, int(block["party_min"]), int(block["party_max"]))
	var levels: Array[Dictionary] = []
	for i: int in size:
		levels.append({})
	for i: int in lines.size():
		var line: Dictionary = lines[i]
		var tag := str(line["tag"])
		if kind == "weak" and tag == held_tag:
			continue
		var wanted := int(line["level"])
		if kind == "thin" and tag == held_tag:
			wanted = int(lines[weakened]["level"]) - 1
		var skill_id := Skills.for_tag(data, tag)[0] if not Skills.for_tag(data, tag).is_empty() else ""
		if skill_id.is_empty() or wanted <= 0:
			continue
		var who: Array = range(size) if str(line["rule"]) == Cover.EVERYONE else [i % size]
		for member: int in who:
			levels[member][skill_id] = maxi(int(levels[member].get(skill_id, 0)), wanted)
	var letter := data.rank_letter(quest.true_rank)
	var out: Array[Adventurer] = []
	for i: int in size:
		var def := {"id": "puzzle_%d" % i, "name": "Member %d" % (i + 1), "class": "Fighter", "true_rank": letter,
			"claimed_rank": letter, "skill_levels": levels[i], "greetings": [""], "goodbyes": [""], "facts": []}
		out.append(Adventurer.from_def(GameData._complete_sheet(def, data.classes), data))
	return out


## The line a kind weakens: thin, the first that stakes the job; weak, the
## first that stakes blood, or else the job's. -1 for fair, or for none.
static func weakened(lines: Array, kind: String) -> int:
	if kind == "fair":
		return -1
	var job := -1
	var blood := -1
	for i: int in lines.size():
		if job < 0 and str(lines[i]["stake"]) == Puzzle.JOB:
			job = i
		if blood < 0 and str(lines[i]["stake"]) == "blood" and str(lines[i]["shown"]) != Puzzle.BLANK:
			blood = i
	if kind == "weak" and blood >= 0:
		return blood
	return job


static func _empty_row() -> Dictionary:
	var stakes := {}
	for stake: String in Puzzle.STAKES:
		stakes[stake] = 0
	return {"n": 0, "completed": 0, "stakes": stakes, "hurt": 0, "badly": 0, "deaths": 0, "days": 0, "home": 0}


static func _count(row: Dictionary, result: Dictionary) -> void:
	row["n"] = int(row["n"]) + 1
	if bool((result["tier"] as Dictionary).get("completed", false)):
		row["completed"] = int(row["completed"]) + 1
	var failed := {}
	for line: Dictionary in (result.get("puzzle", {}) as Dictionary).get("rolled", []):
		if bool(line["failed"]):
			failed[str(line["stake"])] = true
	for stake: Variant in failed:
		row["stakes"][stake] = int(row["stakes"][stake]) + 1
	var hurt := false
	var badly := false
	for fate: Variant in (result["fates"] as Dictionary).values():
		hurt = hurt or str(fate) == Outcome.FATE_HURT or str(fate) == Outcome.FATE_BADLY_HURT
		badly = badly or str(fate) == Outcome.FATE_BADLY_HURT
		if str(fate) == Outcome.FATE_DEAD:
			row["deaths"] = int(row["deaths"]) + 1
	row["hurt"] = int(row["hurt"]) + (1 if hurt else 0)
	row["badly"] = int(row["badly"]) + (1 if badly else 0)
	if bool(result["returns"]):
		row["home"] = int(row["home"]) + 1
		row["days"] = int(row["days"]) + int(result["return_day"]) - 1


## The share of a row's dispatches, in percent.
static func percent(row: Dictionary, key: String) -> float:
	return 100.0 * float(row[key]) / float(maxi(1, int(row["n"])))


## The brief's three targets: [{"measure", "today", "now", "target", "met"}].
## today_fair: today's fair completed, in percent; today_weak: today's weak
## deaths per 100 dispatches. null where today was not played.
static func targets(results: Dictionary, today_fair: Variant, today_weak: Variant) -> Array[Dictionary]:
	var rows: Dictionary = results["rows"]
	var fair := percent(rows["fair"], "completed")
	var thin := percent(rows["thin"], "completed")
	var weak := percent(rows["weak"], "deaths")
	return [
		{"measure": "Fair: completed", "today": today_fair, "now": fair, "target": "100%", "met": fair >= 100.0 - 1e-9},
		{"measure": "Thin: completed", "today": today_fair, "now": thin, "target": "within %d points of today's fair" % int(THIN_POINTS),
			"met": null if today_fair == null else absf(thin - float(today_fair)) <= THIN_POINTS + 1e-9},
		{"measure": "Weak: deaths per 100", "today": today_weak, "now": weak, "target": "no more than today's weak",
			"met": null if today_weak == null else weak <= float(today_weak) + 1e-9},
	]


## The report's section for the puzzle.
static func report(results: Dictionary, today_fair: Variant, today_weak: Variant) -> Array[String]:
	var out: Array[String] = []
	out.append("## The dispatch puzzle")
	out.append("")
	out.append("Parties made for the run, a member for each place of the slip's party size, with nothing but skill levels; every quest's lines are its default puzzle (or its own block), and the road's lines are covered too. Each stake column is the share of dispatches where a line of that stake failed. Deaths are per 100 dispatches; days away count only parties that came home.")
	out.append("")
	out.append("| Kind | Rule | Dispatches | Completed | Time | Reward | Blood | Job | Hurt | Badly hurt | Deaths | Days away |")
	out.append("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
	for kind: String in KINDS:
		var row: Dictionary = results["rows"][kind]
		var n := float(maxi(1, int(row["n"])))
		var stakes: Array[String] = []
		for stake: String in Puzzle.STAKES:
			stakes.append("%.1f%%" % (100.0 * float(row["stakes"][stake]) / n))
		out.append("| %s | %s | %d | %.1f%% | %s | %.1f%% | %.1f%% | %.2f | %.1f |" % [kind, KIND_ABOUT[kind], int(row["n"]),
			percent(row, "completed"), " | ".join(stakes), percent(row, "hurt"), percent(row, "badly"),
			percent(row, "deaths"), float(row["days"]) / float(maxi(1, int(row["home"])))])
	out.append("")
	out.append("### Targets: puzzle")
	out.append("")
	out.append("The brief's targets (section 6.6), against today's rules (the roster's fair and weak parties).")
	out.append("")
	out.append("| Measure | Today | Now | Target | Met |")
	out.append("| --- | --- | --- | --- | --- |")
	for check: Dictionary in targets(results, today_fair, today_weak):
		var met: Variant = check["met"]
		out.append("| %s | %s | %s | %s | %s |" % [check["measure"], "n/a" if check["today"] == null else "%.1f" % float(check["today"]),
			"%.1f" % float(check["now"]), check["target"], "n/a" if met == null else ("yes" if bool(met) else "**no**")])
	return out
