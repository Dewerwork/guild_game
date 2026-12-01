class_name StaffStory
extends RefCounted
## The staff's stories (R8): each member of staff's arc, beat by beat, as
## their record's "arc" sets it out, and the successors taken on from the
## retired (RM-8). A sibling of Story, which plays the cast's beats at the
## desk; a staff beat is played as a scene in their room, and waits there
## for the clerk (see StaffTalk).
##
## A beat:
##   {"id", "title", "text" (the sheet's words), "draft",
##    "when": {condition: value, ...}   all must hold
##    "with": "<adventurer id>"          someone else in the scene, optional
##    "opening": [line, ...]             the scene, said in their room
##    "choices": [{"text", "reply": [line, ...], "effects"}, ...]   up to three
##    "effects": {...}                   applied when the beat happens
##    "waits_for": "<system>"            inert until that system exists (R8-1)
##    "once_per": "visit"}               may happen again on each visit
## A line is {"speaker": "self" | "other" | "narrator", "text"}; "{retiree}"
## and "{dead}" are filled in.
##
## When a beat's conditions hold it happens: its effects apply, and its scene
## waits for the clerk in their room until heard. One scene waits per member
## of staff at a time. Beats with "waits_for" never happen: GameData.warnings()
## lists them.

## What a staff beat may wait for. See holds().
const CONDITIONS: Array[String] = [
	# The rooms phases' plan names these.
	"room_watched_mornings_at_least", "mind_eased_at_least", "bouts_called_right_at_least", "examined_by",
	"visit_number", "rank_of_at_least", "flag_of",
	# And these, which the sheets need.
	"after_beat", "days_after_beat", "trust_at_least", "day_at_least", "second_half", "flag", "not_flag",
	"count_at_least", "count_below", "beaten_at_least", "in_town", "alone_with", "filed_as_of", "wards_lapsed",
	"retiree", "charmer_rated_high", "mind_hurt_in_beds", "candidate_died_on_visit", "examiner_here",
]
## What a staff beat, or a choice in it, may do. See apply().
const EFFECTS: Array[String] = [
	# The plan names these.
	"bias_off", "add_fixture", "staff_leave", "take_on_successor",
	# And these.
	"loyalty", "morale", "trust", "liking", "move", "flag", "clear_flag", "flag_of", "skill", "ward_share", "refile",
	"returns",
]
## The systems a beat may wait for (R8-1), and the words for each.
const WAITS_FOR := {
	"threats": "the threats",
	"clerk_rank": "the clerk's rank: the Grey Book and promotions",
	"inquiries": "Chapter inquiries",
	"maren_reason": "why Maren Voss left Saltmarch",
	"physician": "the bishop's physician, a member of staff with the opposite bias",
}
## The posts a successor can be taken on for (RM-8): their post, room and
## what they are skilled at.
const SUCCESSORS := {
	"orderly": {"post": "Orderly", "room": "infirmary", "under": "margery_thole"},
	"bout_veteran": {"post": "The D bout's veteran", "room": "yard", "under": "jory_brask"},
}
const SPEAKERS: Array[String] = ["self", "other", "narrator"]
const MAX_CHOICES := 3


## Each staff beat whose time has come: at most one waiting scene per member
## of staff. Called each morning and after anything a beat may wait for.
static func check(sim: Simulation) -> void:
	for member: Staff in sim.staff.values():
		if member.gone or not member.scene.is_empty():
			continue
		for entry: Variant in member.def.get("arc", []):
			var beat := entry as Dictionary
			if beat == null or beat.has("waits_for") or not _due(sim, member, beat):
				continue
			if holds(sim, member, beat.get("when", {})):
				fire(sim, member, beat)
				break


## True if this beat has not happened yet (or, once per visit, not on this
## visit).
static func _due(sim: Simulation, member: Staff, beat: Dictionary) -> bool:
	var id := str(beat["id"])
	if str(beat.get("once_per", "")) == "visit":
		return not member.fired_beats.has("%s|%d" % [id, sim.visit_number()])
	return not member.fired_beats.has(id)


