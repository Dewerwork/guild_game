class_name Questions
extends RefCounted
## They ask the clerk (dialog D7; docs/design/dialog-direction-2026-12-04.md,
## 3.6). Now and then the one thing on someone's mind (OnMind) is a question
## for the clerk: where the clerk is from, what the clerk made of a job,
## whether the clerk has eaten. The clerk answers it with one of two or three
## answers, or says nothing. The answer is kept on the one who asked
## (Adventurer.asked_clerk, PPL-8), with what it was about, and some answers
## come back once in a later chat, in place of their greeting.
##
## A question is one record in data/questions/, one a file:
##   {"id": "<name>", or "<who>.<name>" for one of the cast's own,
##    "who": a cast id, for a question only they ask, in their own voice;
##           without it, anyone who speaks in a voice type
##           (Stances.voice_type: the generated adventurers) may ask it,
##    "about": what of the clerk it asks after ("home", "meals"...), kept with
##             the answer so that what the clerk told two people can be
##             set side by side,
##    "when": {condition: value, ...}   all must hold: a story beat's
##                                      conditions (Story.CONDITIONS) and
##                                      those below
##    "ask": wordings                   how they ask it
##    "silence": wordings               what they say when the clerk says nothing
##    "answers": [{"id", "text", "lands", "reply": wordings,
##                 "later": wordings}]  the clerk's answers: the words, how
##                                      the answer lands with them (LANDS),
##                                      what they say back, and what they say
##                                      when it comes back (optional)
##    "draft"}
## Wordings are a list of variants. In a shared question they may instead be
## {"default": [...], "<voice type>": [...]}: the voice type's when theirs is
## named, else the default. An answer's text is the clerk's words, or
## {"default": "...", "<background>": "..."}: room for the clerk's background
## (TLK-13 to TLK-15), as Lessons has it. Only "default" is said today.
##
## The lines are compiled into the line bank (LineBank, kind "question"), so
## they are chosen, spent and counted as every other line is. Their topics:
## "<id>.ask", "<id>.silence", "<id>.<answer>.reply", "<id>.<answer>.later".
##
## Each person asks a question once, and asks nothing for
## dialog.question_gap_days after asking one. A shared question is not asked
## again in the hall within dialog.question_shared_gap_days of someone else
## asking it. An answer comes back at most once, dialog.question_later_days
## or more after it was given.
##
## The conditions of their own:
##   last_job: {"within_days": n, "tier": a tier or a list}: the last job
##     they came back from (the log's quest_returned) came back within n days,
##     ended so. Its title fills {quest}.
##   days_signed_at_most: n: they signed on at the counter n days ago or
##     fewer (never the roster the clerk found on arriving).
##   asked: a question id (or a name of their own): they asked it before.

const DIR := "res://data/questions"
const FIELDS: Array[String] = ["id", "ask", "silence", "answers"]
const OPTIONAL: Array[String] = ["who", "about", "when", "draft"]
const ANSWER_FIELDS: Array[String] = ["id", "text", "lands", "reply"]
## How an answer lands with them: warm (they like the clerk the better for
## it, dialog.question_warm_liking), plain, or cold (a brush-off,
## dialog.question_cold_liking). Saying nothing is
## dialog.question_silence_liking.
const LANDS: Array[String] = ["warm", "plain", "cold"]
const ANSWER_OPTIONAL: Array[String] = ["later", "draft"]
const OWN_CONDITIONS: Array[String] = ["last_job", "days_signed_at_most", "asked"]
## The most answers the clerk is offered, before saying nothing.
const MOST := 3
## The conversation flag that keeps the question asked, and the answer given.
const FLAG := "question:"
const ANSWER_FLAG := "answer:"
## The line kind (LineBank.KINDS).
const KIND := "question"
## The ways a job ends (the quest_returned event's tier).
const TIERS: Array[String] = ["triumph", "clean_success", "costly_success", "retreat", "bad_failure", "disaster", "wipe_out"]


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("dialog.questions")) and OnMind.on(tuning)


