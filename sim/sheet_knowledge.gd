class_name SheetKnowledge
extends RefCounted
## What the clerk knows of an adventurer, and how the guild comes to know it
## (dispatch puzzle K6; brief 11; redesign 4). Switch: sheet.knowledge.
##
## A skill on the clerk's sheet is proven, claimed or blank (Skills, K0).
## Four things prove one at its true level: the guild card after a job (K4,
## Beats), the yard master's bout at sign-up, a room trial, and a sheet's
## skills_proven before the game. A stone proves none: it reads attributes.
##
##   Stones (data/stones.json): the plain stone reads the six attributes
##       exactly as a sign-up is stamped, for nothing. Better stones read
##       them again later, for a fee (cost) or for a clerk of rank
##       (rank_needed). Someone whose sheet has an odd_reading reads as its
##       words for the attributes it names, whichever stone is used.
##   The bout (data/trials.json, "bout"): as a sign-up is stamped, the keeper
##       of its room proves every skill of its tag. No segment, no fee.
##   Trials (data/trials.json, "rooms"; tuning trials): send_to_room with
##       purpose "trial" and a skill: the room the skill's tag names, a
##       booking, trials.fee from the desk budget, trials.days in the room;
##       the night it ends, the skill is proven and the keeper files a
##       report. They may refuse, as for any room.
##
## With the switch off nothing here happens, nothing is refused that was not,
## and no view gains a key.

## The rooms a trial or the bout can be held in: those with a keeper and
## bookings (Simulation.bookings_left).
const ROOMS: Array[String] = ["yard", "magic", "testing"]


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("sheet.knowledge"))


# --- Stones ------------------------------------------------------------------


## data/stones.json's stones, in file order.
static func stones_of(data: GameData) -> Array:
	var list: Variant = data.appraisal_stones.get("appraisal_stones", [])
	return list if list is Array else []


## A stone's record, or {}.
static func stone(data: GameData, stone_id: String) -> Dictionary:
	for def: Variant in stones_of(data):
		if def is Dictionary and str((def as Dictionary).get("id", "")) == stone_id:
			return def
	return {}


## The stone held at sign-up, or {}.
static func sign_up_stone(data: GameData) -> Dictionary:
	for def: Variant in stones_of(data):
		if def is Dictionary and bool((def as Dictionary).get("at_sign_up", false)):
			return def
	return {}


## A sheet's odd reading: {"attributes": [...], "text"}, or {}.
static func odd_reading(sheet: Dictionary) -> Dictionary:
	var odd: Variant = sheet.get("odd_reading", {})
	return odd if odd is Dictionary else {}


## Reads someone with a stone: each attribute it reads, exactly as it stands
## today (Adventurer.attribute, a condition's mark included), or the odd
## reading's words for one their sheet names. Writes the file; returns nothing.
static func read_with(sim: Simulation, adventurer: Adventurer, def: Dictionary) -> void:
	var odd := odd_reading(adventurer.sheet)
	var odd_ones: Array = odd.get("attributes", [])
	for attribute: Variant in def.get("reads", []):
		var name_of := str(attribute)
		var entry := {"day": sim.calendar.day, "by": str(def.get("id", ""))}
		if odd_ones.has(name_of):
			entry["odd"] = str(odd.get("text", ""))
		else:
			entry["score"] = adventurer.attribute(name_of, sim.tuning)
		adventurer.attribute_knowledge[name_of] = entry


## Why the desk cannot use a stone today ("" if it can): the clerk's rank, or
## the budget.
static func stone_refusal(sim: Simulation, def: Dictionary) -> String:
	var refused: Dictionary = _words(sim.data).get("refused", {})
	var name_of := mid_sentence(str(def.get("name", "")))
	var needed := int(def.get("rank_needed", 0))
	if sim.clerk_rank < needed:
		return str(refused.get("rank", "")).format({"title": str(Career.rank_def(sim, needed).get("title", "")),
			"stone": name_of})
	if not sim.money.can_afford(int(def.get("cost", 0))):
		return str(refused.get("budget", "")).format({"stone": name_of})
	return ""


