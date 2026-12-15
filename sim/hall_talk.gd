class_name HallTalk
extends RefCounted
## The context for a chat with an adventurer in the hall. Runs
## data/dialog/adventurer_talk.json.
##
## The clerk picks a topic and an approach; they answer with lines from the
## line bank, chosen by what is true. They open with what is on their mind,
## if anything is, and excuse themselves when their patience for the day runs
## out. Seeing to their kit and carrying their pay home stay as graph choices,
## under Business.
##
## What the clerk is offered (topic_choices) is built only from what the
## clerk knows, the roster and the board, through Simulation.known_quests_of()
## and known_people_of(). What they say (answer, bank_line) may read anything.
##
## With gossip on, the clerk may also pass on news (pass:<event id>), start
## a rumour in three picks (invent:<template>:<about>:<with>, offered as one
## "invent" choice with its "picks"), and deny, correct or ask them to drop
## a rumour the clerk knows they hold (deny:, correct:, drop:<event id>; see
## Quash). Tell is the clerk's word for passing on a test report, so news is
## "pass".
##
## With honesty on, what they say of a guarded or secret matter (a fact of
## their past, a romance, a hidden condition) is chosen by Honesty: told,
## held back, dodged or lied about. A lie of theirs the clerk can show is
## not so can be put to them (heard_otherwise:, file_says:<lie id>; see
## Contradictions).

const SPEC := {
	"public": ["can_carry_pay", "has_kit_to_fix"],
	"private": ["kit_fixed"],
	"effects": ["carry_pay", "see_to_kit", "reply", "answer"],
	"lookups": ["name", "kit_item", "kit_offer", "kit_accept", "kit_refuse"],
	"public_lookups": ["name", "kit_item", "kit_offer"],
	"speakers": ["clerk", "adventurer"],
	"end_reasons": ["goodbye", "done"],
	"required_choices": ["goodbye"],
	"notes": false,
	"patience_costs": "",
	"topics": true,
	"banks": ["opening", "on_mind", "reply", "question", "answered", "goodbye", "excuse", "not_today"],
}
## The topics always on offer, before quests and people.
const THEM_TOPICS: Array[String] = ["keeping", "yourself", "work"]
## The event types a romance is told by, any of which a denial stands for.
const ROMANCE_EVENTS: Array[String] = ["courting", "became_couple", "married"]
## Words kept with a name when it is shortened: "Sister Maelis", not "Sister".
const TITLES: Array[String] = ["Sister", "Brother", "Master", "Mistress", "Lady", "Lord", "Old", "Corporal", "Mother", "Father"]
## What the clerk notices about someone from one chat to the next, for a
## stage direction on a change (dialog.asides_on_change), and what a first
## meeting is measured against.
const SEEN_STATE: Array[String] = ["condition", "morale_band", "clerk_view"]
const FIRST_SEEN := {"condition": "healthy", "morale_band": "steady", "clerk_view": "wary"}
## What a work or person question asks, by the topic's "aspects" in
## data/talk/topics.json, and what is assumed when it says nothing.
const ASPECTS := {"work": ["seek", "avoid"], "person": ["feeling", "work_with", "trouble"]}

var sim: Simulation
var adventurer: Adventurer
var data: GameData
var conversation: Conversation
## The item see_to_kit asked about, and whether they agreed, for the line
## that follows it in the same call.
var _kit_item: Dictionary = {}
var _kit_fixed: bool = false
## Whether they were nearly out of patience when the question being answered
## was put, before it took its share (Honesty).
var _short_when_asked: bool = false
## What the question just put asks (ASPECTS), from the words the clerk used
## (clerk_line), for the one answer that fits it (dialog.one_answer).
var _aspect: String = ""
## What answering a topic costs of their patience, or -1 for the topic's own
## cost: a reply to what was on their mind costs dialog.reply_patience.
var _cost: int = -1
## Which piece of a topic's answer was just said ("relation", "shared",
## "seek"...), so a follow-up does not say it again (Leads).
var _piece: String = ""
## Whether the answer just given had nothing new on its subject, so it drops
## off the sheet (SpentLines, dialog D5); and the kind of plain line said in
## place of an answer whose lines are all spent ("quest", "person", "work").
var _dry: bool = false
var _plain_kind: String = ""
var _plain_subject: String = ""
## Whether they had nothing on any road, so every road drops off the sheet.
var _all_roads: bool = false


func _init(world: Simulation, who: Adventurer, chat: Conversation) -> void:
	sim = world
	adventurer = who
	data = world.data if world != null else null
	conversation = chat


func spec() -> Dictionary:
	return SPEC


func speaker_name(role: String) -> String:
	return adventurer.name if role == "adventurer" else "You"


## "Tamsin Ferrow" -> "Tamsin"; "Sister Maelis" stays whole.
static func short_name(full: String) -> String:
	var words := full.split(" ", false)
	if words.size() < 2 or TITLES.has(words[0]):
		return full
	return words[0]


# --- Topics: public state only --------------------------------------------------


## The topics on offer: {"id", "text", "heading", "topic": true, "more": bool}.
## Quests and people past the most recent few have "more": true.
##
## With leads (dialog D3), the first page is the follow-ups to the last
## answer, how they are keeping, the leads (Leads), and business; the rest
## is the index on the second page ("more": true), each job and person
## there marked "new" when the clerk has learned something of it since
## last asking them.
func topic_choices() -> Array[Dictionary]:
	var topics: Dictionary = data.talk_topics.get("topics", {})
	var shown := sim.tuning.get_int("talk.recent_topics_shown")
	var leads_on := Leads.on(sim.tuning)
	var out: Array[Dictionary] = []
	if Leads.follow_ups_on(sim.tuning) and conversation != null:
		var last := Leads.last_topic(conversation)
		for follow: String in Leads.follow_ups(sim, adventurer, conversation):
			# "Go on." after a person only when they have something lived
			# through with them to tell.
			if follow == "go_on" and last.begins_with("person:") \
					and _shared_memory(subject_of(last), _keeping_it(subject_of(last))).is_empty():
				continue
			out.append(_topic(follow, topics, follow, "", false))
	for topic_id: String in THEM_TOPICS:
		var def: Dictionary = topics.get(topic_id, {})
		out.append({"id": topic_id, "text": str(def.get("label", topic_id)), "heading": str(def.get("heading", "")),
			"topic": true, "more": leads_on and topic_id != "keeping"})
	if leads_on:
		var lead_def: Dictionary = topics.get("lead", {})
		for lead: Dictionary in Leads.for_person(sim, adventurer):
			out.append({"id": str(lead["id"]), "text": str(lead_def.get("label", "{lead}")).replace("{lead}", str(lead["text"])),
				"heading": str(lead_def.get("heading", "")), "topic": true, "more": false})
	# What's the talk? Offered to everyone: what they say depends on what they believe.
	if bool(sim.tuning.value("gossip.enabled")):
		var talk_def: Dictionary = topics.get("talk", {})
		out.append({"id": "talk", "text": str(talk_def.get("label", "talk")), "heading": str(talk_def.get("heading", "")),
			"topic": true, "more": leads_on})
	# Anything on the roads? With the clerk's map growing (regional map M6):
	# any road, and each road by name, on the next page.
	if MapNotes.on(sim.tuning):
		var roads_def: Dictionary = topics.get("roads", {})
		out.append({"id": "roads", "text": str(roads_def.get("label", "roads")), "heading": str(roads_def.get("heading", "")),
			"topic": true, "more": leads_on})
		var road_def: Dictionary = topics.get("road", {})
		for road: Dictionary in data.roads:
			out.append({"id": "road:" + str(road["id"]), "text": str(road_def.get("label", "{road}")).replace("{road}", str(road["name"])),
				"heading": str(road_def.get("heading", "")), "topic": true, "more": true})
	var fresh := Leads.new_since_asked(sim, adventurer) if leads_on else {}
	var quest_def: Dictionary = topics.get("quest", {})
	var quest_ids := sim.known_quests_of(adventurer.id)
	for i: int in range(quest_ids.size()):
		out.append({"id": "quest:" + quest_ids[i], "text": str(quest_def.get("label", "{quest}")).replace("{quest}", sim.quest_title(quest_ids[i])),
			"heading": str(quest_def.get("heading", "")), "topic": true, "more": leads_on or i >= shown})
		if leads_on:
			out.back()["new"] = fresh.has("quest:" + quest_ids[i])
	var person_def: Dictionary = topics.get("person", {})
	var person_ids := sim.known_people_of(adventurer.id)
	for i: int in range(person_ids.size()):
		out.append({"id": "person:" + person_ids[i], "text": str(person_def.get("label", "{person}")).replace("{person}", sim.find_adventurer(person_ids[i]).name),
			"heading": str(person_def.get("heading", "")), "topic": true, "more": leads_on or i >= shown})
		if leads_on:
			out.back()["new"] = fresh.has("person:" + person_ids[i])
	# A falling-out the clerk knows of can be patched up, once a day per pair.
	var patch_def: Dictionary = topics.get("patch", {})
	for other_id: String in sim.known_fallings_out(adventurer.id):
		if JournalLookups.mediated_today(sim, adventurer.id, other_id):
			continue
		out.append({"id": "patch:" + other_id, "text": str(patch_def.get("label", "Patch it up with {person}")).replace("{person}", short_name(sim.find_adventurer(other_id).name)),
			"heading": str(patch_def.get("heading", "People")), "topic": true, "more": false})
	# Promises the clerk could make, from what the clerk knows (Simulation.promise_offers).
	var promise_def: Dictionary = topics.get("promise", {})
	for offer: Dictionary in sim.promise_offers(adventurer):
		out.append({"id": "promise:%s:%s" % [offer["kind"], offer["arg"]], "text": str(offer["label"]),
			"heading": str(promise_def.get("heading", "Promises")), "topic": true, "more": false})
	# Advice on how they spend their free time (Advice): the same for everyone.
	if Advice.on(sim.tuning):
		var advice_def: Dictionary = topics.get("advice", {})
		for choice: Dictionary in Advice.choices(data):
			var words := str((advice_def.get("choices", {}) as Dictionary).get("against" if choice["against"] else "for", "{activity}"))
			out.append({"id": Advice.topic_id(choice["activity"], choice["against"]),
				"text": words.replace("{activity}", str(Activities.def(data, choice["activity"])["name"])),
				"heading": str(advice_def.get("heading", "")), "topic": true, "more": false})
	if bool(sim.tuning.value("honesty.enabled")):
		Contradictions.choices(self, out, topics)
	if bool(sim.tuning.value("gossip.enabled")):
		_gossip_choices(out, topics, shown)
	# What they had nothing new on is off the sheet until something new comes
	# in (SpentLines, dialog D5).
	# A road comes back when they have a sighting on it to tell.
	if SpentLines.on(sim.tuning):
		var kept: Array[Dictionary] = []
		for choice: Dictionary in out:
			var subject := SpentLines.subject_of(str(choice["id"]))
			if not SpentLines.is_dry(sim, adventurer.id, subject) \
					or (subject.begins_with("road") and not _sighting(subject.trim_prefix("road:").trim_prefix("roads")).is_empty()):
				kept.append(choice)
		out = kept
	return out