## The question they would ask the clerk today, or {}: none if they have
## brought the clerk something today, or asked a question within
## dialog.question_gap_days. Their own (the cast's) in file order; then, for
## someone who speaks in a voice type, a shared one, in an order of their
## own, so the hall does not all ask the same first.
static func due(sim: Simulation, adventurer: Adventurer) -> Dictionary:
	if not on(sim.tuning) or OnMind.spoken_today(sim, adventurer):
		return {}
	var gap := sim.tuning.get_int("dialog.question_gap_days")
	for entry: Variant in adventurer.asked_clerk.values():
		if sim.calendar.day - int((entry as Dictionary)["day"]) < gap:
			return {}
	# Their own first; the shared ones only for those who speak in a voice
	# type (the cast speak only their own lines).
	var mine: Array[Dictionary] = []
	var shared: Array[Dictionary] = []
	for record: Dictionary in sim.data.questions:
		if str(record.get("who", "")) == adventurer.id:
			mine.append(record)
		elif not record.has("who"):
			shared.append(record)
	if not shared.is_empty() and not Stances.voice_type(sim, adventurer).is_empty():
		shared.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return _order(adventurer.id, str(a["id"])) < _order(adventurer.id, str(b["id"])))
		mine.append_array(shared)
	for record: Dictionary in mine:
		var id := str(record["id"])
		if adventurer.asked_clerk.has(id) or not holds(sim, adventurer, record):
			continue
		if not record.has("who") and _asked_lately(sim, id):
			continue
		return record
	return {}


## A fixed order of the shared questions for one person.
static func _order(person_id: String, question_id: String) -> int:
	return ("%s|%s" % [person_id, question_id]).hash()


## Whether anyone asked this question within dialog.question_shared_gap_days.
static func _asked_lately(sim: Simulation, question_id: String) -> bool:
	var gap := sim.tuning.get_int("dialog.question_shared_gap_days")
	for other: Adventurer in sim.adventurers:
		var entry: Dictionary = other.asked_clerk.get(question_id, {})
		if not entry.is_empty() and sim.calendar.day - int(entry["day"]) < gap:
			return true
	return false


## Whether all of a question's conditions hold for them now.
static func holds(sim: Simulation, adventurer: Adventurer, record: Dictionary) -> bool:
	var when: Dictionary = record.get("when", {})
	var rest := {}
	for key: String in when:
		if not OWN_CONDITIONS.has(key):
			rest[key] = when[key]
	if not rest.is_empty() and not BeatConditions.hold(sim, adventurer, record, rest):
		return false
	for key: String in when:
		if not OWN_CONDITIONS.has(key):
			continue
		var value: Variant = when[key]
		match key:
			"last_job":
				var job := last_job(sim, adventurer.id)
				var tiers: Array = value.get("tier", []) if value.get("tier") is Array else [str(value.get("tier", ""))]
				if job.is_empty() or sim.calendar.day - int(job["day"]) > int(value.get("within_days", 0)) \
						or not tiers.has(str((job["facts"] as Dictionary).get("tier", ""))):
					return false
			"days_signed_at_most":
				# New: signed on with this clerk, never the starting roster.
				if adventurer.signed_day <= 0 or sim.calendar.day - adventurer.signed_day > int(value):
					return false
			"asked":
				if not adventurer.asked_clerk.has(_full_id(str(record.get("who", "")), str(value))):
					return false
	return true


## The last job they came back from: the log's latest quest_returned with
## them in it. {} if none.
static func last_job(sim: Simulation, person_id: String) -> Dictionary:
	var found := sim.events.with(person_id, "quest_returned")
	return found.back() if not found.is_empty() else {}


static func _full_id(who_id: String, name: String) -> String:
	return name if name.contains(".") or who_id.is_empty() else "%s.%s" % [who_id, name]


## The record of a question by id, or {}.
static func find(data: GameData, question_id: String) -> Dictionary:
	for record: Dictionary in data.questions:
		if str(record.get("id", "")) == question_id:
			return record
	return {}


