class_name Stances
extends RefCounted
## How someone takes what happened in the world, and the plain fact they say
## first (dialog direction 3.8, stage D4); and the earlier job they tie it
## to (3.10).
##
## The game supplies facts and the writing supplies feelings. The game picks
## the event, works out the speaker's stance on it, and fills in names and
## jobs; a fact line (data/facts/, kind "fact") says what happened, plainly,
## and a stance line (kind "stance", its topic the stance) says how they take
## it, in their own voice. The stance line never restates the fact.
##
## A stance is a record in data/stances/: {"id", "about", "when": [one-key
## conditions on the situation, see CONDITIONS], "weight", "lines": [shared
## lines, for people who speak by a voice type], "draft"}. The stance whose
## conditions all hold is theirs (see below); none is neutral, and a neutral stance is not
## spoken. The heaviest stance whose conditions all hold wins, then the one
## with the most conditions, then the first by id.
## The hand-written cast speak only their own stance lines (on their
## sheets); anyone else speaks the shared lines of their voice type
## (data/voices/), shaped by temperament or named on their sheet
## ("voice_type").
##
## The situation a stance is picked on: whose it is (the speaker's own, or
## someone else's), how it went for whoever it happened to, how close the
## speaker is to them, how the speaker came to know it (lived, saw, heard),
## the kind of event, whether they are alive, the speaker's temperament,
## whether the job was one the speaker dreads or avoids, how strongly it
## sits with the speaker, and the parts the speaker and whoever it happened
## to played in it (the rescued, say, or the one who brought them home).
##
## A link (dialog.links): when the event shares a person or a kind of job
## with an earlier job the speaker remembers strongly (dialog.link_at), they
## may tie the two together (kind "link", topic "person" or "job", the
## earlier job's title in {earlier}) in place of the stance line.

const STANCE_DIR := "res://data/stances"
const VOICE_DIR := "res://data/voices"
const FACT_DIR := "res://data/facts"
const STANCE_FIELDS: Array[String] = ["id", "when"]
const STANCE_OPTIONAL: Array[String] = ["about", "weight", "lines", "draft"]
const VOICE_FIELDS: Array[String] = ["id", "when"]
const VOICE_OPTIONAL: Array[String] = ["about", "order", "draft"]
const FACT_FIELDS: Array[String] = ["id", "lines"]
const FACT_OPTIONAL: Array[String] = ["about", "draft"]
## The conditions a stance or a voice type may ask of the situation.
const CONDITIONS: Array[String] = ["whose", "fortune", "bond", "via", "event_type", "not_event_type", "alive",
	"trait_at_least", "trait_at_most", "dreads_it", "strength_at_least", "was_there", "on_job", "my_part", "their_part"]
const WHOSE: Array[String] = ["self", "other"]
const FORTUNES: Array[String] = ["good", "bad", "even"]
const BONDS: Array[String] = ["close", "distant", "rival"]
const VIAS: Array[String] = ["lived", "saw", "heard"]
## The ways a link ties two jobs: the same person in both, or the same kind of job.
const LINKS: Array[String] = ["person", "job"]
## Relation kinds that make someone close, or a rival (Relations.KINDS).
const CLOSE_KINDS: Array[String] = ["kin", "like_kin", "close_friends", "friends", "mentor"]
const RIVAL_KINDS: Array[String] = ["feud", "grudge", "rivals"]
## How far from even a fortune must be to count as good or bad.
const BAND := 10


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("dialog.stances"))


static func links_on(tuning: Tuning) -> bool:
	return on(tuning) and bool(tuning.value("dialog.links"))


# --- The situation and the stance ------------------------------------------------------


