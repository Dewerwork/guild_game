class_name AttributeTests
extends RefCounted
## Attribute tests (R4; ATT-1 to ATT-5, RPT-1 to RPT-8): the word bands a
## score reads as, the reading the passed and failed steps of a test allow,
## whether a format suits someone, and what moves the score a format sees.
## Everything here is worked out from what it is given; the simulation runs
## the tests (Simulation.send_to_room, test_move).
##
## A step passes if the attribute, plus the format's fit, plus noise from
## the proctor's skill, reaches the step's threshold. Passed and failed
## steps bound the score; the reading is the band or bands those bounds
## allow, or a floor ("at least Good") when no step above has failed.

## The bands, lowest first (RPT-2), and the lowest score of each.
const BANDS: Array[String] = ["Feeble", "Poor", "Below average", "Average", "Good", "Strong", "Exceptional",
	"Remarkable", "Legendary"]
const BAND_FLOORS: Array[int] = [3, 6, 8, 10, 12, 14, 16, 18, 20]
const KINDS: Array[String] = ["body", "mind"]
const TIMES := {"half_day": "Half a day", "day": "A day", "overnight": "Overnight"}
const NEEDS: Array[String] = ["reads", "legs", "hands"]
const FINDS: Array[String] = ["condition", "dread", "class", "talent", "masks_morale"]
const ROOMS: Array[String] = ["yard", "testing", "market"]
## What a format's fit can look at.
const FIT_KEYS: Array[String] = ["field_skill", "dread", "talent"]
## The places a known loss must be in to make a format unsuitable.
const NEED_PLACES := {"legs": ["leg", "foot"], "hands": ["hand", "arm"]}


## The band a score reads as: 0 (Feeble) to 8 (Legendary).
static func band_index(score: int) -> int:
	for i: int in range(BAND_FLOORS.size() - 1, -1, -1):
		if score >= BAND_FLOORS[i]:
			return i
	return 0


static func band_name(index: int) -> String:
	return BANDS[clampi(index, 0, BANDS.size() - 1)]


## The index of a band by its name, or -1.
static func band_of_name(band: String) -> int:
	return BANDS.find(band)


## What the steps tried allow. attempts: [{"threshold", "won"}], in order.
## Each threshold's verdict is the majority of its attempts, the latest
## breaking a tie. Returns {"low": the score it is at least, "high": the
## score it is under, or 0 if nothing above "low" failed, "tried": bool}.
static func bounds(attempts: Array) -> Dictionary:
	var tally := {}
	for attempt: Dictionary in attempts:
		var threshold := int(attempt["threshold"])
		var row: Dictionary = tally.get(threshold, {"passed": 0, "failed": 0, "last": false})
		if bool(attempt["won"]):
			row["passed"] = int(row["passed"]) + 1
		else:
			row["failed"] = int(row["failed"]) + 1
		row["last"] = bool(attempt["won"])
		tally[threshold] = row
	var low := 0
	for threshold: int in tally:
		var row: Dictionary = tally[threshold]
		var passed := int(row["passed"]) > int(row["failed"]) or (int(row["passed"]) == int(row["failed"]) and bool(row["last"]))
		if passed:
			low = maxi(low, threshold)
	var high := 0
	for threshold: int in tally:
		var row: Dictionary = tally[threshold]
		var failed := int(row["failed"]) > int(row["passed"]) or (int(row["passed"]) == int(row["failed"]) and not bool(row["last"]))
		if failed and threshold > low and (high == 0 or threshold < high):
			high = threshold
	return {"low": maxi(low, BAND_FLOORS[0]), "high": high, "tried": not attempts.is_empty()}


## The bands a reading spans: {"low_band", "high_band" (-1 for a floor),
## "floor"}. shift moves both by whole bands (a proctor's bias); widen
## lowers the bottom by that many bands (each change of tack).
static func bands_of(limits: Dictionary, shift: int = 0, widen: int = 0) -> Dictionary:
	var low_band := band_index(int(limits["low"]))
	var floor := int(limits["high"]) <= 0
	var high_band := -1 if floor else band_index(int(limits["high"]) - 1)
	low_band = clampi(low_band + shift - widen, 0, BANDS.size() - 1)
	if not floor:
		high_band = clampi(high_band + shift, low_band, BANDS.size() - 1)
	return {"low_band": low_band, "high_band": high_band, "floor": floor}