## News the clerk could pass on, a rumour to start, and the rumours the
## clerk knows they hold, to quash. From the clerk's knowledge and the
## clerk's own beliefs only.
func _gossip_choices(out: Array[Dictionary], topics: Dictionary, shown: int) -> void:
	var most := sim.tuning.get_int("gossip.offered")
	var news := sim.knowledge.tellable_events(adventurer.id, sim.beliefs, sim.events, most)
	for i: int in range(news.size()):
		var event := Gossip.event_of(sim, news[i])
		out.append(_topic("pass", topics, "pass:%d" % news[i],
			RumourWords.gist(sim, Gossip.as_told(event, Gossip.clerk_changes(sim, event))), i >= shown))
	var picks := invention_picks()
	if not (picks["about"] as Array).is_empty():
		var choice := _topic("invent", topics, "invent", "", false)
		choice["picks"] = picks
		out.append(choice)
	var held := sim.knowledge.rumours_held_by(adventurer.id, sim.beliefs, sim.events, most)
	for i: int in range(held.size()):
		var event := Gossip.event_of(sim, held[i])
		var version := ClerkKnowledge.version_held(adventurer.id, held[i], sim.beliefs)
		var gist := RumourWords.gist(sim, Gossip.as_told(event, version))
		out.append(_topic("deny", topics, "deny:%d" % held[i], gist, i >= shown))
		if sim.knowledge.record_against(event, version, sim.events, sim.find_adventurer) \
				or Quash.from_caught_out(sim, adventurer.id, held[i]):
			out.append(_topic("correct", topics, "correct:%d" % held[i], gist, i >= shown))
		if not sim.beliefs.ever_marked(adventurer.id, held[i], "dropped"):
			out.append(_topic("drop", topics, "drop:%d" % held[i], gist, i >= shown))


func _topic(topic: String, topics: Dictionary, id: String, gist: String, more: bool) -> Dictionary:
	var def: Dictionary = topics.get(topic, {})
	return {"id": id, "text": str(def.get("label", topic)).replace("{gist}", gist), "heading": str(def.get("heading", "")),
		"topic": true, "more": more}


## The three picks for starting a rumour: "about" and "people", everyone
## else on the roster ({"id", "text"}); "templates", each invention
## ({"id", "text", "needs", "kind"}); and "quests", person id -> the jobs the
## clerk sent them on ({"id", "text"}).
func invention_picks() -> Dictionary:
	var people: Array = []
	var quests := {}
	var sent := sim.knowledge.quests_sent_index(sim.events)
	for other: Adventurer in sim.adventurers:
		if other == adventurer or not other.on_roster or not other.alive:
			continue
		people.append({"id": other.id, "text": other.name})
		var jobs: Array = []
		for quest_id: Variant in sent.get(other.id, []):
			if sim.quests.has(quest_id):
				jobs.append({"id": str(quest_id), "text": sim.quest_title(str(quest_id))})
		quests[other.id] = jobs
	var templates: Array = []
	for def: Dictionary in data.inventions:
		templates.append({"id": str(def["id"]), "text": str(def["label"]), "needs": Inventions.need_of(def),
			"kind": str(def["kind"])})
	return {"about": people, "people": people, "templates": templates, "quests": quests}


## Whether a topic is on offer: one of topic_choices(), or a rumour to start
## made of the invent choice's picks.
func offers(topic_id: String) -> bool:
	if topic_id.begins_with("invent:"):
		var parts := topic_id.split(":", true, 3)
		var def := Inventions.find(data, parts[1]) if parts.size() == 4 else {}
		if def.is_empty() or not bool(sim.tuning.value("gossip.enabled")):
			return false
		var picks := invention_picks()
		var is_one := func(list: Array, id: String) -> bool: return list.any(func(pick: Dictionary) -> bool: return pick["id"] == id)
		if not is_one.call(picks["about"], parts[2]):
			return false
		match Inventions.need_of(def):
			"person":
				return parts[3] != parts[2] and is_one.call(picks["people"], parts[3])
			"quest":
				return is_one.call((picks["quests"] as Dictionary).get(parts[2], []), parts[3])
		return parts[3].is_empty()
	for topic: Dictionary in topic_choices():
		if topic["id"] == topic_id:
			return not topic.has("picks")
	return false


## What the clerk says to raise the topic, in the chosen approach.
func clerk_line(topic_id: String, approach: String) -> String:
	var topic := topic_id.get_slice(":", 0)
	# A lead is said as worded (Leads), and asks what its record says.
	if topic == "lead":
		for lead: Dictionary in Leads.for_person(sim, adventurer):
			if lead["id"] == topic_id:
				_aspect = str(lead["aspect"])
				return str(lead["text"])
		return ""
	var def: Dictionary = (data.talk_topics.get("topics", {}) as Dictionary).get(topic, {})
	var lines: Array = (def.get("ask", {}) as Dictionary).get(approach, [])
	var asked := conversation.rng.randi_range(0, lines.size() - 1) if not lines.is_empty() else -1
	var text := str(def.get("label", topic_id)) if lines.is_empty() else str(lines[asked])
	_aspect = aspect_of(def, approach, asked)
	var subject := subject_of(topic_id)
	if Contradictions.TOPICS.has(topic):
		return Contradictions.clerk_line(self, topic_id, approach)
	if topic == "promise":
		return sim.promise_clerk_words(adventurer, subject, topic_id.get_slice(":", 2))
	if topic == "advice":
		if topic_id.get_slice(":", 2) == "against":
			var warnings: Array = (def.get("ask_against", {}) as Dictionary).get(approach, [])
			if not warnings.is_empty():
				text = str(warnings[conversation.rng.randi_range(0, warnings.size() - 1)])
		return text.replace("{activity}", str(Activities.def(data, subject).get("name", subject)))
	if topic == "invent":
		var parts := topic_id.split(":", true, 3)
		return Inventions.words(Inventions.find(data, parts[1]), "told", RumourWords.invention_values(sim,
			{"about": parts[2], "with": parts[3], "quest": parts[3] if sim.quests.has(parts[3]) else ""}), conversation.rng)
	if ["pass", "deny", "correct", "drop"].has(topic):
		var event := Gossip.event_of(sim, int(subject))
		if topic == "pass" and event.has("invention"):
			return RumourWords.invented(sim, event, "", conversation.rng)
		var version := Gossip.clerk_changes(sim, event) if topic == "pass" \
			else ClerkKnowledge.version_held(adventurer.id, int(subject), sim.beliefs)
		return text.replace("{gist}", RumourWords.gist(sim, Gossip.as_told(event, version)))
	if topic == "road":
		return text.replace("{road}", str(data.road_def(subject).get("name", subject)))
	if topic == "quest":
		text = text.replace("{quest}", sim.quest_title(subject))
	elif (topic == "person" or topic == "patch") and sim.find_adventurer(subject) != null:
		text = text.replace("{person}", short_name(sim.find_adventurer(subject).name))
	return text


# --- Answers: anything may be read ---------------------------------------------


## Their reply to a topic. Spends their patience and takes the approach as it
## lands first, so the reply hears both.
func answer(topic_id: String, approach: String) -> Array[Dictionary]:
	_short_when_asked = sim.patience_band(adventurer) == "low"
	sim.take_approach(adventurer, topic_id, approach, _cost)
	# A lead is answered as the subject it asks about (Leads).
	var asked_id := topic_id
	if topic_id.begins_with("lead:"):
		topic_id = topic_id.trim_prefix("lead:")
	_piece = ""
	_dry = false
	_all_roads = false
	var subject := subject_of(topic_id)
	# Asked again with nothing new since, they say something plain and the
	# question drops off the sheet (SpentLines, dialog D5). Not for a lead,
	# which is made from something new.
	var dry_subject := SpentLines.subject_of(topic_id) if SpentLines.on(sim.tuning) else ""
	_plain_kind = dry_subject.get_slice(":", 0) if SpentLines.PLAIN_SUBJECTS.has(dry_subject.get_slice(":", 0)) else ""
	_plain_subject = subject
	var out: Array[Dictionary] = []
	var plain := not asked_id.begins_with("lead:") and SpentLines.nothing_new(sim, adventurer.id, dry_subject)
	if plain:
		out = _one(_plain(_plain_kind, subject, approach))
		_dry = true
	else:
		out = _answer_topic(topic_id, subject, approach)
	_plain_kind = ""
	var said: Array[Dictionary] = []
	for line: Dictionary in out:
		if not line.is_empty():
			said.append(line)
	_note_asked(asked_id, topic_id)
	# Nothing new said, there is nothing to follow up.
	if plain and conversation != null and Leads.follow_ups_on(sim.tuning):
		Leads.answered(conversation, "plain")
	if _all_roads and not dry_subject.is_empty():
		dry_subject = "roads"
	# Nothing new on it (a lie that there is nothing is not taken for one).
	if _dry and not dry_subject.is_empty() and conversation != null \
			and not said.any(func(line: Dictionary) -> bool: return bool(line.get("lie", false))):
		conversation.flags.append(Leads.DRY_FLAG + dry_subject)
	if bool(sim.tuning.value("dialog.asides_on_change")):
		_aside_on_change(said)
	elif not said.is_empty() and said.all(func(line: Dictionary) -> bool: return str(line.get("aside", "")).is_empty()):
		var mood := _line("aside", "", approach, _self_facts(), {}, {}, true, false)
		if not mood.is_empty():
			said[said.size() - 1]["aside"] = mood["text"]
	return said


