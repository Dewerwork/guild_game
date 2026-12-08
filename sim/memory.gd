class_name Memory
extends RefCounted
## Each person's own version of an event: how they came to know it, whether
## they see it as good or bad, and how strongly it sits with them.
##
## A memory is a plain Dictionary kept on the Adventurer, never removed:
##   {"event": event id, "part": their part, "via": "lived" | "saw",
##    "learned": day, "valence": -100 to 100, "strength": 0 to 100,
##    "floor": the least it fades to, "half_life": days}
## and, for something the clerk did that they learned of, "moved": what it
## moved in their trust and loyalty (Reputation); for news they were told of
## someone they like less than fully, with reputation.heard_by_closeness,
## "counts_percent": the share of it that counts in their views (Reputation,
## Repute), as closeness scaled it in the forming; for news they were told,
## "felt": other person id -> what it moved in how they feel about them
## (Gossip). Both are kept so that disbelieving it undoes exactly that.
## Whether they have told the clerk of it is the clerk's knowledge
## (ClerkKnowledge.told_by).
##
## How they feel about it comes from the event type's record (data/events/)
## and data/memory/appraisal.json, in this order:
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
## The day a memory held up by its floor fades (fades_on): never.
const NEVER := 1 << 30


## How this person feels about the event: {"valence": int, "strength": int,
## "half_life_percent": int}, and "closeness_percent" where closeness scaled
## it. closeness is how much they like whoever the event is about, or null
## when it is about nobody else.
static func appraise(person: Person, event: Dictionary, part: String, rules: Dictionary,
		tuning: Tuning, closeness: Variant = null) -> Dictionary:
	var type := str(event["type"])
	var facts: Dictionary = event["facts"]
	var own := _sheet_entry(person, type, part, facts, rules)
	if not own.is_empty():
		return _clamped(float(own.get("valence", 0)), float(own.get("strength", 0)), int(own.get("half_life_percent", 100)))

	var entry := _pick(_base(rules, type, part), facts)
	var valence := float(entry.get("valence", 0))
	var strength := float(entry.get("strength", 0))

	for rule: Variant in rules.get("temperament", []):
		if not rule is Dictionary or not _rule_applies(rule, type, part, facts):
			continue
		var points := float(person.temperament(str(rule["trait"]), tuning) - 50)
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
			var listed: Array[String] = person.seeks if kind == "seek" else (person.avoids if kind == "avoid" else person.dreads)
			if tags.any(func(tag: Variant) -> bool: return listed.has(str(tag))):
				var change: Dictionary = tastes.get(kind, {})
				valence += float(change.get("valence", 0))
				strength += float(change.get("strength", 0))

	if closeness == null:
		return _clamped(valence, strength, int(entry.get("half_life_percent", 100)))
	var close: Dictionary = rules.get("closeness", {})
	var percent := float(close.get("at_zero_percent", 100)) + float(closeness) * float(close.get("percent_per_point", 0))
	percent = clampf(percent, float(close.get("least_percent", 100)), float(close.get("most_percent", 100)))
	# As valence *= percent / 100.0 did, to the last bit.
	var out := _clamped(valence * (percent / 100.0), strength * (percent / 100.0), int(entry.get("half_life_percent", 100)))
	out["closeness_percent"] = percent
	return out


## How the event feels, before anyone's temperament or tastes, to whoever
## plays this part: the type's base valence for it, by its facts.
static func base_valence(rules: Dictionary, event: Dictionary, part: String) -> int:
	return int(_pick(_base(rules, str(event["type"]), part), event["facts"]).get("valence", 0))


## The least this memory will ever fade to, from memory.floor in tuning:
## their own bad injury, a friend's death, coming back from the dead, their
## first finished quest, and the end of a couple or a marriage. 0 for anything else.
static func floor_for(person: Person, event: Dictionary, part: String, tuning: Tuning, closeness: Variant = null) -> int:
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
	elif type == "broke_up" and part != EventLog.HEARD_PART and int(event["size"]) >= 4:
		key = "broke_up"
	elif type == "quest_returned" and part == "member" and (facts.get("first_for", []) as Array).has(person.id):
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


## Forms this person's memory of the event on the given day and keeps it,
## and notes it toward their view of the clerk (Reputation.on_formed) and,
## for a townsperson, of the guild (Repute.on_formed).
## Returns the memory.
static func form(person: Person, event: Dictionary, part: String, day: int, rules: Dictionary,
		tuning: Tuning, closeness: Variant = null) -> Dictionary:
	var felt := appraise(person, event, part, rules, tuning, closeness)
	var memory := {
		"event": int(event["id"]),
		"part": part,
		"via": EventLog.via_for(part),
		"learned": day,
		"valence": int(felt["valence"]),
		"strength": int(felt["strength"]),
		"floor": mini(floor_for(person, event, part, tuning, closeness), int(felt["strength"])),
		"half_life": half_life(int(event["size"]), float(felt["valence"]), person.holds_on, tuning,
			int(felt["half_life_percent"])),
	}
	# News of someone they hardly know counts for less in their view of the
	# clerk and of the guild, as it sits less strongly with them.
	if str(memory["via"]) == "heard" and float(felt.get("closeness_percent", 100.0)) < 100.0 \
			and bool(tuning.value("reputation.heard_by_closeness")):
		memory["counts_percent"] = roundi(float(felt["closeness_percent"]))
	person.memories.append(memory)
	Reputation.on_formed(person, memory, event, tuning)
	Repute.on_formed(person, memory, event, tuning)
	return memory