## True if every condition holds for this member of staff now.
static func holds(sim: Simulation, member: Staff, conditions: Dictionary) -> bool:
	for key: String in conditions:
		var value: Variant = conditions[key]
		var ok := true
		match key:
			"room_watched_mornings_at_least":
				ok = int(sim.room_looks.get(member.room, 0)) >= int(value)
			"mind_eased_at_least":
				ok = member.count("mind_eased_in_bed") >= int(value)
			"bouts_called_right_at_least":
				ok = member.count("bouts_called_right") >= int(value)
			"beaten_at_least":
				ok = member.count("beaten") >= int(value)
			"count_at_least":
				ok = member.count(str(value["key"])) >= int(value["value"])
			"count_below":
				ok = member.count(str(value["key"])) < int(value["value"])
			"examined_by":
				ok = sim.staff_examined_any(member.id, value.get("ids", []), str(value.get("what", "")))
			"visit_number":
				ok = sim.visit_number() >= int(value)
			"examiner_here":
				ok = sim._examiner_here() == bool(value)
			"rank_of_at_least":
				var other := sim.find_adventurer(str(value["id"]))
				ok = other != null and other.alive and other.true_rank >= sim.data.rank_value(str(value["rank"]))
			"flag_of":
				var flagged := sim.find_adventurer(str(value["id"]))
				ok = flagged != null and flagged.story_flags.has(str(value["flag"]))
			"filed_as_of":
				var filed := sim.find_adventurer(str(value["id"]))
				ok = filed != null and filed.on_roster and filed.adventurer_class == str(value["class"])
			"in_town":
				var there := sim.find_adventurer(str(value))
				ok = there != null and there.on_roster and there.alive and there.is_in_town()
			"alone_with":
				ok = sim.alone_with(member, str(value))
			"after_beat":
				ok = member.fired_beats.has(str(value))
			"days_after_beat":
				var beat_id := str(value["beat"])
				ok = member.beat_days.has(beat_id) and sim.calendar.day - int(member.beat_days[beat_id]) >= int(value["days"])
			"trust_at_least":
				ok = member.trust >= int(value)
			"day_at_least":
				ok = sim.calendar.day >= int(value)
			"second_half":
				ok = (sim.calendar.day * 2 > sim.calendar.days_in_month * sim.calendar.months_in_campaign) == bool(value)
			"flag":
				ok = member.flags.has(str(value))
			"not_flag":
				ok = not member.flags.has(str(value))
			"wards_lapsed":
				ok = (sim.ward_state == "lapsed") == bool(value)
			"retiree":
				ok = not retirees(sim, value).is_empty()
			"charmer_rated_high":
				ok = sim.adventurers.any(func(adventurer: Adventurer) -> bool:
					return adventurer.on_roster and adventurer.alive and FieldSkills.rating(adventurer, "deception") >= Bias.CHARM_DECEPTION_AT \
						and adventurer.rank_on_file > adventurer.true_rank) == bool(value)
			"mind_hurt_in_beds":
				ok = sim.adventurers.any(func(adventurer: Adventurer) -> bool:
					return adventurer.alive and adventurer.in_bed and adventurer.conditions.any(func(cond: Dictionary) -> bool:
						return str(cond["kind"]) == "mind")) == bool(value)
			"candidate_died_on_visit":
				ok = (int(member.notes.get("died_on_visit", 0)) == sim.visit_number() and sim.visit_number() > 0) == bool(value)
			_:
				ok = false
		if not ok:
			return false
	return true


## The retired (RM-8): alive, off the roster for good (keeping house, gone by
## their story, or gone with a loss on them), not already on the staff, and
## meeting the requirement: {"field_skill", "at_least"} or {"martial": true}.
static func retirees(sim: Simulation, requirement: Dictionary) -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	for adventurer: Adventurer in sim.adventurers:
		if not adventurer.alive or adventurer.on_roster or sim.successor_of(adventurer.id) != "":
			continue
		var lost := adventurer.conditions.any(func(cond: Dictionary) -> bool: return str(cond["kind"]) == "loss")
		if not (adventurer.retired or adventurer.left_reason == "story" or (lost and adventurer.place == Adventurer.Place.LEFT)):
			continue
		if requirement.has("field_skill") and FieldSkills.rating(adventurer, str(requirement["field_skill"])) < int(requirement.get("at_least", 1)):
			continue
		# A post that asks for a fighter wants a fully martial class, not a Rogue.
		if bool(requirement.get("martial", false)) and not ClassRoles.is_martial(adventurer.class_best, false):
			continue
		out.append(adventurer)
	return out