## What a stance is picked on, for this memory of theirs: see the class notes.
## {} when the event is about nobody (or nobody the game can name).
static func situation(sim: Simulation, speaker: Adventurer, memory: Dictionary) -> Dictionary:
	var event := believed_event(sim, speaker, memory)
	if event.is_empty():
		return {}
	var via := str(memory.get("via", "lived"))
	var subjects := subjects_of(event, speaker.id, via)
	var out := {
		"event_type": str(event["type"]),
		"via": via,
		"strength": Memory.effective(memory, sim.calendar.day),
		# On the job or in the room, not just in the hall when the news came.
		"was_there": (event["people"] as Dictionary).has(speaker.id) and str(event["people"][speaker.id]) != "in_hall",
		"on_job": not str(event.get("quest", "")).is_empty(),
		"dreads_it": _dreads(speaker, event),
		"speaker": speaker,
		"my_part": str((event["people"] as Dictionary).get(speaker.id, memory.get("part", ""))),
	}
	if subjects.is_empty():
		if via != "lived":
			return {}
		out["whose"] = "self"
		out["fortune"] = band_of(int(memory["valence"]))
		out["alive"] = speaker.alive
		out["bond"] = "close"
		return out
	var subject: Person = sim.find_adventurer(subjects[0])
	if subject == null:
		subject = People.find_rememberer(sim, subjects[0])
	if subject == null:
		return {}
	out["whose"] = "other"
	out["subject"] = subject.id
	var people: Dictionary = event["people"]
	out["their_part"] = str(people.get(subject.id, ""))
	out["fortune"] = band_of(Memory.base_valence(sim.data.appraisal, event, str(out["their_part"])))
	out["alive"] = not (subject is Adventurer) or (subject as Adventurer).alive
	out["bond"] = bond(sim, speaker, subject)
	return out


## Whom the event is about, to this person: for something they lived, the
## other side of it, if anyone (EventLog.subjects_for); for something they
## saw or heard of, whoever it happened to, but themselves.
static func subjects_of(event: Dictionary, person_id: String, via: String) -> Array[String]:
	if via == "lived":
		return EventLog.subjects_for(event, person_id)
	var out: Array[String] = []
	for id: String in EventLog.subjects_of(event):
		if id != person_id:
			out.append(id)
	return out


## The event as this person believes it: their version of news they were
## told, and of something they were at as they now remember it
## (Misremember); the event itself otherwise.
static func believed_event(sim: Simulation, speaker: Adventurer, memory: Dictionary) -> Dictionary:
	var event := Gossip.event_of(sim, int(memory["event"]))
	if event.is_empty():
		return {}
	return Gossip.believed(sim, speaker.id, event) if Gossip.is_heard(memory) else Misremember.version(sim, speaker, event)


static func band_of(valence: int) -> String:
	if valence >= BAND:
		return "good"
	if valence <= -BAND:
		return "bad"
	return "even"


## How close the speaker is to them: close (kin, friends, a mentor, a
## romance, or a feeling at dialog.stance_close_at or more), a rival (a feud,
## a grudge, rivals, or a feeling at dialog.stance_rival_at or less), or
## distant.
static func bond(sim: Simulation, speaker: Adventurer, other: Person) -> String:
	var pair := sim.relations.pair_of(speaker.id, other.id)
	var kind := str(pair.get("kind", "none"))
	var feeling := sim.feeling_toward(speaker, other)
	if CLOSE_KINDS.has(kind) or not str(pair.get("romance", "")).is_empty() \
			or feeling >= sim.tuning.get_float("dialog.stance_close_at"):
		return "close"
	if RIVAL_KINDS.has(kind) or feeling <= sim.tuning.get_float("dialog.stance_rival_at"):
		return "rival"
	return "distant"


static func _dreads(speaker: Adventurer, event: Dictionary) -> bool:
	for tag: Variant in (event["facts"] as Dictionary).get("tags", []):
		if speaker.dreads.has(str(tag)) or speaker.avoids.has(str(tag)):
			return true
	return false


