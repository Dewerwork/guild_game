class_name RumourWords
extends RefCounted
## How someone says a rumour: a line of the kind "rumour" from the line bank,
## chosen by the event's type, how the speaker feels about it, whether they
## were there (first_hand), whether their version has changed in the telling
## (drifted), whether it is about themselves (about_self), and whether they
## had it from someone tied to them, named by the tie (source_tied).
##
## It is given the event as the speaker believes it (Gossip.believed or
## Gossip.as_told) and nothing else, so it cannot say the truth by mistake.
## Hidden facts are never worded. Something the clerk made up is said in its
## template's own words (Inventions), not the bank's.

## The words for a soft reason, by its value, from data/talk/topics.json's
## talk topic ("reasons"); this when it has none.
const REASON_DEFAULT := "had their reasons"
## What a rumour calls the clerk, as whom it was had from.
const CLERK_NAME := "the desk"


## What a rumour line may ask about, the words to fill it with, and what it
## refers to: {"facts", "values", "refs"}. believed is the event as the
## speaker has it; valence how they feel about it; source_id whom they had it
## from ("" for someone who was there).
static func info(sim: Simulation, speaker: Person, believed: Dictionary, valence: int, source_id: String,
		first_hand: bool, role: String = "", urged: bool = false) -> Dictionary:
	var facts_in: Dictionary = believed["facts"]
	var subjects := EventLog.subjects_of(believed)
	var others: Array[String] = []
	for id: String in subjects:
		if id != speaker.id:
			others.append(id)
	var blamed := str(facts_in.get("blame", ""))
	var facts := {
		"event_type": str(believed["type"]),
		"valence": valence,
		"first_hand": first_hand,
		"drifted": bool(believed.get("drifted", false)),
		"about_self": subjects.has(speaker.id),
		"blamed": not blamed.is_empty(),
		"role": role if first_hand else EventLog.HEARD_PART,
		"days_since": sim.calendar.day - int(believed["day"]),
		"urged": urged,
		"source_tied": not tie_words(sim, source_id, speaker).is_empty(),
	}
	if facts_in.has("reason"):
		facts["reason"] = str(facts_in["reason"])
	if facts_in.has("tier"):
		facts["tier"] = str(facts_in["tier"])
	if facts_in.has("where"):
		facts["where"] = str(facts_in["where"])
	elif not str(believed["quest"]).is_empty():
		facts["where"] = "quest"
	var reasons: Dictionary = ((sim.data.talk_topics.get("topics", {}) as Dictionary).get("talk", {}) as Dictionary).get("reasons", {})
	var values := {
		"about": _names(sim, others),
		"source": source_name(sim, source_id, speaker),
		"blamed": _names(sim, [blamed] as Array[String]) if not blamed.is_empty() else "",
		"reason": str(reasons.get(str(facts_in.get("reason", "")), REASON_DEFAULT)),
		"quest": sim.quest_title(str(believed["quest"])) if not str(believed["quest"]).is_empty() else "",
		"tier": str(facts_in.get("tier_name", "")),
		"outcome": EventLog.tier_words(str(believed["type"]), str(facts_in.get("tier", ""))),
		"condition": str(facts_in.get("condition", "")).to_lower(),
		"days_ago": HallTalk.days_ago_words(sim.calendar.day - int(believed["day"])),
		"title": str(facts_in.get("title", "")),
		"road": road_words(sim, facts_in),
		# Said as a sentence of its own: "Wolves in daylight."
		"words": RoadNotes.capitalised(str(facts_in.get("words", ""))),
	}
	# Which stretch of the road a sighting was on (MapNotes.SIGHTING).
	if facts_in.has("stretch"):
		facts["stretch"] = str(facts_in["stretch"])
	var people: Array = others.duplicate()
	if not blamed.is_empty() and not people.has(blamed):
		people.append(blamed)
	return {"facts": facts, "values": values, "refs": {"events": [int(believed["id"])], "people": people, "rumour": true}}


## Picks a rumour line and fills it, for words nobody records as heard by the
## clerk (an exchange at a table). Returns {"text", "line_id"}, or {} when
## nothing fits. urged: the clerk asked them to drop it, and they say so.
static func say(sim: Simulation, speaker: Person, believed: Dictionary, valence: int, source_id: String,
		first_hand: bool, rng: RandomNumberGenerator, urged: bool = false) -> Dictionary:
	if believed.has("invention"):
		return {"text": invented(sim, believed, source_id, rng), "line_id": "invention." + str(believed["invention"])}
	var said := info(sim, speaker, believed, valence, source_id, first_hand, "", urged)
	var query := {"speaker": speaker.id, "kind": "rumour", "topic": "", "approach": "", "facts": said["facts"]}
	var none: Array[Dictionary] = []
	var picked := sim.line_bank.choose(query, none, {}, sim.calendar.day, 0, rng)
	if not picked.has("line"):
		return {}
	var values: Dictionary = said["values"]
	values["name"] = HallTalk.short_name(speaker.name)
	return {"text": LineBank.fill(str(picked["text"]), values), "line_id": str(picked["line"]["id"])}