## A reading in words: "Good", "Average to Good", or "at least Good".
static func words(bands: Dictionary) -> String:
	var low := band_name(int(bands["low_band"]))
	if bool(bands["floor"]):
		return "at least %s" % low
	if int(bands["high_band"]) == int(bands["low_band"]):
		return low
	return "%s to %s" % [low, band_name(int(bands["high_band"]))]


## Why a format does not suit someone, from what the file shows, or "".
## reads_known_false: the file says they cannot read. file: the clerk's
## knowledge, for the conditions on file.
static func unsuited_reason(adventurer: Adventurer, def: Dictionary, reads_known_false: bool, file: ClerkKnowledge) -> String:
	for need: Variant in def.get("needs", []):
		match str(need):
			"reads":
				if reads_known_false:
					return "%s cannot read." % adventurer.name
			"legs", "hands":
				for cond: Dictionary in adventurer.known_conditions(file):
					if str(cond.get("kind", "")) == "loss" and (NEED_PLACES[str(need)] as Array).has(str(cond["place"])):
						return "%s's %s rules out %s." % [adventurer.name, str(cond["name"]).to_lower(), def["name"]]
	return ""


## What moves the score a format sees for someone: {"total", "reasons"}.
## The format's fit, and nerves (RPT-8): little courage with much ambition
## takes a step off.
static func score_mods(adventurer: Adventurer, def: Dictionary, tuning: Tuning) -> Dictionary:
	var total := 0
	var reasons: Array[String] = []
	for fit: Dictionary in def.get("fit", []):
		var applies := false
		if fit.has("field_skill"):
			applies = FieldSkills.rating(adventurer, str(fit["field_skill"])) >= int(fit.get("at", 1))
		elif fit.has("dread"):
			applies = adventurer.dreads.has(str(fit["dread"]))
		elif fit.has("talent"):
			applies = adventurer.talent_ids().has(str(fit["talent"]))
		if applies:
			total += int(fit["add"])
			reasons.append(str(fit["reason"]))
	if is_nervous(adventurer, tuning):
		total -= 2
		reasons.append("Nervous.")
	return {"total": total, "reasons": reasons}


static func is_nervous(adventurer: Adventurer, tuning: Tuning) -> bool:
	return adventurer.temperament("courage", tuning) < tuning.get_int("tests.nerve_courage_under") \
		and adventurer.temperament("ambition", tuning) >= tuning.get_int("tests.nerve_ambition_at")


## Untrained (RPT-6): much growth in the attribute, and a low score in it.
## The score is their own, before anything ails them: a hurt is not rawness.
static func is_raw(adventurer: Adventurer, attribute_name: String, tuning: Tuning) -> bool:
	var entry: Variant = (adventurer.sheet.get("attributes", {}) as Dictionary).get(attribute_name, {}) \
		if adventurer.sheet.get("attributes") is Dictionary else {}
	var growth := int((entry as Dictionary).get("growth", 0)) if entry is Dictionary else 0
	var score := int(adventurer.attributes.get(attribute_name, tuning.get_int("attributes.default_score")))
	return growth >= tuning.get_int("tests.raw_growth_at") and score < tuning.get_int("tests.raw_score_under")


## The chance a catch finds what it looks for, by the proctor's skill.
static func catch_chance(entry: Dictionary, skill: int, defaults: Array) -> int:
	var row: Array = entry.get("chance", defaults)
	return int(row[clampi(skill, 0, row.size() - 1)]) if not row.is_empty() else 0


## True if someone can read: the sheet's "reads", true unless it says not.
static func reads(adventurer: Adventurer) -> bool:
	return bool(adventurer.sheet.get("reads", true))


