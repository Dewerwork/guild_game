class_name Relations
extends RefCounted
## How each adventurer feels about each other person, what each pair is to
## each other, and what moves it.
##
## Feelings are one-directional and kept on the Adventurer, in relations:
## other id -> {"liking": -100 to 100, "trust", "respect", "attraction": 0 to 100}.
## They start from the sheets (chemistry, trust_in, respect_for,
## drawn_to_person) and the ranks on file, and change with what happens:
## events (each type's rules, in data/events/), hall life, and the clerk.
##
## What a pair is to each other is kept here, in pairs, by Chemistry.pair_key():
##   {"kind": one of KINDS, "since": day, "who": the grudge's holder or the mentor,
##    "compatibility": 0 to 100, "romance": "" | "courting" | "couple" | "married",
##    "romance_since": day, "mode": "" | "together" | "never_split" | "one_retires",
##    "promises": []}
## A kind changes only when its test has passed or failed by
## relations.hysteresis beyond the line, so a pair does not flicker.
##
## Chemistry.feeling() reads liking / relations.liking_per_chemistry, so the
## fit, story beats and the debrief talk see the numbers the sheets wrote.
## The player never sees any of this (REL-4).

const FIELDS: Array[String] = ["liking", "trust", "respect", "attraction"]
## What the weekly drift reads for someone nobody moved or sat with. Never
## written to.
const NO_FEELINGS := {}
## Kinds, strongest first: a pair is the strongest kind whose test holds.
const KINDS: Array[String] = ["kin", "like_kin", "feud", "grudge", "mentor", "rivals", "close_friends", "friends", "none"]
## The relations lines in tuning.json that kind_for reads.
const LINES: Array[String] = ["grudge_at", "friends_at", "close_at", "close_trust_at", "rival_ambition_at",
	"rival_respect_at", "mentor_rank_gap", "mentor_empathy_at", "mentor_respect_at", "mentor_quests"]
## Kinds whose coming and going is remembered, as a relation_changed event.
const REMEMBERED_KINDS: Array[String] = ["friends", "close_friends", "grudge", "feud", "mentor", "rivals"]
const ROMANCES: Array[String] = ["", "courting", "couple", "married"]
const MODES: Array[String] = ["", "together", "never_split", "one_retires"]
## The traits whose gap counts against compatibility.
const COMPATIBILITY_TRAITS: Array[String] = ["honesty", "discipline", "sociability", "ambition"]
## What a relations rule on an event type's record may say ("event" is added
## from the record when the rules are gathered). "from" and "to" are parts in the event,
## or "hall" for everyone in town who is not in it.
const RULE_KEYS: Array[String] = ["event", "tier", "fact", "from", "to", "from_liking_at_least", "from_liking_at_most",
	"from_holds_grudge", "from_trait", "from_trait_at_least", "pair_kind", "liking", "trust", "respect", "about"]

var pairs: Dictionary = {}
## "a>b" -> true for each direction moved since the last drift.
var touched: Dictionary = {}
## pair_key -> true for pairs who sat together this week (hall life fills it).
var sat_together: Dictionary = {}
## While set, what one quest (or one day in the hall) does to a pair's values
## is capped: at relations.quest_cap, or the cap given.
var cap_key: String = ""
var _cap: int = -1
## Id -> multiplier on liking changes while the cap is set (a talent's warm_up).
var liking_scale: Dictionary = {}
var _cap_totals: Dictionary = {}
## Pair key -> [what its kind was last worked out from (_fingerprint), the
## kind, who], for update_kind. Derived, so never saved: after a load, each
## pair is worked out once more.
var _worked_out: Dictionary = {}
## Id -> their last profile (profile_of), kept so that an unchanged profile
## is the same array as before and compares at once. Derived, never saved.
var _profiles: Dictionary = {}
## The relations lines kind_for reads (LINES), from the tuning _lines_from.
## Derived, never saved.
var _lines: Dictionary = {}
var _lines_from: Tuning = null


static func direction_key(a_id: String, b_id: String) -> String:
	return "%s>%s" % [a_id, b_id]