## Whether one condition holds for a situation.
static func holds(name: String, arg: Variant, at: Dictionary) -> bool:
	match name:
		"whose", "fortune", "bond", "via", "event_type", "my_part", "their_part":
			return at.has(name) and LineBank._one_of(arg).has(str(at[name]))
		"not_event_type":
			return not LineBank._one_of(arg).has(str(at.get("event_type", "")))
		"alive", "dreads_it", "was_there", "on_job":
			return at.has(name) and bool(at[name]) == bool(arg)
		"strength_at_least":
			return float(at.get("strength", 0.0)) >= float(arg)
		"trait_at_least", "trait_at_most":
			var speaker: Person = at.get("speaker")
			if speaker == null or not arg is Dictionary:
				return false
			for trait_name: Variant in arg:
				var score := speaker.temperament(str(trait_name), at["tuning"] as Tuning) if at.has("tuning") else 50
				if name == "trait_at_least" and score < int(arg[trait_name]) \
						or name == "trait_at_most" and score > int(arg[trait_name]):
					return false
			return true
	return false


static func _all_hold(conditions: Array, at: Dictionary) -> bool:
	for condition: Dictionary in conditions:
		var name := str(condition.keys()[0])
		if not holds(name, condition[name], at):
			return false
	return true


## Their stance on this memory: a stance id, or "" for neutral.
static func pick(sim: Simulation, speaker: Adventurer, memory: Dictionary) -> String:
	var at := situation(sim, speaker, memory)
	if at.is_empty():
		return ""
	at["tuning"] = sim.tuning
	var best := ""
	var best_score := -1
	var best_weight := -1
	for record: Dictionary in sim.data.stances:
		var conditions: Array = record["when"]
		if not _all_hold(conditions, at):
			continue
		var score := conditions.size()
		var weight := int(record.get("weight", 1))
		if weight > best_weight or weight == best_weight and score > best_score:
			best = str(record["id"])
			best_score = score
			best_weight = weight
	return best


## The voice type they speak shared lines in: the one named on their sheet;
## none for someone with stance lines of their own (the hand-written cast);
## otherwise the first type, by order, whose conditions their temperament
## meets.
static func voice_type(sim: Simulation, adventurer: Adventurer) -> String:
	var named := str(adventurer.sheet.get("voice_type", ""))
	if not named.is_empty():
		return named
	for line: Variant in adventurer.sheet.get("lines", []):
		if line is Dictionary and str((line as Dictionary).get("kind", "")) == "stance":
			return ""
	var at := {"speaker": adventurer, "tuning": sim.tuning}
	var ordered := sim.data.voices.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("order", 0)) < int(b.get("order", 0)))
	for record: Dictionary in ordered:
		if _all_hold(record["when"], at):
			return str(record["id"])
	return ""


# --- What is on their mind --------------------------------------------------------------


## The strongest memory they hold of something that happened to someone
## else, or was seen or heard of, not yet told to the clerk, at or above
## dialog.stance_at, on which they take a stance they have a line for. {}
## if none.
static func news_memory(sim: Simulation, who: Adventurer) -> Dictionary:
	var at_least := sim.tuning.get_float("dialog.stance_at")
	var told := sim.knowledge.told_by(who.id)
	var day := sim.calendar.day
	var ranked: Array[Dictionary] = []
	for memory: Dictionary in who.memories:
		var most := maxf(float(memory["floor"]), float(memory["strength"]))
		if most < at_least or told.has(int(memory["event"])) or (who.masks_morale and int(memory["valence"]) < 0):
			continue
		if Memory.effective(memory, day) < at_least or Memory.is_faded(memory, day, sim.tuning):
			continue
		var event := Gossip.event_of(sim, int(memory["event"]))
		if event.is_empty() or subjects_of(event, who.id, str(memory.get("via", "lived"))).is_empty():
			continue
		ranked.append(memory)
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Memory.effective(a, day) > Memory.effective(b, day))
	for memory: Dictionary in ranked:
		var stance := pick(sim, who, memory)
		if not stance.is_empty() and has_line(sim, who, stance) and has_fact(sim, who, memory):
			return memory
	return {}


