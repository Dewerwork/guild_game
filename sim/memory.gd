class_name Memory
extends RefCounted
## Each person's own version of an event: how they came to know it, whether
## they see it as good or bad, and how strongly it sits with them.
##
## A memory is a plain Dictionary kept on the Adventurer, never removed:
##   {"event": event id, "part": their part, "via": "lived" | "saw",
##    "learned": day, "valence": -100 to 100, "strength": 0 to 100,
##    "floor": the least it fades to, "half_life": days, "told_clerk": bool}
##
## How they feel about it comes from data/memory/appraisal.json, in this order:
##   1. base: valence and strength for the event type and their part;
##   2. temperament: rules that shift or amplify it by a trait;
##   3. tastes: a quest carrying something they seek, avoid or dread;
##   4. closeness: for an event about someone else, how much they like them;
##   5. their sheet's own "appraisal" block, which wins outright when it has
##      an entry, like a sheet's own reactions.
##
## A memory fades: its effective strength on a day is
##   max(floor, strength x 0.5 ^ (days since learned / half_life)),
## worked out when read, so nothing ticks each day. Below memory.faded_below
## it is faded: never volunteered and no longer moving morale, but still
## answered when asked about.

## Backstory facts of these kinds, with a feeling, count as memories from
## before day 1. They never fade.
const BACKSTORY_KINDS: Array[String] = ["formative", "loss"]


## How this person feels about the event: {"valence": int, "strength": int,
## "half_life_percent": int}. closeness is how much they like whoever the
## event is about, or null when it is about nobody else.
static func appraise(adventurer: Adventurer, event: Dictionary, part: String, rules: Dictionary,
		tuning: Tuning, closeness: Variant = null) -> Dictionary:
	var type := str(event["type"])
	var facts: Dictionary = event["facts"]
	var own := _sheet_entry(adventurer, type, part, facts, rules)
	if not own.is_empty():
		return _clamped(float(own.get("valence", 0)), float(own.get("strength", 0)), int(own.get("half_life_percent", 100)))

	var entry := _pick(_base(rules, type, part), facts)
	var valence := float(entry.get("valence", 0))
	var strength := float(entry.get("strength", 0))

	for rule: Variant in rules.get("temperament", []):
		if not rule is Dictionary or not _rule_applies(rule, type, part, facts):
			continue
		var points := float(adventurer.temperament(str(rule["trait"]), tuning) - 50)
		if rule.has("shift"):
			valence += points * float(rule["shift"])
		if rule.has("amplify"):
			valence *= maxf(0.0, 1.0 + points * float(rule["amplify"]) / 100.0)
		if rule.has("strength"):
			strength += points * float(rule["strength"])

	var tastes: Dictionary = rules.get("tastes", {})
	var scope := str((tastes.get("events", {}) as Dictionary).get(type, ""))
	if not scope.is_empty() and not EventLog.SEEN_PARTS.has(part):
		var tags: Array = (facts.get("tags", []) as Array).duplicate()
		if scope == "all":
			tags.append_array(facts.get("hidden", []))
		for kind: String in ["seek", "avoid", "dread"]:
			var listed: Array[String] = adventurer.seeks if kind == "seek" else (adventurer.avoids if kind == "avoid" else adventurer.dreads)
			if tags.any(func(tag: Variant) -> bool: return listed.has(str(tag))):
				var change: Dictionary = tastes.get(kind, {})
				valence += float(change.get("valence", 0))
				strength += float(change.get("strength", 0))

	if closeness != null:
		var close: Dictionary = rules.get("closeness", {})
		var percent := float(close.get("at_zero_percent", 100)) + float(closeness) * float(close.get("percent_per_point", 0))
		percent = clampf(percent, float(close.get("least_percent", 100)), float(close.get("most_percent", 100)))
		valence *= percent / 100.0
		strength *= percent / 100.0
	return _clamped(valence, strength, int(entry.get("half_life_percent", 100)))


## The least this memory will ever fade to, from memory.floor in tuning:
## their own bad injury, a friend's death, coming back from the dead, their
## first finished quest, and the end of a couple or a marriage. 0 for anything else.
static func floor_for(adventurer: Adventurer, event: Dictionary, part: String, tuning: Tuning, closeness: Variant = null) -> int:
	var type := str(event["type"])
	var facts: Dictionary = event["facts"]
	var key := ""
	if type == "hurt" and part == "hurt" and str(facts.get("condition", "")) == "Badly hurt":
		key = "own_badly_hurt"
	elif (type == "died" or type == "marked_dead") and EventLog.SEEN_PARTS.has(part) \
			and closeness != null and float(closeness) >= tuning.get_float("memory.friend_at"):
		key = "friend_died"
	elif type == "came_back" and part == "came_back":
		key = "came_back"
	elif type == "broke_up" and int(event["size"]) >= 4:
		key = "broke_up"
	elif type == "quest_returned" and part == "member" and (facts.get("first_for", []) as Array).has(adventurer.id):
		key = "first_completed_quest"
	if key.is_empty():
		return 0
	return tuning.get_int("memory.floor." + key)


