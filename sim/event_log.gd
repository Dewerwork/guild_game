class_name EventLog
extends RefCounted
## Everything that has happened in the campaign, written once as it really
## happened and never changed or removed afterwards. Hard facts (who was
## there, deaths, what is on the guild's paperwork) live here, so nothing can
## drift them. Each person keeps their own memory of an event (see Memory).
##
## An event is a plain Dictionary:
##   {"id": int, "day": int, "type": String, "size": 1 to 5,
##    "people": {person id: their part, ...},   "clerk" is the clerk's id
##    "quest": quest id or "", "facts": {...},
##    "witnesses": [person ids who were there]}
## Whether the clerk knows of an event is the clerk's knowledge, not part of
## what happened: ask ClerkKnowledge.knows_event.
## Everyone in people and witnesses forms a memory of it. A witness who is
## not in people takes the part "saw".

const CLERK := "clerk"
## Where the event types are written, one record per file named by its type.
const DIR := "res://data/events"
## What a record may say. See docs/content/event.md.
const RECORD_KEYS: Array[String] = ["id", "about", "parts", "clerk_parts", "unremembered_parts", "incident",
	"witness_subject", "other_side", "reported", "cannot_open", "soft_facts", "hidden_facts", "file", "appraisal",
	"relations", "tastes", "tellable", "juice", "scales", "reasons", "gist", "reputation", "repute", "tier_words",
	# The fields written for David's review, still drafts (GameData.warnings).
	"draft"]
## The blanks a tellable type's gist may use (RumourWords.gist): the people
## it is about, the other side of it, and these facts as they are believed.
const GIST_BLANKS: Array[String] = ["people", "other", "quest", "condition", "tier", "rank", "result", "title", "class",
	"field", "filed", "words", "road", "outcome"]
const FILE_KEYS: Array[String] = ["subject", "other", "wording", "wording_by_place"]
## The part on a memory of something someone was told of and was not at
## (gossip). Nobody plays it in the event, so it is in no type's parts; a
## tellable type keys its appraisal for second-hand news by it.
const HEARD_PART := "heard_of"
## Parts for someone who saw it happen to someone else, or was told of it,
## rather than lived it.
const SEEN_PARTS: Array[String] = ["saw", "in_hall", HEARD_PART]

## The tables below are read once from the records in data/events/, when the
## game first asks about an event. Read them; never change them. They keep
## the names they had as constants.
##
## Type -> its whole record.
static var RECORDS: Dictionary = {}
## Every event type, with the parts people can play in it. The clerk's parts
## are listed in CLERK_PARTS; everyone else's need an appraisal.
static var TYPES: Dictionary = {}
## Parts only the clerk plays. The clerk forms no memories.
static var CLERK_PARTS: Array[String] = []
## What happened on the road, told when someone is asked about a quest.
static var INCIDENTS: Array[String] = []
## Parts nobody lives to remember.
static var UNREMEMBERED_PARTS: Array[String] = []
## For events that happen to one person and are seen by others: the part of
## the one it happened to. A witness's feeling about it follows how much they
## like that person.
static var MAIN_PART: Dictionary = {}
## For events between two people: from each side, the part of the other.
static var OTHER_PART: Dictionary = {}


static func _static_init() -> void:
	use(GameData.read_records(DIR))


## Fills the tables from the records.
static func use(records: Array) -> void:
	RECORDS = {}
	TYPES = {}
	CLERK_PARTS = []
	INCIDENTS = []
	UNREMEMBERED_PARTS = []
	MAIN_PART = {}
	OTHER_PART = {}
	for record: Variant in records:
		if not record is Dictionary or not (record as Dictionary).get("parts") is Array:
			continue
		var type := str((record as Dictionary).get("id", ""))
		RECORDS[type] = record
		TYPES[type] = record["parts"]
		for pair: Array in [["clerk_parts", CLERK_PARTS], ["unremembered_parts", UNREMEMBERED_PARTS]]:
			var listed: Variant = (record as Dictionary).get(pair[0], [])
			if listed is Array:
				for part: Variant in listed:
					if not (pair[1] as Array).has(str(part)):
						(pair[1] as Array).append(str(part))
		if bool((record as Dictionary).get("incident", false)):
			INCIDENTS.append(type)
		if (record as Dictionary).has("witness_subject"):
			MAIN_PART[type] = str(record["witness_subject"])
		if (record as Dictionary).get("other_side") is Dictionary:
			OTHER_PART[type] = record["other_side"]