## The action: reads someone in town again with a stone other than the
## sign-up stone. Stamped (free while the day is in segments); the desk pays
## the stone's cost.
static func read_stone(sim: Simulation, adventurer_id: String, stone_id: String) -> Dictionary:
	sim._record("read_stone", [adventurer_id, stone_id])
	if sim.campaign_over:
		return sim._refuse(Simulation.CAMPAIGN_OVER)
	var refused: Dictionary = _words(sim.data).get("refused", {})
	if not on(sim.tuning):
		return sim._refuse(str(refused.get("off", "")))
	var def := stone(sim.data, stone_id)
	if def.is_empty():
		return sim._refuse(str(refused.get("no_stone", "")))
	if bool(def.get("at_sign_up", false)):
		return sim._refuse(str(refused.get("sign_up_stone", "")))
	var adventurer := sim.find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.on_roster or not adventurer.alive or adventurer.place != Adventurer.Place.IN_TOWN:
		return sim._refuse(str(refused.get("not_here", "")).format(
			{"name": adventurer.name if adventurer != null else adventurer_id}))
	var why := stone_refusal(sim, def)
	if not why.is_empty():
		return sim._refuse(why)
	if not sim._stamp("read_stone"):
		return sim._refuse(Simulation.NO_SLOTS)
	var cost := int(def.get("cost", 0))
	if cost > 0:
		sim.money.spend(cost)
		sim._current_week().spending += cost
	read_with(sim, adventurer, def)
	sim._log(str(_words(sim.data).get("stone_read", "")).format({"name": adventurer.name,
		"stone": mid_sentence(str(def.get("name", "")))}))
	return sim._done({"adventurer_id": adventurer.id})


# --- Sign-up and the start -----------------------------------------------------


## With the switch on, everyone on the roster when the campaign starts has
## the sign-up stone's reading on file from day one. The bout is not theirs:
## they signed before it, and what the guild has seen of their skills is what
## their sheets' skills_proven say (K-3).
static func at_start(sim: Simulation) -> void:
	if not on(sim.tuning):
		return
	var plain := sign_up_stone(sim.data)
	if plain.is_empty():
		return
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.on_roster:
			read_with(sim, adventurer, plain)


## As a sign-up is stamped, with the switch on: the sign-up stone reads them
## and the bout proves its tag's skills.
static func at_sign_up(sim: Simulation, adventurer: Adventurer) -> void:
	if not on(sim.tuning):
		return
	var plain := sign_up_stone(sim.data)
	if not plain.is_empty():
		read_with(sim, adventurer, plain)
	bout(sim, adventurer)


## The bout at sign-up: each skill of the bout's tag proven at its true
## level, by "bout", and the keeper's report on the file. Nothing if nobody
## keeps the room.
static func bout(sim: Simulation, adventurer: Adventurer) -> void:
	var def: Variant = sim.data.trials.get("bout", {})
	if not def is Dictionary:
		return
	var tag := str((def as Dictionary).get("tag", ""))
	var keeper := sim._staff(sim._keeper_id(str((def as Dictionary).get("room", ""))))
	if tag.is_empty() or keeper == null:
		return
	var words := _words(sim.data)
	var lines: Array[String] = []
	for skill_id: String in Skills.for_tag(sim.data, tag):
		var level := Skills.level(adventurer, skill_id)
		adventurer.skill_knowledge[skill_id] = Skills.entry(Skills.PROVEN, level, sim.calendar.day, "bout")
		if level > 0:
			lines.append(str(words.get("bout_line", "")).format({"skill": skill_name(sim.data, skill_id), "level": level}))
	if lines.is_empty():
		lines.append(str(words.get("bout_none", "")))
	adventurer.reports.push_front({"day": sim.calendar.day, "kind": "bout", "by": keeper.short_name,
		"title": str(words.get("bout_title", "")), "lines": lines})


