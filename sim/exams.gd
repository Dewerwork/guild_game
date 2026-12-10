class_name Exams
extends RefCounted
## The arithmetic of the rank exams: a round's chance, its harm, a part's
## margin, and the words for a result. The exams themselves are in
## data/exams.json; the simulation runs them (see TestRun).
##
## A round is won on a roll of 1 to 100 at or under:
##   exams.base
##   + exams.per_rank_gap x (true rank - exam rank)
##   + exams.per_skill_point x the round's skill (a quest skill, or a field skill)
##   + exams.per_attribute_step x (the best of its attributes - 10) / 2
##   + what conditions and fatigue take off the fit
##   - exams.nerves when Courage is under 40 and Ambition is 60 or more
##   + (temperament - 50) / 5 for a round that tests nerve
##   + exams.per_skill_point x 2 for a talent the round names
## kept between exams.chance_min and exams.chance_max (5 and 95).

const BANDS: Array[String] = ["clear_fail", "fail", "narrow_pass", "pass", "clear_pass"]
const BAND_WORDS := {
	"clear_pass": "Clear pass", "pass": "Pass", "narrow_pass": "Narrow pass", "fail": "Fail", "clear_fail": "Clear fail",
}
const HARM_WORDS := ["", "hurt", "badly_hurt", "dead"]
const FIELDS: Array[String] = ["id", "rank", "name", "venue", "room", "days", "moves", "text", "parts"]
const MOVES: Array[String] = ["hold", "push", "call"]


## The chance of winning a round of this spec at this exam rank.
static func round_chance(adventurer: Adventurer, exam_rank: int, spec: Dictionary, data: GameData) -> int:
	var tuning := data.tuning
	var chance := tuning.get_float("exams.base") + tuning.get_float("exams.per_rank_gap") * float(adventurer.true_rank - exam_rank)
	var skill_name := str(spec.get("skill", ""))
	if not skill_name.is_empty():
		var rating := adventurer.skill(skill_name) if data.tags.has(skill_name) else FieldSkills.rating(adventurer, skill_name)
		chance += tuning.get_float("exams.per_skill_point") * float(rating)
	var best := -1000
	for attribute_name: Variant in spec.get("attributes", []):
		best = maxi(best, adventurer.attribute(str(attribute_name), tuning))
	if best > -1000:
		chance += tuning.get_float("exams.per_attribute_step") * float(best - 10) / 2.0
	chance += adventurer.condition_fit(tuning)
	if adventurer.temperament("courage", tuning) < 40 and adventurer.temperament("ambition", tuning) >= 60:
		chance -= tuning.get_float("exams.nerves")
	var trait_name := str(spec.get("temperament", ""))
	if not trait_name.is_empty():
		chance += float(adventurer.temperament(trait_name, tuning) - 50) / 5.0
	for talent_id: Variant in spec.get("talents", []):
		if adventurer.talent_ids().has(str(talent_id)):
			chance += tuning.get_float("exams.per_skill_point") * 2.0
			break
	return clampi(roundi(chance), tuning.get_int("exams.chance_min"), tuning.get_int("exams.chance_max"))


## [hurt, badly hurt, death] percents for a lost round, by venue and by how far
## the exam is above their true rank (DNG-2).
static func harm_row(exam_rank: int, true_rank: int, venue: String, tuning: Tuning) -> Array:
	var gap := clampi(exam_rank - true_rank, 0, 3)
	return tuning.value("exams.harm_%s.%d" % [venue, gap])


## 0 none, 1 hurt, 2 badly hurt, 3 dead, from one roll against a harm row.
static func roll_harm(row: Array, rng: RandomNumberGenerator) -> int:
	return harm_for_roll(row, rng.randi_range(1, 100))


## The harm a roll of 1 to 100 gives against a harm row.
static func harm_for_roll(row: Array, roll: int) -> int:
	var death := int(row[2])
	var badly := death + int(row[1])
	var hurt := badly + int(row[0])
	if roll <= death:
		return 3
	if roll <= badly:
		return 2
	if roll <= hurt:
		return 1
	return 0


## Rounds needed to pass a part: half its set rounds, rounded up.
static func needed(set_rounds: int) -> int:
	return ceili(float(set_rounds) / 2.0)


## The band for a margin (EXM-5).
static func band(margin: int) -> String:
	if margin >= 2:
		return "clear_pass"
	if margin == 1:
		return "pass"
	if margin == 0:
		return "narrow_pass"
	if margin == -1:
		return "fail"
	return "clear_fail"


static func passed(margin: int) -> bool:
	return margin >= 0


## Whether an exam on file was passed, by its band: what the file can tell.
static func passed_band(band_name: String) -> bool:
	return band_name.ends_with("pass")


