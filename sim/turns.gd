class_name Turns
extends RefCounted
## Turning points (dialog D6; docs/design/dialog-direction-2026-12-04.md,
## 3.9): a lasting change in who someone is. Each of the hand-written cast
## has a few, chosen to suit them: finding their feet, losing their nerve,
## hardening after a loss, taking on a pupil. Which happen, and in what
## order, depends on the run: each waits on what has happened to them. With
## dialog.turns on, at most one a person a season (dialog.turn_gap_days).
##
## A turning point is one record in data/turns/<who>.<name>.json:
##   {"id": "<who>.<name>", "who": a cast id, "title", "about",
##    "when": {condition: value, ...}   all must hold: a story beat's
##                                      conditions (Story.CONDITIONS) and
##                                      those below
##    "opening", "branches", "choices", "effects": as a story beat's
##    "lines": [line, ...]              lines said from then on
##    "voice": {key: [wordings]}        their voice fields from then on
##    "draft"}
## It plays as a story beat (Story, Simulation._fire_beat): a beat with
## choices brings them to the desk to have a word, one without arrives as a
## notice. Its effects (a changed temperament, say) are the lasting part, and
## so are its lines: a line with "replaces" takes the place of that line of
## theirs, with the same kind, topic and conditions unless it gives its own;
## one without is a new line of theirs. "voice" does the same for greetings,
## goodbyes, keeping, keeping_low, hurt, badly_hurt and ask_work. Where two
## turning points replace the same line, the later one's line is said.
##
## The conditions of their own:
##   been_through: {"type": an event type, "part": a part or a list,
##     "facts": {fact: a value or a list}, "at_least": n (1)}, or a list of
##     them: they were in that many such events (the log's, not the clerk's
##     knowledge)
##   turned / not_turned: a turning point of theirs taken, or not
##   close_died: true when someone close to them (kin, like kin, a friend, a
##     mentor or pupil, a romance) has died since they signed on
##   mentoring: true when they are someone's mentor

const FIELDS: Array[String] = ["id", "who", "title", "when", "opening"]
const OPTIONAL: Array[String] = ["about", "branches", "choices", "effects", "lines", "voice", "draft", "with"]
const OWN_CONDITIONS: Array[String] = ["been_through", "turned", "not_turned", "close_died", "mentoring"]
## The voice fields a turning point may change, and the line ids they have
## (LineBank._add_voice).
const VOICE_KEYS: Array[String] = ["greetings", "goodbyes", "keeping", "keeping_low", "hurt", "badly_hurt", "ask_work"]
## What counts as someone close, for close_died.
const CLOSE_KINDS: Array[String] = ["kin", "like_kin", "close_friends", "friends", "mentor"]


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("dialog.turns"))


