class_name Lessons
extends RefCounted
## The tutorial week's lessons (docs/design/onboarding-build-brief.md, 6.9).
## Each is a record in data/onboarding/lessons/: the guide, or a room's
## keeper, says a line, marks what they mean, and waits for the clerk to do
## it, early or late or not at all. Nothing is ever locked.
##
## A lesson is "waiting" until its trigger holds and the lessons it comes
## after are settled; then it is "offered" (its line is said), perhaps
## "nudged" once, and at last "done" or "skipped". One is offered at a time.
## A lesson that is done or skipped writes its page into the crib book.
##
## All of it is rules over what the clerk has done and can see: this file
## names no person, quest or lesson. The state lives on Onboarding
## (lesson_state), so it is saved with it; everything here is a function.

const WAITING := "waiting"
const OFFERED := "offered"
const NUDGED := "nudged"
const DONE := "done"
const SKIPPED := "skipped"
const STATES: Array[String] = [WAITING, OFFERED, NUDGED, DONE, SKIPPED]

## Every kind of condition a trigger or a done_when may use, and what each
## is true of.
const CONDITIONS := {
	"always": "always",
	"day_start": "from the first slot of the lesson's day",
	"day_ended": "the day is ending",
	"mode_chosen": "the clerk has answered the guide's first question",
	"action": "the clerk has taken the action (arg) today, or ever; may name a quest, a party role, a person's role, or text its arguments hold",
	"seen": "the clerk has looked at the thing (arg) on the screen",
	"talked": "the clerk has asked something of, or answered, the person in the role (arg)",
	"asked_twice": "the clerk asked the person in the role (arg) two things on one day",
	"asked_about_job": "the clerk asked the person in the role (arg) about work or a job",
	"ducked_out": "someone the clerk talked to today has no patience left",
	"noted": "the clerk wrote in a file today",
	"client_detail": "the clerk asked the quest's (arg) client the question that turns up its hidden detail",
	"refused_request": "the clerk turned a request at the desk down",
	"request_open": "someone is waiting at the desk with a request; with arg, the person in that role",
	"client_waiting": "the quest's (arg) client is at the counter; with no arg, anyone's",
	"applicant_waiting": "someone is waiting to sign up",
	"on_board": "the quest's (arg) slip is on the board",
	"posted": "the quest (arg) has been posted",
	"party_returned": "the party in the role, or on the quest, (arg) is waiting for its debrief",
	"party_debriefed": "the party in the role, or on the quest, (arg) has been debriefed",
	"debrief_over": "the debrief of the party in the role, or on the quest, (arg) has been heard and put away",
	"debriefs_waiting": "at least so many (arg) parties are waiting for a debrief",
	"debrief_open": "a debrief has been begun and not yet put away",
	"overdue": "the party in the role (arg) is overdue",
	"no_work_left": "no stamped work is on offer and candles remain",
	"staffable": "a posted job, on the board or the desk, has enough people free to send, with start.json's keep_home still left at home",
	"trainable": "someone in town is free and could be sent to train",
	"things_loose": "at least so many (arg) of the guild's things lie on the desk or the counter",
	"last_candle": "the day's last candle is spent",
	"slots_spent": "at least so many (arg) candles are spent today",
	"looked_in": "the clerk looked into the room (arg)",
	"overheard": "the clerk listened in on an exchange",
	"talk_to_hear": "someone at a table is talking today and the clerk has not yet listened in",
	"asked_talk": "the clerk asked someone what the talk is",
	"rumour_about": "someone holds a rumour about the party in the role (arg)",
	"rumour_wrong": "someone in town has the story of the party in the role (arg) wrong, and the file shows it",
	"corrected": "the clerk corrected a rumour from the file",
	"exam_run": "the clerk ran an exam of the person in the role (arg) to its end, by their own moves",
	"recalled": "the clerk used recall",
	"quarrel_open": "the staged quarrel has broken out",
	"quarrel_settled": "the staged quarrel has been mediated",
	"tried_patch": "the clerk has asked someone to patch up a falling-out, whether it took or not",
	"request_answered": "the clerk has answered the request of the person in the role (arg), either way",
	"quota_short": "the week's quota is not yet met",
	"guide_gone": "the guide has left",
	"trader_in": "a tradesperson is at the desk",
	"at_home": "the person in the role (arg) is in town",
	"hurt_known": "the person in the role (arg) has a condition on file",
	"all_of": "every condition in the list (arg) holds",
	"any_of": "any condition in the list (arg) holds",
	"not": "the condition (arg) does not hold",
}
## Every role a lesson, a fallback or a target may name, and the rule that
## picks who it is (Onboarding.role). Never an id.
const ROLES := {
	"veteran_at_home": "the oldest of the starting roster at home on day 1",
	"day1_applicant": "the first applicant waiting on day 1",
	"eager_asker": "whoever asked at the desk for the slip above their rank",
	"overstater": "whoever at home has the highest rank on file that nobody has examined",
	"hurt_of_party_b": "whoever came home hurt with the second of the guide's parties",
	"quarrel_a": "one side of the staged quarrel",
	"quarrel_b": "the other side of the staged quarrel",
	"rested_at_home": "someone free at home",
	"ambitious_at_home": "someone free at home who would ask to sit an exam",
	"tired_at_home": "someone free at home with nothing wrong with them yet",
	"party_a": "the first of the parties the guide sent before day 1",
	"party_b": "the second of the parties the guide sent before day 1",
}
## Target keys that end in a stamp, which a dry pad will not give.
const STAMPED_PAPERS: Array[String] = ["posting_form", "sign_up_form", "dispatch_form"]
## With the day in segments (K7), the paper whose seal spends one, and its box.
const SPENDING_PAPERS: Array[String] = ["dispatch_form", "press:seal:Stamp"]
## Roles that name a party, not a person.
const PARTY_ROLES: Array[String] = ["party_a", "party_b"]
## The systems a lesson may wait for (requires_system) that are built. A
## lesson that names any other never loads.
const BUILT_SYSTEMS: Array[String] = []
## How long a lesson waits before its nudge, and after it, in candles, when
## its record does not say.
const NUDGE_AFTER := 2
const DROP_AFTER := 3
## The lines a lesson may carry, each by background.
const LINES: Array[String] = ["say", "nudge", "early", "done"]
## A "how" tells the controls: it must name what the hand does.
const HOW_WORDS: Array[String] = ["click", "press", "pick", "drag", "tick", "choose", "type", "turn"]