## Whether someone has a line for this stance: their own, or their voice type's.
static func has_line(sim: Simulation, speaker: Adventurer, stance: String) -> bool:
	return sim.line_bank.fits_any({"speaker": speaker.id, "kind": "stance", "topic": stance,
		"facts": {"voice": voice_type(sim, speaker)}})


## Whether a fact line fits this memory.
static func has_fact(sim: Simulation, speaker: Adventurer, memory: Dictionary) -> bool:
	var at := situation(sim, speaker, memory)
	if at.is_empty():
		return false
	return sim.line_bank.fits_any({"speaker": speaker.id, "kind": "fact", "topic": "",
		"facts": fact_facts(sim, speaker, memory, at)})


## What a fact line may ask: the kind of event, whether it is about the
## speaker, and the job's outcome, as the speaker believes it.
static func fact_facts(sim: Simulation, speaker: Adventurer, memory: Dictionary, at: Dictionary) -> Dictionary:
	var event := believed_event(sim, speaker, memory)
	var people: Dictionary = event["people"]
	var whose := str(at.get("whose", ""))
	# The part played by whoever the fact is about, and whether the speaker
	# was there (the one carried home, say, rather than one told of it).
	var role := str(people.get(speaker.id, memory.get("part", ""))) if whose == "self" \
		else str(people.get(str(at.get("subject", "")), ""))
	var facts := {"event_type": str(event["type"]), "about_self": whose == "self", "role": role,
		"first_hand": bool(at.get("was_there", false))}
	var event_facts: Dictionary = event["facts"]
	if event_facts.has("tier"):
		facts["tier"] = str(event_facts["tier"])
	# A job only when its name is known: something made up whole names none.
	if event_facts.has("where"):
		facts["where"] = str(event_facts["where"])
	elif not sim.quest_title(str(event["quest"])).is_empty():
		facts["where"] = "quest"
	return facts


# --- Links ------------------------------------------------------------------------------


## The earlier job they would tie this event to: one they were on, before
## it, unfaded and at least dialog.link_at strong, that had in it whoever
## this event is about (or, for their own, anyone else in it) (link
## "person"), or was the same kind of job ("job"). {"link", "earlier": quest
## id, "person": id}, or {}.
static func link_for(sim: Simulation, speaker: Adventurer, memory: Dictionary) -> Dictionary:
	var event := believed_event(sim, speaker, memory)
	if event.is_empty():
		return {}
	var day := sim.calendar.day
	var at_least := sim.tuning.get_float("dialog.link_at")
	var people: Array = []
	var subjects := subjects_of(event, speaker.id, str(memory.get("via", "lived")))
	if not subjects.is_empty():
		people.append(subjects[0])
	else:
		for id: Variant in event["people"]:
			if str(id) != speaker.id and str(id) != EventLog.CLERK:
				people.append(str(id))
	var tags: Array = (event["facts"] as Dictionary).get("tags", [])
	var best: Dictionary = {}
	var best_strength := 0.0
	for earlier: Dictionary in speaker.memories:
		if str(earlier.get("via", "lived")) != "lived" or int(earlier["event"]) == int(event["id"]):
			continue
		var strength := Memory.effective(earlier, day)
		if strength < at_least or strength <= best_strength or Memory.is_faded(earlier, day, sim.tuning):
			continue
		var then := sim.events.find(int(earlier["event"]))
		var quest_id := str(then.get("quest", ""))
		if then.is_empty() or int(then["day"]) >= int(event["day"]) or quest_id.is_empty() or quest_id == str(event["quest"]) \
				or not sim.quests.has(quest_id):
			continue
		var found := {}
		for id: Variant in then["people"]:
			if people.has(str(id)):
				found = {"link": "person", "earlier": quest_id, "person": str(id)}
				break
		if found.is_empty() and not str(event["quest"]).is_empty():
			for tag: Variant in (then["facts"] as Dictionary).get("tags", []):
				if tags.has(tag):
					found = {"link": "job", "earlier": quest_id, "person": ""}
					break
		if not found.is_empty():
			best = found
			best_strength = strength
	return best