## Checks exams.json. Returns the problems found.
## The examiner's visit falling in a month (EXM-19): the examiner.visit_days
## days ending on a day of examiner.visit_end_days in that month, or, when
## that list is empty, the last of every examiner.months_between-th month.
## {} if the month has none. The Drive moves the second visit to days 120 to
## 126 (its records, P-3), so the game lists its end days.
static func visit_in_month(tuning: Tuning, days_in_month: int, month: int) -> Dictionary:
	var end_day := month * days_in_month
	var ends: Array = tuning.get_list("examiner.visit_end_days") if tuning.has("examiner.visit_end_days") else []
	if not ends.is_empty():
		var here := ends.filter(func(day: Variant) -> bool: return ceili(float(day) / days_in_month) == month)
		if here.is_empty():
			return {}
		end_day = int(here[0])
	else:
		var between := tuning.get_int("examiner.months_between")
		if between <= 0 or month % between != 0:
			return {}
	var start_day := end_day - tuning.get_int("examiner.visit_days") + 1
	return {"month": month, "start_day": start_day, "end_day": end_day, "close_day": start_day - 1,
		"notice_day": maxi(1, start_day - tuning.get_int("examiner.notice_days"))}


static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var ranks_seen := {}
	for def: Dictionary in data.exams:
		var label := str(def.get("id", "?"))
		for field: String in FIELDS:
			if not def.has(field):
				problems.append("Exam %s is missing %s." % [label, field])
		var letter := str(def.get("rank", ""))
		if not data.ranks.has(letter):
			problems.append("Exam %s has an unknown rank." % label)
		elif ranks_seen.has(letter):
			problems.append("Two exams are for rank %s." % letter)
		ranks_seen[letter] = true
		if not ["guild", "away"].has(str(def.get("venue", ""))):
			problems.append("Exam %s has an unknown venue." % label)
		for move: Variant in def.get("moves", []):
			if not MOVES.has(str(move)):
				problems.append("Exam %s allows an unknown move %s." % [label, move])
		var parts: Variant = def.get("parts", [])
		if not parts is Array or (parts as Array).is_empty():
			problems.append("Exam %s has no parts." % label)
			continue
		for part: Variant in parts:
			var part_label := "%s/%s" % [label, (part as Dictionary).get("id", "?")]
			var opponent := str((part as Dictionary).get("opponent", ""))
			if not opponent.is_empty() and StaffPosts.holders_in(data, opponent).is_empty():
				problems.append("Exam part %s's opponent, %s, is not a post anyone on the staff holds." % [part_label, opponent])
			for tag: Variant in (part as Dictionary).get("tags", []):
				if not data.tags.has(str(tag)):
					problems.append("Exam part %s has unknown tag %s." % [part_label, tag])
			var rounds: Variant = (part as Dictionary).get("rounds", [])
			if not rounds is Array or (rounds as Array).is_empty():
				problems.append("Exam part %s has no rounds." % part_label)
				continue
			var specs: Array = (rounds as Array).duplicate()
			if (part as Dictionary).get("extra") is Dictionary:
				specs.append(part["extra"])
			else:
				problems.append("Exam part %s has no extra round for a push." % part_label)
			for spec: Variant in specs:
				problems.append_array(_validate_round(part_label, spec, data))
	for letter: String in data.ranks:
		if not ranks_seen.has(letter):
			problems.append("exams.json has no exam for rank %s." % letter)
	return problems


static func _validate_round(where: String, spec: Variant, data: GameData) -> Array[String]:
	var problems: Array[String] = []
	if not spec is Dictionary or str((spec as Dictionary).get("label", "")).is_empty():
		problems.append("A round of %s has no label." % where)
		return problems
	for attribute_name: Variant in (spec as Dictionary).get("attributes", []):
		if not Attributes.NAMES.has(str(attribute_name)):
			problems.append("A round of %s tests unknown attribute %s." % [where, attribute_name])
	var skill_name := str((spec as Dictionary).get("skill", ""))
	if not skill_name.is_empty() and not data.tags.has(skill_name) and not FieldSkills.ALL.has(skill_name):
		problems.append("A round of %s tests unknown skill %s." % [where, skill_name])
	var trait_name := str((spec as Dictionary).get("temperament", ""))
	if not trait_name.is_empty() and not GameData.TEMPERAMENT.has(trait_name):
		problems.append("A round of %s tests unknown temperament %s." % [where, trait_name])
	for talent_id: Variant in (spec as Dictionary).get("talents", []):
		if not data.talents.is_empty() and not data.talents.has(str(talent_id)):
			problems.append("A round of %s names unknown talent %s." % [where, talent_id])
	return problems
