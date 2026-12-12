class_name ExchangeBank
extends RefCounted
## What two people say to each other when the clerk overhears them: short
## exchanges, two to four lines, chosen from the truth hall life decided.
##
## Exchanges come from data/lines/exchanges.json (generic: anyone may have
## them) and from each sheet's "exchanges" (written for a pair). An exchange:
##   {"id", "interaction", "people": [a, b] (written pairs only), "when": [...],
##    "lines": [{"by": "a" | "b", "text": [variants], "aside": "(...)"}], "draft"}
## In a generic exchange, a and b are whoever the interaction cast in each
## part (the teaser and the teased, the comforter and the comforted). In a
## written one they are people[0] and people[1], and for an exchange where
## one person acts on the other, people[0] must be the one who acts.
##
## Choosing follows the line bank's rules: the most specific exchange wins,
## written pairs score two over generic, nothing is repeated to the clerk
## within talk.repeat_days, ties go to the one heard longest ago and then to
## the day's generator. Every interaction must have a generic exchange for
## each liking band (warm, cool, cold), so no exchange is unsayable.

const CONDITIONS: Array[String] = ["liking_both_at_least", "liking_both_below", "liking_at_most", "kind", "romance",
	"compatibility_at_least", "feud", "grieving", "morale_band", "condition"]
const KEYS: Array[String] = ["id", "interaction", "people", "when", "lines", "draft", "about"]
## The blanks a line may fill: the two names everywhere, and in a gossip
## exchange the rumour as the teller says it and whom they had it from.
const PLACEHOLDERS: Array[String] = ["a", "b"]
const GOSSIP_PLACEHOLDERS: Array[String] = ["rumour", "source"]
## Interactions where a acts on b, so a written pair's order matters.
const ONE_SIDED: Array[String] = ["teasing", "comfort", "mentoring"]
## The liking bands the fallbacks must cover: the lower of the two likings.
const BANDS := {"warm": 60, "cool": 20, "cold": -20}

var exchanges: Array[Dictionary] = []


func _init(data: GameData = null) -> void:
	if data == null:
		return
	for entry: Variant in data.lines_exchanges.get("exchanges", []):
		if entry is Dictionary:
			_add(entry, "generic")
	for sheet: Dictionary in data.adventurers:
		for entry: Variant in sheet.get("exchanges", []):
			if entry is Dictionary:
				_add(entry, "sheet")


## True if the bank has an exchange written for this pair.
func has_written(a_id: String, b_id: String) -> bool:
	for exchange: Dictionary in exchanges:
		var people: Array = exchange["people"]
		if people.size() == 2 and people.has(a_id) and people.has(b_id):
			return true
	return false


## Chooses what a and b say. facts: what is true of the pair (see holds()).
## heard: exchange id -> the day the clerk last read it. spent:
## SpentLines.scene_terms(), to spend a scene written for the pair for long
## (dialog D5). written_only: leave the generic scenes out (Glimpses).
## Returns {"exchange", "trace"}, or {"trace"} alone when nothing fits; the
## trace's "forced" is true when every scene that fits was heard too lately.
func choose(interaction: String, a: Adventurer, b: Adventurer, facts: Dictionary, heard: Dictionary, day: int,
		repeat_days: int, rng: RandomNumberGenerator, spent: Dictionary = {}, written_only: bool = false) -> Dictionary:
	var trace := {"interaction": interaction, "pair": [a.id, b.id], "candidates": [], "winner": "", "forced": false}
	var fitting: Array[Dictionary] = []
	for exchange: Dictionary in exchanges:
		if exchange["interaction"] != interaction or not _people_fit(exchange, a, b, interaction):
			continue
		if written_only and (exchange["people"] as Array).is_empty():
			continue
		var holds_all := true
		for condition: Dictionary in exchange["when"]:
			var name := str(condition.keys()[0])
			if not holds(name, condition[name], facts):
				holds_all = false
				break
		if holds_all:
			fitting.append(exchange)
	if fitting.is_empty():
		return {"trace": trace}
	var fresh: Array[Dictionary] = []
	var oldest: Dictionary = {}
	var oldest_day := 1 << 30
	for exchange: Dictionary in fitting:
		var last := int(heard.get(exchange["id"], -100000))
		var written := not (exchange["people"] as Array).is_empty()
		var score := _specificity(exchange["when"]) + (2 if written else 0)
		var is_fresh := SpentLines.is_fresh(str(exchange["id"]), last, day, repeat_days, spent, written)
		(trace["candidates"] as Array).append({"id": exchange["id"], "score": score, "heard": not is_fresh})
		if last < oldest_day:
			oldest_day = last
			oldest = exchange
		if is_fresh:
			fresh.append({"exchange": exchange, "score": score, "last": last})
	if fresh.is_empty():
		trace["winner"] = oldest["id"]
		trace["forced"] = true
		return {"exchange": oldest, "trace": trace}
	var best := -1
	for entry: Dictionary in fresh:
		best = maxi(best, int(entry["score"]))
	var top := fresh.filter(func(e: Dictionary) -> bool: return int(e["score"]) == best)
	var least := 1 << 30
	for entry: Dictionary in top:
		least = mini(least, int(entry["last"]))
	top = top.filter(func(e: Dictionary) -> bool: return int(e["last"]) == least)
	var picked: Dictionary = top[rng.randi_range(0, top.size() - 1)] if top.size() > 1 else top[0]
	trace["winner"] = picked["exchange"]["id"]
	return {"exchange": picked["exchange"], "trace": trace}


