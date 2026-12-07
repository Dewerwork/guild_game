class_name Contradictions
extends RefCounted
## The clerk puts a lie to the one who told it (design 4.3, build brief
## 9.3), in a chat in the hall: someone else told it otherwise
## (heard_otherwise:<lie id>), or the file says otherwise (file_says:<lie
## id>). Offered under the heading of the topic the lie was told in, only for
## what the clerk holds (ClerkKnowledge.contradictions_for), and only with
## honesty on.
##
## Naming who told it otherwise costs that person honesty.named_source_trust
## trust in the clerk: the liar now knows who talked. The liar answers by
## Honesty.answer again, asked straight out, with the stake raised by
## honesty.contradiction_stake. Owning up sets the clerk's belief right: the
## clerk no longer believes the lie, has the truth from them, and they stop
## telling it. Anything else holds to it, and holding to a lie the file
## contradicts flags them caught out (Honesty.CAUGHT_OUT).

## The two ways to put it to them.
const TOPICS: Array[String] = ["heard_otherwise", "file_says"]
## The topic each kind of matter is talked of under, for the heading.
const UNDER := {"backstory": "yourself", "condition": "keeping", "relationship": "person", "quest": "quest",
	"deed": "talk"}


## The choices for this person's lies the clerk can contradict, added to out.
static func choices(talk: HallTalk, out: Array[Dictionary], topics: Dictionary) -> void:
	var sim := talk.sim
	for found: Dictionary in sim.knowledge.contradictions_for(talk.adventurer.id, sim.beliefs, sim.events, sim.find_adventurer):
		var lie := sim.beliefs.unreal_event(int(found["event"]))
		var heading := str((topics.get(UNDER.get(kind_of(lie), "talk"), {}) as Dictionary).get("heading", ""))
		for topic: String in TOPICS:
			var offered := bool(found["file"]) if topic == "file_says" else not str(found["source"]).is_empty()
			if not offered:
				continue
			var def: Dictionary = topics.get(topic, {})
			out.append({"id": "%s:%d" % [topic, int(found["event"])], "text": fill(str(def.get("label", topic)), talk, lie),
				"heading": heading if not heading.is_empty() else str(def.get("heading", "")), "topic": true, "more": false})


## What the clerk says to put it to them, in this approach.
static func clerk_line(talk: HallTalk, topic_id: String, approach: String) -> String:
	var def: Dictionary = (talk.data.talk_topics.get("topics", {}) as Dictionary).get(topic_id.get_slice(":", 0), {})
	var lines: Array = (def.get("ask", {}) as Dictionary).get(approach, [])
	var text := str(def.get("label", topic_id)) if lines.is_empty() else str(lines[talk.conversation.rng.randi_range(0, lines.size() - 1)])
	return fill(text, talk, talk.sim.beliefs.unreal_event(int(topic_id.get_slice(":", 1))))


## Their answer when it is put to them: owned up to, or held to.
static func answer(talk: HallTalk, topic_id: String, approach: String) -> Dictionary:
	var sim := talk.sim
	var person := talk.adventurer
	var lie := sim.beliefs.unreal_event(int(topic_id.get_slice(":", 1)))
	var by_file := topic_id.get_slice(":", 0) == "file_says"
	if not by_file:
		var source := sim.find_adventurer(ClerkKnowledge.other_account(lie, sim.beliefs, sim.events))
		if source != null:
			source.shift({"trust": -sim.tuning.get_int("honesty.named_source_trust")})
	var matter: Dictionary = lie.get("matter", {})
	var said := talk.honesty(Honesty.matter(kind_of(lie), str(matter.get("privacy", "guarded")), sim.tuning,
		true, sim.tuning.get_int("honesty.contradiction_stake")), approach)
	var values := {"about": about_words(talk, lie)}
	if said == "tell":
		return talk.contradiction_line("contradiction.owned", approach, values, own_up(sim, person, lie))
	if by_file:
		person.set_flag(Honesty.CAUGHT_OUT)
	var line := talk.contradiction_line("contradiction.held", approach, values, {"people": people_in(sim, lie, person.id)})
	return talk.as_lie(line, approach) if said == "lie" else line


## They own up: the clerk no longer believes the lie and has the truth from
## them, and they tell it no more. Returns what the line refers to, so the
## clerk's knowledge has the true event, and a romance as told.
static func own_up(sim: Simulation, person: Adventurer, lie: Dictionary) -> Dictionary:
	var true_event := sim.events.find(int(lie["stands_for"]))
	sim.beliefs.mark(EventLog.CLERK, int(lie["id"]), "disbelieved", sim.calendar.day)
	sim.beliefs.mark(person.id, int(lie["id"]), "dropped", sim.calendar.day)
	var refs := {"events": [int(true_event["id"])], "people": people_in(sim, lie, person.id)}
	if kind_of(lie) == "relationship" and not (refs["people"] as Array).is_empty():
		refs["facts"] = ["romance:" + Chemistry.pair_key(person.id, str(refs["people"][0]))]
	return refs


## The kind of matter a lie hides, as kept with it; a deed if none was.
static func kind_of(lie: Dictionary) -> String:
	var kind := str((lie.get("matter", {}) as Dictionary).get("kind", ""))
	return kind if Honesty.KINDS.has(kind) else "deed"


## Everyone but the liar, the clerk and the job's client in what the lie
## stands for: the other one of a romance, or the rest of a party.
static func people_in(sim: Simulation, lie: Dictionary, liar_id: String) -> Array:
	var out: Array = []
	var people: Dictionary = sim.events.find(int(lie.get("stands_for", 0))).get("people", {})
	for id: Variant in people:
		if str(id) != liar_id and str(id) != EventLog.CLERK and str(people[id]) != Clients.PART:
			out.append(str(id))
	return out


## What it was about, in words: the job, the two of them, or themselves.
static func about_words(talk: HallTalk, lie: Dictionary) -> String:
	var sim := talk.sim
	if not str(lie.get("quest", "")).is_empty():
		return "\"%s\"" % sim.quest_title(str(lie["quest"]))
	var others := people_in(sim, lie, str(lie.get("lie_by", "")))
	var other := sim.find_adventurer(str(others[0])) if not others.is_empty() else null
	if other != null:
		return "you and %s" % HallTalk.short_name(other.name)
	return "it"


## Fills {about} and {source} in a label or a line the clerk says.
static func fill(text: String, talk: HallTalk, lie: Dictionary) -> String:
	var source := talk.sim.find_adventurer(ClerkKnowledge.other_account(lie, talk.sim.beliefs, talk.sim.events))
	return text.replace("{about}", about_words(talk, lie)).replace("{source}",
		HallTalk.short_name(source.name) if source != null else "someone")