## The record for an event type, or {}.
static func record(type: String) -> Dictionary:
	return RECORDS.get(type, {})


## How a job ended, in words someone would say: the type's tier_words for
## the tier (quest_returned: "with the job done"), so nobody says the file's
## word for it ("Clean success") aloud. "" for a type or tier with none.
static func tier_words(type: String, tier_id: String) -> String:
	var words: Variant = record(type).get("tier_words", {})
	return str((words as Dictionary).get(tier_id, "")) if words is Dictionary else ""


## What the clerk's file says of an event type: {"subject": the part of
## whoever it is mainly about, "other": the other side's part, "wording",
## "wording_by_place": {where: wording}}, or {} when it is never filed.
static func file_of(type: String) -> Dictionary:
	var file: Variant = record(type).get("file", {})
	return file if file is Dictionary else {}


## Whether the clerk learns of this type from a debrief report, when it
## happened on a quest, rather than by being there.
static func is_reported(type: String) -> bool:
	return bool(record(type).get("reported", false))


## Whether someone who played this part can be in the hall to open with a
## memory of it: not those who left the desk without signing, nor someone
## who has left the guild.
static func can_open(type: String, part: String) -> bool:
	var never: Variant = record(type).get("cannot_open", [])
	return not (never is Array and (never as Array).has(part))


## Whether a fact of this type is soft: one that can differ between tellers,
## such as how big it was, who was to blame and why (MEM-13). Every other
## fact is hard and never drifts (MEM-8): that it happened, who was there,
## deaths, paperwork, the terms of a promise. An event's size is always soft.
static func is_soft(type: String, fact: String) -> bool:
	var soft: Variant = record(type).get("soft_facts", [])
	return fact == "size" or (soft is Array and (soft as Array).has(fact))


## Whether people pass news of this type on to each other (gossip).
static func is_tellable(type: String) -> bool:
	return _marked_tellable(record(type))


## How juicy news of this type is, 1 to 5, or 0 for a type that is not told.
static func juice(type: String) -> int:
	return int(record(type).get("juice", 0)) if is_tellable(type) else 0


## How something the clerk did counts toward a person's view of the clerk
## (Reputation): {"own": for whoever it happened to, "others": for anyone
## else who knows of it}, by the event's facts. {} when the type has none.
static func reputation_of(type: String, facts: Dictionary) -> Dictionary:
	return _view_entry(record(type).get("reputation"), facts)


## How something the guild had a hand in counts toward a townsperson's view
## of the guild (Repute): {"own": for whoever played the entry's part,
## "others": for anyone else who knows of it}, by the event's facts. {} when
## the type has none.
static func repute_of(type: String, facts: Dictionary) -> Dictionary:
	return _view_entry(record(type).get("repute"), facts)


## The part a type's repute entry counts as its own, or "" when it names
## none (everyone counts at "others").
static func repute_part(type: String) -> String:
	var entry: Variant = record(type).get("repute")
	return str((entry as Dictionary).get("part", "")) if entry is Dictionary else ""


## A reputation or repute entry's {"own", "others"} pair for these facts.
static func _view_entry(entry: Variant, facts: Dictionary) -> Dictionary:
	if not entry is Dictionary:
		return {}
	if not (entry as Dictionary).has("by"):
		return entry
	var picked: Variant = (entry as Dictionary).get(str(facts.get(str(entry["by"]), "")), entry.get("default", {}))
	return picked if picked is Dictionary else {}


## Whether learning of this type moves trust and loyalty by its reputation
## entry. Not when the type's own rules already move them for whoever learns
## of it ("moves": false).
static func reputation_moves(type: String) -> bool:
	var entry: Variant = record(type).get("reputation")
	return entry is Dictionary and bool((entry as Dictionary).get("moves", true))