# --- Trials ------------------------------------------------------------------


## The room a skill is tried in, by its tag, or "".
static func trial_room(data: GameData, skill_id: String) -> String:
	var rooms: Variant = data.trials.get("rooms", {})
	return str((rooms as Dictionary).get(Skills.tag_of(data, skill_id), "")) if rooms is Dictionary else ""


## send_to_room(adventurer_id, room, "trial", skill_id), after the record.
static func send_to_trial(sim: Simulation, adventurer_id: String, where: String, skill_id: String) -> Dictionary:
	var data := sim.data
	var refused: Dictionary = _words(data).get("refused", {})
	if not on(sim.tuning):
		return sim._refuse(str(refused.get("off", "")))
	if Skills.def_of(data, skill_id).is_empty():
		return sim._refuse(str(refused.get("no_skill", "")))
	var skill := skill_name(data, skill_id)
	var room := trial_room(data, skill_id)
	if room.is_empty() or room != where:
		return sim._refuse(str(refused.get("wrong_room", "")).format({"skill": skill, "room": room_words(room)}))
	var keeper_id := sim._keeper_id(room)
	if sim._staff(keeper_id) == null:
		return sim._refuse(str(refused.get("no_keeper", "")).format({"room": room_words(room)}))
	var adventurer := sim.find_adventurer(adventurer_id)
	if adventurer == null or not adventurer.is_offered(sim.knowledge):
		return sim._refuse(str(refused.get("not_free", "")).format(
			{"name": adventurer.name if adventurer != null else adventurer_id}))
	if not adventurer.trial.is_empty():
		return sim._refuse(str(refused.get("on_trial", "")).format({"name": adventurer.name}))
	var fee := sim.tuning.get_int("trials.fee")
	if not sim.money.can_afford(fee):
		return sim._refuse(str(refused.get("trial_budget", "")))
	if sim.bookings_left(room) <= 0:
		return sim._refuse(Simulation.BOOKED)
	if not sim._stamp("send_to_room"):
		return sim._refuse(Simulation.NO_SLOTS)
	var answer := Requests.follows(adventurer, room, "trial", sim.rng_seed, sim.calendar.day, sim.tuning, keeper_id)
	if not answer["follows"]:
		return sim._turned_away(adventurer, room, "trial", room_words(room),
			str(_words(data).get("trial_title", "")).format({"skill": skill}), "sit a trial of %s" % skill)
	sim.money.spend(fee)
	sim._current_week().spending += fee
	sim._take_booking(room)
	var day := sim.calendar.day
	var days := maxi(1, sim.tuning.get_int("trials.days"))
	adventurer.trial = {"skill": skill_id, "room": room, "keeper": keeper_id, "booked": day, "ends": day + days - 1}
	adventurer.busy_until = maxi(adventurer.busy_until, day + days)
	adventurer.room_today = room
	sim._log(str(_words(data).get("trial_sent", "")).format({"name": adventurer.name, "room": room_words(room),
		"skill": skill, "keeper": sim._staff(keeper_id).short_name}))
	return sim._done({"room": room, "trial": adventurer.trial.duplicate()})