## The exchange as said: [{"speaker": "a" | "b", "name", "text", "aside"}],
## with {a} and {b} filled with their short names, one variant picked.
## extra: other blanks to fill, such as a gossip exchange's {rumour} and {source}.
func fill(exchange: Dictionary, a: Adventurer, b: Adventurer, rng: RandomNumberGenerator, extra: Dictionary = {}) -> Array[Dictionary]:
	var names := {"a": HallTalk.short_name(a.name), "b": HallTalk.short_name(b.name)}
	names.merge(extra)
	var full := {"a": a.name, "b": b.name}
	var out: Array[Dictionary] = []
	for line: Dictionary in exchange["lines"]:
		var by := str(line.get("by", "a"))
		var text := ""
		var variants: Array = line.get("text", [])
		if not variants.is_empty():
			text = str(variants[rng.randi_range(0, variants.size() - 1)] if variants.size() > 1 else variants[0])
		out.append({"speaker": by, "name": str(full.get(by, "")), "text": _fill(text, names),
			"aside": _fill(str(line.get("aside", "")), names)})
	return out


## Whether a condition holds for the pair. facts: {"liking_ab", "liking_ba",
## "liking_min", "kind", "romance", "compatibility", "feud", "grieving",
## "morale_band" (a's), "condition" (a's)}.
static func holds(name: String, arg: Variant, facts: Dictionary) -> bool:
	match name:
		"liking_both_at_least":
			return int(facts.get("liking_min", 0)) >= int(arg)
		"liking_both_below":
			return int(facts.get("liking_min", 0)) < int(arg)
		"liking_at_most":
			return int(facts.get("liking_ab", 0)) <= int(arg)
		"kind", "romance", "morale_band", "condition":
			var wanted: Array = arg if arg is Array else [arg]
			return wanted.has(facts.get(name, ""))
		"compatibility_at_least":
			return int(facts.get("compatibility", 50)) >= int(arg)
		"feud", "grieving":
			return bool(facts.get(name, false)) == bool(arg)
	return false