## A soft fact's steps in order, when it is a scale (its record's scales), or [].
static func scale_of(type: String, fact: String) -> Array:
	var scales: Variant = record(type).get("scales", {})
	var steps: Variant = (scales as Dictionary).get(fact, []) if scales is Dictionary else []
	return steps if steps is Array else []


## The reasons drift may give for a type whose reason is soft.
static func reasons_of(type: String) -> Array:
	var reasons: Variant = record(type).get("reasons", [])
	return reasons if reasons is Array else []


## Whether someone can hold a memory of this type as this part: a part it
## names, or heard_of on a tellable type.
static func can_feel_as(type: String, part: String) -> bool:
	if part == HEARD_PART:
		return TYPES.has(type) and is_tellable(type)
	return TYPES.has(type) and (TYPES[type] as Array).has(part)


## Whether a fact of this type is truth the clerk is not told with the
## event, such as the true rank of a quest come home.
static func is_hidden(type: String, fact: String) -> bool:
	var hidden: Variant = record(type).get("hidden_facts", [])
	return hidden is Array and (hidden as Array).has(fact)


## How each part feels, by type: {type: {part: feeling}} (see Memory).
static func appraisals() -> Dictionary:
	var out := {}
	for type: String in RECORDS:
		if (RECORDS[type] as Dictionary).get("appraisal") is Dictionary:
			out[type] = RECORDS[type]["appraisal"]
	return out


## Which types a person's tastes colour, and how widely: {type: "visible" or "all"}.
static func tastes() -> Dictionary:
	var out := {}
	for type: String in RECORDS:
		if (RECORDS[type] as Dictionary).has("tastes"):
			out[type] = str(RECORDS[type]["tastes"])
	return out


## What events do to how people feel about each other: every type's rules,
## each with its "event", in the order its record lists them (see Relations).
static func relation_rules() -> Array:
	var out: Array = []
	for type: String in RECORDS:
		var rules: Variant = (RECORDS[type] as Dictionary).get("relations", [])
		if not rules is Array:
			continue
		for rule: Variant in rules:
			if rule is Dictionary:
				var copy: Dictionary = (rule as Dictionary).duplicate(true)
				copy["event"] = type
				out.append(copy)
	return out