## The night step: each trial that ends today proves its skill at its true
## level, by "trial", and its keeper files a report. Someone gone from town
## by then has nothing filed.
static func night(sim: Simulation) -> void:
	if not on(sim.tuning):
		return
	var words := _words(sim.data)
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.trial.is_empty() or int(adventurer.trial.get("ends", 0)) > sim.calendar.day:
			continue
		var booked := adventurer.trial
		adventurer.trial = {}
		var skill_id := str(booked.get("skill", ""))
		var skill := skill_name(sim.data, skill_id)
		if not adventurer.alive or not adventurer.on_roster or adventurer.place != Adventurer.Place.IN_TOWN:
			sim._carried_log.append(str(words.get("trial_gone", "")).format({"name": adventurer.name, "skill": skill}))
			continue
		var level := Skills.level(adventurer, skill_id)
		adventurer.skill_knowledge[skill_id] = Skills.entry(Skills.PROVEN, level, sim.calendar.day, "trial")
		var keeper := sim._staff(str(booked.get("keeper", "")))
		var by := keeper.short_name if keeper != null else room_words(str(booked.get("room", "")))
		adventurer.reports.push_front({"day": sim.calendar.day, "kind": "trial", "by": by,
			"title": str(words.get("trial_title", "")).format({"skill": skill}),
			"lines": [str(words.get("trial_line", "")).format({"skill": skill, "level": level,
				"room": room_words(str(booked.get("room", "")))})]})
		sim._carried_log.append(str(words.get("trial_done", "")).format({"keeper": by, "name": adventurer.name,
			"skill": skill, "level": level}))


# --- Views -------------------------------------------------------------------