## Checks tests.json against the rest of the data.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	for format_id: String in data.test_order:
		var def: Dictionary = data.tests[format_id]
		var label := "Test format %s" % format_id
		for key: String in ["name", "attribute", "room", "kind", "proctor", "text", "time", "cost", "needs", "fit", "catches"]:
			if not def.has(key):
				problems.append("%s has no %s." % [label, key])
		if not Attributes.NAMES.has(str(def.get("attribute", ""))):
			problems.append("%s tests an unknown attribute: %s." % [label, def.get("attribute", "")])
		if not ROOMS.has(str(def.get("room", ""))):
			problems.append("%s is in a room tests cannot use: %s." % [label, def.get("room", "")])
		if not KINDS.has(str(def.get("kind", ""))):
			problems.append("%s is neither a body nor a mind test." % label)
		if StaffPosts.holders_in(data, str(def.get("proctor", ""))).is_empty():
			problems.append("%s's proctor, %s, is not a post anyone on the staff holds." % [label, def.get("proctor", "")])
		if not TIMES.has(str(def.get("time", ""))):
			problems.append("%s has an unknown time: %s." % [label, def.get("time", "")])
		for need: Variant in def.get("needs", []):
			if not NEEDS.has(str(need)):
				problems.append("%s needs something unknown: %s." % [label, need])
		for fit: Variant in def.get("fit", []):
			if not fit is Dictionary or not (fit as Dictionary).has("add") or not (fit as Dictionary).has("reason") \
					or not FIT_KEYS.any(func(key: String) -> bool: return (fit as Dictionary).has(key)):
				problems.append("%s has a fit without a field skill, dread or talent, an add and a reason." % label)
			elif (fit as Dictionary).has("field_skill") and not FieldSkills.ALL.has(str(fit["field_skill"])):
				problems.append("%s's fit names an unknown field skill: %s." % [label, fit["field_skill"]])
		for entry: Variant in def.get("catches", []):
			if not entry is Dictionary or not FINDS.has(str((entry as Dictionary).get("find", ""))):
				problems.append("%s has a catch of an unknown kind." % label)
				continue
			for talent_id: Variant in (entry as Dictionary).get("talents", []):
				if not data.talents.has(str(talent_id)):
					problems.append("%s catches an unknown talent: %s." % [label, talent_id])
			for cls: Variant in (entry as Dictionary).get("classes", []):
				if not data.classes.has(str(cls)):
					problems.append("%s catches an unknown class: %s." % [label, cls])
			for tag: Variant in (entry as Dictionary).get("dreads", []):
				if not data.tags.has(str(tag)):
					problems.append("%s catches a dread of an unknown tag: %s." % [label, tag])
		for cond_id: Variant in def.get("harm", []):
			if data.condition_def(str(cond_id)).is_empty():
				problems.append("%s can leave an unknown condition: %s." % [label, cond_id])
		if str(def.get("kind", "")) == "body" and not def.has("harm"):
			problems.append("%s is a body test with no harm list." % label)
		for question: Variant in def.get("questions", []):
			if not question is Dictionary or str((question as Dictionary).get("text", "")).is_empty() \
					or not FieldSkills.ALL.has(str((question as Dictionary).get("skill", ""))):
				problems.append("%s has a question without text or a known field skill." % label)
	for attribute_name: String in Attributes.NAMES:
		var count := data.test_order.filter(func(format_id: String) -> bool:
			return str(data.tests[format_id]["attribute"]) == attribute_name).size()
		if count < 2:
			problems.append("tests.json has %d formats for %s; every attribute needs two or more (ATT-2)." % [count, attribute_name])
	var tags: Variant = data.tests_meta.get("weakness_tags", {})
	if not tags is Dictionary:
		problems.append("tests.json's weakness_tags must map attributes to tags.")
	else:
		for attribute_name: Variant in tags:
			for tag: Variant in tags[attribute_name]:
				if not data.tags.has(str(tag)):
					problems.append("tests.json's weakness_tags name an unknown tag: %s." % tag)
	return problems