## Every problem with the event type records. files is [file name, id] for
## each, as GameData.read_records lists them.
static func validate(records: Array, files: Array = []) -> Array[String]:
	var problems: Array[String] = []
	for pair: Variant in files:
		if str(pair[0]) != str(pair[1]):
			problems.append("data/events/%s.json holds the event type \"%s\"; the file is named by its id." % [pair[0], pair[1]])
	var seen := {}
	## part -> [the types where the clerk plays it, the types where others do],
	## and the same for parts nobody remembers.
	var clerk := {}
	var unremembered := {}
	for record: Variant in records:
		if not record is Dictionary:
			problems.append("An event type is not an object.")
			continue
		var type := str((record as Dictionary).get("id", ""))
		var where := "Event type %s" % (type if not type.is_empty() else "with no id")
		if type.is_empty():
			problems.append("An event type has no id.")
		elif seen.has(type):
			problems.append("%s is written twice." % where)
		seen[type] = true
		for key: Variant in record:
			if not RECORD_KEYS.has(str(key)):
				problems.append("%s has an unknown field, %s; the fields are %s." % [where, key, ", ".join(PackedStringArray(RECORD_KEYS))])
		var drafted: Variant = (record as Dictionary).get("draft", [])
		if not drafted is Array or (drafted as Array).any(func(field: Variant) -> bool: return not (record as Dictionary).has(str(field))):
			problems.append("%s: draft must list fields the record has." % where)
		var said_tiers: Variant = (record as Dictionary).get("tier_words", {})
		if not said_tiers is Dictionary or (said_tiers as Dictionary).values().any(func(words: Variant) -> bool:
				return not words is String or (words as String).is_empty()):
			problems.append("%s: tier_words must be an object of tier -> the words for how it ended." % where)
		var parts: Variant = (record as Dictionary).get("parts")
		if not parts is Array or (parts as Array).is_empty():
			problems.append("%s needs parts, the list of parts people play in it." % where)
			continue
		for key: String in ["clerk_parts", "unremembered_parts", "cannot_open"]:
			var listed: Variant = (record as Dictionary).get(key, [])
			if not listed is Array:
				problems.append("%s: %s must be a list of parts." % [where, key])
				continue
			for part: Variant in listed:
				if not (parts as Array).has(part):
					problems.append("%s lists %s in %s, which is not one of its parts." % [where, part, key])
		for part: Variant in parts:
			for pair: Array in [["clerk_parts", clerk], ["unremembered_parts", unremembered]]:
				var listed: Variant = (record as Dictionary).get(pair[0], [])
				var sides: Array = (pair[1] as Dictionary).get(part, [[], []])
				(sides[0 if listed is Array and (listed as Array).has(part) else 1] as Array).append(type)
				(pair[1] as Dictionary)[part] = sides
		problems.append_array(_fact_problems(where, record))
		problems.append_array(_gossip_problems(where, record, parts))
		problems.append_array(_part_problems(where, record, parts))
		problems.append_array(_appraisal_problems(where, record, parts))
		problems.append_array(_file_problems(where, record, parts))
		problems.append_array(_view_entry_problems(where, record, "reputation", parts))
		problems.append_array(_view_entry_problems(where, record, "repute", parts))
		if (record as Dictionary).has("tastes") and not ["visible", "all"].has(str(record["tastes"])):
			problems.append("%s: tastes must be \"visible\" or \"all\"." % where)
		if (record as Dictionary).has("relations"):
			problems.append_array(Relations.validate_rules(record["relations"], type, parts))
	for pair: Array in [[clerk, "the clerk's"], [unremembered, "one nobody remembers"]]:
		for part: Variant in pair[0]:
			var sides: Array = (pair[0] as Dictionary)[part]
			if not (sides[0] as Array).is_empty() and not (sides[1] as Array).is_empty():
				problems.append("The part %s is %s in %s but not in %s; a part's name means the same in every event type." % [
					part, pair[1], ", ".join(PackedStringArray(sides[0])), ", ".join(PackedStringArray(sides[1]))])
	return problems