## How strongly the memory sits with them on this day.
static func effective(memory: Dictionary, day: int) -> float:
	var age := maxi(0, day - int(memory["learned"]))
	var faded := float(memory["strength"]) * pow(0.5, float(age) / float(maxi(1, int(memory["half_life"]))))
	return maxf(float(memory["floor"]), faded)


static func is_faded(memory: Dictionary, day: int, tuning: Tuning) -> bool:
	return effective(memory, day) < tuning.get_float("memory.faded_below")


## The first day after this one on which the memory sits under below, or
## NEVER if its floor holds it there. It is not under it on this day. As it
## fades steadily, the day is found by halving between a day it was not and
## one it was, starting from the day its strength halves down to below.
static func fades_on(memory: Dictionary, day: int, below: float) -> int:
	if float(memory["floor"]) >= below:
		return NEVER
	var gone := day + 1
	if float(memory["strength"]) > below:
		gone = maxi(gone, int(memory["learned"]) + ceili(float(maxi(1, int(memory["half_life"])))
			* log(float(memory["strength"]) / below) / log(2.0)))
	var held := day
	while effective(memory, gone) >= below:
		held = gone
		gone += maxi(1, gone - day)
	if gone - 1 > held and effective(memory, gone - 1) >= below:
		held = gone - 1
	while gone - held > 1:
		var middle := (held + gone) >> 1
		if effective(memory, middle) < below:
			gone = middle
		else:
			held = middle
	return gone


## How far their unfaded memories pull where morale settles, before the cap.
## Everyone's is asked each morning, so the memories that had not faded are
## kept on them from day to day (Person.pulling), each with the day it fades
## (fades_on): a memory fades steadily, and nothing makes one stronger again,
## so each is looked at once, and dropped on the day it fades. One that is
## let go sooner (Quash) has strength 0, and is passed over as faded.
static func memory_pull(person: Person, day: int, tuning: Tuning) -> float:
	var percent := tuning.get_float("memory.morale_pull_percent")
	var faded_below := tuning.get_float("memory.faded_below")
	var total := 0.0
	for held: Dictionary in _pulling(person, day, faded_below):
		var memory: Dictionary = held["memory"]
		# Worked out once a memory: is_faded() would work it out again.
		var strength := effective(memory, day)
		if strength < faded_below:
			continue
		total += float(memory["valence"]) * strength * percent / 10000.0
	return total


## Their memories not faded on this day, oldest first, as {"memory", "fades"}
## (memory_pull). Each memory is in it or has faded.
static func _pulling(person: Person, day: int, faded_below: float) -> Array[Dictionary]:
	var count := person.memories.size()
	if person.pulling_day == day and person.pulling_seen == count:
		return person.pulling
	if day < person.pulling_day or person.pulling_seen > count:
		person.pulling = []
		person.pulling_seen = 0
	elif person.pulling_day != day:
		var still: Array[Dictionary] = []
		for held: Dictionary in person.pulling:
			if int(held["fades"]) > day:
				still.append(held)
		person.pulling = still
	for i: int in range(person.pulling_seen, count):
		var memory: Dictionary = person.memories[i]
		if effective(memory, day) >= faded_below:
			person.pulling.append({"memory": memory, "fades": fades_on(memory, day, faded_below)})
	person.pulling_seen = count
	person.pulling_day = day
	return person.pulling


## How far their backstory pulls where morale settles: backstory events of
## formative things and losses, with a feeling, at memory.backstory_strength, never fading.
static func backstory_pull(person: Person, tuning: Tuning) -> float:
	var percent := tuning.get_float("memory.morale_pull_percent")
	var strength := tuning.get_float("memory.backstory_strength")
	var total := 0.0
	for event: Dictionary in person.backstory:
		var facts: Dictionary = event["facts"]
		if BACKSTORY_KINDS.has(str(facts["kind"])) and facts.has("feeling"):
			total += float(facts["feeling"]) * strength * percent / 10000.0
	return total


## Where their morale settles on this day: morale_base, moved by their
## memories and backstory, by at most memory.morale_pull_cap either way.
static func resting_point(person: Person, day: int, tuning: Tuning) -> int:
	var cap := tuning.get_float("memory.morale_pull_cap")
	var pull := clampf(memory_pull(person, day, tuning) + backstory_pull(person, tuning), -cap, cap)
	return clampi(person.morale_base + roundi(pull), 0, 100)


## The base for a sheet's starting morale: chosen so that on day 1, with
## their backstory pulling, they settle where their sheet says.
static func base_for(sheet_morale: int, person: Person, tuning: Tuning) -> int:
	var cap := tuning.get_float("memory.morale_pull_cap")
	return sheet_morale - roundi(clampf(backstory_pull(person, tuning), -cap, cap))


## Checks appraisal.json's temperament rules: each names a real trait, event
## and part. Each part's own feeling is checked with its event type (EventLog).
static func validate(rules: Dictionary, traits: Array) -> Array[String]:
	var problems: Array[String] = []
	for rule: Variant in rules.get("temperament", []):
		if not rule is Dictionary or not traits.has(str((rule as Dictionary).get("trait", ""))):
			problems.append("appraisal.json has a temperament rule with an unknown trait.")
			continue
		problems.append_array(_validate_events(rule.get("events", {}), "a %s rule" % rule["trait"]))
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
			if not EventLog.can_feel_as(str(type), str(part)) or EventLog.CLERK_PARTS.has(str(part)):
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
			if not EventLog.can_feel_as(str(type), str(part)):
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
static func _sheet_entry(person: Person, type: String, part: String, facts: Dictionary, rules: Dictionary) -> Dictionary:
	var block: Variant = person.sheet.get("appraisal", {})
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