## A beat happens: its effects apply, and its scene waits in their room.
static func fire(sim: Simulation, member: Staff, beat: Dictionary) -> void:
	var id := str(beat["id"])
	member.fired_beats.append("%s|%d" % [id, sim.visit_number()] if str(beat.get("once_per", "")) == "visit" else id)
	member.beat_days[id] = sim.calendar.day
	var fill := {}
	var retiree_id := ""
	var when: Dictionary = beat.get("when", {})
	if when.has("retiree"):
		var found := retirees(sim, when["retiree"])
		if not found.is_empty():
			retiree_id = found[0].id
			fill["retiree"] = found[0].name
	fill["dead"] = str(member.notes.get("dead_name", ""))
	var other := sim.find_adventurer(str(beat.get("with", "")))
	var lines: Array[Dictionary] = []
	for line: Variant in beat.get("opening", []):
		lines.append(said(member, other, line, fill))
	var choices: Array[String] = []
	for choice: Variant in beat.get("choices", []):
		choices.append(str((choice as Dictionary)["text"]).format(fill))
	member.scene = {"beat": id, "title": str(beat.get("title", "")), "lines": lines, "choices": choices,
		"retiree": retiree_id, "fill": fill, "day": sim.calendar.day}
	member.scene_pick = -1
	apply(sim, member, beat.get("effects", {}), member.scene)
	sim._log("%s would like a word, in %s: %s." % [member.name, Rooms.NAMES.get(scene_room(sim, member), "their room"),
		str(beat.get("title", "a story")).to_lower()])
	sim.notices.append({"type": "staff_word", "id": member.id, "name": member.name, "title": str(beat.get("title", "")),
		"room": scene_room(sim, member)})


## Where a member of staff's scenes are played: their room, or the Testing
## Room for the visiting examiner.
static func scene_room(_sim: Simulation, member: Staff) -> String:
	return "testing" if member.room == "away" else member.room


## A line of a scene, as said: {"speaker": who, "name", "text"}.
static func said(member: Staff, other: Adventurer, line: Variant, fill: Dictionary) -> Dictionary:
	var speaker := str((line as Dictionary).get("speaker", "narrator"))
	var name := ""
	match speaker:
		"self":
			name = member.name
		"other":
			name = other.name if other != null else ""
	return {"speaker": speaker, "name": name, "text": str((line as Dictionary).get("text", "")).format(fill)}