## Their turning points, in file order.
static func of(data: GameData, who_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for record: Dictionary in data.turns:
		if str(record.get("who", "")) == who_id:
			out.append(record)
	return out


## Their next turning point whose time has come, or {}: none within
## dialog.turn_gap_days of their last, nor one already taken.
static func due(sim: Simulation, adventurer: Adventurer) -> Dictionary:
	if not on(sim.tuning):
		return {}
	var gap := sim.tuning.get_int("dialog.turn_gap_days")
	for day: Variant in adventurer.turned.values():
		if sim.calendar.day - int(day) < gap:
			return {}
	for turn: Dictionary in of(sim.data, adventurer.id):
		if adventurer.fired_beats.has(str(turn["id"])) or not holds(sim, adventurer, turn):
			continue
		return turn
	return {}


## Whether all of a turning point's conditions hold for them now.
static func holds(sim: Simulation, adventurer: Adventurer, turn: Dictionary) -> bool:
	var when: Dictionary = turn.get("when", {})
	var rest := {}
	for key: String in when:
		if not OWN_CONDITIONS.has(key):
			rest[key] = when[key]
	if not BeatConditions.hold(sim, adventurer, turn, rest):
		return false
	for key: String in when:
		if OWN_CONDITIONS.has(key) and not _own_holds(sim, adventurer, key, when[key]):
			return false
	return true


static func _own_holds(sim: Simulation, adventurer: Adventurer, key: String, value: Variant) -> bool:
	match key:
		"been_through":
			for need: Variant in (value if value is Array else [value]):
				if count(sim, adventurer.id, need as Dictionary) < int((need as Dictionary).get("at_least", 1)):
					return false
			return true
		"turned":
			return adventurer.turned.has(_full_id(adventurer.id, str(value)))
		"not_turned":
			return not adventurer.turned.has(_full_id(adventurer.id, str(value)))
		"close_died":
			return _close_died(sim, adventurer) == bool(value)
		"mentoring":
			return _mentoring(sim, adventurer) == bool(value)
	return false


## How many events of the log match: of the type, with them in the part (or
## any part), and with the facts given.
static func count(sim: Simulation, person_id: String, need: Dictionary) -> int:
	var parts: Array = need["part"] if need.get("part") is Array else ([need["part"]] if need.has("part") else [])
	var facts: Dictionary = need.get("facts", {})
	var found := 0
	for event: Dictionary in sim.events.with(person_id, str(need.get("type", ""))):
		var people: Dictionary = event["people"]
		if not parts.is_empty() and not parts.has(str(people.get(person_id, ""))):
			continue
		var fits := true
		for fact: String in facts:
			var wanted: Array = facts[fact] if facts[fact] is Array else [facts[fact]]
			if not wanted.map(func(v: Variant) -> String: return str(v)).has(str((event["facts"] as Dictionary).get(fact, ""))):
				fits = false
		if fits:
			found += 1
	return found


static func _close_died(sim: Simulation, adventurer: Adventurer) -> bool:
	for event: Dictionary in sim.events.of_type("died"):
		if int(event["day"]) < adventurer.signed_day:
			continue
		var people: Dictionary = event["people"]
		for id: Variant in people:
			if str(people[id]) != "died" or str(id) == adventurer.id:
				continue
			var pair := sim.relations.pair_of(adventurer.id, str(id))
			if CLOSE_KINDS.has(str(pair.get("kind", ""))) or not str(pair.get("romance", "")).is_empty():
				return true
	return false


static func _mentoring(sim: Simulation, adventurer: Adventurer) -> bool:
	for other_id: Variant in adventurer.relations:
		var pair := sim.relations.pair_of(adventurer.id, str(other_id))
		if str(pair.get("kind", "")) == "mentor" and str(pair.get("who", "")) == adventurer.id:
			return true
	return false


static func _full_id(who_id: String, name: String) -> String:
	return name if name.contains(".") else "%s.%s" % [who_id, name]


## A turning point happens (Simulation._fire_beat): it is theirs from today.
static func taken(sim: Simulation, adventurer: Adventurer, beat: Dictionary) -> void:
	if beat.has("who") and on(sim.tuning):
		adventurer.turned[str(beat["id"])] = sim.calendar.day


## What their turning points have changed, for a line query (LineBank._fits):
## {"turned": turn id -> day, "replaced": line id -> true}, or {} if nothing.
## A line a turning point replaced is not said; where two replaced the same
## line, only the later one's is.
static func for_query(sim: Simulation, adventurer: Adventurer) -> Dictionary:
	if adventurer.turned.is_empty() or not on(sim.tuning):
		return {}
	var by_target := {}
	for line: Dictionary in sim.line_bank.turn_lines(adventurer.id):
		var turn := str(line["turn"])
		var target := str(line.get("replaces", ""))
		if adventurer.turned.has(turn) and not target.is_empty():
			if not by_target.has(target):
				by_target[target] = []
			(by_target[target] as Array).append([int(adventurer.turned[turn]), str(line["id"])])
	var replaced := {}
	for target: String in by_target:
		replaced[target] = true
		var newest := -1
		for entry: Array in by_target[target]:
			newest = maxi(newest, int(entry[0]))
		for entry: Array in by_target[target]:
			if int(entry[0]) < newest:
				replaced[str(entry[1])] = true
	return {"turned": adventurer.turned, "replaced": replaced}


## A turning point's "lines" as line definitions for the bank (LineBank):
## one that replaces a line of theirs takes its kind, topic, conditions and
## approach unless it gives its own, and the id "<line id>@<name>".
## own: line id -> their compiled line.
static func lines_of(turn: Dictionary, own: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var short := str(turn.get("id", "")).get_slice(".", 1)
	var lines: Array = turn.get("lines", []) if turn.get("lines") is Array else []
	for line: Variant in lines:
		if not line is Dictionary:
			continue
		var def: Dictionary = (line as Dictionary).duplicate(true)
		var target := str(def.get("replaces", ""))
		var original: Dictionary = own.get(target, {})
		for field: String in ["kind", "topic", "when", "approach"]:
			if not def.has(field) and original.has(field):
				def[field] = original[field]
		if not def.has("id"):
			def["id"] = "%s@%s" % [target, short]
		def["draft"] = bool(def.get("draft", turn.get("draft", false)))
		out.append(def)
	return out


## Counts of the written content, for the README and the report:
## {"turns", "lines", "drafts"}.
static func counts(data: GameData) -> Dictionary:
	var lines := 0
	var drafts := 0
	for turn: Dictionary in data.turns:
		if bool(turn.get("draft", false)):
			drafts += 1
		for line: Variant in turn.get("lines", []):
			lines += ((line as Dictionary).get("text", []) as Array).size() if line is Dictionary else 0
		for key: Variant in turn.get("voice", {}):
			lines += ((turn["voice"] as Dictionary)[key] as Array).size()
	return {"turns": data.turns.size(), "lines": lines, "drafts": drafts}


## Every problem with the turning points, in plain words.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var cast := {}
	var ids := {}
	for sheet: Dictionary in data.adventurers:
		cast[str(sheet.get("id", ""))] = sheet
		ids[str(sheet.get("id", ""))] = true
	var seen := {}
	for turn: Dictionary in data.turns:
		var id := str(turn.get("id", ""))
		var where := "Turning point %s" % id
		for field: String in FIELDS:
			if not turn.has(field):
				problems.append("%s has no %s." % [where, field])
		for key: Variant in turn:
			if not FIELDS.has(str(key)) and not OPTIONAL.has(str(key)):
				problems.append("%s has unknown field %s." % [where, key])
		if seen.has(id):
			problems.append("%s is there twice." % where)
		seen[id] = true
		var who := str(turn.get("who", ""))
		if not cast.has(who):
			problems.append("%s is for %s, who is not one of the hand-written cast." % [where, who])
			continue
		if id.get_slice(".", 0) != who or id.get_slice_count(".") != 2:
			problems.append("%s should be named <who>.<name>, as %s.<name>." % [where, who])
		var sheet: Dictionary = cast[who]
		if not Story.beat_of(sheet, id).is_empty():
			problems.append("%s has the id of a beat in %s's arc." % [where, who])
		var when: Variant = turn.get("when", {})
		if not when is Dictionary or (when as Dictionary).is_empty():
			problems.append("%s waits on nothing: give it conditions on what has happened to them." % where)
		else:
			problems.append_array(_validate_own(where, when as Dictionary, data, who))
			var rest := {}
			for key: String in when:
				if not OWN_CONDITIONS.has(key):
					rest[key] = when[key]
			problems.append_array(Story._validate_conditions(where, rest, data, ids, sheet))
		# The beat itself, checked as a beat of their arc would be.
		var beat := turn.duplicate()
		beat["when"] = {}
		for problem: String in Story.validate(who, {"arc": [beat]}, data, ids):
			problems.append(problem.replace("Cast member %s's beat %s" % [who, id], where))
		problems.append_array(_validate_lines(where, turn, sheet))
	return problems


static func _validate_own(where: String, when: Dictionary, data: GameData, who: String) -> Array[String]:
	var problems: Array[String] = []
	var own := of(data, who).map(func(turn: Dictionary) -> String: return str(turn.get("id", "")))
	for key: String in when:
		if not OWN_CONDITIONS.has(key):
			continue
		var value: Variant = when[key]
		match key:
			"been_through":
				for need: Variant in (value if value is Array else [value]):
					if not need is Dictionary or not EventLog.TYPES.has(str((need as Dictionary).get("type", ""))):
						problems.append("%s waits on been_through with no known event type." % where)
						continue
					var known: Array = EventLog.TYPES[str(need["type"])]
					var parts: Array = need["part"] if (need as Dictionary).get("part") is Array else ([need["part"]] if (need as Dictionary).has("part") else [])
					for part: Variant in parts:
						if not known.has(str(part)):
							problems.append("%s waits on %s with part %s, which it does not have." % [where, need["type"], part])
			"turned", "not_turned":
				if not own.has(_full_id(who, str(value))):
					problems.append("%s waits on %s, which is not a turning point of theirs." % [where, value])
			"close_died", "mentoring":
				if not value is bool:
					problems.append("%s: %s is true or false." % [where, key])
	return problems


static func _validate_lines(where: String, turn: Dictionary, sheet: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var known := {}
	for line: Variant in sheet.get("lines", []):
		if line is Dictionary:
			known[str((line as Dictionary).get("id", ""))] = true
	var count := 0
	for line: Variant in turn.get("lines", []):
		if not line is Dictionary:
			problems.append("%s has a line that is not an object." % where)
			continue
		var def := line as Dictionary
		var target := str(def.get("replaces", ""))
		if not target.is_empty() and not known.has(target):
			problems.append("%s replaces %s, which is not a line of theirs." % [where, target])
		if target.is_empty() and (not def.has("kind") or not def.has("id")):
			problems.append("%s has a new line without an id and a kind." % where)
		count += 1
	var voice: Variant = turn.get("voice", {})
	if not voice is Dictionary:
		problems.append("%s's voice is not an object." % where)
	else:
		for key: Variant in voice:
			if not VOICE_KEYS.has(str(key)):
				problems.append("%s changes unknown voice field %s." % [where, key])
			elif not (voice as Dictionary)[key] is Array or ((voice as Dictionary)[key] as Array).is_empty():
				problems.append("%s's voice %s has no wordings." % [where, key])
			count += 1
	if count == 0:
		problems.append("%s changes none of their lines: a turning point replaces some." % where)
	return problems