## Where a's feelings for b start.
static func starting(a: Adventurer, b: Adventurer, tuning: Tuning) -> Dictionary:
	var liking := roundi(Chemistry.starting_feeling(a, b, tuning) * tuning.get_float("relations.liking_per_chemistry"))
	var trust := tuning.get_int("relations.trust_start") + _sheet_number(a, "trust_in", b.id)
	var respect := tuning.get_int("relations.respect_start") \
		+ (b.rank_on_file - a.rank_on_file) * tuning.get_int("relations.respect_per_rank") + _sheet_number(a, "respect_for", b.id)
	return {
		"liking": clampi(liking, -100, 100),
		"trust": clampi(trust, 0, 100),
		"respect": clampi(respect, 0, 100),
		"attraction": clampi(_sheet_number(a, "drawn_to_person", b.id), 0, 100),
	}


## Makes the feelings between a and b, and their pair, if they do not exist yet.
func ensure(a: Adventurer, b: Adventurer, tuning: Tuning, quests_together: Dictionary, day: int) -> void:
	if a.id == b.id:
		return
	for pair: Array in [[a, b], [b, a]]:
		var from: Adventurer = pair[0]
		var to: Adventurer = pair[1]
		if not from.relations.has(to.id):
			from.relations[to.id] = starting(from, to, tuning)
			from.liking_start[to.id] = int(from.relations[to.id]["liking"])
	var key := Chemistry.pair_key(a.id, b.id)
	if not pairs.has(key):
		pairs[key] = {"kind": "none", "since": day, "who": "", "compatibility": compatibility(a, b, tuning),
			"romance": "", "romance_since": 0, "mode": "", "promises": []}
		var first := kind_for(a, b, "none", tuning, quests_together, 0)
		pairs[key]["kind"] = first
		pairs[key]["who"] = _who_for(first, a, b)


func pair_of(a_id: String, b_id: String) -> Dictionary:
	var found: Variant = pairs.get(Chemistry.pair_key(a_id, b_id), {})
	return found if found is Dictionary else {}


func kind_of(a_id: String, b_id: String) -> String:
	return str(pair_of(a_id, b_id).get("kind", "none"))


## Moves a's feelings for b. deltas: any of FIELDS -> change. While a cap is
## set, the total change from that quest is held within relations.quest_cap.
## Returns the changes applied.
func change(a: Person, b: Person, deltas: Dictionary, tuning: Tuning) -> Dictionary:
	var feelings: Variant = a.relations.get(b.id)
	if not feelings is Dictionary:
		return {}
	var scale := 1.0
	if not liking_scale.is_empty():
		scale = maxf(float(liking_scale.get(a.id, 1.0)), float(liking_scale.get(b.id, 1.0)))
	var applied := {}
	for field: String in FIELDS:
		if not deltas.has(field):
			continue
		var delta := int(deltas[field])
		if field == "liking" and scale != 1.0:
			delta = roundi(float(delta) * scale)
		if not cap_key.is_empty():
			var cap := _cap if _cap >= 0 else tuning.get_int("relations.quest_cap")
			if field == "liking":
				cap = roundi(float(cap) * scale)
			var total_key := "%s|%s|%s|%s" % [cap_key, a.id, b.id, field]
			var so_far := int(_cap_totals.get(total_key, 0))
			delta = clampi(so_far + delta, -cap, cap) - so_far
			_cap_totals[total_key] = so_far + delta
		if delta == 0:
			continue
		var before := int(feelings[field])
		feelings[field] = clampi(before + delta, -100 if field == "liking" else 0, 100)
		applied[field] = int(feelings[field]) - before
		touched[direction_key(a.id, b.id)] = true
	return applied


## Caps what one quest, or one day, can do to any pair: relations.quest_cap,
## or cap if given, with a talent's multiplier on liking.
func set_cap(key: String, scale: Dictionary = {}, cap: int = -1) -> void:
	cap_key = key
	liking_scale = scale.duplicate()
	_cap = cap
	_cap_totals.clear()


func clear_cap() -> void:
	cap_key = ""
	liking_scale.clear()
	_cap = -1
	_cap_totals.clear()


## Whom they are courting, a couple with, or married to, or "".
## Everyone courting, in a couple or married, to the other: what
## romance_partner would answer for each, worked out in one pass.
func romance_partners() -> Dictionary:
	var out := {}
	for key: Variant in pairs:
		var record: Dictionary = pairs[key]
		if str(record.get("romance", "")).is_empty():
			continue
		var ids := str(key).split("|")
		if not out.has(ids[0]):
			out[ids[0]] = ids[1]
		if not out.has(ids[1]):
			out[ids[1]] = ids[0]
	return out