## The facts a record marks soft or hidden: lists of names, no fact in both,
## and no hidden fact in the clerk's file wording.
static func _fact_problems(where: String, record: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	for key: String in ["soft_facts", "hidden_facts"]:
		var listed: Variant = record.get(key, [])
		if not listed is Array:
			problems.append("%s: %s must be a list of fact names." % [where, key])
			continue
		for fact: Variant in listed:
			if not fact is String or (fact as String).is_empty():
				problems.append("%s: %s has an entry that is not a fact name." % [where, key])
	if not record.get("soft_facts", []) is Array or not record.get("hidden_facts", []) is Array:
		return problems
	for fact: Variant in record.get("hidden_facts", []):
		if (record.get("soft_facts", []) as Array).has(fact):
			problems.append("%s lists %s as both soft and hidden; a hidden fact is not told, so it cannot drift." % [where, fact])
		var file: Variant = record.get("file", {})
		if not file is Dictionary:
			continue
		var wordings: Array = [(file as Dictionary).get("wording", "")]
		if (file as Dictionary).get("wording_by_place") is Dictionary:
			wordings.append_array((file["wording_by_place"] as Dictionary).values())
		for wording: Variant in wordings:
			if wording is String and _blanks_in(wording).has(str(fact)):
				problems.append("%s's file wording fills {%s}, which is one of its hidden facts." % [where, fact])
	return problems


static func _marked_tellable(record: Dictionary) -> bool:
	return record.get("tellable") is bool and bool(record["tellable"])


## What gossip needs of a record: a tellable type has a juice, names whom the
## news is about, and says how it lands second-hand; scales are soft facts
## with their steps; reasons are there for a tellable type whose reason is soft.
static func _gossip_problems(where: String, record: Dictionary, parts: Array) -> Array[String]:
	var problems: Array[String] = []
	if parts.has(HEARD_PART):
		problems.append("%s lists %s as a part; it is the part of someone told of it, and nobody plays it in the event." % [where, HEARD_PART])
	if record.has("tellable") and not record["tellable"] is bool:
		problems.append("%s: tellable must be true or false." % where)
	var tellable := _marked_tellable(record)
	if tellable:
		var juicy: Variant = record.get("juice")
		if not (juicy is float or juicy is int) or int(juicy) < 1 or int(juicy) > 5 or float(juicy) != float(int(juicy)):
			problems.append("%s is tellable and needs a juice from 1 to 5: how likely news of it is passed on." % where)
		if not record.has("witness_subject"):
			problems.append("%s is tellable and needs a witness_subject: whom news of it is about." % where)
		var gist: Variant = record.get("gist")
		if not gist is String or (gist as String).is_empty():
			problems.append("%s is tellable and needs a gist: the news in a few words, for the clerk's choices." % where)
		else:
			for found: RegExMatch in RegEx.create_from_string("\\{([a-z_]+)\\}").search_all(str(gist)):
				if not GIST_BLANKS.has(found.get_string(1)):
					problems.append("%s: the gist uses {%s}; it may use %s." % [where, found.get_string(1),
						", ".join(PackedStringArray(GIST_BLANKS))])
		var heard: Variant = (record.get("appraisal", {}) as Dictionary).get(HEARD_PART) if record.get("appraisal") is Dictionary else null
		if not heard is Dictionary or (heard as Dictionary).is_empty():
			problems.append("%s is tellable and needs an appraisal for %s: how the news lands on someone told of it." % [where, HEARD_PART])
		elif (heard as Dictionary).has("by") and not (heard as Dictionary).has("default"):
			problems.append("%s: the appraisal for %s splits by %s but has no default." % [where, HEARD_PART, heard["by"]])
	elif record.has("juice") or record.has("gist"):
		problems.append("%s has a juice or a gist but is not tellable." % where)
	var soft: Array = record.get("soft_facts", []) if record.get("soft_facts", []) is Array else []
	if record.has("scales"):
		var scales: Variant = record["scales"]
		if not scales is Dictionary:
			problems.append("%s: scales must be an object of fact -> its steps in order." % where)
		else:
			for fact: Variant in scales:
				if not soft.has(fact):
					problems.append("%s has a scale for %s, which is not one of its soft facts." % [where, fact])
				var steps: Variant = (scales as Dictionary)[fact]
				if not steps is Array or (steps as Array).size() < 2 \
						or (steps as Array).any(func(step: Variant) -> bool: return not step is String or (step as String).is_empty()):
					problems.append("%s: the scale for %s needs two or more steps, each a word." % [where, fact])
	if record.has("reasons"):
		var reasons: Variant = record["reasons"]
		if not soft.has("reason"):
			problems.append("%s has reasons but its reason is not a soft fact." % where)
		if not reasons is Array or (reasons as Array).size() < 2 \
				or (reasons as Array).any(func(reason: Variant) -> bool: return not reason is String or (reason as String).is_empty()):
			problems.append("%s: reasons must be a list of two or more words." % where)
	elif tellable and soft.has("reason"):
		problems.append("%s is tellable and its reason is soft, so it needs reasons: what drift may give instead." % where)
	return problems


## A reputation or repute entry, as {"own": n, "others": n}, or split by a
## fact with a default, each value an {"own", "others"} pair. A reputation
## (the clerk's, Reputation) is only on a type where the clerk has a part, and
## may say "moves": false. A repute (the guild's, Repute) names in "part" the
## part it counts as its own; with none, everyone who knows of it counts at
## "others".
static func _view_entry_problems(where: String, record: Dictionary, name: String, parts: Array) -> Array[String]:
	if not record.has(name):
		return []
	var entry: Variant = record[name]
	if not entry is Dictionary:
		return ["%s: %s must be an object: {\"own\": n, \"others\": n}, or split by a fact." % [where, name]]
	var problems: Array[String] = []
	var extra := "moves" if name == "reputation" else "part"
	if name == "reputation":
		var clerk_parts: Variant = record.get("clerk_parts", [])
		if not clerk_parts is Array or (clerk_parts as Array).is_empty():
			problems.append("%s has a reputation but the clerk has no part in it." % where)
		if (entry as Dictionary).has("moves") and not entry["moves"] is bool:
			problems.append("%s: reputation's moves must be true or false." % where)
	elif (entry as Dictionary).has("part") and (not entry["part"] is String or not parts.has(entry["part"])):
		problems.append("%s: repute names the part it counts as its own in part, one of the type's parts." % where)
	var pairs := {}
	if (entry as Dictionary).has("by"):
		if not entry["by"] is String or (entry["by"] as String).is_empty():
			problems.append("%s: %s splits by a fact, named in by." % [where, name])
		if not (entry as Dictionary).has("default"):
			problems.append("%s: %s splits by %s but has no default." % [where, name, entry["by"]])
		for key: Variant in entry:
			if not ["by", extra].has(str(key)):
				pairs[str(key)] = entry[key]
	else:
		pairs[""] = entry
	for key: String in pairs:
		var pair: Variant = pairs[key]
		var label := name if key.is_empty() else "%s for %s" % [name, key]
		if not pair is Dictionary:
			problems.append("%s: %s must be {\"own\": n, \"others\": n}." % [where, label])
			continue
		for field: Variant in pair:
			if key.is_empty() and str(field) == extra:
				continue
			if not ["own", "others"].has(str(field)):
				problems.append("%s: %s has an unknown field, %s; it has own and others." % [where, label, field])
		for field: String in ["own", "others"]:
			var value: Variant = (pair as Dictionary).get(field)
			if not (value is int or value is float) or float(value) != float(int(value)):
				problems.append("%s: %s needs a whole number for %s." % [where, label, field])
	return problems


## The parts a record names for its witnesses and its two sides.
static func _part_problems(where: String, record: Dictionary, parts: Array) -> Array[String]:
	var problems: Array[String] = []
	if record.has("witness_subject") and not parts.has(record["witness_subject"]):
		problems.append("%s: witness_subject %s is not one of its parts." % [where, record["witness_subject"]])
	if record.has("other_side"):
		var sides: Variant = record["other_side"]
		if not sides is Dictionary:
			problems.append("%s: other_side must be an object of part -> the other side's part." % where)
		else:
			for part: Variant in sides:
				if not parts.has(part) or not parts.has((sides as Dictionary)[part]):
					problems.append("%s: other_side pairs %s with %s, and both must be its parts." % [where, part, (sides as Dictionary)[part]])
	return problems


## Every part someone can remember playing has a feeling, and nothing else does.
static func _appraisal_problems(where: String, record: Dictionary, parts: Array) -> Array[String]:
	var problems: Array[String] = []
	var appraisal: Variant = record.get("appraisal", {})
	if not appraisal is Dictionary:
		return ["%s: appraisal must be an object of part -> how it feels." % where]
	var silent: Array = []
	for key: String in ["clerk_parts", "unremembered_parts"]:
		if record.get(key) is Array:
			silent.append_array(record[key])
	for part: Variant in parts:
		if silent.has(part):
			continue
		var entry: Variant = (appraisal as Dictionary).get(part)
		if not entry is Dictionary or (entry as Dictionary).is_empty():
			problems.append("%s has no appraisal for the part %s: how someone feels about it, as valence and strength." % [where, part])
		elif (entry as Dictionary).has("by") and not (entry as Dictionary).has("default"):
			problems.append("%s: the appraisal for %s splits by %s but has no default." % [where, part, entry["by"]])
	for part: Variant in appraisal:
		if str(part) == HEARD_PART and _marked_tellable(record):
			continue
		if str(part) == HEARD_PART:
			problems.append("%s has an appraisal for %s, which only a tellable type has: how news of it lands second-hand." % [where, part])
		elif not parts.has(part):
			problems.append("%s has an appraisal for %s, which is not one of its parts." % [where, part])
		elif silent.has(part):
			problems.append("%s has an appraisal for %s, a part nobody forms a memory of." % [where, part])
	return problems


## The clerk's file wording, and whose names fill it.
static func _file_problems(where: String, record: Dictionary, parts: Array) -> Array[String]:
	var problems: Array[String] = []
	if not record.has("file"):
		return problems
	var file: Variant = record["file"]
	if not file is Dictionary:
		return ["%s: file must be an object." % where]
	for key: Variant in file:
		if not FILE_KEYS.has(str(key)):
			problems.append("%s's file has an unknown field, %s." % [where, key])
	for key: String in ["subject", "other"]:
		if (file as Dictionary).has(key) and not parts.has(file[key]):
			problems.append("%s's file names %s as its %s, which is not one of its parts." % [where, file[key], key])
	var wordings: Array = []
	if (file as Dictionary).has("wording"):
		wordings.append(file["wording"])
	else:
		problems.append("%s's file has no wording." % where)
	var by_place: Variant = (file as Dictionary).get("wording_by_place", {})
	if not by_place is Dictionary:
		problems.append("%s's file: wording_by_place must be an object of place -> wording." % where)
	else:
		wordings.append_array((by_place as Dictionary).values())
	for wording: Variant in wordings:
		if not wording is String or (wording as String).is_empty():
			problems.append("%s's file has wording that is not text." % where)
			continue
		for blank: String in _blanks_in(wording):
			if not ClerkKnowledge.BLANKS.has(blank):
				problems.append("%s's file wording has the blank {%s}, which the game does not fill; the blanks are %s." % [
					where, blank, ", ".join(PackedStringArray(ClerkKnowledge.BLANKS))])
		if (wording as String).contains("{people}") and not (file as Dictionary).has("subject"):
			problems.append("%s's file wording uses {people}, but the file names no subject." % where)
		if (wording as String).contains("{other}") and not (file as Dictionary).has("other"):
			problems.append("%s's file wording uses {other}, but the file names no other." % where)
	return problems


## The names in {braces} in a wording.
static func _blanks_in(wording: String) -> Array[String]:
	var out: Array[String] = []
	var blank := RegEx.new()
	blank.compile("\\{([^{}]*)\\}")
	for hit: RegExMatch in blank.search_all(wording):
		out.append(hit.get_string(1))
	return out


## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"events": "then", "_by_type": "derived", "_by_person": "derived", "before": "content",
}
## The variables a save leaves out, and why (SaveState).
const SAVE_SKIP := {"_by_type": SaveState.DERIVED, "_by_person": SaveState.DERIVED, "before": SaveState.FROM_DATA}