## The road an event is of, as a line says it: "the barrow road", or "".
static func road_words(sim: Simulation, facts: Dictionary) -> String:
	var road_id := str(facts.get("road", ""))
	return str(sim.data.road_def(road_id).get("name", "")) if not road_id.is_empty() else ""


## Names, short, joined into a phrase: "Mira", "Mira and Tomas", "Mira, Tomas and Hob".
static func _names(sim: Simulation, ids: Array[String]) -> String:
	var found: Array[String] = []
	for id: String in ids:
		var person := People.find_rememberer(sim, id)
		if person != null:
			found.append(HallTalk.short_name(person.name))
	if found.size() <= 1:
		return found[0] if not found.is_empty() else ""
	return "%s and %s" % [", ".join(PackedStringArray(found.slice(0, found.size() - 1))), found[found.size() - 1]]


## Whom a rumour was had from, by name: "the desk" for the clerk, "" for
## nobody. A townsperson tied to the speaker is named as the speaker calls
## them (tie_words): "my mother" (town-build-brief 10.4).
static func source_name(sim: Simulation, source_id: String, speaker: Person = null) -> String:
	if source_id == EventLog.CLERK:
		return CLERK_NAME
	var tied := tie_words(sim, source_id, speaker)
	if not tied.is_empty():
		return tied
	return _names(sim, [source_id] as Array[String]) if not source_id.is_empty() else ""


## What the speaker calls the source, if the source is a townsperson tied to
## them whose tie says so ("called": "my mother"), or "".
static func tie_words(sim: Simulation, source_id: String, speaker: Person) -> String:
	var source: Townsperson = sim.town.get(source_id)
	if source == null or speaker == null:
		return ""
	for tie: Dictionary in source.ties:
		if str(tie.get("to", "")) == speaker.id:
			return str(tie.get("called", ""))
	return ""


## Something the clerk made up, passed on in its template's retold words (or,
## with source_id the clerk's own, its told words), as this version has it.
static func invented(sim: Simulation, believed: Dictionary, source_id: String, rng: RandomNumberGenerator) -> String:
	var def := Inventions.find(sim.data, str(believed["invention"]))
	return Inventions.words(def, "told" if source_id.is_empty() else "retold", invention_values(sim, believed, source_id), rng)


## The names an invention's words are filled with.
static func invention_values(sim: Simulation, event: Dictionary, source_id: String = "") -> Dictionary:
	var with := str(event.get("with", ""))
	return {
		"about": _names(sim, [str(event["about"])] as Array[String]),
		"person": _names(sim, [with] as Array[String]) if People.find_rememberer(sim, with) != null else "",
		"quest": sim.quest_title(str(event["quest"])),
		"source": source_name(sim, source_id),
	}


## The news in a few words, as this version has it (the type's gist, or an
## invention's): for the clerk's choices.
static func gist(sim: Simulation, believed: Dictionary) -> String:
	if believed.has("invention"):
		return Inventions.words(Inventions.find(sim.data, str(believed["invention"])), "gist", invention_values(sim, believed))
	var type := str(believed["type"])
	var facts: Dictionary = believed["facts"]
	var main := str(EventLog.MAIN_PART.get(type, ""))
	var other_part := str((EventLog.OTHER_PART.get(type, {}) as Dictionary).get(main, ""))
	var mains: Array[String] = []
	var others: Array[String] = []
	for id: Variant in believed["people"]:
		var part := str(believed["people"][id])
		if part == main:
			mains.append(str(id))
		elif part == other_part and not other_part.is_empty():
			others.append(str(id))
	var values := {
		"people": _names(sim, mains),
		"other": _names(sim, others),
		"quest": sim.quest_title(str(believed["quest"])) if not str(believed["quest"]).is_empty() else "a job",
		"condition": str(facts.get("condition", "")).to_lower(),
		"tier": str(facts.get("tier_name", "")).to_lower(),
		"outcome": EventLog.tier_words(type, str(facts.get("tier", ""))),
		"road": road_words(sim, facts),
	}
	var out := str(EventLog.record(type).get("gist", type))
	for blank: String in EventLog.GIST_BLANKS:
		out = out.replace("{%s}" % blank, str(values.get(blank, facts.get(blank, ""))))
	return out