func romance_partner(id: String) -> String:
	for key: Variant in pairs:
		var record: Dictionary = pairs[key]
		if str(record.get("romance", "")).is_empty():
			continue
		var ids := str(key).split("|")
		if ids[0] == id:
			return ids[1]
		if ids[1] == id:
			return ids[0]
	return ""


## Whether two people could be drawn to each other (REL-9): both adults with
## an age on their sheet, neither kin nor like kin to the other, each one's
## gender among what the other is drawn to, and neither courting, a couple
## with or married to someone else. A sheet without drawn_to takes no part.
## partners is romance_partners(), for a caller that asks about many pairs
## while no romance changes; left out, each partner is looked up.
static func can_be_drawn(a: Adventurer, b: Adventurer, relations: Relations, tuning: Tuning,
		partners: Variant = null) -> bool:
	var adult := tuning.get_int("romance.adult_age")
	if a.age < adult or b.age < adult:
		return false
	if is_kin(a, b) or is_like_kin(a, b):
		return false
	if not _drawn_to(a, b) or not _drawn_to(b, a):
		return false
	for pair: Array in [[a, b], [b, a]]:
		var id := (pair[0] as Adventurer).id
		var partner := str((partners as Dictionary).get(id, "")) if partners is Dictionary else relations.romance_partner(id)
		if not partner.is_empty() and partner != (pair[1] as Adventurer).id:
			return false
	return true


## a's sheet says they can be drawn to b's gender: drawn_to lists it as the
## sheets write it ("women" for "woman", "men" for "man"), or word for word.
static func _drawn_to(a: Person, b: Person) -> bool:
	var wants: Variant = a.sheet.get("drawn_to", [])
	var gender := str(b.sheet.get("gender", ""))
	if not wants is Array or gender.is_empty():
		return false
	var plural: String = str({"man": "men", "woman": "women"}.get(gender, gender))
	return (wants as Array).has(gender) or (wants as Array).has(plural)


## Works out the pair's kind now and keeps it. Returns {"from", "to"} when it
## changed, or {} when not.
##
## Worked out from the same things as last time (see _fingerprint), a pair's
## kind and who come out the same, so then nothing is worked out again.
## profiles is id -> profile_of, for a caller that works through many pairs
## and has worked those out once; anyone not in it is worked out here.
func update_kind(a: Adventurer, b: Adventurer, tuning: Tuning, quests_together: Dictionary, day: int,
		profiles: Dictionary = {}) -> Dictionary:
	var key := Chemistry.pair_key(a.id, b.id)
	var found: Variant = pairs.get(key, {})
	var record: Dictionary = found if found is Dictionary else {}
	if record.is_empty():
		return {}
	var a_profile: Array = profiles[a.id] if profiles.has(a.id) else profile_of(a, tuning)
	var b_profile: Array = profiles[b.id] if profiles.has(b.id) else profile_of(b, tuning)
	var inputs := _fingerprint(a, b, a_profile, b_profile, tuning, int(quests_together.get(key, 0)))
	var last: Variant = _worked_out.get(key)
	if last is Array and last[1] == record["kind"] and last[2] == record.get("who") and last[0] == inputs:
		return {}
	var now := kind_for(a, b, str(record["kind"]), tuning, quests_together, tuning.get_int("relations.hysteresis"))
	record["who"] = _who_for(now, a, b)
	var out := {}
	if now != record["kind"]:
		out = {"from": str(record["kind"]), "to": now}
		record["kind"] = now
		record["since"] = day
	_worked_out[key] = [inputs, record["kind"], record["who"]]
	return out


## Everything kind_for and _who_for read about a pair besides its kind and
## who now: each one's liking, trust and respect for the other, their time
## together, both profiles in the order asked (ties go to the first), and the
## tuning in use.
static func _fingerprint(a: Adventurer, b: Adventurer, a_profile: Array, b_profile: Array, tuning: Tuning,
		together: int) -> Array:
	var ab: Dictionary = a.relations.get(b.id, {})
	var ba: Dictionary = b.relations.get(a.id, {})
	return [ab.get("liking"), ab.get("trust"), ab.get("respect"), ba.get("liking"), ba.get("trust"), ba.get("respect"),
		together, a_profile, b_profile, tuning.get_instance_id()]


