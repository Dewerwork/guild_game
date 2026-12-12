class_name Fragments
extends RefCounted
## Hall gossip, half-heard (dialog direction 3.5; David's decision 2). With
## dialog.fragments on, a rumour passed at a table that the clerk could
## overhear is one line of narration, not the rumour said aloud: who told
## whom, what the clerk caught of it (a name, a job, the clerk themselves,
## or nothing),
## and how the listener took it, by how the news sits with them. The clerk
## learns no more than that: they hold no version of the rumour, only the
## note of who was talking of whom (Simulation.overhear).
##
## The lines are the line bank's "fragment" lines: the teller is the
## speaker ({name}), the listener is {listener}, and what was caught fills
## {about} or {quest}. The game picks the line by facts; it never builds a
## sentence.

## What the clerk can catch of a rumour, as the "caught" condition says it:
## someone's name, the name of a job, that it was the clerk they were
## talking of, or nothing at all.
const CAUGHT: Array[String] = ["name", "job", "clerk", "nothing"]


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("dialog.fragments"))


## The narration for a gossip exchange the clerk could overhear: {"lines":
## [one narrator line], "exchange_id": the fragment line's id, "fragment":
## {"teller", "listener", "about": [ids caught], "event", "line": "<line id>#<variant>"}},
## or {} when it was not gossip or nothing fits. rng is the day's
## overhearing generator.
static func say(sim: Simulation, exchange: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var rumour: Dictionary = exchange.get("rumour", {})
	if rumour.is_empty():
		return {}
	var teller := People.find_rememberer(sim, str(rumour["teller"]))
	var listener := People.find_rememberer(sim, str(rumour["listener"]))
	var event := Gossip.event_of(sim, int(rumour["event"]))
	if teller == null or listener == null or event.is_empty():
		return {}
	var told := Gossip.as_told(event, rumour["changes"])
	var caught := caught_of(sim, told, teller.id, listener.id)
	var facts := {
		"caught": str(caught["caught"]),
		"valence": feeling_of(listener, int(event["id"])),
		"about_self": EventLog.subjects_of(told).has(teller.id),
		"event_type": str(event["type"]),
	}
	var query := {"speaker": teller.id, "kind": "fragment", "topic": "", "approach": "", "facts": facts}
	var none: Array[Dictionary] = []
	var picked := sim.line_bank.choose(query, none, heard_lines(sim), sim.calendar.day,
		sim.tuning.get_int("talk.repeat_days"), rng)
	if not picked.has("line"):
		return {}
	var values := {"name": HallTalk.short_name(teller.name), "listener": HallTalk.short_name(listener.name),
		"about": str(caught["words"]), "quest": str(caught["quest"])}
	var line_id := str(picked["line"]["id"])
	return {
		"lines": [{"speaker": "narrator", "name": "", "text": LineBank.fill(str(picked["text"]), values), "aside": ""}],
		"exchange_id": line_id,
		"fragment": {"teller": teller.id, "listener": listener.id, "about": caught["about"], "event": int(event["id"]),
			"line": "%s#%d" % [line_id, int(picked["variant"])]},
	}


## What the clerk catches of a rumour, as told: the name of someone in it
## other than the two at the table, else the clerk if it is about them,
## else the job it happened on, else nothing. {"caught", "words", "about": [ids], "quest"}.
static func caught_of(sim: Simulation, told: Dictionary, teller_id: String, listener_id: String) -> Dictionary:
	var quest := sim.quest_title(str(told["quest"])) if not str(told["quest"]).is_empty() else ""
	var about_clerk := false
	for id: String in EventLog.subjects_of(told):
		if id == EventLog.CLERK:
			about_clerk = true
			continue
		if id == teller_id or id == listener_id:
			continue
		var person := People.find_rememberer(sim, id)
		if person != null:
			return {"caught": "name", "words": HallTalk.short_name(person.name), "about": [id], "quest": quest}
	if about_clerk:
		return {"caught": "clerk", "words": "", "about": [], "quest": quest}
	if not quest.is_empty():
		return {"caught": "job", "words": "", "about": [], "quest": quest}
	return {"caught": "nothing", "words": "", "about": [], "quest": ""}


## How the news sits with whoever was told it: the valence of their newest
## memory of it, or 0 if it left none.
static func feeling_of(listener: Person, event_id: int) -> int:
	for i: int in range(listener.memories.size() - 1, -1, -1):
		if int(listener.memories[i]["event"]) == event_id:
			return int(listener.memories[i]["valence"])
	return 0


## The fragment lines the clerk has overheard, "<line id>#<variant>" -> the
## day, so the words of one are not heard again within talk.repeat_days.
static func heard_lines(sim: Simulation) -> Dictionary:
	var out := {}
	for key: Variant in sim.overheard:
		var fragment: Dictionary = (sim.overheard[key] as Dictionary).get("fragment", {})
		if not fragment.is_empty():
			out[str(fragment["line"])] = maxi(int(out.get(str(fragment["line"]), -100000)), int(sim.overheard[key]["day"]))
	return out
