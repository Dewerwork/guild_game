class_name Glimpses
extends RefCounted
## The hall is watched more than heard (dialog D5; docs/design/dialog-direction-2026-12-04.md,
## 3.5). With dialog.glimpses on, the generic scenes (data/lines/exchanges.json)
## are no longer overheard. A pair with a scene written for them gets first
## call when what passes between them fits it and it is not spent
## (SpentLines); otherwise the clerk sees a glimpse: one line of narration
## built from who sat with whom and what passed between them ("Maren and
## Garrick share a table. Neither says much."). Gossip stays half-heard
## (Fragments).
##
## A glimpse record is one kind of interaction, in data/glimpses/<interaction>.json:
## {"id": the interaction, "about", "lines": [{"when": [ExchangeBank
## conditions], "text": [variants]}], "draft"}. {a} and {b} are the two at
## the table, by short name; where one acts on the other (teasing, comfort,
## mentoring) {a} is the one who acts. The line whose conditions all hold
## and that names the most of them is said, a wording not seen within
## talk.repeat_days if there is one. Every interaction but gossip has a
## record, with a line that has no conditions.

const DIR := "res://data/glimpses"
const FIELDS: Array[String] = ["id", "lines"]
const OPTIONAL: Array[String] = ["about", "draft"]
const PLACEHOLDERS: Array[String] = ["a", "b"]


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("dialog.glimpses"))


## The exchanges of today's hall whose pair has a scene written for them that
## fits and is not spent (SpentLines): index -> true, for HallLife.audible to
## put first. heard: exchange id -> the day it was last overheard; spent: the
## long-gap terms for scenes (SpentLines.scene_terms).
static func first_call(sim: Simulation, heard: Dictionary, spent: Dictionary) -> Dictionary:
	var first := {}
	var trial := RandomNumberGenerator.new()
	for i: int in range(sim.hall_exchanges.size()):
		var exchange := sim.hall_exchanges[i]
		if str(exchange["interaction"]) == Gossip.EXCHANGE \
				or not sim.exchange_bank.has_written(str(exchange["a"]), str(exchange["b"])):
			continue
		var a := sim.find_adventurer(str(exchange["a"]))
		var b := sim.find_adventurer(str(exchange["b"]))
		var tried := sim.exchange_bank.choose(str(exchange["interaction"]), a, b, sim._exchange_facts(a, b), heard,
			sim.calendar.day, sim.tuning.get_int("talk.repeat_days"), trial, spent, true)
		if tried.has("exchange") and not bool(tried["trace"]["forced"]):
			first[i] = true
	return first


## What the clerk overhears of an exchange that is not gossip: the pair's own
## scene while it is not spent, otherwise a glimpse (or, with no record for
## the interaction, the spent scene). Sets the exchange's audible, read,
## exchange_id and lines, and glimpse for a glimpse.
static func overhear(sim: Simulation, exchange: Dictionary, a: Adventurer, b: Adventurer, heard: Dictionary,
		spent: Dictionary, picker: RandomNumberGenerator) -> void:
	var facts := sim._exchange_facts(a, b)
	var own := sim.exchange_bank.choose(str(exchange["interaction"]), a, b, facts, heard,
		sim.calendar.day, sim.tuning.get_int("talk.repeat_days"), picker, spent, true)
	var seen := {}
	if not own.has("exchange") or bool(own["trace"]["forced"]):
		seen = say(sim, exchange, facts, heard, picker)
	exchange["audible"] = true
	exchange["read"] = false
	if not seen.is_empty():
		exchange["exchange_id"] = seen["exchange_id"]
		exchange["lines"] = seen["lines"]
		exchange["glimpse"] = true
	else:
		exchange["exchange_id"] = str(own["exchange"]["id"]) if own.has("exchange") else ""
		exchange["lines"] = sim.exchange_bank.fill(own["exchange"], a, b, picker) if own.has("exchange") else []