var events: Array[Dictionary] = []
## Type -> the ids of its events, and person id -> the ids of the events they
## had a part in, each in the order they happened. Kept up as events are
## written and built again after a load.
var _by_type: Dictionary = {}
var _by_person: Dictionary = {}
## What happened to people before day 1: their backstory, as events with
## negative ids (add_backstory). Built from the content, not saved.
var before: Array[Dictionary] = []


## Writes an event and returns its id. people is {id: part} in the order the
## parts were played; witnesses are ids in order. Both are copied.
func write(day: int, type: String, size: int, people: Dictionary, facts: Dictionary = {},
		witnesses: Array = [], quest_id: String = "") -> int:
	if not TYPES.has(type):
		push_error("Unknown event type %s." % type)
	var listed: Array[String] = []
	for id: Variant in witnesses:
		if not listed.has(str(id)):
			listed.append(str(id))
	var event := {
		"id": events.size() + 1,
		"day": day,
		"type": type,
		"size": clampi(size, 1, 5),
		"people": people.duplicate(),
		"quest": quest_id,
		"facts": facts.duplicate(true),
		"witnesses": listed,
	}
	events.append(event)
	_index(event)
	return int(event["id"])


func _index(event: Dictionary) -> void:
	var type := str(event["type"])
	if not _by_type.has(type):
		_by_type[type] = [] as Array[int]
	(_by_type[type] as Array).append(int(event["id"]))
	for id: Variant in event["people"]:
		if not _by_person.has(id):
			_by_person[id] = [] as Array[int]
		(_by_person[id] as Array).append(int(event["id"]))