## Everything kind_for and _who_for read about one person besides their
## feelings: their id, rank on file, ambition and empathy, whether they have
## the Mentor talent, and their kin and like kin (copies, so a later change to
## the sheet shows). The same array as last time when nothing has changed.
func profile_of(who: Adventurer, tuning: Tuning) -> Array:
	var now := [who.id, who.rank_on_file, who.temperament("ambition", tuning), who.temperament("empathy", tuning),
		_has_mentor_talent(who), _sheet_list(who, "kin").duplicate(), _sheet_list(who, "like_kin").duplicate()]
	var last: Variant = _profiles.get(who.id)
	if last is Array and last == now:
		return last
	_profiles[who.id] = now
	return now


## As talent_ids().has("mentor"), without building the list.
static func _has_mentor_talent(who: Adventurer) -> bool:
	for talent_id: Variant in who.sheet.get("talents", []):
		if str(talent_id) == "mentor":
			return true
	return who.extra_talents.has("mentor")


## Keys such as "a>b" or "a|b" as id -> {other: true}; both ways round if
## both_ways.
static func _by_first(keys: Dictionary, mark: String, both_ways: bool) -> Dictionary:
	var out := {}
	for key: Variant in keys:
		var ends := str(key).split(mark)
		if ends.size() != 2:
			continue
		var row: Dictionary = out.get(ends[0], {})
		row[ends[1]] = true
		out[ends[0]] = row
		if both_ways:
			var back: Dictionary = out.get(ends[1], {})
			back[ends[0]] = true
			out[ends[1]] = back
	return out


## The strongest kind that holds. With hysteresis h, the current kind holds
## while its test is within h of the line, and another kind takes over only
## when its test passes by h. With h of 0, the lines are read as written.
## Nobody is anything to someone they have no feelings about.
func kind_for(a: Adventurer, b: Adventurer, current: String, tuning: Tuning, quests_together: Dictionary, h: int) -> String:
	var ab: Dictionary = a.relations.get(b.id, {})
	var ba: Dictionary = b.relations.get(a.id, {})
	if ab.is_empty() or ba.is_empty():
		return "none"
	var line := _lines_of(tuning)
	var grudge_at: int = line["grudge_at"]
	var friends_at: int = line["friends_at"]
	var ab_liking := int(ab["liking"])
	var ba_liking := int(ba["liking"])
	for kind: String in KINDS:
		var slack := 0 if h == 0 else (-h if kind == current else h)
		var holds := false
		match kind:
			"kin":
				holds = is_kin(a, b)
			"like_kin":
				holds = is_like_kin(a, b)
			"feud":
				holds = ab_liking <= grudge_at - slack and ba_liking <= grudge_at - slack
			"grudge":
				holds = ab_liking <= grudge_at - slack or ba_liking <= grudge_at - slack
			"mentor":
				holds = _mentor_holds(a, b, ba, line, tuning, quests_together, slack) \
					or _mentor_holds(b, a, ab, line, tuning, quests_together, slack)
			"rivals":
				var ambition_at: int = line["rival_ambition_at"]
				var respect_at: int = line["rival_respect_at"]
				holds = a.temperament("ambition", tuning) >= ambition_at and b.temperament("ambition", tuning) >= ambition_at \
					and int(ab["respect"]) >= respect_at + slack and int(ba["respect"]) >= respect_at + slack \
					and ab_liking > grudge_at + slack and ba_liking > grudge_at + slack \
					and ab_liking < friends_at - slack and ba_liking < friends_at - slack \
					and absi(a.rank_on_file - b.rank_on_file) <= 1
			"close_friends":
				var close_at: int = line["close_at"]
				var trust_at: int = line["close_trust_at"]
				holds = ab_liking >= close_at + slack and ba_liking >= close_at + slack \
					and int(ab["trust"]) >= trust_at + slack and int(ba["trust"]) >= trust_at + slack
			"friends":
				holds = ab_liking >= friends_at + slack and ba_liking >= friends_at + slack
			"none":
				return kind
		if holds:
			return kind
	return "none"


## The relations lines kind_for reads, read from the tuning once.
func _lines_of(tuning: Tuning) -> Dictionary:
	if tuning != _lines_from:
		_lines = {}
		for line_name: String in LINES:
			_lines[line_name] = tuning.get_int("relations." + line_name)
		_lines_from = tuning
	return _lines


static func is_kin(a: Person, b: Person) -> bool:
	return _sheet_list(a, "kin").has(b.id) or _sheet_list(b, "kin").has(a.id)


static func is_like_kin(a: Person, b: Person) -> bool:
	return _sheet_list(a, "like_kin").has(b.id) or _sheet_list(b, "like_kin").has(a.id)