## The question asked in a conversation (its flag), or {}.
static func asked_in(sim: Simulation, conversation: Conversation) -> Dictionary:
	for flag: String in conversation.flags:
		if flag.begins_with(FLAG):
			return find(sim.data, flag.trim_prefix(FLAG))
	return {}


## The answer the clerk gave in a conversation (its flag): its index, -1 for
## saying nothing, or -2 if none yet.
static func answered_in(conversation: Conversation) -> int:
	for flag: String in conversation.flags:
		if flag.begins_with(ANSWER_FLAG):
			return int(flag.trim_prefix(ANSWER_FLAG))
	return -2


## They ask it: kept on them, unanswered until the clerk answers, and the
## day is spent (OnMind). The job it is about, if any, is kept for {quest}.
static func ask(sim: Simulation, adventurer: Adventurer, record: Dictionary, conversation: Conversation) -> void:
	var entry := {"day": sim.calendar.day, "answer": "", "about": str(record.get("about", "")), "later": -1}
	if (record.get("when", {}) as Dictionary).has("last_job"):
		var job := last_job(sim, adventurer.id)
		if not job.is_empty():
			entry["quest"] = str(job["quest"])
	adventurer.asked_clerk[str(record["id"])] = entry
	OnMind.spend_day(sim, adventurer)
	conversation.flags.append(FLAG + str(record["id"]))


## The clerk answers (index into the answers on offer), or says nothing (-1).
static func answer(sim: Simulation, adventurer: Adventurer, conversation: Conversation, index: int) -> void:
	var record := asked_in(sim, conversation)
	if record.is_empty() or answered_in(conversation) != -2:
		return
	conversation.flags.append(ANSWER_FLAG + str(index))
	var answers: Array = record["answers"]
	var entry: Dictionary = adventurer.asked_clerk.get(str(record["id"]), {})
	if index >= 0 and index < answers.size() and not entry.is_empty():
		entry["answer"] = str((answers[index] as Dictionary)["id"])
	var lands := str((answers[index] as Dictionary)["lands"]) if index >= 0 and index < answers.size() else "silence"
	sim._talk_bond(adventurer, "liking", sim.tuning.get_int("dialog.question_%s_liking" % lands))


## The clerk's words for an answer: its text, or its default where it is
## keyed by background (TLK-13 to TLK-15, not built yet).
static func answer_text(answer: Dictionary) -> String:
	var text: Variant = answer.get("text", "")
	if text is Dictionary:
		return str((text as Dictionary).get("default", ""))
	return str(text)


## An answer of theirs that comes back today, in place of their greeting:
## [question id, answer id] for the oldest answer with a "later" not yet said,
## given dialog.question_later_days or more ago. [] if none.
static func later_due(sim: Simulation, adventurer: Adventurer) -> Array:
	if not on(sim.tuning):
		return []
	var wait := sim.tuning.get_int("dialog.question_later_days")
	var best: Array = []
	var best_day := 1 << 30
	for id: Variant in adventurer.asked_clerk:
		var entry: Dictionary = adventurer.asked_clerk[id]
		if str(entry["answer"]).is_empty() or int(entry["later"]) >= 0 or sim.calendar.day - int(entry["day"]) < wait:
			continue
		var record := find(sim.data, str(id))
		var given := _answer_of(record, str(entry["answer"]))
		if given.is_empty() or not given.has("later") or int(entry["day"]) >= best_day:
			continue
		best = [str(id), str(entry["answer"])]
		best_day = int(entry["day"])
	return best


static func _answer_of(record: Dictionary, answer_id: String) -> Dictionary:
	for answer: Variant in record.get("answers", []):
		if answer is Dictionary and str((answer as Dictionary).get("id", "")) == answer_id:
			return answer
	return {}