## After a load: the indexes are built again from the events.
func load_extra(_saved: Dictionary) -> void:
	_by_type.clear()
	_by_person.clear()
	for event: Dictionary in events:
		_index(event)


## Every event of a type, in the order they happened.
func of_type(type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: int in _by_type.get(type, []):
		out.append(events[id - 1])
	return out


## Every event someone had a part in (not as a witness), in order; of one
## type, if given.
func with(person_id: String, type: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: int in _by_person.get(person_id, []):
		if type.is_empty() or str(events[id - 1]["type"]) == type:
			out.append(events[id - 1])
	return out


## Every event after a day, in order. Events are written in day order, so
## this reads back from the end and no further.
func after(day: int) -> Array[Dictionary]:
	var start := events.size()
	while start > 0 and int(events[start - 1]["day"]) > day:
		start -= 1
	return events.slice(start)


## The event with this id, or {}. Read it; never change it. A negative id is
## a backstory event.
func find(event_id: int) -> Dictionary:
	if event_id < 0 and -event_id <= before.size():
		return before[-event_id - 1]
	if event_id < 1 or event_id > events.size():
		return {}
	return events[event_id - 1]


## Takes someone's backstory events (Person.make_backstory) into the
## Journal, giving each its id: negative, so no event of the campaign moves.
## They are built from the content at the start and after a load, never
## saved, so an id here may differ from one game to the next: to keep a
## backstory event in saved state, keep whose it is and its fact's id.
func add_backstory(person: Person) -> void:
	for event: Dictionary in person.backstory:
		event["id"] = -(before.size() + 1)
		before.append(event)


## The part this person played, or "saw" for a witness, or "" if neither.
static func part_of(event: Dictionary, person_id: String) -> String:
	var people: Dictionary = event["people"]
	if people.has(person_id):
		return str(people[person_id])
	if (event["witnesses"] as Array).has(person_id):
		return "saw"
	return ""


## Everyone who forms a memory of it, in order: people (but not the clerk), then witnesses.
static func rememberers(event: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for id: Variant in event["people"]:
		if str(id) != CLERK and not CLERK_PARTS.has(str(event["people"][id])):
			out.append(str(id))
	for id: Variant in event["witnesses"]:
		if not out.has(str(id)) and str(id) != CLERK:
			out.append(str(id))
	return out


## "lived" for someone it happened to, "saw" for a witness, "heard" for
## someone told of it.
static func via_for(part: String) -> String:
	if part == HEARD_PART:
		return "heard"
	return "saw" if SEEN_PARTS.has(part) else "lived"


## Whom news of the event is about: everyone who played its witness_subject
## part, in order. [] for a type that names none.
static func subjects_of(event: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var wanted := str(MAIN_PART.get(str(event["type"]), ""))
	if wanted.is_empty():
		return out
	for id: Variant in event["people"]:
		if str(event["people"][id]) == wanted:
			out.append(str(id))
	return out


## Who this person would think of when they think of the event: the one it
## happened to, for a witness; the other side, for an event between two people.
static func subjects_for(event: Dictionary, person_id: String) -> Array[String]:
	var part := part_of(event, person_id)
	var type := str(event["type"])
	var wanted := ""
	if SEEN_PARTS.has(part) or (type == "story_scene" and part == "with"):
		wanted = str(MAIN_PART.get(type, ""))
	elif OTHER_PART.has(type):
		wanted = str((OTHER_PART[type] as Dictionary).get(part, ""))
	var out: Array[String] = []
	if wanted.is_empty():
		return out
	for id: Variant in event["people"]:
		if str(event["people"][id]) == wanted and str(id) != person_id:
			out.append(str(id))
	return out


func snapshot() -> Dictionary:
	return SaveState.write(self)