## Checks every exchange, and that each interaction has a generic exchange
## for each liking band.
func validate() -> Array[String]:
	var problems: Array[String] = []
	var ids := {}
	for exchange: Dictionary in exchanges:
		var where := "Exchange %s" % exchange["id"]
		if str(exchange["id"]).is_empty():
			problems.append("An exchange from %s has no id." % exchange["source"])
		elif ids.has(exchange["id"]):
			problems.append("Exchange id %s is used twice." % exchange["id"])
		ids[exchange["id"]] = true
		for key: Variant in exchange["raw_keys"]:
			if not KEYS.has(str(key)):
				problems.append("%s has unknown key %s." % [where, key])
		if not HallLife.INTERACTIONS.has(exchange["interaction"]):
			problems.append("%s is for unknown interaction %s." % [where, exchange["interaction"]])
		var people: Array = exchange["people"]
		if not people.is_empty() and people.size() != 2:
			problems.append("%s names %d people; a written exchange names two." % [where, people.size()])
		for condition: Variant in exchange["when"]:
			if not condition is Dictionary or (condition as Dictionary).size() != 1:
				problems.append("%s has a condition that is not a one-key object." % where)
			elif not CONDITIONS.has(str((condition as Dictionary).keys()[0])):
				problems.append("%s uses unknown condition %s." % [where, (condition as Dictionary).keys()[0]])
		var lines: Array = exchange["lines"]
		if lines.size() < 1 or lines.size() > 4:
			problems.append("%s has %d lines; an exchange is one to four." % [where, lines.size()])
		for line: Variant in lines:
			if not line is Dictionary:
				problems.append("%s has a line that is not an object." % where)
				continue
			if not ["a", "b"].has(str((line as Dictionary).get("by", ""))):
				problems.append("%s has a line that is not by a or b." % where)
			var text: Variant = (line as Dictionary).get("text", [])
			var aside := str((line as Dictionary).get("aside", ""))
			if (not text is Array or (text as Array).is_empty()) and aside.is_empty():
				problems.append("%s has a line with neither text nor aside." % where)
			var words: Array = (text if text is Array else []) + [aside]
			for variant: Variant in words:
				var said := str(variant)
				if said.contains("—") or said.contains("–"):
					problems.append("%s uses an em or en dash." % where)
				if said.contains("[i]") or said.contains("*"):
					problems.append("%s uses italics, which are kept for caught lies." % where)
				for found: RegExMatch in RegEx.create_from_string("\\{([a-z_]+)\\}").search_all(said):
					var blank := found.get_string(1)
					if GOSSIP_PLACEHOLDERS.has(blank) and exchange["interaction"] != Gossip.EXCHANGE:
						problems.append("%s uses {%s}, which only a gossip exchange fills." % [where, blank])
					elif not PLACEHOLDERS.has(blank) and not GOSSIP_PLACEHOLDERS.has(blank):
						problems.append("%s uses unknown placeholder {%s}." % [where, blank])
			if not aside.is_empty() and not (aside.begins_with("(") and aside.ends_with(")")):
				problems.append("%s has an aside that is not in brackets." % where)
	for interaction: String in HallLife.INTERACTIONS:
		for band: String in BANDS:
			var liking := int(BANDS[band])
			var facts := {"liking_ab": liking, "liking_ba": liking, "liking_min": liking, "kind": "none", "romance": "",
				"compatibility": 50, "feud": false, "grieving": false, "morale_band": "steady", "condition": "healthy"}
			if not _has_generic(interaction, facts):
				problems.append("exchanges.json has no generic %s exchange for a %s pair." % [interaction, band])
	return problems


func draft_count() -> int:
	return exchanges.filter(func(e: Dictionary) -> bool: return bool(e["draft"])).size()


func _has_generic(interaction: String, facts: Dictionary) -> bool:
	for exchange: Dictionary in exchanges:
		if exchange["interaction"] != interaction or not (exchange["people"] as Array).is_empty():
			continue
		var fits := true
		for condition: Dictionary in exchange["when"]:
			var name := str(condition.keys()[0])
			if not holds(name, condition[name], facts):
				fits = false
		if fits:
			return true
	return false


## How particular an exchange's conditions are: one for each, except that a
## liking band (both at least and below) counts as one, so a band alone
## never outweighs an exchange written for the pair.
static func _specificity(when: Array) -> int:
	var score := when.size()
	var floor_set := false
	var ceiling_set := false
	for condition: Dictionary in when:
		floor_set = floor_set or condition.has("liking_both_at_least")
		ceiling_set = ceiling_set or condition.has("liking_both_below")
	if floor_set and ceiling_set:
		score -= 1
	return score


static func _people_fit(exchange: Dictionary, a: Adventurer, b: Adventurer, interaction: String) -> bool:
	var people: Array = exchange["people"]
	if people.is_empty():
		return true
	if people.size() != 2 or not people.has(a.id) or not people.has(b.id):
		return false
	return not ONE_SIDED.has(interaction) or people[0] == a.id


static func _fill(text: String, names: Dictionary) -> String:
	var out := text
	for key: Variant in names:
		out = out.replace("{%s}" % key, str(names[key]))
	return out


func _add(def: Dictionary, source: String) -> void:
	var people: Array = []
	for id: Variant in def.get("people", []):
		people.append(str(id))
	exchanges.append({
		"id": str(def.get("id", "")),
		"interaction": str(def.get("interaction", "")),
		"people": people,
		"when": (def.get("when", []) as Array).duplicate(true) if def.get("when") is Array else [],
		"lines": (def.get("lines", []) as Array).duplicate(true) if def.get("lines") is Array else [],
		"draft": bool(def.get("draft", false)),
		"source": source,
		"raw_keys": def.keys(),
	})