# --- The records --------------------------------------------------------------------


## The lessons that load: every record whose system, if it names one, is
## built, and that an overlay has not retired ("retired": true, for a lesson
## on something its switch takes away).
static func records(data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for record: Variant in Onboarding.content_of(data).get("lessons", []):
		var needs := str((record as Dictionary).get("requires_system", ""))
		if (needs.is_empty() or BUILT_SYSTEMS.has(needs)) and not bool((record as Dictionary).get("retired", false)):
			out.append(record)
	return out


static func state_of(ob: Onboarding, lesson_id: String) -> String:
	return str((ob.lesson_state.get(lesson_id, {}) as Dictionary).get("state", ""))


static func is_settled(ob: Onboarding, lesson_id: String) -> bool:
	var state := state_of(ob, lesson_id)
	return state == DONE or state == SKIPPED or state.is_empty()


## The lesson being offered now, or {}.
static func offered(ob: Onboarding) -> Dictionary:
	for record: Dictionary in records(ob.sim.data):
		var state := state_of(ob, str(record["id"]))
		if state == OFFERED or state == NUDGED:
			return record
	return {}


## Candles spent since the week began: the lessons' clock. While the day is
## in segments (K7) most stamps are free, so it counts the stamps pressed
## instead: the same count on a day whose every candle is spent.
static func tick(ob: Onboarding) -> int:
	if Segments.on(ob.sim.tuning):
		return ob.stamps
	var calendar := ob.sim.calendar
	return (calendar.day - 1) * calendar.slots_per_day + calendar.slots_per_day - calendar.slots_left


# --- The week ------------------------------------------------------------------------


static func begin(ob: Onboarding) -> void:
	for record: Dictionary in records(ob.sim.data):
		ob.lesson_state[str(record["id"])] = {"state": WAITING, "at": -1}


## Each morning: lessons whose last day has gone by are put away.
static func new_day(ob: Onboarding) -> void:
	var today := ob.sim.calendar.day
	for record: Dictionary in records(ob.sim.data):
		if not is_settled(ob, str(record["id"])) and _last_day(record) > 0 and _last_day(record) < today:
			_finish(ob, record, SKIPPED)


## As a day ends: lessons that end with the day are settled.
static func at_days_end(ob: Onboarding) -> void:
	ob.day_ending = true
	update(ob)
	ob.day_ending = false


## When the tutorial ends: whatever is left is put away.
static func close(ob: Onboarding) -> void:
	for record: Dictionary in records(ob.sim.data):
		if not is_settled(ob, str(record["id"])):
			_finish(ob, record, SKIPPED)
	ob.pointing.clear()


## Reads the clerk's answer to the guide's first question, once it is given,
## from the flag the answer set on the guide: "mode_full", "mode_essentials"
## or "mode_none". In "essentials" every lesson not marked essential is
## skipped at once; in "none", every lesson.
static func read_mode(ob: Onboarding) -> void:
	if not ob.mode.is_empty():
		return
	var member := ob.guide()
	if member == null:
		return
	for mode: String in Onboarding.MODES:
		if member.flags.has("mode_%s" % mode):
			ob.mode = mode
	if ob.mode.is_empty() or ob.mode == "full":
		return
	for record: Dictionary in records(ob.sim.data):
		var lesson_id := str(record["id"])
		if is_settled(ob, lesson_id):
			continue
		if ob.mode == "none" or not bool(record.get("essential", false)):
			_finish(ob, record, SKIPPED)


## After the morning and after every action: lessons are offered, done,
## nudged and dropped.
static func update(ob: Onboarding) -> void:
	if not ob.active:
		return
	read_mode(ob)
	var today := ob.sim.calendar.day
	var now := tick(ob)
	var all := records(ob.sim.data)
	for turn: int in range(4):
		# 1. Offer the next lesson, if none is on offer.
		var newly := false
		var on_offer := offered(ob)
		var on_offer_urgent := bool(on_offer.get("urgent", false))
		if on_offer.is_empty() or not on_offer_urgent:
			for record: Dictionary in all:
				var lesson_id := str(record["id"])
				if state_of(ob, lesson_id) != WAITING or not _is_due(record, today) or not _after_settled(ob, record):
					continue
				# While a lesson is on offer only an urgent one may take its place.
				if not on_offer.is_empty() and not bool(record.get("urgent", false)):
					continue
				if not holds(ob, record.get("trigger", {"kind": "always"})):
					continue
				if not on_offer.is_empty():
					# The lesson it takes over from waits its turn again.
					ob.lesson_state[str(on_offer["id"])] = {"state": WAITING, "at": -1, "said": true}
				var said_before := bool((ob.lesson_state[lesson_id] as Dictionary).get("said", false))
				ob.lesson_state[lesson_id] = {"state": OFFERED, "at": now}
				if not said_before:
					_say(ob, record, "say")
					_begin_step(ob)
				newly = true
				break
		# 2. Mark done whatever is done, offered yet or not.
		var finished := false
		for record: Dictionary in all:
			var lesson_id := str(record["id"])
			var state := state_of(ob, lesson_id)
			if state == DONE or state == SKIPPED or not _has_begun(record, today):
				continue
			if state == WAITING and not _after_settled(ob, record):
				continue
			# A lesson that is only something said is done by being said.
			if state == WAITING and str((record.get("done_when", {}) as Dictionary).get("kind", "")) == "always":
				continue
			if not holds(ob, record.get("done_when", {})):
				continue
			var was_offered := state != WAITING
			_finish(ob, record, DONE)
			if was_offered:
				_say(ob, record, "done")
				finished = true
			elif ob.early_said != now and not _line(record, "early").is_empty():
				# Done before it was asked for: a word for it, one a slot at most.
				ob.early_said = now
				_say(ob, record, "early")
		if not newly and not finished:
			break
	# 3. Nudge the lesson on offer once; later, let it go.
	var open := offered(ob)
	if open.is_empty():
		ob.pointing.clear()
		return
	_advance_steps(ob, open)
	var keys: Variant = _asking(ob, open).get("points_at", open.get("points_at", []))
	ob.pointing = _targets(ob, {"points_at": ["snuffer"] if _out_of_ink(ob, keys) else keys})
	var open_id := str(open["id"])
	var entry: Dictionary = ob.lesson_state[open_id]
	var waited := now - int(entry["at"])
	if str(entry["state"]) == OFFERED and waited >= int(open.get("nudge_after", NUDGE_AFTER)):
		ob.lesson_state[open_id] = {"state": NUDGED, "at": now}
		_say(ob, open, "nudge")
	elif str(entry["state"]) == NUDGED and waited >= int(open.get("drop_after", DROP_AFTER)) and ob.mode == "essentials":
		# Only someone who said they know a desk is left to it. Asked to be
		# shown everything, the lesson waits until done, let go, or the day ends.
		_finish(ob, open, SKIPPED)
		# The next lesson takes its place at once.
		update(ob)


## The stamps the open lessons suggest: for each lesson on offer, or ready
## to be, the candles its record says it asks for.
static func open_stamps(ob: Onboarding) -> int:
	var today := ob.sim.calendar.day
	var count := 0
	for record: Dictionary in records(ob.sim.data):
		var stamps := int(record.get("stamps", 0))
		if stamps <= 0:
			continue
		var state := state_of(ob, str(record["id"]))
		if state == OFFERED or state == NUDGED:
			count += stamps
		elif state == WAITING and _is_due(record, today) and _after_settled(ob, record) \
				and holds(ob, record.get("trigger", {"kind": "always"})):
			count += stamps
	return count


static func _finish(ob: Onboarding, record: Dictionary, state: String) -> void:
	var lesson_id := str(record["id"])
	var was := state_of(ob, lesson_id)
	ob.lesson_state[lesson_id] = {"state": state, "at": tick(ob)}
	if was == OFFERED or was == NUDGED:
		ob.pointing.clear()
	var page: Variant = record.get("crib_page", {})
	if page is Dictionary and not str((page as Dictionary).get("title", "")).is_empty():
		for written: Dictionary in ob.crib:
			if written["lesson"] == lesson_id:
				return
		var how: Array[String] = []
		for line: Variant in page.get("steps", []):
			how.append(_filled(ob, record, str(line)))
		ob.crib.append({"lesson": lesson_id, "title": str(page["title"]), "text": str(page.get("text", "")), "steps": how})


## The first day a lesson may be offered or done (0: any day), and the last.
static func _first_day(record: Dictionary) -> int:
	return int(record.get("day", 0))


static func _last_day(record: Dictionary) -> int:
	return int(record.get("until_day", record.get("day", 0)))


static func _has_begun(record: Dictionary, today: int) -> bool:
	return _first_day(record) <= today


static func _is_due(record: Dictionary, today: int) -> bool:
	return _first_day(record) <= today and (_last_day(record) == 0 or today <= _last_day(record))


static func _after_settled(ob: Onboarding, record: Dictionary) -> bool:
	for lesson_id: Variant in record.get("after", []):
		if not is_settled(ob, str(lesson_id)):
			return false
	return true


# --- Steps and the task ---------------------------------------------------------------


## A lesson may be several things done in order: its "steps", each {"task",
## "how", "points_at", "done_when", "say"}. The step now asked for is the
## first not yet done. A lesson with no steps is one step: itself.
static func steps_of(record: Dictionary) -> Array:
	return record.get("steps", [])


static func step_index(ob: Onboarding, record: Dictionary) -> int:
	return mini(int(ob.step_at.get(str(record["id"]), 0)), steps_of(record).size())


## What the lesson asks for now: its current step, or the lesson itself once
## its steps are done (or it has none).
static func _asking(ob: Onboarding, record: Dictionary) -> Dictionary:
	var steps := steps_of(record)
	var at := step_index(ob, record)
	return steps[at] if at < steps.size() else record


## A new step is asked for from here: what is "fresh" comes after this.
static func _begin_step(ob: Onboarding) -> void:
	ob.step_from = {"acts": ob.acts.size(), "seen": ob.seen.size()}
	ob.stuck_for = ""
	ob.stuck_count = 0


## Ticks off the steps of the lesson on offer that are done, in order, and
## says the next step's line if it has one.
static func _advance_steps(ob: Onboarding, record: Dictionary) -> void:
	var steps := steps_of(record)
	var at := step_index(ob, record)
	var moved := false
	# The last step stays until the lesson itself is done.
	while at < steps.size() - 1 and holds(ob, (steps[at] as Dictionary).get("done_when", {})):
		at += 1
		ob.step_at[str(record["id"])] = at
		_begin_step(ob)
		moved = true
	if moved and at < steps.size():
		_say(ob, record, "step", str((steps[at] as Dictionary).get("say", "")))


## What the clerk is asked to do now, for the note on the desk: {"lesson",
## "text" (what), "how" (the controls), "step", "of", "done_today",
## "total_today", "essential"}; {} when nothing is asked.
static func task(ob: Onboarding) -> Dictionary:
	var record := offered(ob)
	if record.is_empty():
		return {}
	var asking := _asking(ob, record)
	# A lesson that is only something she says asks for nothing.
	if str(asking.get("task", record.get("task", ""))).is_empty():
		return {}
	var today := ob.sim.calendar.day
	var done := 0
	var total := 0
	for other: Dictionary in records(ob.sim.data):
		if _first_day(other) != today or str(other.get("task", "")).is_empty() and steps_of(other).is_empty():
			continue
		var state := state_of(ob, str(other["id"]))
		if state != SKIPPED:
			total += 1
		if state == DONE:
			done += 1
	var steps := steps_of(record)
	var how := _filled(ob, record, str(asking.get("how", record.get("how", ""))))
	if _out_of_ink(ob, asking.get("points_at", record.get("points_at", []))):
		how = str(ob.start().get("out_of_ink", how))
	return {"lesson": str(record["id"]),
		"text": _filled(ob, record, str(asking.get("task", record.get("task", "")))),
		"how": how,
		"step": mini(step_index(ob, record) + 1, maxi(1, steps.size())), "of": maxi(1, steps.size()),
		"done_today": done, "total_today": total, "essential": bool(record.get("essential", false)),
		"can_let_go": str((record.get("done_when", {}) as Dictionary).get("kind", "")) != "mode_chosen"}


## What the note says when no lesson is on offer, so the clerk is never
## left with nothing to go on: the first of start.json's "standing" records
## whose `when` holds and that can still be done today. {"id", "text",
## "how", "points_at"}; {} when a lesson is on offer or nothing is written.
## It is read fresh each time and kept nowhere.
static func standing(ob: Onboarding) -> Dictionary:
	if not ob.active or ob.mode == "none" or not offered(ob).is_empty():
		return {}
	var sim := ob.sim
	for row: Variant in ob.start().get("standing", []):
		var record: Dictionary = row
		if not holds(ob, record.get("when", {"kind": "always"})):
			continue
		# Placeholders name whoever it is today: the first client waiting,
		# the first job that can be staffed, the first person free to train.
		var slips := ob.spare_slips()
		# Each placeholder stands for a list: a mark for each, the first
		# that can be found on screen winning.
		var fill := {"@client@": [str(sim.intake[0])] if not sim.intake.is_empty() else [],
			"@slip@": slips.slice(0, 1), "@idle@": _idle_all(ob)}
		var keys: Array = []
		var marks: Array[String] = []
		for key: Variant in record.get("points_at", []):
			var text := str(key)
			var hole := ""
			for placeholder: String in fill:
				if text.contains(placeholder):
					hole = placeholder
			if hole.is_empty():
				keys.append(text)
				marks.append_array(_targets(ob, {"points_at": [text]}))
				continue
			for filled: Variant in fill[hole]:
				keys.append(text.replace(hole, str(filled)))
				marks.append(text.replace(hole, str(filled)))
		if _out_of_ink(ob, keys):
			continue
		var how := str(record.get("how", ""))
		if record.has("later") and _more_later(ob):
			how = "%s %s" % [how, record["later"]]
		return {"id": str(record.get("id", "")), "text": _filled(ob, record, str(record.get("task", ""))),
			"how": _filled(ob, record, how), "points_at": marks}
	return {}


## The first person in the hall free today who could be sent to train and
## has not refused a room today, by id, or "" for nobody (or training not
## in this game).
static func _idle(ob: Onboarding) -> String:
	var all := _idle_all(ob)
	return all[0] if not all.is_empty() else ""


## Everyone in the hall free to be sent to train, in roster order: at a
## focus, or with the rooms running themselves (K8) at a skill.
static func _idle_all(ob: Onboarding) -> Array[String]:
	var out: Array[String] = []
	var sim := ob.sim
	if not bool(sim.tuning.value("training.enabled")):
		return out
	for person: Adventurer in sim.adventurers:
		if not person.is_offered(sim.knowledge) or sim.room_of(person) != "hall" \
				or (sim.training_options(person.id).is_empty() and sim.train_options(person.id).is_empty()):
			continue
		# Someone who would not go today is not asked again.
		if person.reports.any(func(report: Dictionary) -> bool:
				return int(report.get("day", 0)) == sim.calendar.day and str(report.get("kind", "")) == "refusal"):
			continue
		out.append(person.id)
	return out


## Whether a lesson of today's is still waiting on the candles burning. With
## the day in segments (K7), stamps go on being pressed after the last
## segment, so a lesson waiting on them is still to come.
static func _more_later(ob: Onboarding) -> bool:
	var segments := Segments.on(ob.sim.tuning)
	if ob.sim.calendar.slots_left <= 0 and not segments:
		return false
	for record: Dictionary in records(ob.sim.data):
		if state_of(ob, str(record["id"])) != WAITING or not _is_due(record, ob.sim.calendar.day):
			continue
		var kind := str((record.get("trigger", {}) as Dictionary).get("kind", ""))
		if kind == "slots_spent" or (kind == "last_candle" and ob.sim.calendar.slots_left > 0):
			return true
	return false


## The lesson settled last, and how: {"lesson", "state"}, for the note to
## tick it off as done or skipped. {} when none has been.
static func last_settled(ob: Onboarding) -> Dictionary:
	var out := {}
	var latest := -1
	for record: Dictionary in records(ob.sim.data):
		var entry: Dictionary = ob.lesson_state.get(str(record["id"]), {})
		if str(entry.get("state", "")) in [DONE, SKIPPED] and int(entry.get("at", -1)) >= latest:
			latest = int(entry.get("at", -1))
			out = {"lesson": str(record["id"]), "state": str(entry["state"])}
	return out


## The step ends in a stamp and the day's candles are burnt down: the pad is
## dry, so it cannot be done today. The note says so and the snuffer is marked.
## With the day in segments (K7) only sending a party out needs one left.
static func _out_of_ink(ob: Onboarding, keys: Variant) -> bool:
	if ob.sim.calendar.slots_left > 0:
		return false
	var segments := Segments.on(ob.sim.tuning)
	for key: Variant in (keys if keys is Array else [keys]):
		var spends := str(key) in SPENDING_PAPERS if segments else (str(key).begins_with("press:") or str(key) in STAMPED_PAPERS)
		if spends:
			return true
	return false


## Today's essential lessons not yet settled: the guide asks before the
## candles are pinched out over them.
static func undone_essentials(ob: Onboarding) -> int:
	var count := 0
	for record: Dictionary in records(ob.sim.data):
		if _first_day(record) == ob.sim.calendar.day and bool(record.get("essential", false)) \
				and not is_settled(ob, str(record["id"])) \
				and str((record.get("done_when", {}) as Dictionary).get("kind", "")) != "day_ended":
			count += 1
	return count


## The clerk has sat on one step a while (the screen says so, by its own
## clock): the guide says how it is done, and at every other telling her
## nudge, so the same words are not said twice running.
static func stuck(ob: Onboarding) -> void:
	var record := offered(ob)
	if record.is_empty():
		return
	var key := "%s:%d" % [record["id"], step_index(ob, record)]
	if ob.stuck_for != key:
		ob.stuck_for = key
		ob.stuck_count = 0
	ob.stuck_count += 1
	var asking := _asking(ob, record)
	var how := str(asking.get("how", record.get("how", "")))
	var nudge := _line(record, "nudge")
	_say(ob, record, "how", nudge if ob.stuck_count % 2 == 0 and not nudge.is_empty() else how)


## The clerk lets the lesson on offer go: it is skipped, its page is
## written, and the next takes its place.
static func let_go(ob: Onboarding) -> void:
	var record := offered(ob)
	if record.is_empty() or str((record.get("done_when", {}) as Dictionary).get("kind", "")) == "mode_chosen":
		return
	_finish(ob, record, SKIPPED)
	update(ob)


# --- Lines and marks ----------------------------------------------------------------


## A lesson's line of one kind, in the default voice (backgrounds are not
## built; when they are, their variants are picked here), or "".
static func _line(record: Dictionary, kind: String) -> String:
	var lines: Variant = record.get(kind, {})
	if lines is String:
		return lines
	return str((lines as Dictionary).get("default", "")) if lines is Dictionary else ""


## Queues a lesson's line for the screen, said by whoever holds the post the
## lesson names; a keeper who has gone leaves it to the guide. Nothing is
## said in a mode that skipped the lesson, or once the guide has left.
static func _say(ob: Onboarding, record: Dictionary, kind: String, words: String = "") -> void:
	var text := words if not words.is_empty() else _line(record, kind)
	if text.is_empty():
		return
	var speaker := StaffPosts.holder(ob.sim.staff, str(record.get("guide", Onboarding.GUIDE_POST)))
	if speaker == null:
		speaker = ob.guide()
	if speaker == null or speaker.gone:
		return
	ob.say_queue.append({"who": speaker.id, "name": speaker.name, "short_name": speaker.short_name,
		"room": speaker.room, "is_guide": speaker.id == ob.guide_id, "text": _filled(ob, record, text),
		"lesson": str(record["id"]), "kind": kind, "in_talk": bool(record.get("in_talk", false))})


## Fills {name} (the short name of the person in the lesson's "about" role),
## {quest} (the title of its "quest") and {suits} (someone at home whose
## rank on file suits that quest).
static func _filled(ob: Onboarding, record: Dictionary, text: String) -> String:
	var about := ob.role(str(record.get("about", "")))
	var quest: Quest = ob.sim.quests.get(str(record.get("quest", "")))
	var suits := ""
	if quest != null and text.contains("{suits}"):
		for adventurer: Adventurer in ob.sim.adventurers:
			if adventurer.is_offered(ob.sim.knowledge) and adventurer.rank_on_file >= quest.player_rating - 1:
				suits = HallTalk.short_name(adventurer.name)
				break
	return text.format({"name": HallTalk.short_name(about.name) if about != null else "them",
		"quest": quest.title if quest != null else "the job", "suits": suits if not suits.is_empty() else "whoever's free"})


## What a lesson marks, with its roles turned into the people and parties
## they name today: "person:<role>" to "person:<id>", "party:<role>" to
## "party:<party id>". A mark on nobody is left out.
static func _targets(ob: Onboarding, record: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var keys: Variant = record.get("points_at", [])
	for key: Variant in (keys if keys is Array else [keys]):
		var kind := str(key).get_slice(":", 0)
		var arg := str(key).get_slice(":", 1) if str(key).contains(":") else ""
		if str(key).contains("@"):
			# A role inside a name, between @ and the next @: the person's id.
			var named := ob.role(str(key).get_slice("@", 1))
			if named != null:
				out.append("%s%s%s" % [str(key).get_slice("@", 0), named.id, str(key).get_slice("@", 2)])
			continue
		match kind:
			"person", "sheet", "file", "chat":
				var who := ob.role(arg)
				if who != null:
					out.append("%s:%s" % [kind, who.id])
			"holder":
				# Someone in town who has the rumour about that party's quest,
				# to be talked to: the screen marks them as chat:<id>.
				var holder := _holder(ob, arg)
				if not holder.is_empty():
					out.append("chat:%s" % holder)
			"holder_ask":
				# What the talk is, asked of that same person: the screen rings
				# the line only while they are at the counter.
				var asked := _holder(ob, arg)
				if not asked.is_empty():
					out.append("ask_of:%s:talk" % asked)
			"party":
				# A role of the guide's, or whoever is home from a quest.
				var party := ob.party_of(arg)
				if party == null:
					for other: Party in ob.sim.parties:
						if other.quest_id == arg and not other.is_search() and other.state in [Party.State.WAITING_DEBRIEF, Party.State.DEBRIEFED]:
							party = other
				if party != null:
					out.append("party:%d" % party.id)
			_:
				out.append(str(key))
	return out


# --- Conditions ----------------------------------------------------------------------


## Whether a condition holds: {"kind", "arg", ...}. {} never holds.
static func holds(ob: Onboarding, condition: Variant) -> bool:
	if not condition is Dictionary or (condition as Dictionary).is_empty():
		return false
	var sim := ob.sim
	var kind := str(condition.get("kind", ""))
	var arg: Variant = condition.get("arg", "")
	var ever := bool(condition.get("ever", false))
	match kind:
		"always", "day_start":
			return true
		"day_ended":
			return ob.day_ending
		"mode_chosen":
			return not ob.mode.is_empty()
		"action":
			return _acted(ob, condition)
		"seen":
			return ob.has_seen(str(arg), bool(condition.get("ever", true)),
				int(ob.step_from.get("seen", 0)) if bool(condition.get("fresh", false)) else 0)
		"talked":
			return _asked_of(ob, str(arg), true, "").size() >= 1
		"asked_twice":
			return _asked_of(ob, str(arg), false, "").size() >= 2
		"asked_about_job":
			return _asked_of(ob, str(arg), false, "work").size() + _asked_of(ob, str(arg), false, "quest").size() >= 1
		"ducked_out":
			for act: Dictionary in ob.acts:
				if act["action"] == "ask" and int(act["day"]) == sim.calendar.day:
					var person := sim.find_adventurer(str(act["args"][0]).get_slice(":", 1))
					if person != null and sim.patience_left(person) <= 0:
						return true
			return false
		"noted":
			return ob.count_acts("set_notes", ever) + ob.count_acts("set_file", ever) > 0
		"client_detail":
			var detail: Dictionary = ob.block_of(str(arg)).get("detail", {})
			return ob.count_acts("choose", true, Simulation.intake_key(str(arg))) > 0 \
				and _chose(ob, Simulation.intake_key(str(arg)), str(detail.get("topic", "")))
		"refused_request":
			for act: Dictionary in ob.acts:
				if act["action"] == "choose" and str(act["args"][0]).begins_with("request:") and str(act["args"][1]).begins_with("refuse"):
					var who := ob.role(str(arg))
					if str(arg).is_empty() or (who != null and str(act["args"][0]) == Simulation.request_key(who.id)):
						return true
			return false
		"request_answered":
			var asked := ob.role(str(arg))
			return asked != null and ob.count_acts("choose", true, Simulation.request_key(asked.id)) > 0
		"request_open":
			if str(arg).is_empty():
				return not sim.requests.is_empty()
			var asker := ob.role(str(arg))
			return asker != null and sim.requests.has(asker.id)
		"client_waiting":
			return sim.intake.has(str(arg)) if not str(arg).is_empty() else not sim.intake.is_empty()
		"applicant_waiting":
			return not sim.applicants.is_empty()
		"on_board":
			return sim.board.has(str(arg))
		"posted":
			var quest: Quest = sim.quests.get(str(arg))
			return quest != null and quest.status != Quest.Status.IN_TRAY
		"party_returned":
			return _party_in(ob, str(arg), Party.State.WAITING_DEBRIEF)
		"party_debriefed":
			return _party_in(ob, str(arg), Party.State.DEBRIEFED)
		"debrief_over":
			if not _party_in(ob, str(arg), Party.State.DEBRIEFED):
				return false
			for party: Party in sim.parties:
				if party.state == Party.State.DEBRIEFED and (ob.party_of(str(arg)) == party or party.quest_id == str(arg)):
					var talk: Conversation = sim.conversations.get(Simulation.debrief_key(party.id))
					return talk == null or not talk.is_open()
			return false
		"debrief_open":
			for party: Party in sim.parties:
				if party.state == Party.State.DEBRIEFED:
					var talk: Conversation = sim.conversations.get(Simulation.debrief_key(party.id))
					if talk != null and talk.is_open():
						return true
			return false
		"debriefs_waiting":
			var waiting := 0
			for party: Party in sim.parties:
				if party.state == Party.State.WAITING_DEBRIEF:
					waiting += 1
			return waiting >= int(arg)
		"overdue":
			var late := ob.party_of(str(arg))
			return late != null and late.is_overdue(sim.calendar.day)
		"no_work_left":
			return sim.calendar.slots_left > 0 and ob.open_work() == 0
		"staffable":
			return not ob.spare_slips().is_empty()
		"trainable":
			return not _idle(ob).is_empty()
		"things_loose":
			var loose := 0
			for row: Dictionary in sim.armoury_view():
				if bool(row["in_store"]) and str(row["room"]) in ["desk", "counter"] and not bool(row.get("furnishing", false)):
					loose += 1
			return loose >= maxi(1, int(arg))
		"last_candle":
			return sim.calendar.slots_left == 0
		"slots_spent":
			# With the day in segments (K7) the day moves on by the stamps pressed.
			if Segments.on(sim.tuning):
				return ob.stamps_pressed_today() >= int(arg)
			return sim.calendar.slots_per_day - sim.calendar.slots_left >= int(arg)
		"looked_in":
			return ob.count_acts("look_in", true, str(arg)) > 0
		"overheard":
			return ob.count_acts("overhear", true) > 0
		"talk_to_hear":
			return sim.hall_exchanges.any(func(each: Dictionary) -> bool:
				return bool(each.get("audible", false)) and not bool(each.get("read", false)))
		"asked_talk":
			return _asked_topic(ob, "talk")
		"corrected":
			return _asked_topic(ob, "correct")
		"recalled":
			return ob.has_seen("recall")
		"rumour_about":
			return _rumour_about(ob, str(arg))
		"rumour_wrong":
			return _rumour_wrong(ob, str(arg))
		"exam_run":
			var sat := ob.role(str(arg))
			return sat != null and ob.has_seen("exam_run:%s" % sat.id)
		"quarrel_open":
			return not ob.quarrel.is_empty()
		"quarrel_settled":
			return ob.quarrel_settled()
		"tried_patch":
			return _asked_topic(ob, "patch")
		"quota_short":
			var week := sim._current_week()
			return week.completed < Career.quota(sim, week.month)
		"guide_gone":
			return ob.guide_at == "gone"
		"trader_in":
			for trader: Market.Trader in sim.traders:
				if trader.visiting:
					return true
			return false
		"at_home":
			var home := ob.role(str(arg))
			return home != null and home.is_in_town()
		"hurt_known":
			var hurt := ob.role(str(arg))
			return hurt != null and not hurt.known_conditions(sim.knowledge).is_empty()
		"all_of":
			for part: Variant in arg:
				if not holds(ob, part):
					return false
			return true
		"any_of":
			for part: Variant in arg:
				if holds(ob, part):
					return true
			return false
		"not":
			return not holds(ob, arg)
	return false


## {"kind": "action", "arg": the action, "ever", "quest", "party": a party
## role, "debrief": a party role (its debrief's conversation), "who": a
## person's role, "holds": text one of its arguments is, "count": how many
## times}.
static func _acted(ob: Onboarding, condition: Dictionary) -> bool:
	var holding: Variant = null
	if condition.has("quest"):
		holding = str(condition["quest"])
	elif condition.has("party"):
		var party := ob.party_of(str(condition["party"]))
		if party == null:
			return false
		holding = party.id
	elif condition.has("who"):
		var who := ob.role(str(condition["who"]))
		if who == null:
			return false
		holding = who.id
	elif condition.has("debrief"):
		var debriefed := ob.party_of(str(condition["debrief"]))
		if debriefed == null:
			return false
		holding = Simulation.debrief_key(debriefed.id)
	elif condition.has("holds"):
		holding = str(condition["holds"])
	# Something that names a quest, a party or a person is asked of the whole week.
	var ever := bool(condition.get("ever", holding != null))
	var from := int(ob.step_from.get("acts", 0)) if bool(condition.get("fresh", false)) else 0
	return ob.count_acts(str(condition.get("arg", "")), ever or from > 0, holding, from) >= int(condition.get("count", 1))


## The clerk's questions to the person in a role today (the topics asked in
## the hall, and with answers true, what was said at the desk too). With a
## topic, only questions on it.
static func _asked_of(ob: Onboarding, role_name: String, answers: bool, topic: String) -> Array[String]:
	var out: Array[String] = []
	var who := ob.role(role_name)
	if who == null:
		return out
	for act: Dictionary in ob.acts:
		var args: Array = act["args"]
		# A reply to what was on their mind that asks counts as asking it.
		var asked := str(args[1]) if act["action"] == "ask" else str(act.get("asked", ""))
		if not asked.is_empty() and str(args[0]) == Simulation.chat_key(who.id):
			if int(act["day"]) != ob.sim.calendar.day and not answers:
				continue
			if topic.is_empty() or asked.get_slice(":", 0) == topic:
				out.append(asked)
		elif answers and act["action"] == "choose" and str(args[0]).get_slice(":", 1) == who.id:
			out.append(str(args[1]))
	return out


static func _asked_topic(ob: Onboarding, topic: String) -> bool:
	for act: Dictionary in ob.acts:
		if act["action"] == "ask" and str(act["args"][1]).get_slice(":", 0) == topic:
			return true
	return false


static func _chose(ob: Onboarding, key: String, choice: String) -> bool:
	for act: Dictionary in ob.acts:
		if act["action"] == "choose" and str(act["args"][0]) == key and str(act["args"][1]) == choice:
			return true
	return false


## Whether the party in a role, or one on a quest, is in a state.
static func _party_in(ob: Onboarding, which: String, state: Party.State) -> bool:
	if PARTY_ROLES.has(which):
		var party := ob.party_of(which)
		return party != null and party.state == state
	for party: Party in ob.sim.parties:
		if party.quest_id == which and not party.is_search() and party.state == state:
			return true
	return false


## Someone holds a rumour of an event about the party in a role: news had by
## gossip of something on its quest.
## Who in town to ask about the rumour of the party in a role: first someone
## the clerk already knows holds it (the correction is on their sheet), then
## someone who would tell it first, asked what the talk is. Only someone
## whose story the file shows wrong; with `wrong_only` false, also someone who
## has it right. "" for nobody.
static func _holder(ob: Onboarding, role_name: String, wrong_only: bool = true) -> String:
	var party := ob.party_of(role_name)
	if party == null:
		return ""
	var sim := ob.sim
	var about := func(person_id: String, event_id: int) -> bool:
		var event := Gossip.event_of(sim, event_id)
		if event.is_empty() or str(event.get("quest", "")) != party.quest_id:
			return false
		var changes: Dictionary = sim.beliefs.latest(person_id, event_id).get("changes", {})
		return not wrong_only or sim.knowledge.record_against(event, changes, sim.events, sim.find_adventurer)
	for person: Adventurer in sim.adventurers:
		if person.is_in_town() and sim.knowledge.rumours_held_by(person.id, sim.beliefs, sim.events).any(
				func(event_id: int) -> bool: return about.call(person.id, event_id)):
			return person.id
	# Asked what the talk is again and again, they tell what they have in
	# turn: whoever would come to it soonest.
	var best := ""
	var soonest := 1 << 30
	for person: Adventurer in sim.adventurers:
		if not person.is_in_town() or Reputation.band(sim, person) == "cold":
			continue
		var ranked := Gossip.tellable(sim, person, null, float(person.trust + person.liking) / 2.0)
		for i: int in range(mini(ranked.size(), soonest)):
			if about.call(person.id, int(ranked[i]["memory"]["event"])):
				best = person.id
				soonest = i
				break
	return best


## Whether someone in town has the story of the party in a role wrong in a
## way the file shows, whether or not the clerk has heard it yet, and the
## lesson has someone to point at (_holder): someone who would still tell it,
## as small news is told only while fresh (Gossip.told_below).
static func _rumour_wrong(ob: Onboarding, role_name: String) -> bool:
	return _anyone_wrong(ob, role_name) and not _holder(ob, role_name).is_empty()


## Whether anyone in town has the story of the party in a role wrong in a
## way the file shows, told or not.
static func _anyone_wrong(ob: Onboarding, role_name: String) -> bool:
	var party := ob.party_of(role_name)
	if party == null:
		return false
	var sim := ob.sim
	for row: Dictionary in sim.beliefs.rows:
		var knower := sim.find_adventurer(str(row["knower"]))
		if knower == null or not knower.is_in_town() or str(row["how"]) != "gossip":
			continue
		var event := Gossip.event_of(sim, int(row["event"]))
		if event.is_empty() or str(event.get("quest", "")) != party.quest_id or sim.beliefs.is_quashed(knower.id, int(event["id"])):
			continue
		var latest: Dictionary = sim.beliefs.latest(knower.id, int(event["id"]))
		if sim.knowledge.record_against(event, latest.get("changes", {}), sim.events, sim.find_adventurer):
			return true
	return false


static func _rumour_about(ob: Onboarding, role_name: String) -> bool:
	var party := ob.party_of(role_name)
	if party == null:
		return false
	for row: Dictionary in ob.sim.beliefs.rows:
		if str(row["how"]) != "gossip":
			continue
		var event := Gossip.event_of(ob.sim, int(row["event"]))
		if not event.is_empty() and str(event.get("quest", "")) == party.quest_id:
			return true
	return false


# --- Checks ------------------------------------------------------------------------------


## Every problem with data/onboarding/lessons/, in plain words. `laid_over`:
## as Onboarding.validate().
static func validate(data: GameData, laid_over: Dictionary = {}) -> Array[String]:
	var problems: Array[String] = []
	var doc := data.onboarding if laid_over.is_empty() else laid_over
	var lessons: Array = doc.get("lessons", [])
	var ids := {}
	for record: Variant in lessons:
		ids[str((record as Dictionary).get("id", ""))] = true
	var targets: Array = doc.get("targets", [])
	for record: Variant in lessons:
		var label := "Lesson %s" % (record as Dictionary).get("id", "?")
		if str(record.get("id", "")).is_empty():
			problems.append("A lesson has no id.")
		for key: String in ["trigger", "done_when"]:
			if not record.get(key) is Dictionary or (record[key] as Dictionary).is_empty():
				problems.append("%s has no %s." % [label, key])
			else:
				problems.append_array(_condition_problems(label, record[key], data))
		for lesson_id: Variant in record.get("after", []):
			if not ids.has(str(lesson_id)):
				problems.append("%s comes after a lesson that does not exist: %s." % [label, lesson_id])
		for key: Variant in record.get("points_at", []):
			var kind := str(key).get_slice(":", 0)
			var listed := targets.has(str(key)) or (str(key).contains(":") and targets.has("%s:*" % kind))
			if not listed:
				problems.append("%s points at %s, which is not in onboarding/targets.json." % [label, key])
			elif kind == "person" and not ROLES.has(str(key).get_slice(":", 1)) or kind == "party" and not PARTY_ROLES.has(str(key).get_slice(":", 1)) and data.quest_def(str(key).get_slice(":", 1)).is_empty():
				problems.append("%s points at an unknown role: %s." % [label, key])
			elif (kind == "slip" or kind == "client") and data.quest_def(str(key).get_slice(":", 1)).is_empty():
				problems.append("%s points at an unknown quest: %s." % [label, key])
		var post := str(record.get("guide", Onboarding.GUIDE_POST))
		if post != Onboarding.GUIDE_POST and not StaffPosts.POSTS.has(post):
			problems.append("%s is given by an unknown post: %s." % [label, record.get("guide", "")])
		if _line(record, "say").is_empty() and _line(record, "done").is_empty():
			problems.append("%s has no line to say (say.default, or done.default for a lesson that waits in silence)." % label)
		for kind: String in LINES:
			var lines: Variant = record.get(kind, {})
			if lines is Dictionary and not (lines as Dictionary).is_empty() and not (lines as Dictionary).has("default"):
				problems.append("%s's %s line has no default." % [label, kind])
		if record.has("about") and not ROLES.has(str(record["about"])):
			problems.append("%s is about an unknown role: %s." % [label, record["about"]])
		if record.has("quest") and data.quest_def(str(record["quest"])).is_empty():
			problems.append("%s names an unknown quest: %s." % [label, record["quest"]])
		# Whatever the clerk has to do is said twice over: what, and how.
		var does: bool = str((record.get("done_when", {}) as Dictionary).get("kind", "")) not in ["always", "day_ended", "guide_gone"] \
			and not _line(record, "say").is_empty()
		var parts: Array = steps_of(record) if not steps_of(record).is_empty() else ([record] if does else [])
		for i: int in range(parts.size()):
			var part: Dictionary = parts[i]
			var part_label := "%s, step %d" % [label, i + 1] if part != record else label
			if str(part.get("task", "")).is_empty():
				problems.append("%s has no task: what the clerk is to do, in plain words." % part_label)
			var how := str(part.get("how", "")).to_lower()
			if not HOW_WORDS.any(func(word: String) -> bool: return how.contains(word)):
				problems.append("%s has no how: the click or the key that does it." % part_label)
			if part != record:
				if not part.get("done_when") is Dictionary or (part["done_when"] as Dictionary).is_empty():
					problems.append("%s has no done_when." % part_label)
				else:
					problems.append_array(_condition_problems(part_label, part["done_when"], data))
				for key: Variant in part.get("points_at", []):
					if not targets.has(str(key)) and not (str(key).contains(":") and targets.has("%s:*" % str(key).get_slice(":", 0))):
						problems.append("%s points at %s, which is not in onboarding/targets.json." % [part_label, key])
		var page: Variant = record.get("crib_page", {})
		if page is Dictionary and not (page as Dictionary).is_empty() \
				and (str(page.get("title", "")).is_empty() or str(page.get("text", "")).is_empty()):
			problems.append("%s's crib page needs a title and a text." % label)
	for pair: Array in doc.get("files", {}).get("lessons", []):
		if pair[0] != pair[1]:
			problems.append("data/onboarding/lessons/%s.json holds the id %s: name the file by its id." % [pair[0], pair[1]])
	return problems


static func _condition_problems(label: String, condition: Variant, data: GameData) -> Array[String]:
	var problems: Array[String] = []
	if not condition is Dictionary:
		return ["%s has a condition that is not an object." % label]
	var kind := str(condition.get("kind", ""))
	if not CONDITIONS.has(kind):
		return ["%s uses an unknown condition: %s." % [label, kind]]
	var arg: Variant = condition.get("arg", "")
	match kind:
		"all_of", "any_of":
			if not arg is Array:
				problems.append("%s: %s needs a list of conditions." % [label, kind])
			else:
				for part: Variant in arg:
					problems.append_array(_condition_problems(label, part, data))
		"not":
			problems.append_array(_condition_problems(label, arg, data))
		"talked", "asked_twice", "asked_about_job", "at_home", "hurt_known", "exam_run":
			if not ROLES.has(str(arg)) or PARTY_ROLES.has(str(arg)):
				problems.append("%s: %s names an unknown role: %s." % [label, kind, arg])
		"request_open", "refused_request":
			if not str(arg).is_empty() and not ROLES.has(str(arg)):
				problems.append("%s: %s names an unknown role: %s." % [label, kind, arg])
		"overdue", "rumour_about", "rumour_wrong":
			if not PARTY_ROLES.has(str(arg)):
				problems.append("%s: %s names an unknown party: %s." % [label, kind, arg])
		"party_returned", "party_debriefed", "debrief_over":
			if not PARTY_ROLES.has(str(arg)) and data.quest_def(str(arg)).is_empty():
				problems.append("%s: %s names an unknown party or quest: %s." % [label, kind, arg])
		"client_detail", "on_board", "posted":
			if data.quest_def(str(arg)).is_empty():
				problems.append("%s: %s names an unknown quest: %s." % [label, kind, arg])
		"client_waiting":
			if not str(arg).is_empty() and data.quest_def(str(arg)).is_empty():
				problems.append("%s: %s names an unknown quest: %s." % [label, kind, arg])
		"action":
			if not Simulation.ACTIONS.has(str(arg)):
				problems.append("%s waits for an action the game does not have: %s." % [label, arg])
			if condition.has("quest") and data.quest_def(str(condition["quest"])).is_empty():
				problems.append("%s: action names an unknown quest: %s." % [label, condition["quest"]])
			for key: String in ["party", "debrief"]:
				if condition.has(key) and not PARTY_ROLES.has(str(condition[key])):
					problems.append("%s: action names an unknown party: %s." % [label, condition[key]])
			if condition.has("who") and (not ROLES.has(str(condition["who"])) or PARTY_ROLES.has(str(condition["who"]))):
				problems.append("%s: action names an unknown role: %s." % [label, condition["who"]])
	return problems
