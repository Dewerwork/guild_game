class_name Minds
extends RefCounted
## "Something on their mind" (dispatch puzzle K9; docs/design/dispatch-puzzle-
## build-brief.md section 14, redesign section 13). With dialog.minds, it
## fires only from an event: something they know of and have learned since
## the clerk last talked with them, of a kind in data/minds/kinds.json. At
## most one a day across the hall, the one with the most at stake; the rest
## wait minds.wait_days and are dropped after. It is played as a short scene
## at the desk (the story dialog, data/dialog/story.json): three or four
## exchanges, then a choice, and every choice leads somewhere:
## - a request: accepted, it is a promise the clerk makes (Promises);
##   refused, it is not; put off ("later"), it comes back once, the
##   wait's length later, without the choice to put it off again;
## - a confession: a skill they claimed above what they have, written on the
##   clerk's sheet at the level they own to (Skills, by "confession");
## - a lead: something they saw on the road the clerk has not heard of,
##   onto the clerk's map as hearsay from them (MapNotes), if the clerk
##   takes it down.
## D2's opener from memory (OnMind) is off with it: a chat in the hall opens
## with a greeting or a question for the clerk.
##
## The kinds, data/minds/kinds.json: {"kinds": [{"id", "name", "weight"
## (what is at stake: the higher fires first), "events": [event types],
## "parts": [the parts their memory may play, each one an event of the kind
## has, or heard_of], "about": "self" or "other" (the
## event is someone else's: the one it happened to, or the other side),
## "close_at" (with "other": how much they must like them), "facts": {fact:
## [values that fit]}, "outcomes": [request, confession, lead], "request":
## {"promise": a Promises kind, "arg": "other", "tag" or ""}, "lead":
## {"skip_words": [a road's words not worth bringing up]}, "draft"}]}.
## The scenes, data/minds/<kind>.json: {"kind", "scenes": [{"id", "outcome",
## "who" (a cast id: theirs alone, chosen before any other), "lines": [{
## "speaker": "self", "clerk" or "narrator", "text"}], "choices": [{"answer",
## "text", "reply": [lines], "effects"}], "draft"}]}. A line or a choice may
## carry {name}, {other}, {quest}, {tag}, and in a confession {skill}, in a
## lead {road} and {words}; a scene whose blanks cannot all be filled is
## not played.

const DIR := "res://data/minds"
const KINDS_FILE := "kinds.json"
const KIND_FIELDS: Array[String] = ["id", "name", "weight", "events", "parts", "outcomes"]
const KIND_OPTIONAL: Array[String] = ["about", "close_at", "facts", "request", "lead", "draft"]
const SCENE_FIELDS: Array[String] = ["id", "outcome", "lines", "choices"]
const SCENE_OPTIONAL: Array[String] = ["who", "draft"]
const ABOUT: Array[String] = ["self", "other"]
const ARGS: Array[String] = ["other", "tag", ""]
## Each outcome's answers, and whether the outcome lands with it.
const ANSWERS := {
	"request": {"accept": true, "refuse": false, "later": false},
	"confession": {"thank": true, "rebuke": true},
	"lead": {"note": true, "press": true, "dismiss": false},
}
## The answers a scene of each outcome must offer.
const NEEDED := {"request": ["accept", "refuse"], "confession": [], "lead": ["note"]}
const SPEAKERS: Array[String] = ["self", "clerk", "narrator"]
const REPLY_SPEAKERS: Array[String] = ["self", "narrator"]
## What a choice may do (Story's effects, without those that need someone
## else in the scene).
const EFFECTS: Array[String] = ["loyalty", "morale", "trust", "liking"]
## The blanks a scene may carry, and the outcome a blank needs ("" for any).
const BLANKS := {"name": "", "other": "", "quest": "", "tag": "", "skill": "confession", "road": "lead", "words": "lead"}
## A scene's lines: at least this many in all, and of theirs, before the
## choice; at most so many in all.
const MOST_LINES := 6
const LEAST_LINES := 3
const LEAST_OWN := 2
const LEAST_CHOICES := 2
const MOST_CHOICES := 3
## How a confession is written on the clerk's sheet (Skills.BY).
const CONFESSION := "confession"
## The beat id a scene is played under: this, then the scene's id.
const BEAT := "mind:"
## The view's mark on a story row that is a mind (the screen reads it as "mind").
const ROW := "mind"


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("dialog.minds"))