## Days for the memory's strength to halve: memory.half_life_days by size,
## stretched by how strong the feeling is, by the appraisal's
## half_life_percent (news heard in the hall fades faster than what they
## lived), and by the sheet's holds_on percent.
static func half_life(size: int, valence: float, holds_on: int, tuning: Tuning, percent: int = 100) -> int:
	var by_size := tuning.get_list("memory.half_life_days")
	var days := float(by_size[clampi(size, 1, by_size.size()) - 1])
	days *= 1.0 + absf(valence) / 100.0 * tuning.get_float("memory.strong_feeling_stretch_percent") / 100.0
	days *= float(percent) / 100.0
	days *= float(holds_on) / 100.0
	return maxi(1, roundi(days))


## Forms this person's memory of the event on the given day and keeps it.
## Returns the memory.
static func form(adventurer: Adventurer, event: Dictionary, part: String, day: int, rules: Dictionary,
		tuning: Tuning, closeness: Variant = null) -> Dictionary:
	var felt := appraise(adventurer, event, part, rules, tuning, closeness)
	var memory := {
		"event": int(event["id"]),
		"part": part,
		"via": EventLog.via_for(part),
		"learned": day,
		"valence": int(felt["valence"]),
		"strength": int(felt["strength"]),
		"floor": mini(floor_for(adventurer, event, part, tuning, closeness), int(felt["strength"])),
		"half_life": half_life(int(event["size"]), float(felt["valence"]), adventurer.holds_on, tuning,
			int(felt["half_life_percent"])),
		"told_clerk": false,
	}
	adventurer.memories.append(memory)
	return memory


## How strongly the memory sits with them on this day.
static func effective(memory: Dictionary, day: int) -> float:
	var age := maxi(0, day - int(memory["learned"]))
	var faded := float(memory["strength"]) * pow(0.5, float(age) / float(maxi(1, int(memory["half_life"]))))
	return maxf(float(memory["floor"]), faded)


static func is_faded(memory: Dictionary, day: int, tuning: Tuning) -> bool:
	return effective(memory, day) < tuning.get_float("memory.faded_below")


## How far their unfaded memories pull where morale settles, before the cap.
static func memory_pull(adventurer: Adventurer, day: int, tuning: Tuning) -> float:
	var percent := tuning.get_float("memory.morale_pull_percent")
	var faded_below := tuning.get_float("memory.faded_below")
	var total := 0.0
	for memory: Dictionary in adventurer.memories:
		# Worked out once a memory: is_faded() would work it out again.
		var strength := effective(memory, day)
		if strength < faded_below:
			continue
		total += float(memory["valence"]) * strength * percent / 10000.0
	return total


## How far their backstory pulls where morale settles: formative facts and
## losses with a feeling, at memory.backstory_strength, never fading.
static func backstory_pull(adventurer: Adventurer, tuning: Tuning) -> float:
	var percent := tuning.get_float("memory.morale_pull_percent")
	var strength := tuning.get_float("memory.backstory_strength")
	var total := 0.0
	for fact: Dictionary in adventurer.facts:
		if BACKSTORY_KINDS.has(str(fact.get("kind", ""))) and fact.has("feeling"):
			total += float(fact["feeling"]) * strength * percent / 10000.0
	return total


## Where their morale settles on this day: morale_base, moved by their
## memories and backstory, by at most memory.morale_pull_cap either way.
static func resting_point(adventurer: Adventurer, day: int, tuning: Tuning) -> int:
	var cap := tuning.get_float("memory.morale_pull_cap")
	var pull := clampf(memory_pull(adventurer, day, tuning) + backstory_pull(adventurer, tuning), -cap, cap)
	return clampi(adventurer.morale_base + roundi(pull), 0, 100)


## The base for a sheet's starting morale: chosen so that on day 1, with
## their backstory pulling, they settle where their sheet says.
static func base_for(sheet_morale: int, adventurer: Adventurer, tuning: Tuning) -> int:
	var cap := tuning.get_float("memory.morale_pull_cap")
	return sheet_morale - roundi(clampf(backstory_pull(adventurer, tuning), -cap, cap))