# --- Checks -----------------------------------------------------------------------------


static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var traits: Array = GameData.TEMPERAMENT
	for record: Dictionary in data.stances:
		var where := "Stance %s" % record.get("id", "?")
		problems.append_array(_check_record(record, where, STANCE_FIELDS, STANCE_OPTIONAL, traits))
		for line: Variant in record.get("lines", []):
			if not line is Dictionary or not (line as Dictionary).has("id") or not (line as Dictionary).has("text"):
				problems.append("%s has a line without an id or text." % where)
	for record: Dictionary in data.voices:
		problems.append_array(_check_record(record, "Voice type %s" % record.get("id", "?"), VOICE_FIELDS, VOICE_OPTIONAL, traits))
	var voice_ids := data.voices.map(func(record: Dictionary) -> String: return str(record["id"]))
	for sheet: Dictionary in data.adventurers:
		var named := str(sheet.get("voice_type", ""))
		if not named.is_empty() and not voice_ids.has(named):
			problems.append("Adventurer %s names voice type %s, which data/voices/ does not have." % [sheet.get("id", "?"), named])
	for record: Dictionary in data.facts:
		var where := "Fact %s" % record.get("id", "?")
		for field: String in FACT_FIELDS:
			if not record.has(field):
				problems.append("%s is missing %s." % [where, field])
		for key: Variant in record:
			if not FACT_FIELDS.has(str(key)) and not FACT_OPTIONAL.has(str(key)):
				problems.append("%s has an unknown field %s." % [where, key])
		if not EventLog.TYPES.has(str(record.get("id", ""))):
			problems.append("%s is for an event type the game does not have (see data/events/)." % where)
	return problems


static func _any_event_has_part(part: String) -> bool:
	for type: Variant in EventLog.TYPES:
		if (EventLog.TYPES[type] as Array).has(part):
			return true
	return false


static func _check_record(record: Dictionary, where: String, fields: Array[String], optional: Array[String],
		traits: Array) -> Array[String]:
	var problems: Array[String] = []
	for field: String in fields:
		if not record.has(field):
			problems.append("%s is missing %s." % [where, field])
	for key: Variant in record:
		if not fields.has(str(key)) and not optional.has(str(key)):
			problems.append("%s has an unknown field %s." % [where, key])
	for condition: Variant in record.get("when", []):
		if not condition is Dictionary or (condition as Dictionary).size() != 1:
			problems.append("%s has a condition that is not a one-key object." % where)
			continue
		var name := str((condition as Dictionary).keys()[0])
		var arg: Variant = condition[name]
		if not CONDITIONS.has(name):
			problems.append("%s uses unknown condition %s." % [where, name])
			continue
		var allowed: Array = {"whose": WHOSE, "fortune": FORTUNES, "bond": BONDS, "via": VIAS}.get(name, [])
		for value: String in LineBank._one_of(arg) if not allowed.is_empty() else []:
			if not allowed.has(value):
				problems.append("%s asks %s to be %s; it may be %s." % [where, name, value, ", ".join(PackedStringArray(allowed))])
		if name == "event_type" or name == "not_event_type":
			for type: String in LineBank._one_of(arg):
				if not EventLog.TYPES.has(type):
					problems.append("%s asks for the event type %s, which the game does not have." % [where, type])
		if name == "my_part" or name == "their_part":
			for part: String in LineBank._one_of(arg):
				if not _any_event_has_part(part):
					problems.append("%s asks for the part %s, which no event type has." % [where, part])
		if (name == "trait_at_least" or name == "trait_at_most") and arg is Dictionary and not traits.is_empty():
			for trait_name: Variant in arg:
				if not traits.has(str(trait_name)):
					problems.append("%s names trait %s, which is not one of %s." % [where, trait_name, ", ".join(PackedStringArray(traits))])
	return problems
