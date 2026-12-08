class_name Conditions
extends RefCounted
## Named conditions: wounds, sickness, fatigue, lasting harm, losses, hurts of
## the mind and magical conditions. The definitions live in
## data/conditions.json; each one an adventurer carries is a Dictionary made by
## make(), with a copy of what it does, so the adventurer needs no data to
## read it.
##
## Three facts about each condition are kept apart:
##   "aware":  the holder knows they have it.
##   "hidden": the holder is keeping it from the guild.
## Whether it is on the clerk's file, and whether the file can name it, is
## the clerk's knowledge (ClerkKnowledge.knows_condition, condition_named),
## not part of the condition. Only conditions on file reach a view.
## "holder" is the id of whoever has it.

const KINDS: Array[String] = ["fatigue", "wound", "sickness", "lasting", "loss", "magical", "mind"]
## Kinds that count toward the old Hurt and Badly hurt, and slow a party home.
const BODY_KINDS: Array[String] = ["fatigue", "wound", "sickness"]
const SEVERITY_WORDS: Array[String] = ["", "Minor", "Moderate", "Serious", "Grave"]
## The proctor skill on a staff sheet that assessing each kind uses.
const SKILL_FOR_KIND := {
	"fatigue": "fatigue", "wound": "wounds", "sickness": "sickness", "lasting": "lasting",
	"loss": "losses", "magical": "magical", "mind": "mind",
}
## How a condition can look in the hall. "plaster" and "sling" are the looks
## for Hurt and Badly hurt from before conditions had names.
const LOOKS: Array[String] = ["plaster", "sling", "bandaged_arm", "head_bandage", "crutch", "eyepatch", "pinned_sleeve"]
const PLACES: Array[String] = ["body", "head", "torso", "arm", "hand", "leg", "foot", "eye", "mind"]
## The fields every entry in conditions.json needs.
const FIELDS: Array[String] = ["id", "name", "kind", "severity", "places", "visible", "heal_days", "effects",
	"bars_dispatch", "pain", "treatments", "note"]
const FATES: Array[String] = ["hurt", "badly_hurt"]


## A new condition of this definition, as an adventurer carries it.
static func make(def: Dictionary, place: String, day: int, source: String, uid: int) -> Dictionary:
	var heal: Variant = def.get("heal_days")
	return {
		"uid": uid,
		"id": str(def["id"]),
		"name": str(def["name"]),
		"kind": str(def["kind"]),
		"severity": int(def["severity"]),
		"place": place,
		"since_day": day,
		"heal_left": int(heal) if heal != null else -1,
		"bonus_left": 0,
		"treated": [],
		"aware": bool(def.get("felt", true)),
		"hidden": false,
		"source": source,
		"effects": (def.get("effects", {}) as Dictionary).duplicate(true),
		"bars_dispatch": bool(def.get("bars_dispatch", false)),
		"visible": bool(def.get("visible", false)),
		"pain": int(def.get("pain", 0)),
		"look": str(def.get("look", "")),
		"looked": 0,
		"fitted": "",
		"restore_percent": 0,
		"cure_day": 0,
	}


## Turns a condition into another definition, as when one gets worse, keeping
## who has it and where. What the guild knows of it is kept by its uid, so
## that stays too; the file can name the new condition (see Simulation).
static func become(cond: Dictionary, def: Dictionary, day: int) -> void:
	var keep := {"uid": cond["uid"], "holder": cond.get("holder", ""), "place": cond["place"], "hidden": cond["hidden"],
		"aware": cond["aware"] or bool(def.get("felt", true)), "source": cond["source"]}
	var fresh := make(def, str(cond["place"]), day, str(cond["source"]), int(cond["uid"]))
	cond.clear()
	cond.merge(fresh, true)
	cond.merge(keep, true)
	if not (def.get("places", []) as Array).has(cond["place"]):
		cond["place"] = str((def["places"] as Array)[0])


## True if the condition heals in time; false for lasting harm and losses.
static func heals(cond: Dictionary) -> bool:
	return int(cond["heal_left"]) >= 0