## The narration for an exchange the clerk could overhear: {"lines": [one
## narrator line], "exchange_id": "<line id>#<variant>"}, or {} when there is
## no record for its interaction. facts: what is true of the pair
## (Simulation._exchange_facts); heard: exchange id -> the day it was last
## overheard; rng: the day's overhearing generator.
static func say(sim: Simulation, exchange: Dictionary, facts: Dictionary, heard: Dictionary,
		rng: RandomNumberGenerator) -> Dictionary:
	var record := _record(sim.data, str(exchange["interaction"]))
	if record.is_empty():
		return {}
	var best := -1
	var chosen := -1
	var lines: Array = record["lines"]
	for i: int in range(lines.size()):
		var when: Array = (lines[i] as Dictionary).get("when", [])
		if when.size() > best and when.all(func(condition: Dictionary) -> bool:
				var name := str(condition.keys()[0])
				return ExchangeBank.holds(name, condition[name], facts)):
			best = when.size()
			chosen = i
	if chosen < 0:
		return {}
	var texts: Array = (lines[chosen] as Dictionary)["text"]
	var line_id := "glimpse.%s.%d" % [record["id"], chosen]
	var day := sim.calendar.day
	var repeat := sim.tuning.get_int("talk.repeat_days")
	var fresh: Array[int] = []
	var oldest := 0
	for v: int in range(texts.size()):
		var last := int(heard.get("%s#%d" % [line_id, v], -100000))
		if day - last >= repeat:
			fresh.append(v)
		if last < int(heard.get("%s#%d" % [line_id, oldest], -100000)):
			oldest = v
	var variant := fresh[rng.randi_range(0, fresh.size() - 1)] if fresh.size() > 1 \
		else (fresh[0] if fresh.size() == 1 else oldest)
	var a := sim.find_adventurer(str(exchange["a"]))
	var b := sim.find_adventurer(str(exchange["b"]))
	var text := str(texts[variant]).replace("{a}", HallTalk.short_name(a.name)).replace("{b}", HallTalk.short_name(b.name))
	return {"lines": [{"speaker": "narrator", "name": "", "text": text, "aside": ""}],
		"exchange_id": "%s#%d" % [line_id, variant]}


static func _record(data: GameData, interaction: String) -> Dictionary:
	for record: Dictionary in data.glimpses:
		if str(record["id"]) == interaction:
			return record
	return {}


## How many glimpse wordings there are, and how many are drafts.
static func counts(data: GameData) -> Dictionary:
	var lines := 0
	var drafts := 0
	for record: Dictionary in data.glimpses:
		for line: Variant in record.get("lines", []):
			var n := ((line as Dictionary).get("text", []) as Array).size() if line is Dictionary else 0
			lines += n
			if bool(record.get("draft", false)):
				drafts += n
	return {"lines": lines, "drafts": drafts}


## Problems with the glimpse records, in words.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var seen := {}
	for record: Dictionary in data.glimpses:
		var id := str(record.get("id", ""))
		var where := "Glimpse %s" % id
		for field: String in FIELDS:
			if not record.has(field):
				problems.append("%s has no %s." % [where, field])
		for key: Variant in record:
			if not FIELDS.has(str(key)) and not OPTIONAL.has(str(key)):
				problems.append("%s has unknown field %s." % [where, key])
		if not HallLife.INTERACTIONS.has(id) or id == Gossip.EXCHANGE:
			problems.append("%s is not an interaction the hall has, other than gossip (which is half-heard)." % where)
		seen[id] = true
		var plain := false
		for line: Variant in record.get("lines", []):
			if not line is Dictionary:
				problems.append("%s has a line that is not an object." % where)
				continue
			var when: Variant = (line as Dictionary).get("when", [])
			if not when is Array:
				problems.append("%s has a line whose when is not a list." % where)
				continue
			if (when as Array).is_empty():
				plain = true
			for condition: Variant in when:
				if not condition is Dictionary or (condition as Dictionary).size() != 1:
					problems.append("%s has a condition that is not a one-key object." % where)
				elif not ExchangeBank.CONDITIONS.has(str((condition as Dictionary).keys()[0])):
					problems.append("%s uses unknown condition %s." % [where, (condition as Dictionary).keys()[0]])
			var texts: Variant = (line as Dictionary).get("text", [])
			if not texts is Array or (texts as Array).is_empty():
				problems.append("%s has a line with no text." % where)
				continue
			for text: Variant in texts:
				var said := str(text)
				if said.contains("—") or said.contains("–"):
					problems.append("%s uses an em or en dash." % where)
				if said.contains("[i]") or said.contains("*"):
					problems.append("%s uses italics, which are kept for caught lies." % where)
				for found: RegExMatch in RegEx.create_from_string("\\{([a-z_]+)\\}").search_all(said):
					if not PLACEHOLDERS.has(found.get_string(1)):
						problems.append("%s uses unknown placeholder {%s}." % [where, found.get_string(1)])
		if not plain:
			problems.append("%s has no line without conditions, so some pairs would have nothing." % where)
	for interaction: String in HallLife.INTERACTIONS:
		if interaction != Gossip.EXCHANGE and not seen.has(interaction):
			problems.append("data/glimpses/ has no record for %s." % interaction)
	return problems