## The words a question's lines are filled with: the job it is about.
static func values(sim: Simulation, adventurer: Adventurer, question_id: String) -> Dictionary:
	var entry: Dictionary = adventurer.asked_clerk.get(question_id, {})
	var quest_id := str(entry.get("quest", ""))
	return {"quest": sim.quest_title(quest_id) if not quest_id.is_empty() else ""}


## A question's lines as line definitions for the bank (LineBank): one for
## each part and voice, with its topic, id and conditions.
static func lines_of(record: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var id := str(record.get("id", ""))
	var draft := bool(record.get("draft", false))
	var parts: Array = [["ask", record.get("ask", [])], ["silence", record.get("silence", [])]]
	for answer: Variant in record.get("answers", []):
		if not answer is Dictionary:
			continue
		var answer_id := str((answer as Dictionary).get("id", ""))
		parts.append(["%s.reply" % answer_id, (answer as Dictionary).get("reply", [])])
		if (answer as Dictionary).has("later"):
			parts.append(["%s.later" % answer_id, (answer as Dictionary)["later"]])
	for part: Array in parts:
		var topic := "%s.%s" % [id, part[0]]
		var wordings: Variant = part[1]
		if wordings is Dictionary:
			for voice: Variant in wordings:
				var def := {"id": "question.%s" % topic, "kind": KIND, "topic": topic, "text": wordings[voice], "draft": draft}
				if str(voice) != "default":
					def["id"] = "question.%s.%s" % [topic, voice]
					def["when"] = [{"voice": str(voice)}]
				out.append(def)
		else:
			out.append({"id": "question.%s" % topic, "kind": KIND, "topic": topic, "text": wordings, "draft": draft})
	return out


## Counts of the written content, for the README and the report:
## {"questions", "own", "lines", "drafts"}.
static func counts(data: GameData) -> Dictionary:
	var lines := 0
	var drafts := 0
	var own := 0
	for record: Dictionary in data.questions:
		drafts += 1 if bool(record.get("draft", false)) else 0
		own += 1 if record.has("who") else 0
		for def: Dictionary in lines_of(record):
			lines += (def["text"] as Array).size() if def["text"] is Array else 1
		lines += (record.get("answers", []) as Array).size()
	return {"questions": data.questions.size(), "own": own, "lines": lines, "drafts": drafts}


## Every problem with the questions, in plain words.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var cast := {}
	var ids := {}
	for sheet: Dictionary in data.adventurers:
		cast[str(sheet.get("id", ""))] = sheet
		ids[str(sheet.get("id", ""))] = true
	var voices := data.voices.map(func(record: Dictionary) -> String: return str(record.get("id", "")))
	var seen := {}
	for record: Dictionary in data.questions:
		var id := str(record.get("id", ""))
		var where := "Question %s" % id
		for field: String in FIELDS:
			if not record.has(field):
				problems.append("%s has no %s." % [where, field])
		for key: Variant in record:
			if not FIELDS.has(str(key)) and not OPTIONAL.has(str(key)):
				problems.append("%s has unknown field %s." % [where, key])
		if seen.has(id):
			problems.append("%s is there twice." % where)
		seen[id] = true
		var who := str(record.get("who", ""))
		var shared := not record.has("who")
		if not shared and not cast.has(who):
			problems.append("%s is for %s, who is not one of the hand-written cast." % [where, who])
			continue
		if not shared and (id.get_slice(".", 0) != who or id.get_slice_count(".") != 2):
			problems.append("%s should be named <who>.<name>, as %s.<name>." % [where, who])
		if shared and id.contains("."):
			problems.append("%s is shared, so its id has no dot." % where)
		var when: Variant = record.get("when", {})
		if not when is Dictionary:
			problems.append("%s has conditions that are not an object." % where)
		else:
			problems.append_array(_validate_own(where, when as Dictionary, data, who))
			var rest := {}
			for key: String in when:
				if not OWN_CONDITIONS.has(key):
					rest[key] = when[key]
			problems.append_array(Story._validate_conditions(where, rest, data, ids, cast.get(who, {})))
		for part: String in ["ask", "silence"]:
			problems.append_array(_validate_wordings("%s's %s" % [where, part], record.get(part), shared, voices))
		var answers: Variant = record.get("answers", [])
		if not answers is Array or (answers as Array).size() < 2 or (answers as Array).size() > MOST:
			problems.append("%s needs two or three answers." % where)
			continue
		var answer_ids := {}
		for answer: Variant in answers:
			if not answer is Dictionary:
				problems.append("%s has an answer that is not an object." % where)
				continue
			var said := answer as Dictionary
			var answer_id := str(said.get("id", ""))
			var at := "%s's answer %s" % [where, answer_id]
			for field: String in ANSWER_FIELDS:
				if not said.has(field):
					problems.append("%s has no %s." % [at, field])
			for key: Variant in said:
				if not ANSWER_FIELDS.has(str(key)) and not ANSWER_OPTIONAL.has(str(key)):
					problems.append("%s has unknown field %s." % [at, key])
			if answer_id.is_empty() or answer_id.contains(".") or answer_ids.has(answer_id):
				problems.append("%s needs an id of its own, with no dot." % at)
			answer_ids[answer_id] = true
			var text: Variant = said.get("text", "")
			if text is Dictionary and not (text as Dictionary).has("default"):
				problems.append("%s's words are keyed by background and need a \"default\"." % at)
			elif not text is Dictionary and str(text).strip_edges().is_empty():
				problems.append("%s has no words." % at)
			if not LANDS.has(str(said.get("lands", ""))):
				problems.append("%s needs lands: %s." % [at, ", ".join(PackedStringArray(LANDS))])
			problems.append_array(_validate_wordings("%s's reply" % at, said.get("reply"), shared, voices))
			if said.has("later"):
				problems.append_array(_validate_wordings("%s's later" % at, said["later"], shared, voices))
	return problems


static func _validate_wordings(where: String, wordings: Variant, shared: bool, voices: Array) -> Array[String]:
	var problems: Array[String] = []
	if wordings is Dictionary:
		if not shared:
			problems.append("%s is keyed by voice type; one of the cast speaks in their own voice." % where)
			return problems
		if not (wordings as Dictionary).has("default"):
			problems.append("%s is keyed by voice type and needs a \"default\"." % where)
		for voice: Variant in wordings:
			if str(voice) != "default" and not voices.has(str(voice)):
				problems.append("%s names voice type %s, which data/voices/ does not have." % [where, voice])
			problems.append_array(_validate_list(where, (wordings as Dictionary)[voice]))
		return problems
	return _validate_list(where, wordings)


static func _validate_list(where: String, list: Variant) -> Array[String]:
	var problems: Array[String] = []
	if not list is Array or (list as Array).is_empty():
		problems.append("%s has no wordings." % where)
		return problems
	for text: Variant in list:
		if str(text).strip_edges().is_empty():
			problems.append("%s has an empty wording." % where)
	return problems


static func _validate_own(where: String, when: Dictionary, data: GameData, who: String) -> Array[String]:
	var problems: Array[String] = []
	for key: String in when:
		if not OWN_CONDITIONS.has(key):
			continue
		var value: Variant = when[key]
		match key:
			"last_job":
				if not value is Dictionary or not (value as Dictionary).has("within_days") or not (value as Dictionary).has("tier"):
					problems.append("%s needs last_job {\"within_days\", \"tier\"}." % where)
					continue
				var tiers: Array = value["tier"] if value["tier"] is Array else [value["tier"]]
				for tier: Variant in tiers:
					if not TIERS.has(str(tier)):
						problems.append("%s waits on a job ended %s, which is not a way a job ends." % [where, tier])
			"days_signed_at_most":
				if not (value is int or value is float):
					problems.append("%s: days_signed_at_most is a number." % where)
			"asked":
				if find(data, _full_id(who, str(value))).is_empty():
					problems.append("%s waits on question %s, which there is not." % [where, value])
	return problems
