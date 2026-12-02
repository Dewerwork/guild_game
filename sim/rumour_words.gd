class_name RumourWords
extends RefCounted
## How someone says a rumour: a line of the kind "rumour" from the line bank,
## chosen by the event's type, how the speaker feels about it, whether they
## were there (first_hand), whether their version has changed in the telling
## (drifted), and whether it is about themselves (about_self).
##
## It is given the event as the speaker believes it (Gossip.believed or
## Gossip.as_told) and nothing else, so it cannot say the truth by mistake.
## Hidden facts are never worded.

## The words for a soft reason, by its value, from data/talk/topics.json's
## talk topic ("reasons"); this when it has none.
const REASON_DEFAULT := "had their reasons"


## What a rumour line may ask about, the words to fill it with, and what it
## refers to: {"facts", "values", "refs"}. believed is the event as the
## speaker has it; valence how they feel about it; source_id whom they had it
## from ("" for someone who was there).
static func info(sim: Simulation, speaker: Adventurer, believed: Dictionary, valence: int, source_id: String,
		first_hand: bool, role: String = "") -> Dictionary:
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
		"source": _names(sim, [source_id] as Array[String]) if not source_id.is_empty() else "",
		"blamed": _names(sim, [blamed] as Array[String]) if not blamed.is_empty() else "",
		"reason": str(reasons.get(str(facts_in.get("reason", "")), REASON_DEFAULT)),
		"quest": sim.quest_title(str(believed["quest"])) if not str(believed["quest"]).is_empty() else "",
		"tier": str(facts_in.get("tier_name", "")),
		"condition": str(facts_in.get("condition", "")).to_lower(),
		"days_ago": HallTalk.days_ago_words(sim.calendar.day - int(believed["day"])),
		"title": str(facts_in.get("title", "")),
	}
	var people: Array = others.duplicate()
	if not blamed.is_empty() and not people.has(blamed):
		people.append(blamed)
	return {"facts": facts, "values": values, "refs": {"events": [int(believed["id"])], "people": people, "rumour": true}}


## Picks a rumour line and fills it, for words nobody records as heard by the
## clerk (an exchange at a table). Returns {"text", "line_id"}, or {} when
## nothing fits.
static func say(sim: Simulation, speaker: Adventurer, believed: Dictionary, valence: int, source_id: String,
		first_hand: bool, rng: RandomNumberGenerator) -> Dictionary:
	var said := info(sim, speaker, believed, valence, source_id, first_hand)
	var query := {"speaker": speaker.id, "kind": "rumour", "topic": "", "approach": "", "facts": said["facts"]}
	var none: Array[Dictionary] = []
	var picked := sim.line_bank.choose(query, none, {}, sim.calendar.day, 0, rng)
	if not picked.has("line"):
		return {}
	var values: Dictionary = said["values"]
	values["name"] = HallTalk.short_name(speaker.name)
	return {"text": LineBank.fill(str(picked["text"]), values), "line_id": str(picked["line"]["id"])}


## Names, short, joined into a phrase: "Mira", "Mira and Tomas", "Mira, Tomas and Hob".
static func _names(sim: Simulation, ids: Array[String]) -> String:
	var found: Array[String] = []
	for id: String in ids:
		var person := sim.find_adventurer(id)
		if person != null:
			found.append(HallTalk.short_name(person.name))
	if found.size() <= 1:
		return found[0] if not found.is_empty() else ""
	return "%s and %s" % [", ".join(PackedStringArray(found.slice(0, found.size() - 1))), found[found.size() - 1]]
