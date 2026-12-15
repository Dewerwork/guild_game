class_name SkillTraining
extends RefCounted
## Training a skill (dispatch puzzle K8; brief 13; redesign 2.1 and 14).
## Switch: rooms.automatic, as for the infirmary that runs itself (Infirmary).
##
## Training is one choice: train(adventurer, skill). Any skill, in their
## class or not; time is the only cost. They go to the room the skill's tag
## names (data/trials.json's rooms, the same table as K6's trials: the yard,
## the Magic Room for the casters' skills, the Testing Room), with no stamp,
## no segment, no booking and no fee, and stay there
## training.days_per_level days. The night the last of them ends, the skill
## rises a level (Skills.raise) and is proven at its new level, by
## "training", and the room's keeper, if it has one, files a report. They
## may refuse to go, as for any room. Someone gone from town by then has
## nothing filed. A skill already at skills.max_level rises no further and
## is proven where it is: a refusal would tell the clerk a level nothing
## has proven.
##
## With the switch on, the old order to train at a focus for weeks
## (send_to_room with purpose "train", rooms phase R5) is refused; what
## people train in the yard of their own accord goes on as before.
##
## The clerk is shown only what is on file: a skill's state and the level
## the file gives it, never its true level.


static func on(tuning: Tuning) -> bool:
	return Infirmary.on(tuning)


## The room a skill is trained in, by its tag (data/trials.json's rooms), or "".
static func room_for(data: GameData, skill_id: String) -> String:
	return SheetKnowledge.trial_room(data, skill_id)


static func _words(data: GameData) -> Dictionary:
	return Infirmary.words_of(data)


## The days a level takes, at least one.
static func days(tuning: Tuning) -> int:
	return maxi(1, tuning.get_int("training.days_per_level"))


## Why they cannot be sent to train this skill, or "".
static func refusal(sim: Simulation, adventurer: Adventurer, skill_id: String) -> String:
	var refused: Dictionary = _words(sim.data).get("refused", {})
	if not on(sim.tuning):
		return str(refused.get("off", ""))
	if Skills.def_of(sim.data, skill_id).is_empty():
		return str(refused.get("no_skill", ""))
	if adventurer == null or not adventurer.is_offered(sim.knowledge):
		return str(refused.get("not_free", "")).format({"name": adventurer.name if adventurer != null else ""})
	if not adventurer.trial.is_empty() or not adventurer.skill_training.is_empty():
		return str(refused.get("in_a_room", "")).format({"name": adventurer.name})
	var room := room_for(sim.data, skill_id)
	if room.is_empty():
		return str(refused.get("no_room", "")).format({"skill": SheetKnowledge.skill_name(sim.data, skill_id)})
	return ""


## The action: sends them to train the skill a level, in its room. Free.
static func train(sim: Simulation, adventurer_id: String, skill_id: String) -> Dictionary:
	sim._record("train", [adventurer_id, skill_id])
	if sim.campaign_over:
		return sim._refuse(Simulation.CAMPAIGN_OVER)
	var adventurer := sim.find_adventurer(adventurer_id)
	var why := refusal(sim, adventurer, skill_id)
	if not why.is_empty():
		return sim._refuse(why)
	var words := _words(sim.data)
	var room := room_for(sim.data, skill_id)
	var skill := SheetKnowledge.skill_name(sim.data, skill_id)
	var keeper_id := sim._keeper_id(room)
	var answer := Requests.follows(adventurer, room, "train", sim.rng_seed, sim.calendar.day, sim.tuning, keeper_id)
	if not answer["follows"]:
		return sim._turned_away(adventurer, room, "train", SheetKnowledge.room_words(room),
			str(words.get("train_title", "")).format({"skill": skill}),
			"train at %s" % SheetKnowledge.mid_sentence(skill))
	var day := sim.calendar.day
	var length := days(sim.tuning)
	adventurer.skill_training = {"skill": skill_id, "room": room, "keeper": keeper_id, "from": day, "ends": day + length - 1}
	adventurer.busy_until = maxi(adventurer.busy_until, day + length)
	adventurer.room_today = room
	sim._log(str(words.get("train_sent", "")).format({"name": adventurer.name, "room": SheetKnowledge.room_words(room),
		"skill": SheetKnowledge.mid_sentence(skill), "days": _days_words(words, length)}))
	DeskVisits.granted_by_stamp(sim, adventurer, "train")
	return sim._done({"room": room, "ends": day + length - 1})


static func _days_words(words: Dictionary, length: int) -> String:
	var forms: Dictionary = words.get("train_days", {})
	return str(forms.get("one" if length == 1 else "more", "")).format({"days": length})