## How well suited two people are, 0 to 100, from their temperaments, tastes
## and life stage. A sheet's compatibility entry for the other wins.
static func compatibility(a: Person, b: Person, tuning: Tuning) -> int:
	for pair: Array in [[a, b], [b, a]]:
		var own: Variant = (pair[0] as Person).sheet.get("compatibility", {})
		if own is Dictionary and (own as Dictionary).has((pair[1] as Person).id):
			return clampi(int(own[(pair[1] as Person).id]), 0, 100)
	var score := 50.0
	for trait_name: String in COMPATIBILITY_TRAITS:
		score -= float(absi(a.temperament(trait_name, tuning) - b.temperament(trait_name, tuning))) / tuning.get_float("compatibility.trait_divisor")
	var shared_seeks := 0
	for tag: String in a.seeks:
		if b.seeks.has(tag):
			shared_seeks += 1
	score += minf(float(shared_seeks) * tuning.get_float("compatibility.per_shared_seek"), tuning.get_float("compatibility.shared_seek_cap"))
	var shared_avoids := 0
	for tag: String in a.avoids + a.dreads:
		if (b.avoids.has(tag) or b.dreads.has(tag)) and shared_avoids < 99:
			shared_avoids += 1
	score += minf(float(shared_avoids) * tuning.get_float("compatibility.per_shared_avoid"), tuning.get_float("compatibility.shared_avoid_cap"))
	score += (float(a.temperament("empathy", tuning) + b.temperament("empathy", tuning)) / 2.0 - 50.0) / tuning.get_float("compatibility.empathy_divisor")
	if a.age > 0 and b.age > 0:
		var gap := absf(life_age(a, tuning) - life_age(b, tuning))
		var free := tuning.get_float("compatibility.life_stage_free")
		if gap > free:
			score -= (gap - free) * tuning.get_float("compatibility.per_year")
	return clampi(roundi(score), 0, 100)


## Their age in human years: age times romance.age_factor for their people.
static func life_age(person: Person, tuning: Tuning) -> float:
	var factor := 1.0
	if tuning.has("romance.age_factor." + person.people):
		factor = tuning.get_float("romance.age_factor." + person.people)
	return float(person.age) * factor


## Each week, feelings nothing moved drift back: liking toward where it
## started, trust and respect toward their starting line, by
## relations.drift_per_week. Attraction fades between people who did not sit
## together. Then the week's record of what moved is cleared.
func drift_week(adventurers: Array[Adventurer], tuning: Tuning) -> void:
	var step := tuning.get_int("relations.drift_per_week")
	var fade := tuning.get_int("romance.attraction_fade_per_week")
	var trust_home := tuning.get_int("relations.trust_start")
	var respect_home := tuning.get_int("relations.respect_start")
	# The week's touched directions ("a>b") and pairs who sat together
	# ("a|b"), as id -> {other: true}, so no key is written out per feeling.
	var moved := _by_first(touched, ">", false)
	var sat := _by_first(sat_together, "|", true)
	# Each feeling drifts on its own, so the order they are visited in does
	# not matter, and one already home is left as it is.
	for adventurer: Adventurer in adventurers:
		var moved_toward: Dictionary = moved.get(adventurer.id, NO_FEELINGS)
		var sat_with: Dictionary = sat.get(adventurer.id, NO_FEELINGS)
		for other_id: Variant in adventurer.relations:
			var feelings: Dictionary = adventurer.relations[other_id]
			if not moved_toward.has(str(other_id)):
				var liking := int(feelings["liking"])
				var liking_home := int(adventurer.liking_start.get(other_id, 0))
				if liking != liking_home:
					feelings["liking"] = _toward(liking, liking_home, step)
				var trust := int(feelings["trust"])
				if trust != trust_home:
					feelings["trust"] = _toward(trust, trust_home, step)
				var respect := int(feelings["respect"])
				if respect != respect_home:
					feelings["respect"] = _toward(respect, respect_home, step)
			if not sat_with.has(str(other_id)):
				var attraction := int(feelings["attraction"])
				if attraction != 0:
					feelings["attraction"] = maxi(0, attraction - fade)
	touched.clear()
	sat_together.clear()