## The answer to a topic, by its kind (answer()).
func _answer_topic(topic_id: String, subject: String, approach: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match topic_id.get_slice(":", 0):
		"go_on", "two_of_you", "rather_not", "suits_you":
			out = _one(_follow(topic_id, approach))
		"keeping":
			out = _keeping(approach)
		"yourself":
			out = _yourself(approach)
		"work":
			out = _work(approach)
		"talk":
			out = _talk(approach)
		"roads":
			out = _roads("", approach)
		"road":
			out = _roads(subject, approach)
		"quest":
			out = _quest(subject, approach)
		"person":
			out = _person(subject, approach)
		"patch":
			out = _patch(subject, approach)
		"promise":
			out = _promise(subject, topic_id.get_slice(":", 2), approach)
		"advice":
			out = _advice(subject, topic_id.get_slice(":", 2) == "against", approach)
		"pass":
			out = _pass(int(subject), approach)
		"invent":
			var parts := topic_id.split(":", true, 3)
			out = _pass(int(Inventions.make(sim, Inventions.find(data, parts[1]), parts[2], parts[3])["id"]), approach)
		"deny":
			out = _one(Quash.deny(self, int(subject), approach)["line"])
		"correct":
			out = _one(Quash.correct(self, int(subject), approach)["line"])
		"drop":
			out = _one(Quash.drop(self, int(subject), approach)["line"])
		"heard_otherwise", "file_says":
			out = _one(Contradictions.answer(self, topic_id, approach))
	return out


## Something short and plain: asked again about a job, a person or what work
## they want with nothing new on it since (SpentLines, dialog D5), or their
## own lines on it all spent. By their voice type, or for anyone.
func _plain(kind: String, subject: String, approach: String) -> Dictionary:
	var facts := _self_facts()
	facts["voice"] = Stances.voice_type(sim, adventurer)
	var values := {}
	var refs := {}
	match kind:
		"quest":
			values["quest"] = sim.quest_title(subject)
		"person":
			var other := People.find_rememberer(sim, subject)
			if other != null:
				values["person"] = short_name(other.name)
				refs = {"people": [other.id]}
	return _line("plain", kind, approach, facts, values, refs)


## Keeps what was asked on the conversation (Leads): a follow-up taken, or
## the topic answered and the piece of it said, so the follow-ups on offer
## are the ones still to ask; and the subject asked about, marked asked once
## the clerk has learned the answer (Leads.settle).
func _note_asked(asked_id: String, topic_id: String) -> void:
	if conversation == null:
		return
	if Leads.FOLLOW_TOPICS.has(topic_id):
		Leads.note_said(conversation, "follow:" + topic_id)
		# A follow-up asks more of the same subject.
		asked_id = Leads.last_topic(conversation)
	elif Leads.follow_ups_on(sim.tuning):
		Leads.answered(conversation, topic_id)
	if Leads.follow_ups_on(sim.tuning):
		Leads.note_said(conversation, _piece)
	if Leads.on(sim.tuning) and not Leads.target_of(asked_id).is_empty():
		conversation.flags.append(Leads.ASKING_FLAG + Leads.target_of(asked_id))


## A follow-up to the last answer (Leads; dialog direction 3.3), one level
## deeper: "Go on." for the incident behind a job or something they lived
## through with someone; "And the two of you?" for what the two of them are;
## "Anything you'd rather not do?" and "And what would suit you?" for the
## other side of what work they want. What was said already, or nothing
## behind it, gets a plain line.
func _follow(follow: String, approach: String) -> Dictionary:
	var last := Leads.last_topic(conversation)
	var subject := subject_of(last)
	var said: Dictionary = {}
	match follow:
		"go_on":
			if last.begins_with("quest:"):
				said = _quest_incident(subject, approach)
			elif last.begins_with("person:") and not Leads.was_said(conversation, "shared"):
				said = _shared_line(subject, approach)
				_piece = "shared" if not said.is_empty() else ""
		"two_of_you":
			# What the two of them are, if anything; else how they feel.
			var other := sim.find_adventurer(subject)
			var pair := sim.relations.pair_of(adventurer.id, subject)
			if other != null and (str(pair.get("kind", "none")) != "none" or not str(pair.get("romance", "")).is_empty()):
				said = _relation_line(other, sim.feeling_toward(adventurer, other), approach)
				_piece = "relation" if not said.is_empty() else ""
			if other != null and said.is_empty():
				said = _line("answer", "person", approach, _with_facts(other, sim.feeling_toward(adventurer, other)),
					{"person": short_name(other.name)}, {"people": [other.id]})
				_piece = "feeling"
		"rather_not":
			if not Leads.was_said(conversation, "avoid"):
				said = _work_answer("avoid", approach)
		"suits_you":
			if not Leads.was_said(conversation, "seek"):
				said = _work_answer("seek", approach)
	if said.is_empty():
		said = _line("answer", "follow.none", approach, _self_facts(), {}, {})
	return said


func talked_out() -> bool:
	return sim.patience_left(adventurer) <= 0


## What a topic is about: the id after its kind, "quest:q012" -> "q012". A
## plot job's id has colons of its own ("quest:plot:the_drive:w04:w04"), so
## a quest is everything after the first.
static func subject_of(topic_id: String) -> String:
	if topic_id.get_slice(":", 0) == "quest":
		return topic_id.substr(topic_id.find(":") + 1)
	return topic_id.get_slice(":", 1)


## What the wording the clerk used asks (ASPECTS): its topic's "aspects" for
## the approach, in the same order as its "ask" lines. "" when it says nothing.
static func aspect_of(def: Dictionary, approach: String, asked: int) -> String:
	var aspects: Array = (def.get("aspects", {}) as Dictionary).get(approach, [])
	return str(aspects[asked]) if asked >= 0 and asked < aspects.size() else ""


## With dialog.asides_on_change (dialog direction 3.4): a stage direction
## only when something about them has changed since the clerk last talked
## with them (their condition as the clerk knows it, their spirits as they
## let them show, how they hold the clerk), and at most once a conversation,
## after the last line said. A first meeting is measured against FIRST_SEEN.
## What the clerk saw is kept on them each time (Adventurer.seen_at_desk).
func _aside_on_change(said: Array[Dictionary]) -> void:
	var facts := _self_facts()
	var now := {}
	for key: String in SEEN_STATE:
		if facts.has(key):
			now[key] = str(facts[key])
	var before: Dictionary = adventurer.seen_at_desk if not adventurer.seen_at_desk.is_empty() else FIRST_SEEN
	adventurer.seen_at_desk = now
	var has_aside := func(line: Dictionary) -> bool: return not str(line.get("aside", "")).is_empty()
	if said.is_empty() or said.any(has_aside) or (conversation != null and conversation.transcript.any(has_aside)):
		return
	var changed := {}
	for key: String in now:
		if str(now[key]) != str(before.get(key, "")):
			changed[key] = facts[key]
	if changed.is_empty():
		return
	var aside := _line("aside", "", "", changed, {}, {}, true, false)
	if not aside.is_empty():
		said[said.size() - 1]["aside"] = aside["text"]


## A line for the graph: their opening (what is on their mind, or a
## greeting), a goodbye, an excuse when they have no patience left, or
## "not today" when they had none to begin with. Someone warm or cold towards
## the clerk greets them that way before their own sheet's greeting
## (Reputation.band).
func bank_line(kind: String) -> Dictionary:
	if kind == "on_mind":
		return _on_mind()
	if kind == "reply":
		return _reply()
	if kind == "question":
		return _question()
	if kind == "answered":
		return _answered()
	# With one thing on their mind (OnMind), a memory opens at the on_mind
	# node; the opening is a greeting, or an answer of the clerk's coming
	# back (Questions).
	if kind == "opening" and OnMind.on(sim.tuning):
		var later := _later()
		return _first_line(later if not later.is_empty() else _greeting())
	if kind == "opening":
		var memory := opener_memory(adventurer, sim.calendar.day, sim.tuning, sim.knowledge.told_by(adventurer.id))
		if not memory.is_empty():
			var said := _memory_line("opener", "", "", memory)
			if not said.is_empty():
				return _first_line(said)
		return _first_line(_greeting())
	if kind == "greeting":
		return _greeting()
	if kind == "not_today":
		return _first_line(_line(kind, "", "", _self_facts(), {}, {}))
	return _line(kind, "", "", _self_facts(), {}, {})


## True if something on their mind shows in the hall, as behaviour, until
## they have told it (CTR-10): a memory they would open with. With Minds
## (K9), never: what is on their mind comes to the desk as a scene.
static func has_word(sim: Simulation, who: Adventurer) -> bool:
	return not Minds.on(sim.tuning) and not opener_memory(who, sim.calendar.day, sim.tuning, sim.knowledge.told_by(who.id)).is_empty()


## What is on their mind today (OnMind): the memory they would open a chat
## with, unless they have brought the clerk something already today. {} if
## nothing.
static func mind_memory(sim: Simulation, who: Adventurer) -> Dictionary:
	# With "something on their mind" from events (Minds, K9), no memory opens
	# a chat: what is on their mind comes to the desk as a scene.
	if OnMind.spoken_today(sim, who) or Minds.on(sim.tuning):
		return {}
	var own := opener_memory(who, sim.calendar.day, sim.tuning, sim.knowledge.told_by(who.id))
	if not Stances.on(sim.tuning):
		return own
	# With stances (dialog D4), news of someone else they take a stance on
	# is on their mind too: whichever sits stronger with them.
	var news := Stances.news_memory(sim, who)
	if news.is_empty() or not own.is_empty() and Memory.effective(own, sim.calendar.day) >= Memory.effective(news, sim.calendar.day):
		return own
	return news


## The chat opens with what is on their mind: the memory's opener line. The
## day is spent, and the conversation keeps which memory it was, for the
## replies.
func _on_mind() -> Dictionary:
	var memory := mind_memory(sim, adventurer)
	if memory.is_empty():
		return _first_line(_greeting())
	var said := _stance_opening(memory) if Stances.on(sim.tuning) else {}
	if said.is_empty():
		said = _memory_line("opener", "", "", memory)
	if said.is_empty():
		return _first_line(_greeting())
	OnMind.spend_day(sim, adventurer)
	conversation.flags.append(OnMind.MIND_FLAG + str(int(memory["event"])))
	return _first_line(said)


## What is on their mind said as a plain fact and how they take it
## (Stances, dialog D4): the fact line, then their stance line, or the
## earlier job they tie it to (a link), as one thing said. For news of
## someone else; for their own, only when no opener of their own fits (the
## shared openers word a feeling for anyone). {} when no stance is taken or
## no line fits.
func _stance_opening(memory: Dictionary) -> Dictionary:
	var at := Stances.situation(sim, adventurer, memory)
	if at.is_empty():
		return {}
	var heard := Gossip.is_heard(memory)
	if not heard:
		var info := _memory_info(memory)
		if sim.line_bank.fits_any({"speaker": adventurer.id, "kind": "opener", "topic": "", "approach": "",
				"facts": info["facts"]}, true):
			return {}
	var event := Stances.believed_event(sim, adventurer, memory)
	var subject := str(at.get("subject", ""))
	var values := _news_values(event, subject)
	var refs := {"events": [int(event["id"])], "people": [subject] if not subject.is_empty() else []}
	var self_facts := _self_facts()
	var fact_facts := self_facts.duplicate()
	fact_facts.merge(Stances.fact_facts(sim, adventurer, memory, at), true)
	if not sim.line_bank.fits_any({"speaker": adventurer.id, "kind": "fact", "topic": "", "approach": "", "facts": fact_facts}):
		return {}
	var voice_facts := self_facts.duplicate()
	voice_facts["voice"] = Stances.voice_type(sim, adventurer)
	var second_kind := ""
	var second_topic := ""
	if Stances.links_on(sim.tuning):
		var link := Stances.link_for(sim, adventurer, memory)
		if not link.is_empty() and sim.line_bank.fits_any({"speaker": adventurer.id, "kind": "link",
				"topic": str(link["link"]), "approach": "", "facts": voice_facts}):
			second_kind = "link"
			second_topic = str(link["link"])
			values["earlier"] = sim.quest_title(str(link["earlier"]))
			if subject.is_empty() and not str(link["person"]).is_empty():
				values["person"] = _news_values(event, str(link["person"]))["person"]
	if second_kind.is_empty():
		var stance := Stances.pick(sim, adventurer, memory)
		if stance.is_empty() or not sim.line_bank.fits_any({"speaker": adventurer.id, "kind": "stance", "topic": stance,
				"approach": "", "facts": voice_facts}):
			return {}
		second_kind = "stance"
		second_topic = stance
	# How they take it is spent for long, like their own lines (SpentLines):
	# with all of it spent, they do not bring the news up.
	var second := _line(second_kind, second_topic, "", voice_facts, values, refs, false, not SpentLines.on(sim.tuning))
	if second.is_empty():
		return {}
	var fact := _line("fact", "", "", fact_facts, values, refs)
	if fact.is_empty():
		return {}
	if heard:
		# News they were told is passed on as a rumour: the clerk has it as
		# they believe it.
		refs["rumour"] = true
		var row := sim.beliefs.latest(adventurer.id, int(event["id"]))
		Gossip.clerk_believes(sim, adventurer.id, Gossip.event_of(sim, int(memory["event"])), row.get("changes", {}))
	return {"speaker": "adventurer", "text": "%s %s" % [fact["text"], second["text"]], "line_id": second["line_id"],
		"fact_id": fact["line_id"], "aside": "", "refs": refs}


## The words a fact or stance line about this event is filled with, as the
## speaker believes it: whom it happened to, the job, how it ended, and so on.
func _news_values(event: Dictionary, subject_id: String) -> Dictionary:
	var event_facts: Dictionary = event["facts"]
	var values := {
		"quest": sim.quest_title(str(event["quest"])) if not str(event["quest"]).is_empty() else "",
		"outcome": EventLog.tier_words(str(event["type"]), str(event_facts.get("tier", ""))),
		"condition": str(event_facts.get("condition", "")).to_lower(),
		"title": str(event_facts.get("title", "")),
		"days_ago": days_ago_words(sim.calendar.day - int(event["day"])),
		"person": "",
	}
	# A condition the type's scale does not name (a sprained ankle) reads as
	# "hurt" in a fact.
	var scale := EventLog.scale_of(str(event["type"]), "condition")
	if not scale.is_empty() and not scale.has(str(event_facts.get("condition", ""))):
		values["condition"] = ""
	if not subject_id.is_empty():
		var named := People.find_rememberer(sim, subject_id)
		if named != null:
			var titled := named is Townsperson and Townsfolk.first_name(named.name) != named.name.get_slice(" ", 0)
			values["person"] = named.name if titled else short_name(named.name)
	return values


## The clerk's replies to what is on their mind, or answers to the question
## they asked (Questions), before saying nothing.
func more_choices(node_id: String) -> Array:
	var out: Array = []
	if node_id == "question":
		var question := Questions.asked_in(sim, conversation)
		var answers: Array = question.get("answers", [])
		for i: int in range(answers.size()):
			out.append({"id": "answer:%d" % i, "text": Questions.answer_text(answers[i]), "effects": [{"answer": i}],
				"next": "answered"})
		return out
	if node_id != "on_mind":
		return out
	var memory := OnMind.memory_of(adventurer, conversation)
	if memory.is_empty():
		return out
	var replies := OnMind.replies_for(sim, adventurer, memory)
	for i: int in range(replies.size()):
		out.append({"id": "reply:%d" % i, "text": str(replies[i]["text"]), "effects": [{"reply": i}], "next": "replied"})
	return out


## The clerk picked a reply to what was on their mind.
func eff_reply(arg: Variant) -> void:
	conversation.flags.append(OnMind.REPLY_FLAG + str(int(arg)))


## The clerk answered the question they asked (an index), or said nothing (-1).
func eff_answer(arg: Variant) -> void:
	Questions.answer(sim, adventurer, conversation, int(arg))


## The chat opens with a question for the clerk (Questions): theirs, asked
## once. The day is spent, and the conversation keeps which it was, for the
## answers.
func _question() -> Dictionary:
	var question := Questions.due(sim, adventurer)
	if question.is_empty():
		return _first_line(_greeting())
	var id := str(question["id"])
	Questions.ask(sim, adventurer, question, conversation)
	var said := _line(Questions.KIND, id + ".ask", "", _question_facts(), Questions.values(sim, adventurer, id), {})
	return _first_line(said if not said.is_empty() else _greeting())


## What they say back to the clerk's answer, or to the clerk saying nothing.
func _answered() -> Dictionary:
	var question := Questions.asked_in(sim, conversation)
	var index := Questions.answered_in(conversation)
	if question.is_empty() or index < -1:
		return {}
	var id := str(question["id"])
	var part := "silence" if index < 0 else "%s.reply" % str((question["answers"] as Array)[index]["id"])
	return _line(Questions.KIND, "%s.%s" % [id, part], "", _question_facts(), Questions.values(sim, adventurer, id), {})


## An answer of the clerk's coming back, once, in place of a greeting
## (Questions.later_due). {} if none is due or no line fits.
func _later() -> Dictionary:
	var due := Questions.later_due(sim, adventurer)
	if due.is_empty():
		return {}
	var said := _line(Questions.KIND, "%s.%s.later" % due, "", _question_facts(), Questions.values(sim, adventurer, str(due[0])), {})
	(adventurer.asked_clerk[str(due[0])] as Dictionary)["later"] = sim.calendar.day
	return said


## What a question's lines are chosen by: how they are, and their voice type.
func _question_facts() -> Dictionary:
	var facts := _self_facts()
	facts["voice"] = Stances.voice_type(sim, adventurer)
	return facts


## Their answer to the clerk's reply: one that asks is answered as that topic
## would be ("What happened?" with the lines written for the job, the person
## or how they are), at the reply's cost; one that acknowledges it gets a
## short reply, and the approach lands as asked.
func _reply() -> Dictionary:
	var memory := OnMind.memory_of(adventurer, conversation)
	var index := OnMind.picked(conversation)
	var replies := OnMind.replies_for(sim, adventurer, memory) if not memory.is_empty() else [] as Array[Dictionary]
	if index < 0 or index >= replies.size():
		return {}
	var reply: Dictionary = replies[index]
	var approach := str(reply["approach"])
	_cost = sim.tuning.get_int("dialog.reply_patience")
	if not str(reply["topic"]).is_empty():
		_aspect = str(reply.get("aspect", ""))
		var said := answer(str(reply["topic"]), approach)
		_cost = -1
		return said[0] if not said.is_empty() else {}
	sim.take_approach(adventurer, "reply", approach, _cost)
	_cost = -1
	var facts := _self_facts()
	facts["valence"] = int(memory["valence"])
	return _line("reply", "", approach, facts, {}, {})


## The first thing they say in a chat, with a stage direction if something
## about them has changed (dialog.asides_on_change).
func _first_line(line: Dictionary) -> Dictionary:
	if bool(sim.tuning.value("dialog.asides_on_change")) and not line.is_empty():
		var said: Array[Dictionary] = [line]
		_aside_on_change(said)
	return line


func _greeting() -> Dictionary:
	var facts := _self_facts()
	if str(facts.get("clerk_view", "wary")) != "wary":
		var felt := _line("greeting", "", "", facts, {}, {}, true)
		if not felt.is_empty():
			return felt
	return _line("greeting", "", "", facts, {}, {})


## The memory they would open with: the strongest unfaded one, not yet told
## to the clerk, at or above memory.volunteer_at. Someone who hides low
## spirits never opens with a bad one, and nobody opens with news they were
## only told of (Gossip). {} if none.
## told: the events they have already told the clerk of (ClerkKnowledge.told_by).
static func opener_memory(who: Adventurer, day: int, tuning: Tuning, told: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var at_least := tuning.get_float("memory.volunteer_at")
	var best_strength := 0.0
	for memory: Dictionary in who.memories:
		# Fading only lowers a memory, so it is never stronger than its floor
		# or its strength when learned: one that could not win is passed by
		# first, without asking anything else of it.
		var most := maxf(float(memory["floor"]), float(memory["strength"]))
		if most < at_least or (not best.is_empty() and most <= best_strength):
			continue
		if told.has(int(memory["event"])) or (who.masks_morale and int(memory["valence"]) < 0) or Gossip.is_heard(memory):
			continue
		var strength := Memory.effective(memory, day)
		if strength >= at_least and (best.is_empty() or strength > best_strength):
			best = memory
			best_strength = strength
	return best


## What's the talk? They tell the clerk the one rumour they would tell them
## first (Gossip.tellable, the clerk as listener, their trust in and liking
## of the clerk as the bond), leaving out what they have already told the
## clerk. Something on file, or heard from someone else, is still told.
func _talk(approach: String) -> Array[Dictionary]:
	if Reputation.band(sim, adventurer) == "cold":
		return _one(_line("decline", "talk", approach, _self_facts(), {}, {}))
	var ranked := Gossip.tellable(sim, adventurer, null, float(adventurer.trust + adventurer.liking) / 2.0)
	if ranked.is_empty():
		return _one(_line("answer", "talk.nothing", approach, _self_facts(), {}, {}))
	return _one(_rumour_line(ranked[0]["memory"], approach))


## Anything on the roads, or on one road? (regional map M6) They tell the
## clerk the newest sighting on it they remember (MapNotes.SIGHTING), seen or
## heard of, that they have not told the clerk before, as a rumour
## (_rumour_line), which puts it on the clerk's map as hearsay. Asked
## straight, they say what they remember, though they might not pass it on
## unasked (Gossip.told_below). With nothing to tell, they say so.
func _roads(road_id: String, approach: String) -> Array[Dictionary]:
	if Reputation.band(sim, adventurer) == "cold":
		return _one(_line("decline", "talk", approach, _self_facts(), {}, {}))
	var best := _sighting(road_id)
	if best.is_empty():
		# Nothing on one road takes every road without a sighting off the
		# sheet (SpentLines).
		_all_roads = true
		return _one(_line("answer", "roads.nothing", approach, _self_facts(), {}, {}))
	return _one(_rumour_line(best, approach))


## The newest sighting on a road (any, if road_id is "") they remember and
## have not told the clerk, or {}.
func _sighting(road_id: String) -> Dictionary:
	var told := sim.knowledge.told_by(adventurer.id)
	var best := {}
	var best_day := -1
	for memory: Dictionary in adventurer.memories:
		if Memory.is_faded(memory, sim.calendar.day, sim.tuning):
			continue
		var event := Gossip.event_of(sim, int(memory["event"]))
		if str(event.get("type", "")) != MapNotes.SIGHTING or int(event["day"]) < best_day \
				or (not road_id.is_empty() and str((event["facts"] as Dictionary).get("road", "")) != road_id):
			continue
		if told.has(int(event["id"])) or Gossip.clerk_heard_from(sim, adventurer.id, int(event["id"])):
			continue
		best = memory
		best_day = int(event["day"])
	return best


## How they are keeping. Someone hiding a condition (Conditions.hides)
## answers by Honesty: owning up makes it known, as at the desk; a dodge
## changes the subject; holding back says what they would say anyway, and a
## lie says the same, meant to mislead.
func _keeping(approach: String) -> Array[Dictionary]:
	var hidden := _hidden_condition()
	var said := "hold_back" if hidden.is_empty() \
		else honesty(Honesty.matter("condition", "guarded", sim.tuning), approach)
	if said == "tell":
		var was_known := sim.knowledge.knows_condition(hidden)
		Conditions.reveal(hidden, sim.knowledge)
		if not was_known:
			sim._write_found(adventurer, hidden, "hall", "", false, true)
	var out := _one(_line("answer", "dodge.condition" if said == "dodge" else "keeping", approach, _self_facts(), {}, {}))
	if said == "lie":
		as_lie(out[0], approach)
	var memory := opener_memory(adventurer, sim.calendar.day, sim.tuning, sim.knowledge.told_by(adventurer.id))
	if not memory.is_empty():
		out.append(_memory_line("opener", "", approach, memory))
	return out


## Something about themselves: an open fact they have not told, then the
## first guarded one, then a secret, each by Honesty. Holding back a guarded
## fact is a decline; holding back a secret says nothing of it, as if there
## were none to keep. A lie says there is nothing to tell. Then what they
## have told before, or that there is nothing to tell.
func _yourself(approach: String) -> Array[Dictionary]:
	var guarded: Dictionary = {}
	var secret: Dictionary = {}
	var told: Array[Dictionary] = []
	for fact: Dictionary in adventurer.facts:
		var privacy := str(fact.get("privacy", ""))
		if adventurer.told_facts.has(str(fact["id"])):
			told.append(fact)
		elif privacy == "open":
			return _one(_tell_fact(fact))
		elif privacy == "guarded" and guarded.is_empty():
			guarded = fact
		elif privacy == "secret" and secret.is_empty():
			secret = fact
	if not guarded.is_empty() or not secret.is_empty():
		var fact := guarded if not guarded.is_empty() else secret
		var privacy := str(fact.get("privacy", ""))
		var facts := _self_facts()
		facts["fact_kind"] = str(fact.get("kind", ""))
		match honesty(Honesty.matter("backstory", privacy, sim.tuning), approach):
			"tell":
				var said := _tell_fact(fact)
				sim.confide(adventurer, fact)
				return _one(said)
			"dodge":
				return _one(_line("answer", "dodge.backstory", approach, facts, {}, {}))
			"lie":
				return _one(as_lie(_line("answer", "yourself.nothing", approach, _self_facts(), {}, {}), approach))
		if privacy == "guarded":
			return _one(_line("decline", "yourself", approach, facts, {}, {}))
	# With long gaps, what they have told already is nothing new (SpentLines).
	if not told.is_empty() and not SpentLines.on(sim.tuning):
		var fact := told[conversation.rng.randi_range(0, told.size() - 1)]
		var facts := _self_facts()
		facts["told_before"] = true
		facts["fact_kind"] = str(fact.get("kind", ""))
		var places: Array = fact.get("places", [])
		return _one(_line("answer", "yourself.reminder", approach, facts,
			{"fact": str(fact.get("brief", "")), "place": str(places[0]) if not places.is_empty() else ""},
			{"facts": [str(fact["id"])]}))
	return _one(_line("answer", "yourself.nothing", approach, _self_facts(), {}, {}))


## They tell a backstory fact in their own words, a version the clerk has
## not heard within talk.repeat_days if there is one.
func _tell_fact(fact: Dictionary) -> Dictionary:
	var tells: Array = fact["tell"]
	var day := sim.calendar.day
	var spent := SpentLines.terms(sim.tuning, adventurer)
	var fresh: Array[int] = []
	for i: int in range(tells.size()):
		var key := "%s#%d" % [fact["id"], i]
		if SpentLines.is_fresh(key, int(adventurer.heard_lines.get(key, -100000)), day,
				sim.tuning.get_int("talk.repeat_days"), spent, true):
			fresh.append(i)
	# Spent for long, a telling never heard beats one come back.
	var unheard := fresh.filter(func(i: int) -> bool: return not adventurer.heard_lines.has("%s#%d" % [fact["id"], i]))
	if not spent.is_empty() and not unheard.is_empty():
		fresh.assign(unheard)
	var variant := fresh[conversation.rng.randi_range(0, fresh.size() - 1)] if not fresh.is_empty() else 0
	SpentLines.note(sim.tuning, adventurer, "%s#%d" % [fact["id"], variant], day)
	sim.line_log.append({"day": day, "speaker": adventurer.id, "kind": "answer", "topic": "yourself",
		"line": str(fact["id"]), "variant": variant, "source": "fact"})
	if not adventurer.told_facts.has(str(fact["id"])):
		adventurer.told_facts.append(str(fact["id"]))
	# Whom it names that the game holds, adventurer or townsperson, for the
	# clerk's knowledge; anyone named in words is not kept.
	var people: Array = []
	for person: Variant in fact.get("people", []):
		if People.find(sim, str(person)) != null:
			people.append(str(person))
	sim.trace_line(conversation.key, {"query": {"kind": "fact", "speaker": adventurer.id}, "candidates": [],
		"winner": fact["id"], "note": "a backstory fact, told in their words"}, {})
	return {"speaker": "adventurer", "text": str(tells[variant]), "line_id": str(fact["id"]), "aside": "",
		"refs": {"facts": [str(fact["id"])], "people": people}}


func _work(approach: String) -> Array[Dictionary]:
	if bool(sim.tuning.value("dialog.one_answer")):
		return _one(_work_answer(_aspect if not _aspect.is_empty() else "seek", approach))
	var out: Array[Dictionary] = []
	var facts := _self_facts()
	if not adventurer.seeks.is_empty():
		facts["tags"] = adventurer.seeks.duplicate()
		out.append(_line("answer", "work.seek", approach, facts, {"tag": _tag_words(adventurer.seeks[0])}, {}))
	else:
		out.append(_line("answer", "work.open", approach, facts, {}, {}))
	if not adventurer.dreads.is_empty() and adventurer.trust >= sim.tuning.get_int("talk.dread_trust_at"):
		var dread_facts := _self_facts()
		dread_facts["tags"] = adventurer.dreads.duplicate()
		out.append(_line("answer", "work.dread", approach, dread_facts, {"tag": _tag_words(adventurer.dreads[0])}, {}))
	elif not adventurer.avoids.is_empty():
		var avoid_facts := _self_facts()
		avoid_facts["tags"] = adventurer.avoids.duplicate()
		out.append(_line("answer", "work.avoid", approach, avoid_facts, {"tag": _tag_words(adventurer.avoids[0])}, {}))
	# Whom they would go out with: the one they like best on the roster.
	var dearest := sim.dearest_of(adventurer)
	if dearest != null:
		var with_facts := _self_facts()
		with_facts["person"] = dearest.id
		with_facts["feeling"] = sim.feeling_toward(adventurer, dearest)
		out.append(_line("answer", "work.with", approach, with_facts, {"person": short_name(dearest.name)}, {"people": [dearest.id]}))
	# And whom they would rather not: a grudge, a feud, or someone they
	# distrust, said only to a clerk they trust enough.
	if adventurer.trust >= sim.tuning.get_int("talk.dread_trust_at"):
		var shunned := sim.shunned_by(adventurer)
		if shunned != null:
			var not_facts := _self_facts()
			not_facts["person"] = shunned.id
			not_facts["feeling"] = sim.feeling_toward(adventurer, shunned)
			out.append(_line("answer", "work.not_with", approach, not_facts, {"person": short_name(shunned.name)},
				{"people": [shunned.id], "falling_out": [shunned.id]}))
	return out


## One line for a work question, answering it as asked (dialog.one_answer;
## dialog direction 3.3): what they want to be put down for ("seek"), or what
## to keep them off ("avoid"): a dread, to a clerk they trust enough, else
## something they avoid, else that there is nothing.
func _work_answer(aspect: String, approach: String) -> Dictionary:
	var facts := _self_facts()
	_piece = "avoid" if aspect == "avoid" else "seek"
	if aspect == "avoid":
		if not adventurer.dreads.is_empty() and adventurer.trust >= sim.tuning.get_int("talk.dread_trust_at"):
			facts["tags"] = adventurer.dreads.duplicate()
			return _line("answer", "work.dread", approach, facts, {"tag": _tag_words(adventurer.dreads[0])}, {})
		if not adventurer.avoids.is_empty():
			facts["tags"] = adventurer.avoids.duplicate()
			return _line("answer", "work.avoid", approach, facts, {"tag": _tag_words(adventurer.avoids[0])}, {})
		return _line("answer", "work.none", approach, facts, {}, {})
	if not adventurer.seeks.is_empty():
		facts["tags"] = adventurer.seeks.duplicate()
		return _line("answer", "work.seek", approach, facts, {"tag": _tag_words(adventurer.seeks[0])}, {})
	return _line("answer", "work.open", approach, facts, {}, {})


## The clerk makes them a promise. The simulation writes it; they say what
## they make of it.
func _promise(kind: String, arg: String, approach: String) -> Array[Dictionary]:
	var made := sim.make_promise(adventurer, kind, arg)
	if made.is_empty():
		var none: Array[Dictionary] = []
		return none
	var other := sim.find_adventurer(str(made["person"]))
	var facts := _self_facts()
	facts["promise_kind"] = kind
	if other != null:
		facts["person"] = other.id
		facts["feeling"] = sim.feeling_toward(adventurer, other)
	var values := {"until": str(made["until"]), "tag": sim.data.tag_label(str(made["tag"])).to_lower() if sim.data.tags.has(str(made["tag"])) else ""}
	if other != null:
		values["person"] = short_name(other.name)
	var refs := {"events": [int(made["event"])]}
	if other != null:
		refs["people"] = [other.id]
	return _one(_line("answer", "promise", approach, facts, values, refs))


## The clerk advises them how to spend their free time (Advice), and they
## say whether they mean to take it: heeded when it moves them at all.
func _advice(activity: String, against: bool, approach: String) -> Array[Dictionary]:
	if Advice.give(sim, adventurer, activity, against, approach).is_empty():
		var none: Array[Dictionary] = []
		return none
	var facts := _self_facts()
	facts["against"] = against
	facts["heeded"] = Advice.factor(sim, adventurer) > 1.0
	return _one(_line("answer", "advice", approach, facts, {"activity": str(Activities.def(data, activity)["name"])}, {}))


## The clerk asks them to make it up with someone. The simulation rolls it,
## with the chat's own generator, and they say how it went.
func _patch(other_id: String, approach: String) -> Array[Dictionary]:
	var other := sim.find_adventurer(other_id)
	if other == null:
		var none: Array[Dictionary] = []
		return none
	var result := sim.mediate(adventurer, other, approach, conversation.rng.randi_range(1, 100))
	var facts := _self_facts()
	facts["person"] = other_id
	facts["feeling"] = sim.feeling_toward(adventurer, other)
	facts["worked"] = bool(result["worked"])
	return _one(_line("answer", "mediate", approach, facts, {"person": short_name(other.name)}, {"people": [other_id]}))


func _quest(quest_id: String, approach: String) -> Array[Dictionary]:
	var back := _latest_memory(func(event: Dictionary) -> bool: return event["quest"] == quest_id and event["type"] == "quest_returned")
	if back.is_empty():
		back = _latest_memory(func(event: Dictionary) -> bool: return event["quest"] == quest_id)
	if back.is_empty():
		var facts := _self_facts()
		facts.merge({"faded": true, "strength": 0}, true)
		# With the hazy rule, no memory at all is not a hazy one unless the
		# job is long past: they say it went neither way.
		if _hazy_rule() and not _long_past(_sent_day(quest_id), approach):
			facts.merge({"faded": false, "valence": 0}, true)
		return _one(_line("answer", "quest", approach, facts, {"quest": sim.quest_title(quest_id)}, {}))
	var back_event := sim.events.find(int(back["event"]))
	var incidents: Array[Dictionary] = []
	var types: Array = []
	for memory: Dictionary in adventurer.memories:
		if Gossip.is_heard(memory):
			continue
		var event := sim.events.find(int(memory["event"]))
		if event["quest"] == quest_id and int(event["day"]) == int(back_event["day"]) and EventLog.INCIDENTS.has(str(event["type"])):
			incidents.append(memory)
			types.append(str(event["type"]))
	var info := _memory_info(back)
	(info["facts"] as Dictionary)["incidents"] = types
	# "It's gone hazy" only for a job long past, and never to a pressing
	# question (dialog.hazy_rule): a faded memory of a recent job is answered
	# by how it felt.
	if _hazy_rule() and bool(info["facts"]["faded"]) and not _long_past(int(back_event["day"]), approach):
		info["facts"]["faded"] = false
		info["facts"]["valence"] = int(back["valence"])
	var out := _one(_line("answer", "quest", approach, info["facts"], info["values"], info["refs"]))
	_piece = "quest"
	# With follow-ups (Leads), the incident behind it waits for "Go on.".
	if not Leads.follow_ups_on(sim.tuning):
		var strongest := _strongest_incident(incidents)
		if not strongest.is_empty():
			out.append(_memory_line("answer", "quest.incident", approach, strongest))
	return out


## The strongest of these incidents they have not told the clerk and still
## hold clearly, or {}.
func _strongest_incident(incidents: Array[Dictionary]) -> Dictionary:
	var strongest: Dictionary = {}
	for memory: Dictionary in incidents:
		if sim.knowledge.told_by(adventurer.id).has(int(memory["event"])) or Memory.is_faded(memory, sim.calendar.day, sim.tuning):
			continue
		if strongest.is_empty() or Memory.effective(memory, sim.calendar.day) > Memory.effective(strongest, sim.calendar.day):
			strongest = memory
	return strongest


## "Go on." after a job (Leads): the incident behind it that sits strongest
## with them, from the day they came back, or {}.
func _quest_incident(quest_id: String, approach: String) -> Dictionary:
	var back := _latest_memory(func(event: Dictionary) -> bool: return event["quest"] == quest_id and event["type"] == "quest_returned")
	if back.is_empty():
		back = _latest_memory(func(event: Dictionary) -> bool: return event["quest"] == quest_id)
	if back.is_empty():
		return {}
	var day := int(sim.events.find(int(back["event"]))["day"])
	var incidents: Array[Dictionary] = []
	for memory: Dictionary in adventurer.memories:
		if Gossip.is_heard(memory):
			continue
		var event := sim.events.find(int(memory["event"]))
		if event["quest"] == quest_id and int(event["day"]) == day and EventLog.INCIDENTS.has(str(event["type"])):
			incidents.append(memory)
	var strongest := _strongest_incident(incidents)
	return {} if strongest.is_empty() else _memory_line("answer", "quest.incident", approach, strongest)


## "Go on." after a person (Leads): something they lived through with them
## that still sits with them, or heard of them, but never a romance they
## keep from the clerk; {} if nothing.
func _shared_line(person_id: String, approach: String) -> Dictionary:
	var shared := _shared_memory(person_id, _keeping_it(person_id))
	if shared.is_empty():
		return {}
	if Gossip.is_heard(shared):
		return _rumour_line(shared, approach)
	var info := _memory_info(shared, person_id)
	return _line("answer", "person.shared", approach, info["facts"], info["values"], info["refs"])


## Whether they are keeping a romance with this person from the clerk.
func _keeping_it(person_id: String) -> bool:
	var romance := str(sim.relations.pair_of(adventurer.id, person_id).get("romance", ""))
	return not romance.is_empty() and bool(sim.tuning.value("honesty.enabled")) \
		and not sim.knowledge.knows_couple(adventurer.id, person_id, sim.events)


func _hazy_rule() -> bool:
	return bool(sim.tuning.value("dialog.hazy_rule"))


## Whether a job of this day is long enough past to have gone hazy
## (dialog.hazy_after_days), asked anything but pressingly.
func _long_past(day: int, approach: String) -> bool:
	return approach != "pressing" and sim.calendar.day - day >= sim.tuning.get_int("dialog.hazy_after_days")


## The day the clerk sent them on this job, by what the clerk knows, or today.
func _sent_day(quest_id: String) -> int:
	for event: Dictionary in sim.events.with(adventurer.id, "sent_out"):
		if str(event["quest"]) == quest_id:
			return int(event["day"])
	return sim.calendar.day


func _person(person_id: String, approach: String) -> Array[Dictionary]:
	var other := sim.find_adventurer(person_id)
	if other == null:
		var none: Array[Dictionary] = []
		return none
	if bool(sim.tuning.value("dialog.one_answer")):
		return _one(_person_answer(other, _aspect if not _aspect.is_empty() else "feeling", approach))
	var facts := _self_facts()
	facts["person"] = person_id
	facts["feeling"] = sim.feeling_toward(adventurer, other)
	var out := _one(_line("answer", "person", approach, facts, {"person": short_name(other.name)}, {"people": [person_id]}))
	# What they are to each other, when they are anything. Talk of a romance is
	# for a clerk they trust; below that they deflect.
	var pair := sim.relations.pair_of(adventurer.id, person_id)
	var kind := str(pair.get("kind", "none"))
	var romance := str(pair.get("romance", ""))
	# With honesty on, a romance they keep from the clerk is kept out of what
	# they recall of the two of them, too.
	var keeping_it := false
	if kind != "none" or not romance.is_empty():
		var about := _self_facts()
		about["person"] = person_id
		about["feeling"] = facts["feeling"]
		about["kind"] = kind
		about["holds_grudge"] = kind == "grudge" and str(pair.get("who", "")) == adventurer.id
		about["feud"] = kind == "feud"
		about["mentor_of"] = kind == "mentor" and str(pair.get("who", "")) == adventurer.id
		about["pupil_of"] = kind == "mentor" and str(pair.get("who", "")) != adventurer.id
		about["kin"] = kind == "kin" or kind == "like_kin"
		var refs := {"people": [person_id]}
		# A romance is told by Honesty: held back, it is the guarded line;
		# denied, a lie kept as one (Honesty.keep_lie).
		var said := "tell" if romance.is_empty() \
			else honesty(Honesty.matter("relationship", "guarded", sim.tuning), approach)
		match said:
			"tell":
				if not romance.is_empty():
					about["romance"] = romance
					# Told, the romance is something the clerk knows (promise_offers reads it).
					refs["facts"] = ["romance:" + Chemistry.pair_key(adventurer.id, person_id)]
			"lie":
				about["romance_denied"] = true
			"hold_back":
				about["romance_guarded"] = true
		var relation := _line("answer", "dodge.relationship" if said == "dodge" else "person.relation", approach, about,
			{"person": short_name(other.name)}, refs)
		if said == "lie":
			as_lie(relation, approach)
			_deny_romance(person_id)
		out.append(relation)
		keeping_it = said != "tell" and bool(sim.tuning.value("honesty.enabled"))
	var shared := _shared_memory(person_id, keeping_it)
	if not shared.is_empty() and Gossip.is_heard(shared):
		out.append(_rumour_line(shared, approach))
	elif not shared.is_empty():
		var info := _memory_info(shared, person_id)
		out.append(_line("answer", "person.shared", approach, info["facts"], info["values"], info["refs"]))
	return out


## One line for "what do you make of them?" (dialog.one_answer; dialog
## direction 3.3), the most specific that fits the question as asked.
## Asked whether they would work with them ("work_with"): that they would
## not, to a clerk they trust enough, or that they would, the one they like
## best. Asked about trouble ("trouble"): a grudge, a feud or a rivalry, or
## that they would not work with them. Otherwise, and when neither holds:
## what the two of them are, if anything; else something they lived through
## together that still sits strongly with them; else how they feel. The
## other pieces wait for follow-ups (stage 3).
func _person_answer(other: Adventurer, aspect: String, approach: String) -> Dictionary:
	var feeling := sim.feeling_toward(adventurer, other)
	var trusted := adventurer.trust >= sim.tuning.get_int("talk.dread_trust_at")
	var shunned: Adventurer = sim.shunned_by(adventurer) if trusted else null
	var pair := sim.relations.pair_of(adventurer.id, other.id)
	var kind := str(pair.get("kind", "none"))
	if aspect == "work_with" or aspect == "trouble":
		if shunned == other:
			_piece = "not_with"
			return _line("answer", "work.not_with", approach, _with_facts(other, feeling), {"person": short_name(other.name)},
				{"people": [other.id], "falling_out": [other.id]})
		if aspect == "trouble" and ["grudge", "feud", "rivals"].has(kind):
			var trouble := _relation_line(other, feeling, approach)
			if not trouble.is_empty():
				_piece = "relation"
				return trouble
		if aspect == "work_with" and sim.dearest_of(adventurer) == other:
			_piece = "with"
			return _line("answer", "work.with", approach, _with_facts(other, feeling), {"person": short_name(other.name)},
				{"people": [other.id]})
	if kind != "none" or not str(pair.get("romance", "")).is_empty():
		var relation := _relation_line(other, feeling, approach)
		if not relation.is_empty():
			_piece = "relation"
			return relation
	var shared := _shared_memory(other.id, false, false)
	if not shared.is_empty() and Memory.effective(shared, sim.calendar.day) >= sim.tuning.get_float("memory.volunteer_at"):
		var info := _memory_info(shared, other.id)
		var said := _line("answer", "person.shared", approach, info["facts"], info["values"], info["refs"])
		if not said.is_empty():
			_piece = "shared"
			return said
	_piece = "feeling"
	return _line("answer", "person", approach, _with_facts(other, feeling), {"person": short_name(other.name)},
		{"people": [other.id]})


func _with_facts(other: Adventurer, feeling: int) -> Dictionary:
	var facts := _self_facts()
	facts["person"] = other.id
	facts["feeling"] = feeling
	return facts


## What the two of them are to each other, by Honesty where it is a romance
## (told, held back, dodged or denied: a denial is a lie kept as one).
## {} when nothing fits.
func _relation_line(other: Adventurer, feeling: int, approach: String) -> Dictionary:
	var pair := sim.relations.pair_of(adventurer.id, other.id)
	var kind := str(pair.get("kind", "none"))
	var romance := str(pair.get("romance", ""))
	var about := _with_facts(other, feeling)
	about["kind"] = kind
	about["holds_grudge"] = kind == "grudge" and str(pair.get("who", "")) == adventurer.id
	about["feud"] = kind == "feud"
	about["mentor_of"] = kind == "mentor" and str(pair.get("who", "")) == adventurer.id
	about["pupil_of"] = kind == "mentor" and str(pair.get("who", "")) != adventurer.id
	about["kin"] = kind == "kin" or kind == "like_kin"
	var refs := {"people": [other.id]}
	var said := "tell" if romance.is_empty() \
		else honesty(Honesty.matter("relationship", "guarded", sim.tuning), approach)
	match said:
		"tell":
			if not romance.is_empty():
				about["romance"] = romance
				refs["facts"] = ["romance:" + Chemistry.pair_key(adventurer.id, other.id)]
		"lie":
			about["romance_denied"] = true
		"hold_back":
			about["romance_guarded"] = true
	var relation := _line("answer", "dodge.relationship" if said == "dodge" else "person.relation", approach, about,
		{"person": short_name(other.name)}, refs)
	if said == "lie":
		as_lie(relation, approach)
		_deny_romance(other.id)
	return relation


## Their strongest unfaded memory of something with this person in it, not
## a sighting on the road; with keeping_it, not their romance either; with
## heard false, only what they were in or saw. {} if none.
func _shared_memory(person_id: String, keeping_it: bool, heard: bool = true) -> Dictionary:
	var shared: Dictionary = {}
	for memory: Dictionary in adventurer.memories:
		if not heard and Gossip.is_heard(memory):
			continue
		var event := Gossip.event_of(sim, int(memory["event"]))
		var people: Dictionary = event["people"]
		# What they saw on the road together is the roads' news, not theirs.
		if not people.has(person_id) or Memory.is_faded(memory, sim.calendar.day, sim.tuning) \
				or keeping_it and ROMANCE_EVENTS.has(str(event["type"])) or str(event["type"]) == MapNotes.SIGHTING:
			continue
		if shared.is_empty() or Memory.effective(memory, sim.calendar.day) > Memory.effective(shared, sim.calendar.day):
			shared = memory
	return shared


## The worst condition they know they have and are keeping from the guild,
## or {}.
func _hidden_condition() -> Dictionary:
	var worst: Dictionary = {}
	for cond: Dictionary in adventurer.conditions:
		if bool(cond["hidden"]) and bool(cond["aware"]) and (worst.is_empty() or int(cond["severity"]) > int(worst["severity"])):
			worst = cond
	return worst


## Keeps their denial of a romance with this person (Honesty.keep_lie), as
## standing for its newest event; a romance with no event (one they arrived
## with) leaves nothing to deny but the words.
func _deny_romance(person_id: String) -> void:
	var true_event: Dictionary = {}
	for event: Dictionary in sim.events.with(adventurer.id):
		if ROMANCE_EVENTS.has(str(event["type"])) and (event["people"] as Dictionary).has(person_id):
			true_event = event
	if not true_event.is_empty():
		Honesty.keep_lie(sim.beliefs, adventurer.id, EventLog.CLERK, true_event, {}, sim.calendar.day,
			Honesty.matter("relationship", "guarded", sim.tuning))


## Their answer about a matter (Honesty.answer), by how short of patience
## they were when asked.
func honesty(the_matter: Dictionary, approach: String) -> String:
	return Honesty.answer(sim, adventurer, the_matter, approach, _short_when_asked)


## A line said as a lie: "lie" in the transcript's hidden part, and the mark
## the clerk's rank allows (Honesty.mark_for). An aside mark says a shifty
## aside after the line, in place of any other. Returns the line.
func as_lie(line: Dictionary, approach: String) -> Dictionary:
	if line.is_empty():
		return line
	line["lie"] = true
	var mark := Honesty.mark_for(sim, adventurer)
	if not mark.is_empty():
		line["mark"] = mark
	if mark == "aside":
		line["aside"] = str(_line("shifty", "", approach, _self_facts(), {}, {}).get("text", ""))
	return line


## Their newest memory of an event that passes the test, or {}: of one they
## were in or saw, never news they were told of.
func _latest_memory(test: Callable) -> Dictionary:
	for i: int in range(adventurer.memories.size() - 1, -1, -1):
		var memory: Dictionary = adventurer.memories[i]
		if not Gossip.is_heard(memory) and test.call(sim.events.find(int(memory["event"]))):
			return memory
	return {}


func _memory_line(kind: String, topic: String, approach: String, memory: Dictionary) -> Dictionary:
	if Gossip.is_heard(memory):
		return _rumour_line(memory, approach)
	var info := _memory_info(memory)
	return _line(kind, topic, approach, info["facts"], info["values"], info["refs"])


## The clerk tells them news, or something the clerk made up (Gossip.told_by_clerk),
## and they say what they make of it: new to them, already known, something
## they were at, or something they know is not so, and the clerk caught out.
## Someone who already knows it is told nothing new.
func _pass(event_id: int, approach: String) -> Array[Dictionary]:
	var event := Gossip.event_of(sim, event_id)
	var topic := "pass.new"
	if not Beliefs.is_unreal(event_id) and (event["people"] as Dictionary).has(adventurer.id):
		topic = "pass.there"
	elif sim.beliefs.knows(adventurer.id, event_id):
		topic = "pass.knew"
	var facts := {}
	if topic != "pass.knew":
		var memories := adventurer.memories.size()
		if Gossip.told_by_clerk(sim, adventurer, event, conversation.rng) > 0:
			topic = "pass.false"
		elif adventurer.memories.size() > memories:
			facts["valence"] = int(adventurer.memories[memories]["valence"])
	return _one(gossip_line(topic, approach, event_id, facts))


## Their answer when a lie of theirs is put to them (Contradictions): owned
## up to or held to, about the job or the person it was about.
func contradiction_line(topic: String, approach: String, values: Dictionary, refs: Dictionary) -> Dictionary:
	return _line("answer", topic, approach, _self_facts(), values, refs)


## Their answer about some news (pass.*, quash.*): a line from the bank,
## knowing whom the news is about, and saying nothing the clerk learns from.
func gossip_line(topic: String, approach: String, event_id: int, extra: Dictionary) -> Dictionary:
	var event := Gossip.event_of(sim, event_id)
	var facts := _self_facts()
	facts.merge(extra, true)
	facts["event_type"] = str(event["type"])
	var values := {"quest": sim.quest_title(str(event["quest"]))}
	var about := sim.find_adventurer(Gossip.about_of(event))
	if about != null and about != adventurer:
		facts["person"] = about.id
		facts["feeling"] = sim.feeling_toward(adventurer, about)
		values["person"] = short_name(about.name)
	return _line("answer", topic, approach, facts, values, {})


## They tell the clerk a rumour they remember, as they believe it and naming
## whom they had it from: never in a line written for someone who was there.
## The clerk now holds it as from them (Gossip.clerk_believes); what they
## said reaches the clerk's knowledge as a rumour (ClerkKnowledge.add_heard).
func _rumour_line(memory: Dictionary, approach: String) -> Dictionary:
	var event := Gossip.event_of(sim, int(memory["event"]))
	var heard := Gossip.is_heard(memory)
	var row := sim.beliefs.latest(adventurer.id, int(event["id"])) if heard else {}
	var said := RumourWords.info(sim, adventurer, Gossip.believed(sim, adventurer.id, event), int(memory["valence"]),
		str(row.get("from", "")), not heard, str(memory["part"]))
	var facts := _self_facts()
	facts.merge(said["facts"], true)
	var line := _line("rumour", "", approach, facts, said["values"], said["refs"])
	if not line.is_empty():
		# Something they were at, in their version (Misremember), unmarked.
		Gossip.clerk_believes(sim, adventurer.id, event,
			row.get("changes", {}) if heard else Misremember.changes(sim, adventurer, event))
	return line


## What a line about this memory may ask about, the words to fill it with,
## and what it refers to. about_id names who the line is about, if the
## event has someone else in it. Never for a heard memory: see _rumour_line.
func _memory_info(memory: Dictionary, about_id: String = "") -> Dictionary:
	var event := sim.events.find(int(memory["event"]))
	# Something they were at, as they now remember it (Misremember).
	if not Gossip.is_heard(memory):
		event = Misremember.version(sim, adventurer, event)
	var event_facts: Dictionary = event["facts"]
	var day := sim.calendar.day
	var facts := _self_facts()
	facts.merge({
		"event_type": str(event["type"]),
		"role": str(memory["part"]),
		"valence": int(memory["valence"]),
		"strength": Memory.effective(memory, day),
		"faded": Memory.is_faded(memory, day, sim.tuning),
		"days_since": day - int(event["day"]),
	}, true)
	# A faded memory is answered as a faded one: how it felt no longer
	# counts when choosing a line, so lines for faded memories fit it.
	if bool(facts["faded"]):
		facts.erase("valence")
	if event_facts.has("tier"):
		facts["tier"] = str(event_facts["tier"])
	if event_facts.has("where"):
		facts["where"] = str(event_facts["where"])
	elif not str(event["quest"]).is_empty():
		facts["where"] = "quest"
	var tags: Array = (event_facts.get("tags", []) as Array).duplicate()
	if not EventLog.SEEN_PARTS.has(str(memory["part"])):
		tags.append_array(event_facts.get("hidden", []))
	if event_facts.has("tag"):
		tags.append(str(event_facts["tag"]))
	facts["tags"] = tags
	if not str(event_facts.get("posted_rank", "")).is_empty():
		facts["clerk_posted_below_true"] = data.rank_value(str(event_facts["posted_rank"])) < data.rank_value(str(event_facts["true_rank"]))
	var people: Array = []
	var subject := about_id
	if subject.is_empty():
		var subjects := EventLog.subjects_for(event, adventurer.id)
		subject = subjects[0] if not subjects.is_empty() else ""
	var values := {
		"quest": sim.quest_title(str(event["quest"])) if not str(event["quest"]).is_empty() else "",
		"tier": str(event_facts.get("tier_name", "")).to_lower(),
		"outcome": EventLog.tier_words(str(event["type"]), str(event_facts.get("tier", ""))),
		"days_ago": days_ago_words(day - int(event["day"])),
		"share": str(event_facts.get("share", "")) if int(event_facts.get("share", 0)) > 0 else "",
		"condition": str(event_facts.get("condition", "")).to_lower(),
		"tag": _tag_words(str(event_facts["tag"])) if event_facts.has("tag") else "",
		"item": str(event_facts.get("item", "")),
		"title": str(event_facts.get("title", "")),
	}
	# Something done in town (Downtime): where, and for a new taste, what.
	if not data.place_def(str(event_facts.get("where", ""))).is_empty():
		values["place"] = _place_words(str(event_facts["where"]))
	if event_facts.has("taste"):
		values["fact"] = str(Activities.def(data, str(event_facts["taste"])).get("name", event_facts["taste"]))
	# Advice that turned out one way or the other (Advice): on what, and
	# whether it was to do less of it.
	if event_facts.has("activity"):
		values["activity"] = str(Activities.def(data, str(event_facts["activity"])).get("name", event_facts["activity"]))
		facts["against"] = bool(event_facts.get("against", false))
	var other: Person = sim.find_adventurer(subject) if not subject.is_empty() else null
	if other == null and sim.town.has(subject):
		other = sim.town[subject]
	if other != null:
		facts["person"] = subject
		facts["feeling"] = sim.feeling_toward(adventurer, other)
		# A townsperson with a title is named whole: "Constable Ferris".
		var titled := other is Townsperson and Townsfolk.first_name(other.name) != other.name.get_slice(" ", 0)
		values["person"] = other.name if titled else short_name(other.name)
		people.append(subject)
	return {"facts": facts, "values": values, "refs": {"events": [int(event["id"])], "people": people}}


## A place's name as it reads inside a line: "the Barley Mow", "Anvil Row".
func _place_words(place_id: String) -> String:
	var name := str(data.place_def(place_id).get("name", place_id))
	return "the" + name.substr(3) if name.begins_with("The ") else name


## What they let show about themselves: their condition, their spirits as
## they let them show, their bond with the clerk, their patience left, and,
## with gossip on, how they hold the clerk (Reputation.band).
func _self_facts() -> Dictionary:
	var band := Reactions.morale_band(adventurer.morale, sim.tuning)
	if adventurer.masks_morale and band == "low":
		band = "high"
	var facts := {
		"condition": adventurer.known_condition_name(sim.knowledge).to_lower().replace(" ", "_"),
		"morale_band": band,
		"trust": adventurer.trust,
		"liking": adventurer.liking,
		"patience_band": sim.patience_band(adventurer),
	}
	if bool(sim.tuning.value("gossip.enabled")):
		facts["clerk_view"] = Reputation.band(sim, adventurer)
	# Their voice type for every line of the chat, so the shared answers have
	# wordings by voice type as well as the default (dialog D8). The cast
	# speak none (Stances.voice_type), so they are not heard in them.
	if bool(sim.tuning.value("dialog.voiced_answers")):
		facts["voice"] = Stances.voice_type(sim, adventurer)
	return facts


## Chooses a line from the bank, fills it, and records that the clerk heard it.
## A line that can be left out (a mood aside) passes may_repeat false: when
## every one that fits was heard this week, nothing is said rather than a repeat.
func _line(kind: String, topic: String, approach: String, facts: Dictionary, values: Dictionary, refs: Dictionary,
		need_condition: bool = false, may_repeat: bool = true) -> Dictionary:
	var query := {"speaker": adventurer.id, "kind": kind, "topic": topic, "approach": approach, "facts": facts,
		"need_condition": need_condition}
	query.merge(Turns.for_query(sim, adventurer))
	var day := sim.calendar.day
	var spent := SpentLines.terms(sim.tuning, adventurer)
	var picked := sim.line_bank.choose(query, LineBank.voice_lines_of(adventurer), adventurer.heard_lines, day,
		sim.tuning.get_int("talk.repeat_days"), conversation.rng, spent)
	var filled := values.duplicate()
	filled["name"] = short_name(adventurer.name)
	sim.trace_line(conversation.key, picked.get("trace", {}), filled)
	if not picked.has("line"):
		return {}
	var forced := str((picked.get("trace", {}) as Dictionary).get("note", "")).begins_with("every line heard")
	if not may_repeat and forced:
		return {}
	var line: Dictionary = picked["line"]
	# Their own lines on it all spent, they say something plain (SpentLines).
	if forced and not spent.is_empty() and kind == "answer" and not _plain_kind.is_empty() and SpentLines.long_gap(line):
		var subject := _plain_subject
		var plain_kind := _plain_kind
		_plain_kind = ""
		_dry = true
		return _plain(plain_kind, subject, approach)
	if SpentLines.NOTHING_TOPICS.has(topic) and kind == "answer":
		_dry = true
	SpentLines.note(sim.tuning, adventurer, "%s#%d" % [line["id"], int(picked["variant"])], day)
	sim.line_log.append({"day": day, "speaker": adventurer.id, "kind": kind, "topic": topic, "line": str(line["id"]),
		"variant": int(picked["variant"]), "source": str(line["source"]),
		"forced": str((picked.get("trace", {}) as Dictionary).get("note", "")).begins_with("every line heard")})
	return {
		"speaker": "adventurer",
		"text": LineBank.fill(str(picked["text"]), filled),
		"line_id": str(line["id"]),
		"aside": LineBank.fill(str(line["aside"]), filled) if not str(line["aside"]).is_empty() else "",
		"refs": refs.duplicate(true),
	}


static func _one(line: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = [line]
	return out


func _tag_words(tag: String) -> String:
	return data.tag_label(tag).to_lower()


## A span of days in words: "today", "yesterday", "last week", and so on.
static func days_ago_words(days: int) -> String:
	if days <= 0:
		return "today"
	if days == 1:
		return "yesterday"
	if days < 7:
		return "a few days ago"
	if days < 14:
		return "last week"
	if days < 28:
		return "a few weeks ago"
	if days < 56:
		return "last month"
	return "a long while back"


# --- Business: the kit and the courier ---------------------------------------------


## True if they send their pay toward something at home, have earned some,
## and the guild has not carried it for them this month.
func pred_can_carry_pay(arg: Variant) -> bool:
	var can := not adventurer.fund_def().is_empty() and adventurer.earned > 0 and adventurer.courier_month != sim.calendar.month()
	return can == bool(arg)


## True if they carry something that could be seen to: an item with a fix,
## not yet fixed.
func pred_has_kit_to_fix(arg: Variant) -> bool:
	return (not _kit_to_fix().is_empty()) == bool(arg)


func pred_kit_fixed(arg: Variant) -> bool:
	return _kit_fixed == bool(arg)


## The guild will carry their pay home this month. The Simulation charges the
## desk for the courier once the choice has been said.
func eff_carry_pay(_arg: Variant) -> void:
	adventurer.courier_month = sim.calendar.month()
	adventurer.courier_pending = true


## Offers to see to their flawed kit. They agree if its fix's "willing" rule
## holds: loyalty_at_least, or having completed a quest with or_quested_with.
## The Simulation charges the desk for any cost once the choice has been said.
func eff_see_to_kit(_arg: Variant) -> void:
	var item := _kit_to_fix()
	_kit_item = item
	_kit_fixed = false
	if item.is_empty():
		return
	var fix: Dictionary = item["fix"]
	if not willing(adventurer, fix.get("willing", {}), sim.quested_with(adventurer.id)):
		return
	item["fixed"] = true
	adventurer.kit_cost_pending += int(fix.get("cost", 0))
	adventurer.kit_seen_to_pending = str(fix.get("called", item.get("item", "")))
	_kit_fixed = true


## Whether someone agrees to a fix: always, if the rule is empty; otherwise if
## their loyalty is high enough, or they have quested with the one it names.
static func willing(who: Adventurer, rule: Dictionary, partners: Array) -> bool:
	if rule.is_empty() or who.flags.has("kit_willing"):
		return true
	if rule.has("loyalty_at_least") and who.loyalty >= int(rule["loyalty_at_least"]):
		return true
	if rule.has("or_quested_with") and partners.has(str(rule["or_quested_with"])):
		return true
	return false


## Their first item with a fix not yet made, or {}.
func _kit_to_fix() -> Dictionary:
	for item: Dictionary in adventurer.kit:
		if item.get("fix") is Dictionary and not item.get("fixed", false):
			return item
	return {}


func lookup_name() -> String:
	return adventurer.name


## How the clerk refers to the item: its fix's "called", or its name.
func lookup_kit_item() -> String:
	var item := _kit_to_fix()
	if item.is_empty():
		return ""
	return str((item["fix"] as Dictionary).get("called", item.get("item", "")))


## What the clerk says to offer it: its fix's offer, which names the fix
## ("The guild will pay for proper lessons with that rapier").
func lookup_kit_offer() -> String:
	var item := _kit_to_fix()
	if item.is_empty():
		return ""
	return str(((item["fix"] as Dictionary).get("offer", {}) as Dictionary).get("text", ""))


func lookup_kit_accept() -> Array:
	return _fix_lines("accept")


func lookup_kit_refuse() -> Array:
	return _fix_lines("refuse")


## Lines from the fix of the item just talked about, or the one still waiting.
func _fix_lines(key: String) -> Array:
	var item := _kit_item if not _kit_item.is_empty() else _kit_to_fix()
	if item.is_empty():
		return []
	return (item["fix"] as Dictionary).get(key, [])
