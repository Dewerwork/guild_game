class_name Inventions
extends RefCounted
## What the clerk can make up about someone (design 2.3), from
## data/talk/inventions.json. Each is a template for an unreal event of a
## real, tellable type: about whom, which template, and with whom or on what
## job, in three picks. Made up, it is kept in Beliefs as an unreal event
## with stands_for 0 and the template's id under "invention", and travels and
## drifts like any other news (Gossip).
##
## A template's fields:
##   id, type, kind ("unkind" or "favourable"), needs ([] or one of NEEDS),
##   size, parts ({"about": the part whom it is about plays, "with": the part
##   the other person plays, for needs person}), facts (the event's facts;
##   FACT_BLANKS are filled when it is made), label (the pick's words), gist
##   (the news in a few words), told (what the clerk says), retold (what
##   others say passing it on), draft.

const KINDS: Array[String] = ["unkind", "favourable"]
const NEEDS: Array[String] = ["person", "quest"]
const DEF_KEYS: Array[String] = ["id", "type", "kind", "needs", "size", "parts", "facts", "label", "gist", "told", "retold",
	"draft"]
## The blanks in an invention's facts: whom it is about, and the rank above
## theirs on file.
const FACT_BLANKS: Array[String] = ["{about}", "{next_rank}"]
## The blanks its words may use: whom it is about, the other person, the job,
## and (in retold) whom the speaker had it from.
const WORD_BLANKS: Array[String] = ["about", "person", "quest", "source"]


## Checks data/talk/inventions.json against the event types.
static func validate(json: Variant) -> Array[String]:
	if not json is Dictionary or not (json as Dictionary).get("inventions") is Array:
		return ["data/talk/inventions.json has no inventions."]
	var problems: Array[String] = []
	var seen := {}
	var kinds := {}
	var blank := RegEx.create_from_string("\\{([a-z_]+)\\}")
	for entry: Variant in json["inventions"]:
		if not entry is Dictionary:
			problems.append("inventions.json has an entry that is not an object.")
			continue
		var def: Dictionary = entry
		var id := str(def.get("id", ""))
		var where := "inventions.json: %s" % id
		if id.is_empty() or seen.has(id):
			problems.append("inventions.json has an invention with no id, or one used twice: %s." % id)
		seen[id] = true
		for key: Variant in def:
			if not DEF_KEYS.has(str(key)):
				problems.append("%s has an unknown field %s." % [where, key])
		var type := str(def.get("type", ""))
		if not EventLog.TYPES.has(type) or not EventLog.is_tellable(type):
			problems.append("%s is of %s, which is not a tellable event type." % [where, type])
			continue
		var kind := str(def.get("kind", ""))
		if not KINDS.has(kind):
			problems.append("%s should be unkind or favourable." % where)
		kinds[kind] = true
		var needs: Variant = def.get("needs", [])
		if not needs is Array or (needs as Array).size() > 1 or (needs as Array).any(func(need: Variant) -> bool:
				return not NEEDS.has(str(need))):
			problems.append("%s needs nothing, a person or a quest." % where)
			needs = []
		var size := int(def.get("size", 0))
		if size < 1 or size > 5:
			problems.append("%s needs a size from 1 to 5." % where)
		var parts: Variant = def.get("parts", {})
		var type_parts: Array = EventLog.TYPES[type]
		if not parts is Dictionary or not type_parts.has(str((parts as Dictionary).get("about", ""))):
			problems.append("%s needs the part whom it is about plays, one of %s's." % [where, type])
			parts = {}
		var with_person := (needs as Array).has("person")
		if with_person != (parts as Dictionary).has("with"):
			problems.append("%s names a part for the other person exactly when it needs a person." % where)
		elif with_person and (not type_parts.has(str(parts["with"])) or parts["with"] == parts["about"]):
			problems.append("%s gives the other person a part %s does not have, or the same part." % [where, type])
		if not def.get("facts", {}) is Dictionary:
			problems.append("%s needs facts, as an object." % where)
		else:
			for fact: Variant in def["facts"]:
				var value := str(def["facts"][fact])
				if value.begins_with("{") and not FACT_BLANKS.has(value):
					problems.append("%s fills %s with an unknown blank %s." % [where, fact, value])
		var words: Array = [def.get("label"), def.get("gist")]
		for key: String in ["told", "retold"]:
			if not def.get(key) is Array or (def[key] as Array).is_empty():
				problems.append("%s needs %s, as a list of lines." % [where, key])
			else:
				words.append_array(def[key])
		for text: Variant in words:
			if not text is String or str(text).is_empty():
				problems.append("%s has a label, gist or line that is not words." % where)
				continue
			if str(text).contains("—") or str(text).contains("–"):
				problems.append("%s uses an em or en dash: %s" % [where, text])
			for found: RegExMatch in blank.search_all(str(text)):
				var name := found.get_string(1)
				if not WORD_BLANKS.has(name) or (name == "person" and not with_person) \
						or (name == "quest" and not (needs as Array).has("quest")):
					problems.append("%s uses a blank it has nothing for: {%s}." % [where, name])
	for kind: String in KINDS:
		if not kinds.has(kind):
			problems.append("inventions.json has no %s invention." % kind)
	return problems


## The template with this id, or {}.
static func find(data: GameData, id: String) -> Dictionary:
	for def: Dictionary in data.inventions:
		if str(def["id"]) == id:
			return def
	return {}


## What the template's third pick is: "person", "quest" or "".
static func need_of(def: Dictionary) -> String:
	var needs: Array = def.get("needs", [])
	return str(needs[0]) if not needs.is_empty() else ""


## Makes it up: keeps the unreal event in Beliefs and returns it. about_id
## is whom it is about; with is the other person's id or the quest's id, by
## what the template needs, else "".
static func make(sim: Simulation, def: Dictionary, about_id: String, with: String) -> Dictionary:
	var parts: Dictionary = def["parts"]
	var people := {about_id: str(parts["about"])}
	var need := need_of(def)
	if need == "person":
		people[with] = str(parts["with"])
	var about := sim.find_adventurer(about_id)
	var next_rank := sim.data.rank_letter(clampi(about.rank_on_file + 1, 1, sim.data.ranks.size())) if about != null else ""
	var facts := {}
	for fact: Variant in def.get("facts", {}):
		var value: Variant = def["facts"][fact]
		if str(value) == "{about}":
			value = about_id
		elif str(value) == "{next_rank}":
			value = next_rank
		facts[fact] = value
	return sim.beliefs.add_unreal(sim.calendar.day, str(def["type"]), people, facts, 0, int(def["size"]),
		with if need == "quest" else "", {"invention": str(def["id"]), "about": about_id, "with": with})


## One of the template's lines (key "told" or "retold", by the generator,
## and begun with a capital), or its "label" or "gist", filled with names:
## values holds "about", "person", "quest" and "source".
static func words(def: Dictionary, key: String, values: Dictionary, rng: RandomNumberGenerator = null) -> String:
	var text: Variant = def.get(key, "")
	if text is Array:
		var lines: Array = text
		text = lines[rng.randi_range(0, lines.size() - 1)] if rng != null and not lines.is_empty() else lines[0]
	var out := str(text)
	for name: String in WORD_BLANKS:
		out = out.replace("{%s}" % name, str(values.get(name, "")))
	if (key == "told" or key == "retold") and not out.is_empty():
		out = out[0].to_upper() + out.substr(1)
	return out