## Checks one event type's relations rules, against the parts people play in it.
static func validate_rules(rules: Variant, type: String, parts: Array) -> Array[String]:
	var problems: Array[String] = []
	if not rules is Array:
		return ["Event type %s: relations must be a list of rules." % type]
	for i: int in range((rules as Array).size()):
		var rule: Variant = rules[i]
		var where := "Event type %s's relations rule %d" % [type, i + 1]
		if not rule is Dictionary:
			problems.append("%s is not an object." % where)
			continue
		for key: Variant in rule:
			if not RULE_KEYS.has(str(key)) or str(key) == "event":
				problems.append("%s has unknown key %s." % [where, key])
		for end: String in ["from", "to"]:
			var part := str(rule.get(end, ""))
			if part != "hall" and not parts.has(part) and not (part == "saw" and type != "relation_changed"):
				problems.append("%s: %s is not a part anyone plays in %s." % [where, part, type])
		for tier: Variant in rule.get("tier", []):
			if not ["triumph", "clean_success", "costly_success", "retreat", "bad_failure", "disaster", "wipe_out"].has(str(tier)):
				problems.append("%s names unknown tier %s." % [where, tier])
		if rule.has("pair_kind") and not KINDS.has(str(rule["pair_kind"])):
			problems.append("%s names unknown kind %s." % [where, rule["pair_kind"]])
		if rule.has("from_trait") and not GameData.TEMPERAMENT.has(str(rule["from_trait"])):
			problems.append("%s names unknown trait %s." % [where, rule["from_trait"]])
		if not (rule.has("liking") or rule.has("trust") or rule.has("respect")):
			problems.append("%s moves nothing." % where)
	return problems


## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"pairs": "now", "touched": "temporary", "sat_together": "temporary", "cap_key": "temporary", "_cap": "temporary",
	"liking_scale": "temporary", "_cap_totals": "temporary", "_worked_out": "derived", "_profiles": "derived",
	"_lines": "derived", "_lines_from": "derived",
}
## Variables whose records mix two kinds, and what they mix. They are split
## when knowledge is built (architecture, phase 5).
const MIXED := {
	"pairs": "what two people are to each other now, and since when",
}
## The variables a save leaves out, and why (SaveState).
const SAVE_SKIP := {
	"cap_key": SaveState.BETWEEN_STEPS,
	"_cap": SaveState.BETWEEN_STEPS,
	"liking_scale": SaveState.BETWEEN_STEPS,
	"_cap_totals": SaveState.BETWEEN_STEPS,
	"_worked_out": SaveState.DERIVED,
	"_profiles": SaveState.DERIVED,
	"_lines": SaveState.DERIVED,
	"_lines_from": SaveState.DERIVED,
}


func snapshot() -> Dictionary:
	return SaveState.write(self)


## elder is younger's mentor: two ranks up or more, with the Mentor talent or
## empathy enough, respected by the younger (younger_feels, the younger's
## feelings for the elder), after quests together.
static func _mentor_holds(elder: Adventurer, younger: Adventurer, younger_feels: Dictionary, line: Dictionary,
		tuning: Tuning, quests_together: Dictionary, slack: int) -> bool:
	if elder.rank_on_file - younger.rank_on_file < int(line["mentor_rank_gap"]):
		return false
	if not _has_mentor_talent(elder) and elder.temperament("empathy", tuning) < int(line["mentor_empathy_at"]):
		return false
	if int(younger_feels["respect"]) < int(line["mentor_respect_at"]) + slack:
		return false
	return int(quests_together.get(Chemistry.pair_key(elder.id, younger.id), 0)) >= int(line["mentor_quests"])


## For a grudge, who holds it (the lower liking); for a mentor pair, the mentor.
static func _who_for(kind: String, a: Adventurer, b: Adventurer) -> String:
	match kind:
		"grudge":
			return a.id if int(a.relations[b.id]["liking"]) <= int(b.relations[a.id]["liking"]) else b.id
		"mentor":
			return a.id if a.rank_on_file > b.rank_on_file else b.id
	return ""


static func _toward(value: int, home: int, step: int) -> int:
	if value > home:
		return maxi(home, value - step)
	if value < home:
		return mini(home, value + step)
	return value


static func _sheet_number(person: Person, field: String, other_id: String) -> int:
	var entries: Variant = person.sheet.get(field, {})
	if entries is Dictionary and (entries as Dictionary).has(other_id):
		return int(entries[other_id])
	return 0


static func _sheet_list(person: Person, field: String) -> Array:
	var entries: Variant = person.sheet.get(field, [])
	return entries if entries is Array else []