# --- Reading ------------------------------------------------------------------------


## data/minds/: {"kinds": [kind records], "scenes": {kind id: [scenes]}}.
static func read(dir_path: String = DIR) -> Dictionary:
	var out := {"kinds": [], "scenes": {}}
	var kinds_doc: Variant = GameData.read_json(dir_path.path_join(KINDS_FILE))
	if not kinds_doc is Dictionary:
		return out
	for kind: Variant in (kinds_doc as Dictionary).get("kinds", []):
		if not kind is Dictionary:
			continue
		(out["kinds"] as Array).append(kind)
		var id := str((kind as Dictionary).get("id", ""))
		var scenes_doc: Variant = GameData.read_json(dir_path.path_join(id + ".json"))
		out["scenes"][id] = (scenes_doc as Dictionary).get("scenes", []) if scenes_doc is Dictionary else []
	return out


static func kind_of(data: GameData, kind_id: String) -> Dictionary:
	for kind: Dictionary in data.minds.get("kinds", []):
		if str(kind.get("id", "")) == kind_id:
			return kind
	return {}


static func scenes_of(data: GameData, kind_id: String) -> Array:
	return (data.minds.get("scenes", {}) as Dictionary).get(kind_id, [])


# --- The clerk talks with them ----------------------------------------------------------


## The clerk has talked with them: what they knew of before now is no
## longer waiting to be said. Nothing with the switch off.
static func talked(sim: Simulation, adventurer: Adventurer) -> void:
	if on(sim.tuning):
		adventurer.mind_mark = sim.events.events.size()


# --- Candidates -------------------------------------------------------------------------