## The night step: each training that ends today raises its skill a level
## (none past skills.max_level), proven where it ends, and the room's keeper
## files a report.
static func night(sim: Simulation) -> void:
	if not on(sim.tuning):
		return
	var words := _words(sim.data)
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.skill_training.is_empty() or int(adventurer.skill_training.get("ends", 0)) > sim.calendar.day:
			continue
		var booked := adventurer.skill_training
		adventurer.skill_training = {}
		var skill_id := str(booked.get("skill", ""))
		var skill := SheetKnowledge.skill_name(sim.data, skill_id)
		if not adventurer.alive or not adventurer.on_roster or adventurer.place != Adventurer.Place.IN_TOWN:
			sim._carried_log.append(str(words.get("train_gone", "")).format({"name": adventurer.name,
				"skill": SheetKnowledge.mid_sentence(skill)}))
			continue
		Skills.raise(adventurer, skill_id, sim.data)
		var level := Skills.level(adventurer, skill_id)
		adventurer.skill_knowledge[skill_id] = Skills.entry(Skills.PROVEN, level, sim.calendar.day, "training")
		var room := str(booked.get("room", ""))
		var keeper := sim._staff(str(booked.get("keeper", "")))
		var by := keeper.short_name if keeper != null else SheetKnowledge.room_words(room)
		adventurer.reports.push_front({"day": sim.calendar.day, "kind": "training", "by": by,
			"title": str(words.get("train_title", "")).format({"skill": skill}),
			"lines": [str(words.get("train_line", "")).format({"skill": skill, "level": level,
				"room": SheetKnowledge.room_words(room)})]})
		sim._carried_log.append(str(words.get("train_done", "")).format({"name": adventurer.name,
			"skill": SheetKnowledge.mid_sentence(skill), "level": level, "by": by}))


# --- Views -------------------------------------------------------------------


## The skills they could be sent to train, for the Send to chit, every one in
## the table's order: {"skill", "name", "tag", "state" ("proven", "claimed" or
## "blank"), "level" (as the file has it, -1 when blank), "room",
## "room_words", "keeper", "text", "detail"}. Empty with the switch off, or
## for someone who could not go today.
static func options(sim: Simulation, adventurer_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var adventurer := sim.find_adventurer(adventurer_id)
	if not on(sim.tuning) or adventurer == null or not adventurer.is_offered(sim.knowledge) \
			or not adventurer.trial.is_empty() or not adventurer.skill_training.is_empty():
		return out
	var words := _words(sim.data)
	var length := _days_words(words, days(sim.tuning))
	for skill_id: String in sim.data.skill_order:
		var room := room_for(sim.data, skill_id)
		if room.is_empty():
			continue
		var name_of := SheetKnowledge.skill_name(sim.data, skill_id)
		var state := Skills.state_of(adventurer, skill_id)
		var known: Variant = adventurer.skill_knowledge.get(skill_id)
		var level := int((known as Dictionary)["level"]) if known is Dictionary else -1
		var keeper := sim._staff(sim._keeper_id(room))
		var keeper_name := keeper.short_name if keeper != null else ""
		var text_forms: Dictionary = words.get("train_option", {})
		out.append({"skill": skill_id, "name": name_of, "tag": Skills.tag_of(sim.data, skill_id), "state": state,
			"level": level, "room": room, "room_words": SheetKnowledge.room_words(room), "keeper": keeper_name,
			"text": str(text_forms.get(state, text_forms.get("blank", ""))).format({"skill": name_of, "level": level}),
			"detail": str(words.get("train_detail" if keeper != null else "train_detail_alone", "")).format(
				{"skill": SheetKnowledge.mid_sentence(name_of), "room": SheetKnowledge.room_words(room),
					"keeper": keeper_name, "days": length})})
	return out


## The file's line for the training they are on, with the switch on:
## {"skill_training": {"skill", "name", "room_words", "ends", "text"}}, or {}
## ("training" is the old weekly focus's).
static func file(adventurer: Adventurer, sim: Simulation) -> Dictionary:
	if not on(sim.tuning) or adventurer.skill_training.is_empty():
		return {}
	var booked := adventurer.skill_training
	var name_of := SheetKnowledge.skill_name(sim.data, str(booked.get("skill", "")))
	var room := SheetKnowledge.room_words(str(booked.get("room", "")))
	return {"skill_training": {"skill": str(booked.get("skill", "")), "name": name_of, "room_words": room,
		"ends": int(booked.get("ends", 0)),
		"text": str(_words(sim.data).get("training_now", "")).format({"skill": SheetKnowledge.mid_sentence(name_of),
			"room": room, "day": int(booked.get("ends", 0)) + 1})}}


## Why the old order to train at a focus is refused, with the switch on, or "".
static func order_retired(sim: Simulation) -> String:
	if not on(sim.tuning):
		return ""
	return str((_words(sim.data).get("refused", {}) as Dictionary).get("train_order", ""))


## The words training needs.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var words := _words(data)
	for key: String in ["train_title", "train_sent", "train_line", "train_done", "train_gone", "train_detail",
			"train_detail_alone", "training_now"]:
		if str(words.get(key, "")).strip_edges().is_empty():
			problems.append("automatic_rooms.json needs %s." % key)
	for key: String in ["one", "more"]:
		if str((words.get("train_days", {}) as Dictionary).get(key, "")).strip_edges().is_empty():
			problems.append("automatic_rooms.json's train_days needs %s." % key)
	for key: String in [Skills.PROVEN, Skills.CLAIMED, "blank"]:
		if str((words.get("train_option", {}) as Dictionary).get(key, "")).strip_edges().is_empty():
			problems.append("automatic_rooms.json's train_option needs %s." % key)
	var refused: Variant = words.get("refused", {})
	for key: String in ["no_skill", "not_free", "in_a_room", "no_room", "train_order"]:
		if not refused is Dictionary or str((refused as Dictionary).get(key, "")).strip_edges().is_empty():
			problems.append("automatic_rooms.json's refused needs %s." % key)
	return problems