## True if the condition counts toward the old Hurt and Badly hurt.
static func is_body(cond: Dictionary) -> bool:
	return BODY_KINDS.has(str(cond["kind"])) and heals(cond)


## A condition nobody could keep quiet: one that stops them going out, or
## shows plainly at severity 3 or more (D28).
static func can_hide(cond: Dictionary) -> bool:
	if bool(cond["bars_dispatch"]):
		return false
	return not (bool(cond["visible"]) and int(cond["severity"]) >= 3)


## Makes it known: on the clerk's file, no longer hidden, and known to
## whoever has it.
static func reveal(cond: Dictionary, file: ClerkKnowledge) -> void:
	file.file_condition(cond)
	cond["hidden"] = false
	cond["aware"] = true


## True if the holder keeps a new condition from the guild: a rule on courage
## and ambition against the pain of it, or masking their spirits for a hurt
## of the mind. Nobody hides what they do not know they have.
static func hides(adventurer: Adventurer, cond: Dictionary, tuning: Tuning) -> bool:
	if tuning.get_int("conditions.hiding") == 0 or not bool(cond["aware"]) or not can_hide(cond):
		return false
	if str(cond["kind"]) == "mind":
		return adventurer.masks_morale
	var score := (adventurer.temperament("courage", tuning) - 50) + (adventurer.temperament("ambition", tuning) - 50) \
		- int(cond["pain"]) * tuning.get_int("conditions.hide_pain_weight")
	return score >= tuning.get_int("conditions.hide_at")


## How much a condition's effects still apply, in percent: less for a loss
## with a fitted limb.
static func effect_percent(cond: Dictionary) -> int:
	return 100 - int(cond.get("restore_percent", 0)) if not str(cond.get("fitted", "")).is_empty() else 100


static func fit_of(cond: Dictionary) -> float:
	return float((cond["effects"] as Dictionary).get("fit", 0)) * float(effect_percent(cond)) / 100.0


static func attribute_of(cond: Dictionary, attribute_name: String) -> int:
	var scores: Dictionary = (cond["effects"] as Dictionary).get("attributes", {})
	return roundi(float(scores.get(attribute_name, 0)) * float(effect_percent(cond)) / 100.0)


static func skill_of(cond: Dictionary, tag: String) -> int:
	var scores: Dictionary = (cond["effects"] as Dictionary).get("skills", {})
	return roundi(float(scores.get(tag, 0)) * float(effect_percent(cond)) / 100.0)


static func severity_word(severity: int) -> String:
	return SEVERITY_WORDS[clampi(severity, 0, SEVERITY_WORDS.size() - 1)]


## The definition a fate brings on a quest with these demands: one whose
## "from" names the fate and any of the tags, or, failing that, any that names
## the fate. Returns {} if none does.
static func pick_for_fate(fate: String, tags: Array, data: GameData, rng: RandomNumberGenerator, kinds: Array = []) -> Dictionary:
	var matching: Array[Dictionary] = []
	var any: Array[Dictionary] = []
	for id: String in data.condition_order:
		var def: Dictionary = data.conditions[id]
		var from: Variant = def.get("from")
		if not from is Dictionary or not ((from as Dictionary).get("fates", []) as Array).has(fate):
			continue
		if not kinds.is_empty() and not kinds.has(str(def["kind"])):
			continue
		any.append(def)
		for tag: Variant in (from as Dictionary).get("tags", []):
			if tags.has(str(tag)):
				matching.append(def)
				break
	var pool := matching if not matching.is_empty() else any
	if pool.is_empty():
		return {}
	return pool[rng.randi_range(0, pool.size() - 1)]


## A place for a new condition of this definition.
static func place_for(def: Dictionary, rng: RandomNumberGenerator) -> String:
	var places: Array = def.get("places", ["body"])
	return str(places[rng.randi_range(0, places.size() - 1)]) if places.size() > 1 else str(places[0])


## How a condition reads on a file or in a debrief: its name and place.
static func label(cond: Dictionary) -> String:
	var place := str(cond["place"])
	if place == "body" or place == "mind":
		return str(cond["name"])
	return "%s (%s)" % [cond["name"], place]