## Checks appraisal.json: every event type and part someone can play has a
## base feeling, and every rule names a real trait, event and part.
static func validate(rules: Dictionary, traits: Array) -> Array[String]:
	var problems: Array[String] = []
	var base: Variant = rules.get("base", {})
	if not base is Dictionary:
		return ["appraisal.json has no base feelings."]
	for type: String in EventLog.TYPES:
		for part: String in EventLog.TYPES[type]:
			if EventLog.CLERK_PARTS.has(part) or EventLog.UNREMEMBERED_PARTS.has(part):
				continue
			var entry := _base(rules, type, part)
			if entry.is_empty():
				problems.append("appraisal.json has no base feeling for %s as %s." % [type, part])
			elif entry.has("by") and not entry.has("default"):
				problems.append("appraisal.json: %s as %s splits by %s but has no default." % [type, part, entry["by"]])
	for type: Variant in base:
		if not EventLog.TYPES.has(str(type)):
			problems.append("appraisal.json has a base feeling for unknown event %s." % type)
	for rule: Variant in rules.get("temperament", []):
		if not rule is Dictionary or not traits.has(str((rule as Dictionary).get("trait", ""))):
			problems.append("appraisal.json has a temperament rule with an unknown trait.")
			continue
		problems.append_array(_validate_events(rule.get("events", {}), "a %s rule" % rule["trait"]))
	var tastes: Variant = rules.get("tastes", {})
	if tastes is Dictionary:
		for type: Variant in (tastes as Dictionary).get("events", {}):
			if not EventLog.TYPES.has(str(type)):
				problems.append("appraisal.json: tastes name unknown event %s." % type)
	return problems


## Checks a sheet's own appraisal block.
static func validate_sheet(label: String, block: Variant) -> Array[String]:
	if block == null:
		return []
	if not block is Dictionary:
		return ["Adventurer %s has an appraisal that is not an object." % label]
	var problems: Array[String] = []
	for type: Variant in block:
		if not EventLog.TYPES.has(str(type)):
			problems.append("Adventurer %s has an appraisal for unknown event %s." % [label, type])
			continue
		if not block[type] is Dictionary:
			problems.append("Adventurer %s's appraisal for %s is not an object." % [label, type])
			continue
		for part: Variant in block[type]:
			if not (EventLog.TYPES[str(type)] as Array).has(str(part)) or EventLog.CLERK_PARTS.has(str(part)):
				problems.append("Adventurer %s has an appraisal for %s as unknown part %s." % [label, type, part])
	return problems


static func _validate_events(events: Variant, where: String) -> Array[String]:
	var problems: Array[String] = []
	if not events is Dictionary:
		return ["appraisal.json: %s has no events." % where]
	for type: Variant in events:
		if not EventLog.TYPES.has(str(type)):
			problems.append("appraisal.json: %s names unknown event %s." % [where, type])
			continue
		for part: Variant in events[type]:
			if not (EventLog.TYPES[str(type)] as Array).has(str(part)):
				problems.append("appraisal.json: %s names unknown part %s of %s." % [where, part, type])
	return problems


static func _base(rules: Dictionary, type: String, part: String) -> Dictionary:
	var by_type: Variant = (rules.get("base", {}) as Dictionary).get(type, {})
	if not by_type is Dictionary:
		return {}
	var entry: Variant = (by_type as Dictionary).get(part, {})
	return entry if entry is Dictionary else {}


## The entry for these facts: itself, or, for an entry split by a fact, the
## entry for that fact's value or its default.
static func _pick(entry: Dictionary, facts: Dictionary) -> Dictionary:
	if not entry.has("by"):
		return entry
	var value := str(facts.get(str(entry["by"]), ""))
	var picked: Variant = entry.get(value, entry.get("default", {}))
	return picked if picked is Dictionary else {}


## Their sheet's own feeling about this, or {}. It mirrors the base: an
## entry with a valence, or entries for each value of the fact the base splits by.
static func _sheet_entry(adventurer: Adventurer, type: String, part: String, facts: Dictionary, rules: Dictionary) -> Dictionary:
	var block: Variant = adventurer.sheet.get("appraisal", {})
	if not block is Dictionary or not (block as Dictionary).get(type) is Dictionary:
		return {}
	var entry: Variant = (block[type] as Dictionary).get(part)
	if not entry is Dictionary:
		return {}
	if (entry as Dictionary).has("valence"):
		return entry
	var base := _base(rules, type, part)
	if not base.has("by"):
		return {}
	var picked: Variant = (entry as Dictionary).get(str(facts.get(str(base["by"]), "")))
	return picked if picked is Dictionary else {}


static func _rule_applies(rule: Dictionary, type: String, part: String, facts: Dictionary) -> bool:
	var events: Variant = rule.get("events", {})
	if not events is Dictionary or not (events as Dictionary).has(type):
		return false
	var parts: Array = events[type]
	if not parts.is_empty() and not parts.has(part):
		return false
	var wanted: Variant = rule.get("facts", {})
	if wanted is Dictionary:
		for key: Variant in wanted:
			if not (wanted[key] as Array).has(facts.get(str(key))):
				return false
	return true


static func _clamped(valence: float, strength: float, half_life_percent: int = 100) -> Dictionary:
	return {"valence": clampi(roundi(valence), -100, 100), "strength": clampi(roundi(strength), 0, 100),
		"half_life_percent": maxi(1, half_life_percent)}