## The skills they could be sent to a trial of, for the Send to chit: each
## not yet proven, claimed ones first, then blank, in the table's order:
## {"skill", "name", "state", "room", "room_words", "fee", "keeper", "text",
## "detail"}. Empty
## with the switch off or for someone not free.
static func trial_options(sim: Simulation, adventurer_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var adventurer := sim.find_adventurer(adventurer_id)
	if not on(sim.tuning) or adventurer == null or not adventurer.trial.is_empty():
		return out
	var words := _words(sim.data)
	var fee := sim.tuning.get_int("trials.fee")
	var days := maxi(1, sim.tuning.get_int("trials.days"))
	var days_words := str((words.get("trial_days", {}) as Dictionary).get("one" if days == 1 else "more", "")).format({"days": days})
	for state: String in [Skills.CLAIMED, "blank"]:
		for skill_id: String in sim.data.skill_order:
			var room := trial_room(sim.data, skill_id)
			if room.is_empty() or Skills.state_of(adventurer, skill_id) != state:
				continue
			var name_of := skill_name(sim.data, skill_id)
			var keeper := sim._staff(sim._keeper_id(room))
			var keeper_name := keeper.short_name if keeper != null else ""
			out.append({"skill": skill_id, "name": name_of, "state": state, "room": room, "room_words": room_words(room),
				"fee": fee, "keeper": keeper_name,
				"text": str((words.get("trial_option", {}) as Dictionary).get(state, "")).format({"skill": name_of}),
				"detail": str(words.get("trial_detail", "")).format({"skill": name_of, "room": room_words(room),
					"keeper": keeper_name, "fee": fee, "days": days_words})})
	return out


## The stones the desk could read them with again, for the file: {"id",
## "name", "cost", "text", "option", "ready", "why"}. Empty with the switch off.
static func stone_options(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not on(sim.tuning):
		return out
	var words := _words(sim.data)
	for def: Variant in stones_of(sim.data):
		if not def is Dictionary or bool((def as Dictionary).get("at_sign_up", false)):
			continue
		var cost := int((def as Dictionary).get("cost", 0))
		var why := stone_refusal(sim, def)
		out.append({"id": str(def["id"]), "name": str(def["name"]), "cost": cost, "text": str(def.get("text", "")),
			"option": str(words.get("stone_option" if cost > 0 else "stone_option_free", "")).format(
				{"stone": str(def["name"]), "cost": cost}),
			"ready": why.is_empty(), "why": why})
	return out


## A file's part for Simulation.adventurer_view, with the switch on: the six
## attributes as the stones read them, {"attribute_rows": [{"id", "name",
## "score" (-1 if no stone has read it), "odd" (its words, or ""), "read"
## (when and with what, or "")}], "attributes_heading", "attributes_read"
## (the newest reading in words), "stone_options": stone_options(), "stones_heading"}. Only what is
## on file: an attribute is never shown that no stone has read.
static func file(adventurer: Adventurer, sim: Simulation) -> Dictionary:
	if not on(sim.tuning):
		return {}
	var words := _words(sim.data)
	var names: Dictionary = words.get("attribute_names", {})
	var rows: Array[Dictionary] = []
	var newest := {}
	for attribute: String in Attributes.NAMES:
		var known: Variant = adventurer.attribute_knowledge.get(attribute)
		var row := {"id": attribute, "name": str(names.get(attribute, attribute.capitalize())), "score": -1, "odd": "", "read": ""}
		if known is Dictionary:
			row["score"] = int((known as Dictionary).get("score", -1))
			row["odd"] = str((known as Dictionary).get("odd", ""))
			row["read"] = read_words(sim.data, known)
			if newest.is_empty() or int(known["day"]) >= int(newest["day"]):
				newest = known
		rows.append(row)
	return {"attribute_rows": rows, "attributes_heading": str(words.get("attributes_heading", "")),
		"attributes_read": read_words(sim.data, newest) if not newest.is_empty() else str(words.get("not_read", "")),
		"stone_options": stone_options(sim), "stones_heading": str(words.get("stones_heading", ""))}


## "Read with the plain stone on day 3."
static func read_words(data: GameData, known: Dictionary) -> String:
	var def := stone(data, str(known.get("by", "")))
	var name_of := str(def.get("name", known.get("by", ""))) if not def.is_empty() else str(known.get("by", ""))
	return str(_words(data).get("read_with", "")).format({"stone": mid_sentence(name_of), "day": int(known.get("day", 0))})


## How a skill came to be proven, for its line on the file, with the switch
## on: "day 12, the bout". "" for a claimed or blank skill, or with it off.
static func since_words(entry: Variant, data: GameData) -> String:
	if not on(data.tuning) or not entry is Dictionary or str((entry as Dictionary).get("state", "")) != Skills.PROVEN:
		return ""
	var words := _words(data)
	var how := str((words.get("by", {}) as Dictionary).get(str(entry.get("by", "")), entry.get("by", "")))
	return str(words.get("proven_on", "")).format({"day": int(entry.get("day", 0)), "by": how})


## A stone's name as it reads inside a sentence: "the grey stone".
static func mid_sentence(name_of: String) -> String:
	return "the" + name_of.substr(3) if name_of.begins_with("The ") else name_of


static func skill_name(data: GameData, skill_id: String) -> String:
	return str(Skills.def_of(data, skill_id).get("name", skill_id))


static func room_words(room: String) -> String:
	return str(Rooms.NAMES.get(room, room))


## data/reports/knowledge.json.
static func _words(data: GameData) -> Dictionary:
	return data.reports.get("knowledge", {})


# --- Checks ------------------------------------------------------------------


## The stones, the trials, the words and every sheet's odd reading.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var ranks: Variant = data.tuning.value("career.ranks") if data.tuning.has("career.ranks") else []
	var top_rank := (ranks as Array).size() - 1 if ranks is Array else 0
	var seen := {}
	var at_sign_up := 0
	for def: Variant in stones_of(data):
		if not def is Dictionary:
			problems.append("data/stones.json has a stone that is not an object.")
			continue
		var id := str((def as Dictionary).get("id", ""))
		var label := "Stone %s" % (id if not id.is_empty() else "?")
		if id.is_empty():
			problems.append("data/stones.json has a stone with no id.")
		elif seen.has(id):
			problems.append("data/stones.json lists %s twice." % id)
		seen[id] = true
		for field: String in ["name", "text"]:
			if str(def.get(field, "")).strip_edges().is_empty():
				problems.append("%s has no %s." % [label, field])
		var reads: Variant = def.get("reads", [])
		if not reads is Array or (reads as Array).is_empty():
			problems.append("%s reads no attribute." % label)
		else:
			for attribute: Variant in reads:
				if not Attributes.NAMES.has(str(attribute)):
					problems.append("%s reads an unknown attribute: %s." % [label, attribute])
		if int(def.get("cost", 0)) < 0:
			problems.append("%s costs less than nothing." % label)
		if int(def.get("rank_needed", 0)) < 0 or int(def.get("rank_needed", 0)) > top_rank:
			problems.append("%s needs a clerk's rank that career.ranks does not have: %d." % [label, int(def.get("rank_needed", 0))])
		if bool(def.get("at_sign_up", false)):
			at_sign_up += 1
	if not stones_of(data).is_empty() and at_sign_up != 1:
		problems.append("data/stones.json should have one stone held at sign-up, not %d." % at_sign_up)
	problems.append_array(_validate_trials(data))
	for sheet: Dictionary in data.adventurers:
		problems.append_array(_validate_odd(sheet, data))
	if not data.appraisal_stones.is_empty():
		var words := _words(data)
		for key: String in ["attributes_heading", "attribute_names", "read_with", "not_read", "by", "proven_on",
				"bout_title", "bout_line", "bout_none", "trial_title", "trial_line", "trial_gone", "trial_done",
				"trial_sent", "trial_option", "trial_detail", "trial_days", "stones_heading", "stone_option",
				"stone_option_free", "stone_read", "refused"]:
			if not words.has(key):
				problems.append("reports/knowledge.json is missing %s." % key)
	return problems


static func _validate_trials(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	if data.trials.is_empty():
		return problems
	var bout: Variant = data.trials.get("bout", {})
	if not bout is Dictionary or not data.tags.has(str((bout as Dictionary).get("tag", ""))):
		problems.append("data/trials.json's bout should name a known tag.")
	elif not ROOMS.has(str((bout as Dictionary).get("room", ""))):
		problems.append("data/trials.json's bout should be held in one of %s." % ", ".join(PackedStringArray(ROOMS)))
	var rooms: Variant = data.trials.get("rooms", {})
	if not rooms is Dictionary:
		problems.append("data/trials.json's rooms should be an object of tag -> room.")
		return problems
	for tag: String in data.tags:
		if not (rooms as Dictionary).has(tag):
			problems.append("data/trials.json gives no room to try %s in." % tag)
	for tag: Variant in rooms:
		if not data.tags.has(str(tag)):
			problems.append("data/trials.json gives a room to an unknown tag: %s." % tag)
		if not ROOMS.has(str(rooms[tag])):
			problems.append("data/trials.json tries %s in %s, which is not one of %s." % [tag, rooms[tag],
				", ".join(PackedStringArray(ROOMS))])
	return problems


## A sheet's odd reading: the attributes it names, known, and words with no
## number in them, since it stands where a number would.
static func _validate_odd(sheet: Dictionary, _data: GameData) -> Array[String]:
	var problems: Array[String] = []
	if not sheet.has("odd_reading"):
		return problems
	var label := "Adventurer %s's odd_reading" % sheet.get("id", "?")
	var odd: Variant = sheet["odd_reading"]
	if not odd is Dictionary:
		problems.append("%s should be an object with attributes and text." % label)
		return problems
	var names: Variant = (odd as Dictionary).get("attributes", [])
	if not names is Array or (names as Array).is_empty():
		problems.append("%s names no attribute." % label)
	else:
		for attribute: Variant in names:
			if not Attributes.NAMES.has(str(attribute)):
				problems.append("%s names an unknown attribute: %s." % [label, attribute])
	var text := str((odd as Dictionary).get("text", ""))
	if text.strip_edges().is_empty():
		problems.append("%s has no words." % label)
	for digit: String in "0123456789":
		if text.contains(digit):
			problems.append("%s has a number in its words, where the stone gives none." % label)
			break
	return problems