## Checks conditions.json. Returns the problems found.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	if data.conditions.is_empty():
		problems.append("conditions.json lists no conditions.")
	var kinds_seen := {}
	for id: String in data.condition_order:
		var def: Dictionary = data.conditions[id]
		for field: String in FIELDS:
			if not def.has(field):
				problems.append("Condition %s is missing %s." % [id, field])
		var kind := str(def.get("kind", ""))
		kinds_seen[kind] = true
		if not KINDS.has(kind):
			problems.append("Condition %s has an unknown kind %s." % [id, kind])
		var severity := int(def.get("severity", 0))
		if severity < 1 or severity > 4:
			problems.append("Condition %s has a severity outside 1 to 4." % id)
		if int(def.get("pain", 0)) < 0 or int(def.get("pain", 0)) > 3:
			problems.append("Condition %s has pain outside 0 to 3." % id)
		if bool(def.get("bars_dispatch", false)) and severity < 3:
			problems.append("Condition %s bars dispatch below severity 3." % id)
		var places: Variant = def.get("places", [])
		if not places is Array or (places as Array).is_empty():
			problems.append("Condition %s needs at least one place." % id)
		else:
			for place: Variant in places:
				if not PLACES.has(str(place)):
					problems.append("Condition %s has an unknown place %s." % [id, place])
		var heal: Variant = def.get("heal_days")
		if heal != null and int(heal) <= 0:
			problems.append("Condition %s heals in %s days; use null for never." % [id, heal])
		if (kind == "lasting" or kind == "loss") and heal != null:
			problems.append("Condition %s is %s, so it never heals: heal_days should be null." % [id, kind])
		var look := str(def.get("look", ""))
		if not look.is_empty() and not LOOKS.has(look):
			problems.append("Condition %s has an unknown look %s." % [id, look])
		var effects: Variant = def.get("effects", {})
		if effects is Dictionary:
			for attribute_name: Variant in (effects as Dictionary).get("attributes", {}):
				if not Attributes.NAMES.has(str(attribute_name)):
					problems.append("Condition %s changes unknown attribute %s." % [id, attribute_name])
			for tag: Variant in (effects as Dictionary).get("skills", {}):
				if not data.tags.has(str(tag)):
					problems.append("Condition %s changes unknown skill %s." % [id, tag])
		var treatments: Variant = def.get("treatments", {})
		if treatments is Dictionary:
			for treatment_id: Variant in treatments:
				if not data.treatments.has(str(treatment_id)):
					problems.append("Condition %s lists unknown treatment %s." % [id, treatment_id])
		var untreated: Variant = def.get("untreated")
		if untreated != null:
			if not untreated is Dictionary or not data.conditions.has(str((untreated as Dictionary).get("becomes", ""))):
				problems.append("Condition %s gets worse into a condition that does not exist." % id)
			elif int(untreated.get("after_days", 0)) <= 0 or int(untreated.get("chance_percent", -1)) < 0:
				problems.append("Condition %s needs after_days above 0 and a chance of 0 or more." % id)
		var eases: Variant = def.get("eases_to")
		if eases != null and not str(eases).is_empty() and not data.conditions.has(str(eases)):
			problems.append("Condition %s eases to %s, which does not exist." % [id, eases])
		var from: Variant = def.get("from")
		if from != null:
			if not from is Dictionary:
				problems.append("Condition %s has a from that is not an object." % id)
			else:
				for tag: Variant in (from as Dictionary).get("tags", []):
					if not data.tags.has(str(tag)):
						problems.append("Condition %s comes from unknown tag %s." % [id, tag])
				for fate: Variant in (from as Dictionary).get("fates", []):
					if not FATES.has(str(fate)):
						problems.append("Condition %s comes from unknown fate %s." % [id, fate])
	for kind: String in KINDS:
		if not kinds_seen.has(kind):
			problems.append("conditions.json has no %s conditions." % kind)
	for generic: String in ["hurt", "badly_hurt"]:
		if not data.conditions.has(generic):
			problems.append("conditions.json needs the general %s condition." % generic)
	return problems