## The clerk answers the waiting scene with its nth choice (from 0): the
## reply is said and the choice's effects apply. A scene with no choices is
## heard as it is played. Returns the reply's lines.
static func answer(sim: Simulation, member: Staff, pick: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if member.scene.is_empty():
		return out
	var beat := beat_of(member.def, str(member.scene["beat"]))
	var choices: Array = beat.get("choices", [])
	if pick < 0 or pick >= choices.size():
		return out
	var choice: Dictionary = choices[pick]
	var other := sim.find_adventurer(str(beat.get("with", "")))
	for line: Variant in choice.get("reply", []):
		out.append(said(member, other, line, member.scene.get("fill", {})))
	var scene := member.scene
	member.scene = {}
	member.scene_pick = -1
	apply(sim, member, choice.get("effects", {}), scene)
	return out


## What a beat or a choice does to the member of staff, and around them.
static func apply(sim: Simulation, member: Staff, effects: Dictionary, scene: Dictionary) -> void:
	for key: String in effects:
		var value: Variant = effects[key]
		match key:
			"loyalty":
				member.loyalty = clampi(member.loyalty + int(value), 0, 100)
			"morale":
				member.morale = clampi(member.morale + int(value), 0, 100)
			"trust":
				member.trust = clampi(member.trust + int(value), 0, 100)
			"liking":
				member.liking = clampi(member.liking + int(value), 0, 100)
			"move":
				member.move(str(value))
			"flag":
				if not member.flags.has(str(value)):
					member.flags.append(str(value))
			"clear_flag":
				member.flags.erase(str(value))
			"flag_of":
				var flagged := sim.find_adventurer(str(value["id"]))
				if flagged != null and not flagged.story_flags.has(str(value["flag"])):
					flagged.story_flags.append(str(value["flag"]))
			"bias_off":
				if value is Dictionary:
					var rule := str(value["rule"])
					var who: Array = member.bias_off_for.get(rule, [])
					if not who.has(str(value["for"])):
						who.append(str(value["for"]))
					member.bias_off_for[rule] = who
				elif not member.bias_off.has(str(value)):
					member.bias_off.append(str(value))
			"skill":
				for skill_key: Variant in value:
					member.skill_overrides[str(skill_key)] = int(value[skill_key])
			"add_fixture":
				if not sim.fixtures_bought.has(str(value)):
					sim.fixtures_bought.append(str(value))
			"staff_leave":
				member.gone = true
				member.scene = {}
				sim._log("%s has left the guild's staff." % member.name)
				sim.notices.append({"type": "staff_left", "id": member.id, "name": member.name})
			"take_on_successor":
				sim.take_on_successor(str(scene.get("retiree", "")), str(value))
			"ward_share":
				sim._ensure_wards()
				sim.ward_share = clampi(int(value), 0, sim.tuning.get_int("wards.weekly_cost"))
			"refile":
				var refiled := sim.find_adventurer(str(value["id"]))
				if refiled != null and refiled.on_roster:
					sim._refile(refiled, str(value["class"]))
			"returns":
				sim.someone_elses_dead_returns(member, str(value))


## A beat from a staff record's arc by its id, or {}.
static func beat_of(record: Dictionary, beat_id: String) -> Dictionary:
	for entry: Variant in record.get("arc", []):
		if entry is Dictionary and str((entry as Dictionary).get("id", "")) == beat_id:
			return entry
	return {}


## The staff beats that wait for systems not built yet (R8-1), for
## GameData.warnings().
static func waiting(data: GameData) -> Array[String]:
	var out: Array[String] = []
	for record: Dictionary in data.staff_defs:
		for entry: Variant in record.get("arc", []):
			if entry is Dictionary and (entry as Dictionary).has("waits_for"):
				out.append("Waiting: %s's beat \"%s\" waits for %s." % [record.get("short_name", record.get("id", "?")),
					entry.get("title", entry.get("id", "?")), WAITS_FOR.get(str(entry["waits_for"]), entry["waits_for"])])
	return out


## Checks a staff record's arc and talk. Returns the problems found.
static func validate(data: GameData, record: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var label := str(record.get("id", "?"))
	var ids := {}
	var moves: Dictionary = record.get("moves", {})
	for entry: Variant in record.get("arc", []):
		if not entry is Dictionary:
			problems.append("Staff %s has a beat that is not an object." % label)
			continue
		var beat: Dictionary = entry
		var id := str(beat.get("id", ""))
		var at := "Staff %s's beat %s" % [label, id]
		if id.is_empty() or ids.has(id):
			problems.append("Staff %s has a beat with no id, or one used twice." % label)
		ids[id] = true
		if beat.has("waits_for") and not WAITS_FOR.has(str(beat["waits_for"])):
			problems.append("%s waits for an unknown system." % at)
		for key: Variant in beat.get("when", {}):
			if not CONDITIONS.has(str(key)):
				problems.append("%s waits for an unknown condition %s." % [at, key])
		var all_effects: Array = [beat.get("effects", {})]
		var choices: Array = beat.get("choices", [])
		if choices.size() > MAX_CHOICES:
			problems.append("%s has more than %d choices." % [at, MAX_CHOICES])
		for choice: Variant in choices:
			all_effects.append((choice as Dictionary).get("effects", {}))
			problems.append_array(_check_lines((choice as Dictionary).get("reply", []), at))
		problems.append_array(_check_lines(beat.get("opening", []), at))
		if (beat.get("opening", []) as Array).is_empty():
			problems.append("%s says nothing." % at)
		for effects: Variant in all_effects:
			for key: Variant in effects:
				if not EFFECTS.has(str(key)):
					problems.append("%s does an unknown thing, %s." % [at, key])
				elif str(key) == "move" and not moves.has(str(effects[key])):
					problems.append("%s fires a move the record lacks, %s." % [at, effects[key]])
				elif str(key) == "add_fixture" and not data.fixtures.has(str(effects[key])):
					problems.append("%s adds an unknown fixture, %s." % [at, effects[key]])
				elif str(key) == "take_on_successor" and not SUCCESSORS.has(str(effects[key])):
					problems.append("%s takes on an unknown successor, %s." % [at, effects[key]])
		var with_id := str(beat.get("with", ""))
		if not with_id.is_empty() and data.adventurer_def(with_id).is_empty():
			problems.append("%s is with %s, who is not in the cast." % [at, with_id])
	for ask: Variant in (record.get("talk", {}) as Dictionary).get("asks", []):
		var asked: Dictionary = ask
		for key: Variant in asked.get("when", {}):
			if not CONDITIONS.has(str(key)):
				problems.append("Staff %s's ask %s waits for an unknown condition %s." % [label, asked.get("id", "?"), key])
		if asked.has("move") and not moves.has(str(asked["move"])):
			problems.append("Staff %s's ask %s fires a move the record lacks." % [label, asked.get("id", "?")])
		problems.append_array(_check_lines(asked.get("reply", []), "Staff %s's ask %s" % [label, asked.get("id", "?")]))
	return problems


static func _check_lines(lines: Variant, at: String) -> Array[String]:
	var problems: Array[String] = []
	for line: Variant in lines:
		if not line is Dictionary or not SPEAKERS.has(str((line as Dictionary).get("speaker", ""))) \
				or str((line as Dictionary).get("text", "")).is_empty():
			problems.append("%s has a line with no speaker or no words." % at)
	return problems