## What is on their mind today, from events: [{"kind", "event", "memory",
## "weight", "size", "strength", "later"}], each a memory they learned since
## the clerk last talked with them and within minds.wait_days, of a kind
## whose events, parts, facts and closeness fit, and a request they were
## told to bring back later, once its day has come. The weightiest first.
static func candidates(sim: Simulation, adventurer: Adventurer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var wait := sim.tuning.get_int("minds.wait_days")
	var today := sim.calendar.day
	var by_type := _kinds_by_type(sim.data)
	# Memories are kept in the order they were learned: newest last.
	for i: int in range(adventurer.memories.size() - 1, -1, -1):
		var memory: Dictionary = adventurer.memories[i]
		if today - int(memory.get("learned", 0)) > wait:
			break
		var event_id := int(memory["event"])
		if event_id <= adventurer.mind_mark:
			continue
		var event := sim.events.find(event_id)
		for kind: Dictionary in by_type.get(str(event.get("type", "")), []):
			if fits(sim, adventurer, kind, event, memory):
				out.append(_candidate(sim, kind, event, memory, false))
	var later := adventurer.mind_later
	if not later.is_empty() and today >= int(later["due"]) and today - int(later["due"]) <= wait:
		var kind := kind_of(sim.data, str(later["kind"]))
		var event := sim.events.find(int(later["event"]))
		var memory := _memory_of(adventurer, int(later["event"]))
		if not kind.is_empty() and not event.is_empty() and not memory.is_empty():
			out.append(_candidate(sim, kind, event, memory, true))
	out.sort_custom(_weightier)
	return out


## True if a kind fits this event as they know it.
static func fits(sim: Simulation, adventurer: Adventurer, kind: Dictionary, event: Dictionary, memory: Dictionary) -> bool:
	if not (kind.get("parts", []) as Array).has(str(memory.get("part", ""))):
		return false
	var facts: Dictionary = event.get("facts", {})
	var wanted: Dictionary = kind.get("facts", {})
	for fact: Variant in wanted:
		if not (wanted[fact] as Array).has(str(facts.get(str(fact), ""))):
			return false
	if str(kind.get("about", "self")) == "other":
		var other_id := other_in(event, adventurer.id)
		if other_id.is_empty():
			return false
		if kind.has("close_at") and sim._liking_for(adventurer, other_id) < int(kind["close_at"]):
			return false
	return true


## The other one in an event: the one it happened to (EventLog.MAIN_PART),
## or else the first other person in it. "" if none.
static func other_in(event: Dictionary, own_id: String) -> String:
	var people: Dictionary = event.get("people", {})
	var main := str(EventLog.MAIN_PART.get(str(event.get("type", "")), ""))
	var first := ""
	for person_id: Variant in people:
		if str(person_id) == own_id or str(person_id) == EventLog.CLERK:
			continue
		if str(people[person_id]) == main:
			return str(person_id)
		if first.is_empty():
			first = str(person_id)
	return first


static func _candidate(sim: Simulation, kind: Dictionary, event: Dictionary, memory: Dictionary, later: bool) -> Dictionary:
	return {"kind": str(kind["id"]), "event": int(event["id"]), "memory": memory, "weight": int(kind.get("weight", 0)),
		"size": int(event.get("size", 1)), "strength": Memory.effective(memory, sim.calendar.day), "later": later}


static func _weightier(a: Dictionary, b: Dictionary) -> bool:
	if int(a["weight"]) != int(b["weight"]):
		return int(a["weight"]) > int(b["weight"])
	if int(a["size"]) != int(b["size"]):
		return int(a["size"]) > int(b["size"])
	if not is_equal_approx(float(a["strength"]), float(b["strength"])):
		return float(a["strength"]) > float(b["strength"])
	return int(a["event"]) > int(b["event"])


static func _kinds_by_type(data: GameData) -> Dictionary:
	var out := {}
	for kind: Dictionary in data.minds.get("kinds", []):
		for type: Variant in kind.get("events", []):
			(out.get_or_add(str(type), []) as Array).append(kind)
	return out


static func _memory_of(adventurer: Adventurer, event_id: int) -> Dictionary:
	for i: int in range(adventurer.memories.size() - 1, -1, -1):
		if int(adventurer.memories[i]["event"]) == event_id:
			return adventurer.memories[i]
	return {}


# --- The one a day ----------------------------------------------------------------------


## Each morning, after the story beats: the one thing with the most at
## stake across the hall, if any, brings its person to the desk. Nothing
## with the switch off.
static func morning(sim: Simulation) -> void:
	if not on(sim.tuning):
		return
	var best := {}
	var best_who: Adventurer = null
	var best_scene := {}
	for adventurer: Adventurer in sim.adventurers:
		if not can_come(sim, adventurer):
			continue
		for candidate: Dictionary in candidates(sim, adventurer):
			if not best.is_empty() and not _weightier(candidate, best):
				break
			var scene := build(sim, adventurer, candidate)
			if not scene.is_empty():
				best = candidate
				best_who = adventurer
				best_scene = scene
				break
	if best_who != null:
		fire(sim, best_who, best_scene)


## True if they could come to the desk with something today: on the roster,
## in town and up, not out for the day, not already waiting at the desk, and
## not having brought the clerk their one thing today.
static func can_come(sim: Simulation, adventurer: Adventurer) -> bool:
	return adventurer.on_roster and adventurer.alive and adventurer.place == Adventurer.Place.IN_TOWN \
		and not adventurer.in_bed and not Downtime.is_out(adventurer) and not sim.stories.has(adventurer.id) \
		and not sim.requests.has(adventurer.id) and adventurer.mind_day != sim.calendar.day


## The scene for a candidate, filled in, or {} if none fits: their own
## hand-written one for its kind first, then the kind's others, picked with
## a generator of their own (it never moves the game's rolls). Only an
## outcome the kind allows and they can reach: a request needs its promise
## not yet made, a confession a skill claimed above what they have, a lead
## a sighting the clerk has not heard of.
static func build(sim: Simulation, adventurer: Adventurer, candidate: Dictionary) -> Dictionary:
	var kind := kind_of(sim.data, str(candidate["kind"]))
	var event := sim.events.find(int(candidate["event"]))
	var values := _values(sim, adventurer, kind, event)
	var own: Array = []
	var shared: Array = []
	for scene: Dictionary in scenes_of(sim.data, str(kind.get("id", ""))):
		if not (kind.get("outcomes", []) as Array).has(str(scene.get("outcome", ""))):
			continue
		var who := str(scene.get("who", ""))
		if not who.is_empty() and who != adventurer.id:
			continue
		var reach := _outcome(sim, adventurer, kind, event, str(scene["outcome"]))
		if reach.is_empty() or not _fills(scene, values.merged(reach)):
			continue
		(own if not who.is_empty() else shared).append([scene, reach])
	var pool := own if not own.is_empty() else shared
	if pool.is_empty():
		return {}
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|mind:%s:%d" % [sim.rng_seed, adventurer.id, int(event["id"])]).hash()
	var chosen: Array = pool[picker.randi_range(0, pool.size() - 1)]
	return _filled(sim, chosen[0], values.merged(chosen[1]), candidate, kind)


## What an outcome needs to happen, or {} if it cannot: for a request the
## promise's arg; for a confession the skill, its true level and its name;
## for a lead the sighting's event, road and words.
static func _outcome(sim: Simulation, adventurer: Adventurer, kind: Dictionary, event: Dictionary, outcome: String) -> Dictionary:
	match outcome:
		"request":
			var request: Dictionary = kind.get("request", {})
			var arg: Variant = _request_arg(sim, adventurer, event, str(request.get("arg", "")))
			if arg == null:
				return {}
			var promise := str(request.get("promise", ""))
			for open: Dictionary in adventurer.promises:
				if str(open["kind"]) == promise and (str(open["person"]) == str(arg) or str(open["tag"]) == str(arg)):
					return {}
			return {"promise": promise, "arg": str(arg)}
		"confession":
			var skill := over_claimed(sim, adventurer, event)
			if skill.is_empty():
				return {}
			return {"confessed": skill, "skill": str(Skills.def_of(sim.data, skill).get("name", skill)).to_lower()}
		"lead":
			var sighting := untold_sighting(sim, adventurer, str(event.get("quest", "")),
				(kind.get("lead", {}) as Dictionary).get("skip_words", []))
			if sighting.is_empty():
				return {}
			var facts: Dictionary = sighting["facts"]
			var road := str(facts.get("road", ""))
			return {"lead": int(sighting["id"]), "road": str(sim.data.road_def(road).get("name", road)),
				"words": RoadNotes.capitalised(str(facts.get("words", "")).trim_suffix("."))}
	return {}


## A request's arg: the other one in the event (alive and on the roster), the
## first tag the job shows, or "" for none. null if it cannot be had.
static func _request_arg(sim: Simulation, adventurer: Adventurer, event: Dictionary, arg: String) -> Variant:
	match arg:
		"other":
			var other := sim.find_adventurer(other_in(event, adventurer.id))
			return other.id if other != null and other.alive and other.on_roster else null
		"tag":
			var quest: Quest = sim.quests.get(str(event.get("quest", "")))
			return str(quest.visible_tags[0]) if quest != null and not quest.visible_tags.is_empty() else null
	return ""


## The skill they claimed most above what they have, or "" if they claimed
## none above it. For an event on a job, only a skill for a tag the job
## showed: what they own up to is what the job would have asked of them.
static func over_claimed(sim: Simulation, adventurer: Adventurer, event: Dictionary) -> String:
	var quest: Quest = sim.quests.get(str(event.get("quest", "")))
	var best := ""
	var best_gap := 0
	for skill_id: String in sim.data.skill_order:
		var known: Dictionary = adventurer.skill_knowledge.get(skill_id, {})
		if str(known.get("state", "")) != Skills.CLAIMED:
			continue
		if quest != null and not quest.visible_tags.has(Skills.tag_of(sim.data, skill_id)):
			continue
		var gap := int(known.get("level", 0)) - Skills.level(adventurer, skill_id)
		if gap > best_gap:
			best = skill_id
			best_gap = gap
	return best


## The newest sighting on the road they saw and the clerk has not heard of,
## from this job first, leaving out words not worth bringing up (a quiet
## road): the event, or {}. None with the map off.
static func untold_sighting(sim: Simulation, adventurer: Adventurer, quest_id: String, skip_words: Array = []) -> Dictionary:
	if not MapNotes.on(sim.tuning):
		return {}
	var told := sim.knowledge.told_by(adventurer.id)
	var best := {}
	for i: int in range(adventurer.memories.size() - 1, -1, -1):
		var memory: Dictionary = adventurer.memories[i]
		if str(memory.get("part", "")) != "saw":
			continue
		var event := sim.events.find(int(memory["event"]))
		if str(event.get("type", "")) != MapNotes.SIGHTING or sim.knowledge.knows_event(int(event["id"])) \
				or told.has(int(event["id"])) or Gossip.clerk_heard_from(sim, adventurer.id, int(event["id"])) \
				or skip_words.has(str((event["facts"] as Dictionary).get("words", ""))):
			continue
		if str(event.get("quest", "")) == quest_id and not quest_id.is_empty():
			return event
		if best.is_empty():
			best = event
	return best


## The words a scene's blanks are filled with.
static func _values(sim: Simulation, adventurer: Adventurer, kind: Dictionary, event: Dictionary) -> Dictionary:
	var values := {"name": HallTalk.short_name(adventurer.name)}
	var other: Person = People.find_rememberer(sim, other_in(event, adventurer.id)) if str(kind.get("about", "self")) == "other" else null
	if other != null:
		values["other"] = HallTalk.short_name(other.name)
	var quest_id := str(event.get("quest", ""))
	if not quest_id.is_empty() and sim.quests.has(quest_id):
		values["quest"] = sim.quest_title(quest_id)
		var quest: Quest = sim.quests[quest_id]
		if not quest.visible_tags.is_empty():
			values["tag"] = sim.data.tag_label(str(quest.visible_tags[0])).to_lower()
	return values


## True if every blank in the scene's lines and choices has a value.
static func _fills(scene: Dictionary, values: Dictionary) -> bool:
	for text: String in _texts(scene):
		for blank: String in BLANKS:
			if text.contains("{%s}" % blank) and str(values.get(blank, "")).is_empty():
				return false
	return true


static func _texts(scene: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for line: Variant in scene.get("lines", []):
		out.append(str((line as Dictionary).get("text", "")) if line is Dictionary else "")
	for choice: Variant in scene.get("choices", []):
		if not choice is Dictionary:
			continue
		out.append(str((choice as Dictionary).get("text", "")))
		for line: Variant in (choice as Dictionary).get("reply", []):
			out.append(str((line as Dictionary).get("text", "")) if line is Dictionary else "")
	return out


static func _fill(text: String, values: Dictionary) -> String:
	var out := text
	for blank: String in BLANKS:
		out = out.replace("{%s}" % blank, str(values.get(blank, "")))
	return out


static func _filled_lines(lines: Array, values: Dictionary) -> Array:
	var out: Array = []
	for line: Variant in lines:
		out.append({"speaker": str(line["speaker"]), "text": _fill(str(line["text"]), values)})
	return out


## The scene as it waits on them: the beat the story dialog plays (its
## opening lines and its choices, filled in; a request put off before has no
## "later"), and what each choice's answer is and what the outcome needs.
static func _filled(sim: Simulation, scene: Dictionary, values: Dictionary, candidate: Dictionary, kind: Dictionary) -> Dictionary:
	var choices: Array = []
	var answers: Array = []
	for choice: Dictionary in scene["choices"]:
		if bool(candidate["later"]) and str(choice["answer"]) == "later":
			continue
		choices.append({"text": _fill(str(choice["text"]), values), "reply": _filled_lines(choice.get("reply", []), values),
			"effects": (choice.get("effects", {}) as Dictionary).duplicate()})
		answers.append(str(choice["answer"]))
	var outcome := {}
	for key: String in ["promise", "arg", "confessed", "lead"]:
		if values.has(key):
			outcome[key] = values[key]
	return {"beat": {"id": BEAT + str(scene["id"]), "title": str(kind.get("name", "")), "opening": _filled_lines(scene["lines"], values),
		"choices": choices}, "kind": str(kind["id"]), "scene": str(scene["id"]), "outcome": str(scene["outcome"]),
		"answers": answers, "event": int(candidate["event"]), "day": sim.calendar.day, "lands": outcome}


## They come to the desk with it: their one thing today. The clerk answers
## in the story dialog.
static func fire(sim: Simulation, adventurer: Adventurer, scene: Dictionary) -> void:
	adventurer.mind_scene = scene
	adventurer.mind_day = sim.calendar.day
	if int(adventurer.mind_later.get("event", -1)) == int(scene["event"]):
		adventurer.mind_later = {}
	adventurer.story_beat = str(scene["beat"]["id"])
	adventurer.story_branch = -1
	adventurer.story_pick = -1
	var key := Simulation.story_key(adventurer.id)
	var talk := Conversation.new(sim.data.dialogs["story"], key, "%d|%s#%s" % [sim.rng_seed, key, adventurer.story_beat])
	sim.conversations[key] = talk
	sim.stories.append(adventurer.id)
	talk.start(sim._context_for(key))
	sim._log("%s has something on their mind." % adventurer.name)


## The beat the story dialog plays for them: their scene's, or a beat from
## their story (Story.beat_of).
static func beat_of(sim: Simulation, teller: Adventurer) -> Dictionary:
	if teller.story_beat.begins_with(BEAT) and not teller.mind_scene.is_empty():
		return teller.mind_scene["beat"]
	return Story.beat_of(teller.sheet, teller.story_beat, sim.data.turns)


## True if the scene waiting on them at the desk is something on their mind.
static func is_waiting(teller: Adventurer) -> bool:
	return not teller.mind_scene.is_empty()


## The clerk answered: what the answer leads to happens, they have told the
## clerk of it, and the clerk has talked with them. pick is the choice's
## index, or -1.
static func settle(sim: Simulation, adventurer: Adventurer, pick: int) -> void:
	var scene := adventurer.mind_scene
	if scene.is_empty():
		return
	adventurer.mind_scene = {}
	var answers: Array = scene["answers"]
	var answer := str(answers[pick]) if pick >= 0 and pick < answers.size() else ""
	sim.knowledge.note_told(adventurer.id, int(scene["event"]))
	talked(sim, adventurer)
	if answer == "later":
		adventurer.mind_later = {"event": int(scene["event"]), "kind": str(scene["kind"]),
			"due": sim.calendar.day + sim.tuning.get_int("minds.wait_days")}
	if answer.is_empty() or not bool((ANSWERS.get(str(scene["outcome"]), {}) as Dictionary).get(answer, false)):
		return
	var lands: Dictionary = scene["lands"]
	match str(scene["outcome"]):
		"request":
			sim.make_promise(adventurer, str(lands["promise"]), str(lands["arg"]))
		"confession":
			var skill := str(lands["confessed"])
			adventurer.skill_knowledge[skill] = Skills.entry(Skills.CLAIMED, Skills.level(adventurer, skill), sim.calendar.day,
				CONFESSION)
		"lead":
			var event := sim.events.find(int(lands["lead"]))
			if not event.is_empty():
				Gossip.clerk_believes(sim, adventurer.id, event, Misremember.changes(sim, adventurer, event))
				sim.knowledge.note_told(adventurer.id, int(event["id"]))


## At the end of the day, a scene nobody heard is put away: they go back to
## their seat, and it still waits its days on their mind.
static func close_desk(sim: Simulation) -> void:
	for adventurer: Adventurer in sim.adventurers:
		if not adventurer.mind_scene.is_empty():
			put_away(sim, adventurer)


## Nobody heard the scene: they go back to their seat.
static func put_away(sim: Simulation, adventurer: Adventurer) -> void:
	adventurer.mind_scene = {}
	if adventurer.story_beat.begins_with(BEAT):
		sim.stories.erase(adventurer.id)
		sim.conversations.erase(Simulation.story_key(adventurer.id))
		adventurer.story_beat = ""
		adventurer.story_branch = -1
		adventurer.story_pick = -1


# --- Checking -------------------------------------------------------------------------------


## Problems with data/minds/, in words.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var kinds: Array = data.minds.get("kinds", [])
	var ids := {}
	for kind: Variant in kinds:
		if not kind is Dictionary:
			problems.append("data/minds/kinds.json has a kind that is not a record.")
			continue
		var where := "Minds kind %s" % str((kind as Dictionary).get("id", "?"))
		problems.append_array(_validate_kind(where, kind, data))
		if ids.has(str(kind.get("id", ""))):
			problems.append("%s is listed twice." % where)
		ids[str(kind.get("id", ""))] = true
		var seen := {}
		var scenes: Variant = (data.minds.get("scenes", {}) as Dictionary).get(str(kind.get("id", "")), [])
		if not scenes is Array or (scenes as Array).is_empty():
			problems.append("%s has no scenes (data/minds/%s.json)." % [where, kind.get("id", "?")])
			continue
		for scene: Variant in scenes:
			if not scene is Dictionary:
				problems.append("%s has a scene that is not a record." % where)
				continue
			var scene_where := "%s, scene %s" % [where, (scene as Dictionary).get("id", "?")]
			if seen.has(str(scene.get("id", ""))):
				problems.append("%s is listed twice." % scene_where)
			seen[str(scene.get("id", ""))] = true
			problems.append_array(_validate_scene(scene_where, scene, kind, data))
	return problems


static func _validate_kind(where: String, kind: Dictionary, data: GameData) -> Array[String]:
	var problems: Array[String] = []
	for field: String in KIND_FIELDS:
		if not kind.has(field):
			problems.append("%s needs %s." % [where, field])
	for field: Variant in kind:
		if not KIND_FIELDS.has(str(field)) and not KIND_OPTIONAL.has(str(field)):
			problems.append("%s has unknown field %s." % [where, field])
	var held: Array[String] = [EventLog.HEARD_PART]
	for type: Variant in kind.get("events", []):
		if not EventLog.TYPES.has(str(type)):
			problems.append("%s names an unknown event type %s." % [where, type])
		else:
			for part: Variant in EventLog.TYPES[str(type)]:
				held.append(str(part))
	for part: Variant in kind.get("parts", []):
		if not held.has(str(part)):
			problems.append("%s: none of its events has a part %s." % [where, part])
	if not ABOUT.has(str(kind.get("about", "self"))):
		problems.append("%s is about %s; it is self or other." % [where, kind.get("about")])
	if kind.has("close_at") and str(kind.get("about", "self")) != "other":
		problems.append("%s has close_at but is not about someone else." % where)
	for outcome: Variant in kind.get("outcomes", []):
		if not ANSWERS.has(str(outcome)):
			problems.append("%s ends in %s; the outcomes are %s." % [where, outcome, ", ".join(PackedStringArray(ANSWERS.keys()))])
	if (kind.get("outcomes", []) as Array).has("request"):
		var request: Variant = kind.get("request", {})
		if not request is Dictionary or not Promises.KINDS.has(str((request as Dictionary).get("promise", ""))):
			problems.append("%s ends in a request and needs request.promise, a kind of promise." % where)
		elif not ARGS.has(str(request.get("arg", ""))) \
				or str(Promises.TERMS[str(request["promise"])]) == "person" and str(request.get("arg", "")) != "other" \
				or str(Promises.TERMS[str(request["promise"])]) == "tag" and str(request.get("arg", "")) != "tag" \
				or str(Promises.TERMS[str(request["promise"])]) == "" and not str(request.get("arg", "")).is_empty():
			problems.append("%s: request.arg does not fit a %s promise." % [where, request["promise"]])
	if str(kind.get("name", "")).strip_edges().is_empty():
		problems.append("%s needs a name." % where)
	return problems


static func _validate_scene(where: String, scene: Dictionary, kind: Dictionary, data: GameData) -> Array[String]:
	var problems: Array[String] = []
	for field: String in SCENE_FIELDS:
		if not scene.has(field):
			problems.append("%s needs %s." % [where, field])
			return problems
	for field: Variant in scene:
		if not SCENE_FIELDS.has(str(field)) and not SCENE_OPTIONAL.has(str(field)):
			problems.append("%s has unknown field %s." % [where, field])
	var outcome := str(scene["outcome"])
	if not (kind.get("outcomes", []) as Array).has(outcome):
		problems.append("%s ends in %s, which its kind does not." % [where, outcome])
		return problems
	var who := str(scene.get("who", ""))
	if not who.is_empty() and data.adventurer_def(who).is_empty():
		problems.append("%s is for unknown adventurer %s." % [where, who])
	if str(kind.get("about", "self")) != "other" and _texts(scene).any(func(text: String) -> bool: return text.contains("{other}")):
		problems.append("%s has {other}, and its kind is about nobody else." % where)
	var lines: Variant = scene["lines"]
	if not lines is Array or (lines as Array).size() < LEAST_LINES or (lines as Array).size() > MOST_LINES:
		problems.append("%s needs %d to %d lines before the choice." % [where, LEAST_LINES, MOST_LINES])
	else:
		problems.append_array(_validate_lines(where, lines, SPEAKERS, outcome))
		var own := (lines as Array).filter(func(line: Variant) -> bool: return line is Dictionary and str(line.get("speaker", "")) == "self")
		if own.size() < LEAST_OWN:
			problems.append("%s needs at least %d lines of theirs." % [where, LEAST_OWN])
		var last: Variant = (lines as Array).back()
		if last is Dictionary and str((last as Dictionary).get("speaker", "")) == "clerk":
			problems.append("%s ends on the clerk's line; the clerk's last word is the choice." % where)
	var choices: Variant = scene["choices"]
	if not choices is Array or (choices as Array).size() < LEAST_CHOICES or (choices as Array).size() > MOST_CHOICES:
		problems.append("%s needs %d to %d choices." % [where, LEAST_CHOICES, MOST_CHOICES])
		return problems
	var answered := {}
	for choice: Variant in choices:
		if not choice is Dictionary:
			problems.append("%s has a choice that is not a record." % where)
			continue
		var said := choice as Dictionary
		for field: Variant in said:
			if not ["answer", "text", "reply", "effects"].has(str(field)):
				problems.append("%s has a choice with unknown field %s." % [where, field])
		var answer := str(said.get("answer", ""))
		if not (ANSWERS[outcome] as Dictionary).has(answer):
			problems.append("%s: \"%s\" needs an answer (%s)." % [where, said.get("text", ""),
				", ".join(PackedStringArray((ANSWERS[outcome] as Dictionary).keys()))])
		elif answered.has(answer):
			problems.append("%s answers %s twice." % [where, answer])
		answered[answer] = true
		if str(said.get("text", "")).strip_edges().is_empty():
			problems.append("%s has a choice with no text." % where)
		problems.append_array(_validate_text(where, str(said.get("text", "")), outcome))
		var reply: Variant = said.get("reply", [])
		if not reply is Array or (reply as Array).is_empty():
			problems.append("%s: \"%s\" needs a reply." % [where, said.get("text", "")])
		else:
			problems.append_array(_validate_lines(where, reply, REPLY_SPEAKERS, outcome))
		var effects: Variant = said.get("effects", {})
		if not effects is Dictionary:
			problems.append("%s: \"%s\" has effects that are not a record." % [where, said.get("text", "")])
			continue
		for effect: Variant in effects:
			if not EFFECTS.has(str(effect)):
				problems.append("%s: \"%s\" has unknown effect %s (%s)." % [where, said.get("text", ""), effect,
					", ".join(PackedStringArray(EFFECTS))])
	for answer: String in NEEDED[outcome]:
		if not answered.has(answer):
			problems.append("%s ends in a %s and needs the answer %s." % [where, outcome, answer])
	return problems


static func _validate_lines(where: String, lines: Array, speakers: Array[String], outcome: String) -> Array[String]:
	var problems: Array[String] = []
	for line: Variant in lines:
		if not line is Dictionary or str((line as Dictionary).get("text", "")).strip_edges().is_empty():
			problems.append("%s has an empty line." % where)
			continue
		if not speakers.has(str(line.get("speaker", ""))):
			problems.append("%s has a line from %s; the speakers are %s." % [where, line.get("speaker", ""),
				", ".join(PackedStringArray(speakers))])
		problems.append_array(_validate_text(where, str(line["text"]), outcome))
	return problems


static func _validate_text(where: String, text: String, outcome: String) -> Array[String]:
	var problems: Array[String] = []
	if text.contains("—") or text.contains("–"):
		problems.append("%s: \"%s\" uses an em or en dash." % [where, text])
	var rest := text
	for blank: String in BLANKS:
		if rest.contains("{%s}" % blank):
			var needs := str(BLANKS[blank])
			if not needs.is_empty() and needs != outcome:
				problems.append("%s: {%s} is only for a %s." % [where, blank, needs])
			rest = rest.replace("{%s}" % blank, "")
	if rest.contains("{") or rest.contains("}"):
		problems.append("%s: \"%s\" has an unknown blank; the blanks are %s." % [where, text,
			", ".join(PackedStringArray(BLANKS.keys()))])
	return problems
