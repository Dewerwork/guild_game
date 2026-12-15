class_name Onboarding
extends RefCounted
## The tutorial week (docs/design/onboarding-build-brief.md): a new campaign
## that begins with the outgoing clerk's last week at the desk. It lays out a
## start state, brings in a fixed set of short jobs on set days, keeps enough
## stamped work in the hall to burn every candle (the guard), softens the
## first week (the rails), and holds what the lessons need (Lessons).
##
## Everything it does is read from data/onboarding/: this file names no
## person, quest or lesson. Simulation calls in here only behind
## `onboarding != null`, so a campaign without it plays exactly as before.
##
## Its own draws (who is hurt in a party sent before day 1, which fallback
## the guard brings) come from generators of their own, seeded from the
## campaign seed, the day and the slot, so they never move the simulation's
## rolls.

## The files and folders under data/onboarding/.
const START_FILE := "start.json"
const QUARREL_FILE := "quarrel.json"
const TARGETS_FILE := "targets.json"
## What changes in the week while the day is in segments (dispatch puzzle K7):
## laid over the rest by content_of().
const SEGMENTS_FILE := "segments.json"
## What changes in the week while the rooms run themselves (dispatch puzzle
## K8): laid over it after segments.json, by content_of().
const AUTOMATIC_ROOMS_FILE := "automatic_rooms.json"
## The overlays, in the order they are laid: the key read() keeps each under,
## its file, and how a problem with the week as it lays it begins.
const OVERLAYS: Array[Array] = [
	["segments", SEGMENTS_FILE, "With the day in segments"],
	["automatic_rooms", AUTOMATIC_ROOMS_FILE, "With the rooms running themselves"],
]
## Where content_of() keeps the week as laid over, once it is made: by the
## overlays laid, joined with "+".
const OVERLAID := "_laid_over"
## What an overlay may change: whole fields of start.json, of a curated
## quest's "onboarding" block, and of a lesson.
const OVERLAY_PARTS: Array[String] = ["start", "quests", "lessons"]
const FOLDERS: Array[String] = ["quests", "lessons", "fallbacks"]
## The rules the start record may pick a party by.
const PICKS: Array[String] = ["two_least_experienced", "two_of_the_rest_most_experienced"]
## How a curated job may arrive.
const ARRIVALS: Array[String] = ["client", "pinned", "tradesperson", "before"]
## What a fallback may bring, and the kinds of request one may open.
const BRINGS: Array[String] = ["client", "applicant", "trader", "request"]
const FALLBACK_KINDS: Array[String] = ["counter", "hall"]
## What a client's hidden detail may change on the form.
const REVEALS: Array[String] = ["party_size", "tag", "rank"]
## The modes the clerk's first answer sets.
const MODES: Array[String] = ["full", "essentials", "none"]
## The post the guide holds.
const GUIDE_POST := "outgoing_clerk"
## The kinds of request that end in a stamp (DeskVisits.granted_by_stamp).
const STAMPED_REQUESTS: Array[String] = ["train", "unwell"]
## Whom a quarrel's cause may be between.
const QUARREL_BETWEEN: Array[String] = ["same_job", "picked_over", "any"]
## How many crib pages the guide offers to talk about at once.
const JOB_ASKS := 2

## What kind of thing each variable is (FieldKinds).
const FIELD_KINDS := {
	"sim": "meta", "active": "now", "mode": "clerk", "guide_id": "now", "guide_at": "now", "roles": "now",
	"party_ids": "now", "arrived": "then", "acts": "then", "seen": "then", "used_fallbacks": "then",
	"guard_log": "then", "guard_salt": "meta", "quarrel": "now", "crib": "clerk", "lesson_state": "now",
	"say_queue": "temporary", "pointing": "temporary", "covered_week": "then", "days_used": "then", "asker_day": "then",
	"early_said": "temporary", "step_at": "now", "step_from": "now", "stuck_for": "now", "stuck_count": "now",
	"seen_off": "then", "ended_day": "then", "first_sign_told": "then",
	"log_seen": "meta", "day_ending": "temporary", "stamps": "then", "stamps_day": "then", "stamps_today": "then",
}
## The variables a save leaves out, and why (SaveState).
const SAVE_SKIP := {"sim": "the simulation it belongs to, given when it is made"}

var sim: Simulation
## True through the tutorial week; false from the morning after it.
var active: bool = true
## What the clerk answered the guide's first question: "" until answered.
var mode: String = ""
## The guide's staff id, and where they stand: "desk", "door" or "gone".
var guide_id: String = ""
var guide_at: String = "desk"
## Role -> adventurer id, for the roles that are settled once (Lessons.ROLES).
var roles: Dictionary = {}
## "party_a" and "party_b" -> party id.
var party_ids: Dictionary = {}
## Curated quest ids that have arrived, in order.
var arrived: Array[String] = []
## Every action that went through this week: {"day", "slot", "action", "args"}.
var acts: Array[Dictionary] = []
## Things the clerk looked at that are not actions: {"day", "what"}.
var seen: Array[Dictionary] = []
## Fallback ids the guard has brought in, and when: {"day", "slot", "id", "kind"}.
var used_fallbacks: Array[String] = []
var guard_log: Array[Dictionary] = []
## Mixed into the guard's generator. A test changes it to show the guard's
## draws move nothing else.
var guard_salt: String = ""
## The staged quarrel: {} until staged, then {"a", "b", "day", "cause", "event"}.
var quarrel: Dictionary = {}
## The crib book's pages, in the order written: {"lesson", "title", "text"}.
var crib: Array[Dictionary] = []
## Lesson id -> {"state", "at", "nudged"} (Lessons).
var lesson_state: Dictionary = {}
## Lines waiting for the screen (take_guide_lines), and what the offered
## lesson points at.
var say_queue: Array[Dictionary] = []
var pointing: Array[String] = []
## The week the guide covered the quota for, or 0.
var covered_week: int = 0
## Day -> candles used that day, for the random campaign's report.
var days_used: Dictionary = {}
## The day the request for the slip above their rank was opened, or 0.
var asker_day: int = 0
## The slot (Lessons.tick) the last done-early line was said in.
var early_said: int = -1
## Lesson id -> how many of its steps are done.
var step_at: Dictionary = {}
## Where the acts and the things seen stood when the step now asked for
## began: a step that asks for something "fresh" counts only what came after.
var step_from: Dictionary = {}
## The lesson and step the clerk last sat stuck on ("id:step"), and how many
## times the screen has said so.
var stuck_for: String = ""
var stuck_count: int = 0
## Who came to see the guide off.
var seen_off: Array[String] = []
## The day the tutorial ended, or 0.
var ended_day: int = 0
## True once the first sign has been told at the debrief.
var first_sign_told: bool = false
## How many entries of the simulation's action log have been read.
var log_seen: int = 0
## True only while the day's last lessons are settled, as the day ends.
var day_ending: bool = false
## Stamps pressed this week, free or not: the lessons' clock while the day is
## in segments (Lessons.tick(), dispatch puzzle K7).
var stamps: int = 0
## The day the last stamp was pressed, and how many were pressed that day.
var stamps_day: int = 0
var stamps_today: int = 0


func _init(simulation: Simulation) -> void:
	sim = simulation


# --- What the simulation calls, tutorial or none ---------------------------------------
#
# Simulation holds the tutorial week as a plain value (its declarations may
# not name this class, or the two would hold each other: architecture 6), and
# reaches it through these, each of which does nothing when there is none.


## Calls a method of the tutorial week, if there is one.
static func tell(ob: Variant, method: StringName, args: Array = []) -> void:
	if ob != null:
		(ob as Onboarding).callv(method, args)


## A new campaign's tutorial week, with its start state laid out.
static func laid_out(simulation: Simulation) -> Onboarding:
	var ob := Onboarding.new(simulation)
	ob.lay_out()
	return ob


## Whether everyone stays in by day (Downtime.goes_out): through the week,
## whose lessons send the clerk to people in the hall by name.
static func keeps_in(ob: Variant) -> bool:
	return ob != null and (ob as Onboarding).runs_schedule()


## Whether nobody can die today.
static func spares(ob: Variant) -> bool:
	return ob != null and (ob as Onboarding).no_deaths()


static func tier_of(ob: Variant, quest: Quest, tier: Dictionary, fit: int) -> Dictionary:
	return (ob as Onboarding).tier_for(quest, tier, fit) if ob != null else tier


## True while nobody can die (week one), on every layer of a trip.
static func no_deaths_now(ob: Variant) -> bool:
	return ob != null and (ob as Onboarding).no_deaths()


static func gentle(ob: Variant, quest: Quest) -> bool:
	return ob != null and (ob as Onboarding).is_gentle(quest)


static func willing(ob: Variant, adventurer: Adventurer) -> bool:
	return ob != null and (ob as Onboarding).goes_willingly(adventurer)


## The day's slips, if the week's schedule brings them. False if the usual
## rules should.
static func took_slips(ob: Variant) -> bool:
	if ob == null or not (ob as Onboarding).runs_schedule():
		return false
	(ob as Onboarding).receive_slips()
	return true


static func seen_by_screen(ob: Variant) -> Dictionary:
	return (ob as Onboarding).view() if ob != null else {}


static func lines_for_screen(ob: Variant) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	return (ob as Onboarding).take_lines() if ob != null else none


## What a save holds of the week: nothing at all in a campaign without one,
## so such a campaign is saved exactly as it always was.
static func saved(ob: Variant) -> Dictionary:
	return {"onboarding": (ob as Onboarding).snapshot()} if ob != null else {}


static func loaded(simulation: Simulation, save: Dictionary) -> Variant:
	if not save.get("onboarding") is Dictionary:
		return null
	var ob := Onboarding.new(simulation)
	SaveState.read(ob, save["onboarding"])
	return ob


# --- Content -----------------------------------------------------------------


## Everything under a data/onboarding/ folder: {"start", "quests": {id:
## record}, "quest_order": [ids], "lessons": [records], "fallbacks":
## [records], "quarrel", "targets": [keys], "files": {folder: [[name, id]]},
## and each overlay by its key in OVERLAYS}. An empty or missing folder gives
## the same shape with nothing in it.
static func read(dir: String) -> Dictionary:
	var out := {"start": {}, "quests": {}, "quest_order": [], "lessons": [], "fallbacks": [], "quarrel": {},
		"targets": [], "files": {}, "staff": []}
	var files_read: Array = [["start", START_FILE], ["quarrel", QUARREL_FILE]]
	for overlay: Array in OVERLAYS:
		out[overlay[0]] = {}
		files_read.append(overlay)
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for pair: Array in files_read:
		if FileAccess.file_exists(dir.path_join(pair[1])):
			var doc: Variant = GameData.read_json(dir.path_join(pair[1]))
			if doc is Dictionary:
				out[pair[0]] = doc
	if FileAccess.file_exists(dir.path_join(TARGETS_FILE)):
		var targets: Variant = GameData.read_json(dir.path_join(TARGETS_FILE))
		if targets is Dictionary and (targets as Dictionary).get("targets") is Array:
			out["targets"] = targets["targets"]
	for folder: String in FOLDERS:
		var files: Array = []
		var records := GameData.read_records(dir.path_join(folder), files)
		out["files"][folder] = files
		if folder == "quests":
			for record: Dictionary in records:
				out["quests"][str(record.get("id", ""))] = record
				(out["quest_order"] as Array).append(str(record.get("id", "")))
		else:
			out[folder] = records
	_sort_lessons(out["lessons"])
	return out


static func _sort_lessons(lessons: Array) -> void:
	lessons.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("day", 0)) != int(b.get("day", 0)):
			return int(a.get("day", 0)) < int(b.get("day", 0))
		if int(a.get("order", 0)) != int(b.get("order", 0)):
			return int(a.get("order", 0)) < int(b.get("order", 0))
		return str(a.get("id", "")) < str(b.get("id", "")))


## The week as this campaign plays it: with each overlay its tuning lays
## (overlays_on()) laid over it in turn, made once and kept.
static func content_of(data: GameData) -> Dictionary:
	var doc := data.onboarding
	var keys := overlays_on(data.tuning, doc)
	if keys.is_empty():
		return doc
	if not doc.has(OVERLAID):
		doc[OVERLAID] = {}
	var made: Dictionary = doc[OVERLAID]
	var joined := "+".join(PackedStringArray(keys))
	if not made.has(joined):
		made[joined] = with_overlays(doc, keys)
	return made[joined]


## The overlays laid over the week, by their keys in OVERLAYS and in their
## order: segments.json while the day is in segments (K7), and
## automatic_rooms.json while the rooms run themselves (K8). One the folder
## does not have is left out.
static func overlays_on(tuning: Tuning, doc: Dictionary) -> Array[String]:
	var switched := {"segments": Segments.on(tuning), "automatic_rooms": Infirmary.on(tuning)}
	var out: Array[String] = []
	for overlay: Array in OVERLAYS:
		var key := str(overlay[0])
		if bool(switched.get(key, false)) and not (doc.get(key, {}) as Dictionary).is_empty():
			out.append(key)
	return out


## The week with the overlays `keys` names laid over it in turn (overlaid()).
static func with_overlays(doc: Dictionary, keys: Array) -> Dictionary:
	var out := doc
	for key: Variant in keys:
		out = overlaid(out, doc.get(str(key), {}))
	return out


## The week with one overlay laid over it: each field it gives for start.json,
## for a curated quest's "onboarding" block or for a lesson takes the place of
## the one there; everything else is as it was. The lessons are put in order
## again, as a lesson may move to another day.
static func overlaid(doc: Dictionary, over: Dictionary) -> Dictionary:
	var out := doc.duplicate()
	out.erase(OVERLAID)
	for overlay: Array in OVERLAYS:
		out.erase(overlay[0])
	var start_record: Dictionary = (doc.get("start", {}) as Dictionary).duplicate(true)
	start_record.merge(over.get("start", {}), true)
	out["start"] = start_record
	var quests: Dictionary = (doc.get("quests", {}) as Dictionary).duplicate()
	var quest_changes: Dictionary = over.get("quests", {})
	for quest_id: String in quest_changes:
		if not quests.has(quest_id):
			continue
		var record: Dictionary = (quests[quest_id] as Dictionary).duplicate(true)
		var block: Dictionary = record.get("onboarding", {})
		block.merge(quest_changes[quest_id], true)
		record["onboarding"] = block
		quests[quest_id] = record
	out["quests"] = quests
	var lesson_changes: Dictionary = over.get("lessons", {})
	var lessons: Array = []
	for record: Dictionary in doc.get("lessons", []):
		var changes: Dictionary = lesson_changes.get(str(record.get("id", "")), {})
		if changes.is_empty():
			lessons.append(record)
			continue
		var changed := record.duplicate(true)
		changed.merge(changes.duplicate(true), true)
		lessons.append(changed)
	_sort_lessons(lessons)
	out["lessons"] = lessons
	return out


func content() -> Dictionary:
	return content_of(sim.data)


func start() -> Dictionary:
	return content().get("start", {})


## A curated quest's "onboarding" block, or {} for any other quest.
func block_of(def_id: String) -> Dictionary:
	var record: Dictionary = (content().get("quests", {}) as Dictionary).get(def_id, {})
	var block: Variant = record.get("onboarding", {})
	return block if block is Dictionary else {}


func is_curated(def_id: String) -> bool:
	return (content().get("quests", {}) as Dictionary).has(def_id)


func tuning_int(key: String) -> int:
	return sim.tuning.get_int("onboarding." + key)


## The last day of the tutorial week.
func last_day() -> int:
	return tuning_int("days")


# --- The start state -----------------------------------------------------------


## Lays out the start of the week, before the first morning: the two parties
## already out, the slips already pinned, the guide at the desk, the purse,
## and the news that the guide is leaving.
func lay_out() -> void:
	var record := start()
	_add_guide()
	sim.money.purse = tuning_int("starting_purse")
	var six: Array[Adventurer] = []
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.on_roster and adventurer.alive and adventurer.place == Adventurer.Place.IN_TOWN:
			six.append(adventurer)
	for role: String in ["party_a", "party_b"]:
		var spec: Dictionary = record.get(role, {})
		if spec.is_empty():
			continue
		var members := pick(str(spec.get("pick", "")), six)
		for member: Adventurer in members:
			six.erase(member)
		if not members.is_empty():
			party_ids[role] = _send_before(role, spec, members).id
	for quest_id: Variant in record.get("pinned", []):
		_pin_posted(str(quest_id), 0)
	var slip_w := str(record.get("slip_w", ""))
	if not slip_w.is_empty() and not sim.data.quest_def(slip_w).is_empty():
		_pin_posted(slip_w, 0)
		sim.quest_pool.erase(slip_w)
	var veteran := _longest_serving(six)
	if veteran != null:
		roles["veteran_at_home"] = veteran.id
	_announce_leaving()
	Lessons.begin(self)


## The guide joins the staff, for this week only.
func _add_guide() -> void:
	for record: Variant in content().get("staff", []):
		var member := Staff.from_def(record)
		sim.staff[member.id] = member
		if StaffPosts.lists(record, GUIDE_POST) and guide_id.is_empty():
			guide_id = member.id
			# Their first words are a question, waiting for the clerk's answer.
			var beat := StaffStory.beat_of(member.def, str(member.def.get("opening_beat", "")))
			if not beat.is_empty():
				_lay_scene(member, beat)


## Puts a beat of the guide's before the clerk as a scene waiting to be heard.
func _lay_scene(member: Staff, beat: Dictionary) -> void:
	var lines: Array[Dictionary] = []
	for line: Variant in beat.get("opening", []):
		lines.append(StaffStory.said(member, null, line, {}))
	var choices: Array[String] = []
	for choice: Variant in beat.get("choices", []):
		choices.append(str((choice as Dictionary)["text"]))
	member.fired_beats.append(str(beat["id"]))
	member.beat_days[str(beat["id"])] = sim.calendar.day
	member.scene = {"beat": str(beat["id"]), "title": str(beat.get("title", "")), "lines": lines,
		"choices": choices, "retiree": "", "fill": {}, "day": sim.calendar.day}


## The week's story, told by the guide in scenes of her own: a beat on her
## sheet with "onboarding_day" is laid before the clerk on that day, once its
## "when" holds (a lesson's condition), one at a time. Someone who said they
## know the work hears only those marked "always".
func stage_scene() -> void:
	var member := guide()
	if member == null or member.gone or not member.scene.is_empty() or mode.is_empty():
		return
	for beat: Variant in member.def.get("arc", []):
		var day := int((beat as Dictionary).get("onboarding_day", 0))
		if day != sim.calendar.day or member.fired_beats.has(str(beat["id"])):
			continue
		if mode == "none" and not bool(beat.get("always", false)):
			continue
		if beat.has("when") and not Lessons.holds(self, beat["when"]):
			continue
		_lay_scene(member, beat)
		return


func guide() -> Staff:
	return sim.staff.get(guide_id)


## The members a start record's rule picks from those at home.
func pick(rule: String, from: Array[Adventurer]) -> Array[Adventurer]:
	var sorted := from.duplicate()
	var out: Array[Adventurer] = []
	match rule:
		"two_least_experienced":
			sorted.sort_custom(func(a: Adventurer, b: Adventurer) -> bool: return _experience(a) < _experience(b))
		"two_of_the_rest_most_experienced":
			sorted.sort_custom(func(a: Adventurer, b: Adventurer) -> bool: return _experience(a) > _experience(b))
		_:
			return out
	for adventurer: Adventurer in sorted.slice(0, 2):
		out.append(adventurer)
	return out


## How long someone has been at it, as the desk would reckon it: the rank on
## file, then their years, then their place on the roster. Never a hidden value.
func _experience(adventurer: Adventurer) -> float:
	return float(adventurer.rank_on_file) * 1000.0 + float(adventurer.age) \
		- float(sim.adventurers.find(adventurer)) / 100.0


func _longest_serving(from: Array[Adventurer]) -> Adventurer:
	var best: Adventurer = null
	for adventurer: Adventurer in from:
		if best == null or adventurer.age > best.age:
			best = adventurer
	return best


## A curated quest as a slip that has come in: its Quest, made and kept.
func _arrive(def_id: String, day: int) -> Quest:
	var def := sim.data.quest_def(def_id)
	if def.is_empty():
		return null
	var quest := Quest.from_def(def, sim.data, day, def_id)
	sim.quests[def_id] = quest
	if is_curated(def_id) and not arrived.has(def_id):
		arrived.append(def_id)
	return quest


## A slip the guide posted before the clerk came: rated as the client said,
## for the hands the client asked for, at the client's fee, and on the board.
func _pin_posted(def_id: String, day: int) -> void:
	var quest := _arrive(def_id, day)
	if quest == null:
		return
	_as_posted(quest)
	sim.board.append(quest.id)


func _as_posted(quest: Quest) -> void:
	quest.status = Quest.Status.POSTED
	quest.form_open = true
	quest.player_rating = quest.claimed_rank
	quest.recommended_party_size = quest.party_size
	quest.agreed_reward = quest.reward
	sim.quest_pool.erase(quest.def_id)


## A party the guide sent out before day 1, made as dispatch() makes one but
## with its outcome and its days set by the start record.
func _send_before(role: String, spec: Dictionary, members: Array[Adventurer]) -> Party:
	var quest := _arrive(str(spec.get("quest", "")), 0)
	_as_posted(quest)
	var expected := int(spec.get("expected_return_day", 2))
	var party := Party.new()
	party.id = sim._next_party_id
	sim._next_party_id += 1
	party.quest_id = quest.id
	for adventurer: Adventurer in members:
		party.member_ids.append(adventurer.id)
	party.depart_day = expected - 2 * quest.distance_days - quest.work_days
	party.expected_return_day = expected
	party.return_day = int(spec.get("return_day", expected))
	party.talents = Talents.combine(members, sim.data)
	var extras := sim._fit_extras(members, quest, party.talents)
	extras["armoury"] = []
	party.fit = Fit.breakdown(sim._fit_members(members), sim._fit_quest(quest), sim.data, extras)
	party.tier = Outcome.tier_by_id(str(spec.get("tier", "clean_success")), sim.tuning).duplicate()
	party.margin = int(party.tier["min_margin"]) if party.tier.get("min_margin") != null else 0
	party.roll = int(party.fit.get("fit", 0)) - party.margin
	party.work_days = party.return_day - party.depart_day - 2 * quest.distance_days
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|onboarding:%s" % [sim.rng_seed, role]).hash()
	party.fates = Outcome.roll_harm(party.member_ids, party.tier, picker)
	var lighter := str(spec.get("hurt_condition", ""))
	for member_id: String in party.member_ids:
		if party.fates[member_id] == Outcome.FATE_DEAD:
			party.fates[member_id] = Outcome.FATE_BADLY_HURT
		if not lighter.is_empty() and party.fates[member_id] != Outcome.FATE_NONE:
			party.fates[member_id] = lighter
	party.returns = true
	if Resolver.layers_on(sim.tuning) and quest.distance_days > 0:
		_smooth_road(party, quest)
	sim.parties.append(party)
	# The book and their memories know they were sent, on the day they left.
	var today := sim.calendar.day
	sim.calendar.day = party.depart_day
	sim._write_sent_out(party, quest, members)
	sim.calendar.day = today
	for adventurer: Adventurer in members:
		adventurer.place = Adventurer.Place.AWAY
		adventurer.away_since = party.depart_day
	quest.status = Quest.Status.AWAY
	quest.attempts += 1
	return party


## The guide's parties go out and come home by a Smooth road (B43): their
## layers are written here, not drawn, and keep the scripted return day.
func _smooth_road(party: Party, quest: Quest) -> void:
	var smooth := {}
	for tier: Variant in sim.tuning.get_list("tiers_travel"):
		if bool((tier as Dictionary).get("reaches_work", false)) and int(tier.get("late_days", 0)) == 0 \
				and int(tier.get("main_bonus", 0)) == 0:
			smooth = tier
			break
	party.road_id = str(Roads.for_quest(quest, sim.data).get("id", ""))
	var none := {}
	for member_id: String in party.member_ids:
		none[member_id] = Outcome.FATE_NONE
	for layer_name: String in [LayerFit.TRAVEL, LayerFit.MAIN, LayerFit.RETURN]:
		var main := layer_name == LayerFit.MAIN
		party.layers.append({"layer": layer_name, "fit": party.fit if main else {}, "roll": party.roll if main else 0,
			"margin": party.margin if main else 0, "tier": party.tier if main else smooth,
			"harm": party.fates.duplicate() if main else none.duplicate(), "days": party.work_days if main else quest.distance_days})


## Everyone in the hall knows the guide is leaving at the week's end, so it
## is something to talk and gossip about from day 1.
func _announce_leaving() -> void:
	var type := str(start().get("leaving_event", ""))
	if type.is_empty() or guide() == null or EventLog.record(type).is_empty():
		return
	var people := {}
	var hall := sim._in_hall(people)
	for adventurer_id: String in hall:
		people[adventurer_id] = "in_hall"
	sim._write_event(type, 3, people, {"title": guide().name}, hall)


# --- The schedule ----------------------------------------------------------------


## True while the week's own slips come in place of the usual ones.
func runs_schedule() -> bool:
	return active and sim.calendar.day <= last_day()


## Each morning, before anything else: the morning after the week, the
## tutorial ends; lessons of a day gone by are put away.
func before_morning() -> void:
	if active and sim.calendar.day > last_day():
		finish()
	if active:
		Lessons.new_day(self)


## In place of the usual slips: today's curated clients come to the counter
## and today's pinned slips go on the board.
func receive_slips() -> void:
	var today := sim.calendar.day
	for def_id: Variant in content().get("quest_order", []):
		var block := block_of(str(def_id))
		if int(block.get("arrives_day", 0)) != today or bool(block.get("fallback", false)) or arrived.has(str(def_id)):
			continue
		match str(block.get("arrives", "client")):
			"pinned":
				_pin_posted(str(def_id), today)
				sim._log("\"%s\" was pinned to the board this morning." % (sim.quests[str(def_id)] as Quest).title)
			"client", "tradesperson":
				bring_client(str(def_id))


## A curated client comes to the counter. Their temper and purse are drawn as
## any client's; what they believe is the truth, and anything their record
## says is found only by asking is what the right question turns up.
func bring_client(def_id: String) -> Quest:
	var quest := _arrive(def_id, sim.calendar.day)
	if quest == null:
		return null
	var key := Simulation.intake_key(quest.id)
	Interview.draw_client(quest, sim.data, "%d|quest:%s" % [sim.rng_seed, quest.id])
	quest.client_patience = sim.tuning.get_int("interview.patience_max")
	quest.belief_party = quest.party_size
	quest.belief_difficulty = "same"
	quest.belief_rumour = ""
	quest.belief_rumour_tag = ""
	var detail: Dictionary = block_of(def_id).get("detail", {})
	match str(detail.get("reveals", "")):
		"party_size":
			quest.belief_party = int(detail.get("value", quest.party_size))
		"tag":
			quest.belief_rumour_tag = str(detail.get("value", ""))
			quest.belief_rumour = str(detail.get("line", ""))
		"rank":
			quest.belief_difficulty = "harder"
	sim.quest_pool.erase(def_id)
	sim.conversations[key] = Conversation.new(sim.data.dialogs["quest_intake"], key, "%d|%s" % [sim.rng_seed, key],
		quest.client_patience)
	sim.intake.append(quest.id)
	sim._log("%s, %s, came in and is waiting at the desk." % [quest.client_name, quest.client_about])
	return quest


## After the morning's own steps: the day's staged things, then the guard
## and the lessons.
func after_morning() -> void:
	if not active:
		return
	var today := sim.calendar.day
	if today == 1:
		for adventurer_id: String in sim.applicants:
			if not roles.has("day1_applicant"):
				roles["day1_applicant"] = adventurer_id
	if today == int(start().get("asker_day", 0)):
		_open_asker()
	if today >= int(start().get("trader_day", 0)) and int(start().get("trader_day", 0)) > 0 \
			and today == int(start().get("trader_day", 0)):
		bring_trader()
	_overdue_news()
	settle()


## The most ambitious adventurer at home who could not do the slip above
## their rank comes to the desk and asks for it.
func _open_asker() -> void:
	var slip_w := str(start().get("slip_w", ""))
	if not sim.board.has(slip_w):
		return
	var wanted: Quest = sim.quests[slip_w]
	var best: Adventurer = null
	for adventurer: Adventurer in sim.adventurers:
		if not adventurer.is_available() or sim.requests.has(adventurer.id) or adventurer.rank_on_file >= wanted.player_rating:
			continue
		if best == null or adventurer.temperament("ambition", sim.tuning) > best.temperament("ambition", sim.tuning):
			best = adventurer
	if best == null:
		return
	roles["eager_asker"] = best.id
	asker_day = sim.calendar.day
	DeskVisits.open_request(sim, best, "work", "", "", slip_w)


## The first morning a party the guide sent is overdue, the hall hears of it.
func _overdue_news() -> void:
	var type := str(start().get("overdue_event", ""))
	if type.is_empty() or EventLog.record(type).is_empty():
		return
	for role: String in party_ids:
		var party := sim.find_party(int(party_ids[role]))
		if party == null or not party.is_overdue(sim.calendar.day) or party.days_overdue(sim.calendar.day) != 1:
			continue
		var people := {}
		for member_id: String in party.member_ids:
			people[member_id] = "overdue"
		var hall := sim._in_hall(people)
		for adventurer_id: String in hall:
			people[adventurer_id] = "in_hall"
		sim._write_event(type, 3, people, {"days": 1}, hall, party.quest_id)


## A tradesperson comes in, if none is here: one who would buy something in
## the stores if there is one, drawn on a generator of the day's own.
func bring_trader() -> bool:
	var candidates: Array[Market.Trader] = []
	var buyers: Array[Market.Trader] = []
	for trader: Market.Trader in sim.traders:
		if trader.visiting:
			return false
		candidates.append(trader)
		var buys: Dictionary = sim.data.trader_def(trader.id).get("buys", {})
		for entry: Dictionary in sim.armoury:
			if int(entry["lent"]) == 0 and not bool(entry["lost"]) \
					and buys.has(str(sim.data.item_def(str(entry["item"])).get("category", ""))):
				buyers.append(trader)
				break
	if candidates.is_empty():
		return false
	var draw := RandomNumberGenerator.new()
	draw.seed = ("%d|onboarding:trader:%d:%d" % [sim.rng_seed, sim.calendar.day, sim.calendar.slots_left]).hash()
	var pool := buyers if not buyers.is_empty() else candidates
	DeskVisits.open_trader_visit(sim, pool[draw.randi_range(0, pool.size() - 1)], draw)
	return true


# --- After every action -----------------------------------------------------------


## Called whenever an action has gone through: it is kept for the lessons,
## the guard tops the hall up, and the lessons move on. An action that was
## refused never gets here, so it is never kept.
func after_action() -> void:
	if not active:
		return
	var size := sim.action_log.size()
	if size > log_seen:
		log_seen = size
		var action: Dictionary = sim.action_log.back()
		var name := str(action.get("action", ""))
		if name == "end_day":
			return  # the morning has already settled the new day
		acts.append({"day": sim.calendar.day, "slot": sim.calendar.slots_per_day - sim.calendar.slots_left,
			"action": name, "args": (action.get("args", []) as Array).duplicate(true)})
		# A reply to what was on their mind that asks ("What happened out
		# there?") is asking about that job, or that person (OnMind).
		if name == "choose" and str((action["args"] as Array)[1]).begins_with(OnMind.REPLY_FLAG):
			var key := str((action["args"] as Array)[0])
			var chat: Conversation = sim.conversations.get(key)
			var who := sim.find_adventurer(key.get_slice(":", 1))
			var topic := OnMind.asked_topic(sim, who, chat) if chat != null and who != null else ""
			if not topic.is_empty():
				acts.back()["asked"] = topic
		if name == "debrief":
			_tell_first_sign(int((action["args"] as Array)[0]))
		if name == "test_move":
			_note_exam_run(int((action["args"] as Array)[0]))
	if sim.calendar.day == last_day() and sim.calendar.slots_left == 0 and guide_at == "desk":
		guide_at = "door"
	settle()


## An exam the clerk's own move has just finished (done or called, with
## a report) is kept as seen, once for each who sat it, for the lessons
## that teach running one. A run played out at night is never seen.
func _note_exam_run(run_id: int) -> void:
	var run := sim.find_run(run_id)
	if run == null or run.is_open() or run.report.is_empty():
		return
	for id: String in run.candidates:
		seen.append({"day": sim.calendar.day, "what": "exam_run:%s" % id})


## The quarrel, the guard, then the lessons.
func settle() -> void:
	days_used[sim.calendar.day] = sim.calendar.slots_per_day - sim.calendar.slots_left
	stage_quarrel()
	stage_wrong_story()
	guard()
	Lessons.update(self)
	stage_scene()


## A stamp went through (Segments.stamp()), whatever it cost.
func stamped() -> void:
	if not active:
		return
	stamps += 1
	if stamps_day != sim.calendar.day:
		stamps_day = sim.calendar.day
		stamps_today = 0
	stamps_today += 1


## Stamps pressed today, free or not.
func stamps_pressed_today() -> int:
	return stamps_today if stamps_day == sim.calendar.day else 0


## Something the clerk looked at on the screen that is no action of its own:
## the desk top, a book, a room of their own.
func noticed(what: String) -> void:
	if not active:
		return
	# Two things the screen says that are not things looked at: the clerk has
	# sat on one step a while, and the clerk lets the lesson go.
	if what == "stuck":
		Lessons.stuck(self)
		return
	if what == "let_go":
		Lessons.let_go(self)
		return
	seen.append({"day": sim.calendar.day, "what": what})
	settle()


## How many times an action went through, today or all week, optionally only
## those whose arguments hold a value.
func count_acts(action: String, ever: bool = false, holding: Variant = null, from: int = 0) -> int:
	var count := 0
	for i: int in range(mini(from, acts.size()), acts.size()):
		var act: Dictionary = acts[i]
		if act["action"] != action or (not ever and int(act["day"]) != sim.calendar.day):
			continue
		if holding == null or _holds(act["args"], holding):
			count += 1
	return count


static func _holds(args: Variant, value: Variant) -> bool:
	if args is Array:
		for item: Variant in args:
			if _holds(item, value):
				return true
		return false
	return typeof(args) == typeof(value) and args == value or str(args) == str(value)


func has_seen(what: String, ever: bool = true, from: int = 0) -> bool:
	for i: int in range(mini(from, seen.size()), seen.size()):
		var entry: Dictionary = seen[i]
		if entry["what"] == what and (ever or int(entry["day"]) == sim.calendar.day):
			return true
	return false


# --- Roles ----------------------------------------------------------------------------


## The adventurer a role names today, or null. Roles are rules, never ids
## (Lessons.ROLES): some are settled once and kept, the rest are read from
## who is at home now. Only what the desk can see is read.
func role(name: String, draw: RandomNumberGenerator = null) -> Adventurer:
	if roles.has(name):
		return sim.find_adventurer(str(roles[name]))
	var best: Adventurer = null
	match name:
		"quarrel_a", "quarrel_b":
			return sim.find_adventurer(str(quarrel.get(name.trim_prefix("quarrel_"), "")))
		"hurt_of_party_b":
			var party := party_of("party_b")
			if party != null and party.state != Party.State.AWAY:
				for member_id: String in party.member_ids:
					if party.fates.get(member_id, Outcome.FATE_NONE) != Outcome.FATE_NONE:
						return sim.find_adventurer(member_id)
			return null
		"overstater":
			# Whoever at home says most for themselves with least to show
			# for it on file: a rank nobody has examined.
			for adventurer: Adventurer in sim.adventurers:
				if adventurer.is_offered(sim.knowledge) and not adventurer.is_examined() \
						and (best == null or adventurer.rank_on_file > best.rank_on_file):
					best = adventurer
			if best != null:
				roles[name] = best.id
			return best
		"rested_at_home", "ambitious_at_home", "tired_at_home":
			var fit: Array[Adventurer] = []
			for adventurer: Adventurer in sim.adventurers:
				if not adventurer.is_offered(sim.knowledge) or sim.requests.has(adventurer.id) \
						or adventurer.last_request_day == sim.calendar.day:
					continue
				if name == "ambitious_at_home" and DeskVisits.exam_to_ask_for(sim, adventurer).is_empty():
					continue
				if name == "tired_at_home" and not adventurer.conditions.is_empty():
					continue
				fit.append(adventurer)
			if fit.is_empty() and name == "rested_at_home":
				# Everyone free is asking for something: any of them will do.
				for adventurer: Adventurer in sim.adventurers:
					if adventurer.is_offered(sim.knowledge):
						fit.append(adventurer)
			if fit.is_empty():
				return null
			return fit[draw.randi_range(0, fit.size() - 1)] if draw != null else fit[0]
	return null


func party_of(role_name: String) -> Party:
	return sim.find_party(int(party_ids[role_name])) if party_ids.has(role_name) else null


# --- The candle guard -------------------------------------------------------------------


## True on the days the guard keeps the hall in work.
func guard_runs() -> bool:
	return active and sim.calendar.day >= tuning_int("guard_from_day") and sim.calendar.day <= tuning_int("guard_to_day")


## The stamped work on offer, from what the clerk can see: clients and
## applicants waiting, parties to debrief, traders with no bill yet,
## requests that end in a stamp, slips someone at home could take, and the
## stamps the open lessons suggest. Talk and mediation do not count.
##
## With the day in segments (K7) only the work that ends in a dispatch
## counts, as the rest is free: slips someone at home could take, the
## clients waiting, whose jobs will want sending, and the applicants, each
## someone more to send once signed.
func open_work() -> int:
	if Segments.on(sim.tuning):
		return sim.intake.size() + sim.applicants.size() + staffable_slips().size()
	var count := sim.intake.size() + sim.applicants.size()
	for party: Party in sim.parties:
		if party.state == Party.State.WAITING_DEBRIEF:
			count += 1
	for trader: Market.Trader in sim.traders:
		if trader.visiting and trader.bills == 0:
			count += 1
	for adventurer_id: String in sim.requests:
		if STAMPED_REQUESTS.has(str(sim.request_kinds.get(adventurer_id, "work"))):
			count += 1
	return count + staffable_slips().size() + Lessons.open_stamps(self)


## The posted slips the note may send a party out on between lessons: those
## that can be staffed while at least start.json's "keep_home" people stay
## free in town, so the lessons still to come have someone to teach with.
func spare_slips() -> Array[String]:
	var keep := int(start().get("keep_home", 0))
	var free := 0
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.is_offered(sim.knowledge):
			free += 1
	var out: Array[String] = []
	for quest_id: String in staffable_slips():
		# A slip someone has taken to the counter to ask for is theirs to ask.
		if sim.requests.any(func(id: String) -> bool: return str(sim.request_quests.get(id, "")) == quest_id):
			continue
		var need := maxi(1, (sim.quests[quest_id] as Quest).recommended_party_size)
		if free - need < keep:
			break
		free -= need
		out.append(quest_id)
	return out


## How many free at home would have nothing to do once the slips they could
## take are staffed and each client waiting has someone: what a job brought
## in for a segment would need (K7).
func spare_hands() -> int:
	var free := 0
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.is_offered(sim.knowledge):
			free += 1
	for quest_id: String in staffable_slips():
		free -= maxi(1, (sim.quests[quest_id] as Quest).recommended_party_size)
	return free - sim.intake.size()


## The posted slips someone free at home could take, each person counted for
## one slip: fit by the rank on file, within one rank of the slip's, and not
## having turned that job down today. The slip kept for the asker's lesson
## is left out until its day.
func staffable_slips() -> Array[String]:
	var free: Array[Adventurer] = []
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.is_offered(sim.knowledge):
			free.append(adventurer)
	var out: Array[String] = []
	# The slip someone will ask for on the asker's day stays on the board
	# for that lesson until the day has come.
	var held := str(start().get("slip_w", "")) if sim.calendar.day <= int(start().get("asker_day", 0)) else ""
	for quest_id: String in sim.board + sim.desk_slips:
		if quest_id == held:
			continue
		var quest: Quest = sim.quests[quest_id]
		var need := maxi(1, quest.recommended_party_size)
		var picked: Array[Adventurer] = []
		for adventurer: Adventurer in free:
			# Someone who turned this job down today is not asked again.
			if sim.refusals_noted.has("%d|%s|%s" % [sim.calendar.day, quest_id, adventurer.id]):
				continue
			if adventurer.rank_on_file >= quest.player_rating - 1:
				picked.append(adventurer)
				if picked.size() == need:
					break
		if picked.size() < need:
			continue
		for adventurer: Adventurer in picked:
			free.erase(adventurer)
		out.append(quest_id)
	return out


## While there is less stamped work than candles, something more comes in.
## With the day in segments (K7), while there is less to send out than
## segments left; only a client is brought then (_fallback_ready()).
func guard() -> void:
	if not guard_runs():
		return
	var allowed := tuning_int("min_open_work")
	for attempt: int in range(sim.calendar.slots_per_day + 4):
		if sim.calendar.slots_left <= 0 or open_work() + allowed >= sim.calendar.slots_left:
			return
		if not _bring_fallback():
			return


## Brings one fallback, drawn on the guard's own generator among those that
## can come now. Returns false when none can.
func _bring_fallback() -> bool:
	var today := sim.calendar.day
	var counter: Array[Dictionary] = []
	var hall: Array[Dictionary] = []
	for record: Dictionary in content().get("fallbacks", []):
		if _fallback_ready(record):
			(hall if str(record.get("kind", "")) == "hall" else counter).append(record)
	if counter.is_empty() and hall.is_empty():
		return false
	var draw := RandomNumberGenerator.new()
	draw.seed = ("%d|guard%s:%d:%d:%d" % [sim.rng_seed, guard_salt, today, sim.calendar.slots_left, guard_log.size()]).hash()
	# Early in the week the counter is leaned on; once the rooms have been
	# shown, the hall is.
	var lean := tuning_int("hall_lean_percent")
	if today < tuning_int("hall_lean_from_day"):
		lean = 100 - lean
	var from_hall := draw.randi_range(1, 100) <= lean
	if hall.is_empty():
		from_hall = false
	elif counter.is_empty():
		from_hall = true
	var pool := hall if from_hall else counter
	var record: Dictionary = pool[draw.randi_range(0, pool.size() - 1)]
	var came := _run_fallback(record, draw)
	used_fallbacks.append("%d:%s" % [today, record.get("id", "")])
	guard_log.append({"day": today, "slot": sim.calendar.slots_per_day - sim.calendar.slots_left, "id": str(record.get("id", "")),
		"kind": str(record.get("kind", "")), "came": came})
	return true


func _fallback_ready(record: Dictionary) -> bool:
	if used_fallbacks.has("%d:%s" % [sim.calendar.day, record.get("id", "")]):
		return false
	# With the day in segments a segment is filled by a job for someone at
	# home with none, or, with nobody spare, by someone more to send.
	if Segments.on(sim.tuning):
		match str(record.get("brings", "")):
			"client":
				if spare_hands() <= 0:
					return false
			"applicant":
				if spare_hands() > 0:
					return false
			_:
				return false
	match str(record.get("brings", "")):
		"client":
			var quest_id := str(record.get("quest", ""))
			return is_curated(quest_id) and not arrived.has(quest_id)
		"applicant":
			return _next_applicant() != null
		"trader":
			for trader: Market.Trader in sim.traders:
				if trader.visiting:
					return false
			return not sim.traders.is_empty()
		"request":
			return role(str(record.get("who", ""))) != null
	return false


## The next of the cast due to arrive after the week, who can be brought
## forward to sign up now.
func _next_applicant() -> Adventurer:
	var best: Adventurer = null
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.is_applying() and not sim.applicants.has(adventurer.id) and adventurer.arrives_day > last_day() \
				and (best == null or adventurer.arrives_day < best.arrives_day):
			best = adventurer
	return best


func _run_fallback(record: Dictionary, draw: RandomNumberGenerator) -> bool:
	match str(record.get("brings", "")):
		"client":
			return bring_client(str(record.get("quest", ""))) != null
		"applicant":
			var applicant := _next_applicant()
			if applicant == null:
				return false
			applicant.arrives_day = sim.calendar.day
			DeskVisits.receive_applicant(sim, applicant)
			return true
		"trader":
			return bring_trader()
		"request":
			var who := role(str(record.get("who", "")), draw)
			if who == null:
				return false
			var kind := str(record.get("request", "work"))
			var exam := DeskVisits.exam_to_ask_for(sim, who) if record.has("exam") else ""
			if kind == "unwell":
				# Something real and mild is behind it, for the Infirmary to find.
				var def := sim.data.condition_def(str(record.get("condition", "")))
				if def.is_empty():
					return false
				var cond := who.add_condition(def, Conditions.place_for(def, draw), sim.calendar.day, "onboarding")
				cond["hidden"] = true
			DeskVisits.open_request(sim, who, kind, "", exam)
			return true
	return false


# --- The quarrel -----------------------------------------------------------------------


## Once in the week, from the day its record gives, two people in the hall
## have words: an argument the clerk overhears, and from then on a
## falling-out like any other, to be mediated as built.
func stage_quarrel() -> void:
	if not active or not quarrel.is_empty():
		return
	var record: Dictionary = content().get("quarrel", {})
	if record.is_empty() or sim.calendar.day < int(record.get("from_day", 3)):
		return
	for cause: Dictionary in record.get("causes", []):
		if sim.calendar.day < int(cause.get("from_day", 0)):
			continue
		var pair := _quarrel_pair(str(cause.get("between", "")))
		if pair.size() == 2:
			_start_quarrel(pair[0], pair[1], cause)
			return


## From the day start.json's "wrong_story" gives, someone in town who has
## heard of the party in its role ("about") has it wrong in one soft fact,
## so the clerk has a rumour to set right from the file. Nothing is done
## while someone already has it wrong, or once the clerk has corrected one.
func stage_wrong_story() -> void:
	var record: Dictionary = start().get("wrong_story", {})
	if not active or record.is_empty() or sim.calendar.day < int(record.get("from_day", 99)):
		return
	var about := str(record.get("about", ""))
	var party := party_of(about)
	if party == null or Lessons.holds(self, {"kind": "rumour_wrong", "arg": about}) or Lessons.holds(self, {"kind": "corrected"}):
		return
	# Whoever would tell it first when asked what the talk is, so the lesson
	# is one ask, not a string of them; or else anyone who would tell it at
	# all (Lessons._holder): small news stale to them is not passed on.
	var pick: Dictionary = {}
	for row: Dictionary in sim.beliefs.rows:
		var knower := sim.find_adventurer(str(row["knower"]))
		if knower == null or not knower.is_in_town() or str(row["how"]) != "gossip" or row.has("corrected") \
				or Reputation.band(sim, knower) == "cold":
			continue
		var event := Gossip.event_of(sim, int(row["event"]))
		if event.is_empty() or str(event.get("quest", "")) != party.quest_id or sim.beliefs.is_quashed(knower.id, int(event["id"])):
			continue
		var wrong := _wrong_version(event)
		if wrong.is_empty():
			continue
		var told := Gossip.tellable(sim, knower, null, float(knower.trust + knower.liking) / 2.0)
		var at := told.find_custom(func(news: Dictionary) -> bool: return int(news["memory"]["event"]) == int(event["id"]))
		if at < 0:
			continue
		var first := at == 0
		if pick.is_empty() or (first and not bool(pick["first"])):
			pick = {"knower": knower.id, "event": event, "from": str(row["from"]), "wrong": wrong, "first": first}
	if not pick.is_empty():
		var wrong: Dictionary = pick["wrong"]
		sim.beliefs.add(str(pick["knower"]), pick["event"], "gossip", str(pick["from"]), sim.calendar.day, wrong["changes"], wrong["truth"])


## One soft fact of an event told otherwise: another reason, a step up a
## scale, or bigger. {"changes", "truth"}, or {} when nothing can drift.
static func _wrong_version(event: Dictionary) -> Dictionary:
	var type := str(event["type"])
	var facts: Dictionary = event.get("facts", {})
	var reason := str(facts.get("reason", ""))
	if not reason.is_empty() and EventLog.is_soft(type, "reason"):
		for other: Variant in EventLog.reasons_of(type):
			if str(other) != reason:
				return {"changes": {"reason": other}, "truth": {"reason": reason}}
	var scales: Variant = EventLog.record(type).get("scales", {})
	if scales is Dictionary:
		for fact: Variant in scales:
			var steps := EventLog.scale_of(type, str(fact))
			var at := steps.find(str(facts.get(str(fact), "")))
			if EventLog.is_soft(type, str(fact)) and at >= 0 and at < steps.size() - 1:
				return {"changes": {str(fact): steps[at + 1]}, "truth": {str(fact): facts[fact]}}
	if int(event.get("size", 5)) < 5:
		return {"changes": {"size": int(event["size"]) + 1}, "truth": {"size": int(event["size"])}}
	return {}


## Everyone sitting or standing in the hall today.
func _in_the_hall() -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	var groups: Array = sim.hall_tables.duplicate()
	groups.append(sim.hall_standing)
	for group: Variant in groups:
		for adventurer_id: Variant in group:
			var adventurer := sim.find_adventurer(str(adventurer_id))
			if adventurer != null and adventurer.can_sit():
				out.append(adventurer)
	return out


## Two in the hall a cause fits: on the same job this week; one turned down
## at the desk and one sent out since; or, late in the week, any two. Two
## at one table before two apart.
func _quarrel_pair(between: String) -> Array[Adventurer]:
	var hall := _in_the_hall()
	var found: Array[Array] = []
	match between:
		"same_job":
			for party: Party in sim.parties:
				if party.is_search() or party.state == Party.State.AWAY:
					continue
				var there := hall.filter(func(adventurer: Adventurer) -> bool: return party.member_ids.has(adventurer.id))
				if there.size() >= 2:
					found.append([there[0], there[1]])
		"picked_over":
			for i: int in range(acts.size()):
				var act := acts[i]
				if act["action"] != "choose" or not str(act["args"][0]).begins_with("request:") \
						or not str(act["args"][1]).begins_with("refuse"):
					continue
				var passed_over := sim.find_adventurer(str(act["args"][0]).trim_prefix("request:"))
				if passed_over == null or not hall.has(passed_over):
					continue
				for later: Dictionary in acts.slice(i + 1):
					if later["action"] != "dispatch":
						continue
					for other: Adventurer in hall:
						if other != passed_over and _holds(later["args"], other.id):
							found.append([passed_over, other])
		"any":
			if hall.size() >= 2:
				found.append([hall[0], hall[1]])
	var out: Array[Adventurer] = []
	if found.is_empty():
		return out
	var chosen: Array = found[0]
	for pair: Array in found:
		var at := sim._table_of((pair[0] as Adventurer).id)
		if at >= 0 and at == sim._table_of((pair[1] as Adventurer).id):
			chosen = pair
			break
	out.assign(chosen)
	return out


func _start_quarrel(a: Adventurer, b: Adventurer, cause: Dictionary) -> void:
	var today := sim.calendar.day
	var outcome := HallLife.apply(sim, {"name": "argument", "weight": 1, "a": a, "b": b})
	var table := sim._table_of(a.id)
	var witnesses: Array = []
	if table >= 0:
		witnesses = (sim.hall_tables[table] as Array).filter(func(id: Variant) -> bool: return id != a.id and id != b.id)
	var parts: Array = outcome["parts"]
	var draw := RandomNumberGenerator.new()
	draw.seed = ("%d|onboarding:quarrel:%d" % [sim.rng_seed, today]).hash()
	outcome["notable"] = true
	outcome["table"] = table
	outcome["event"] = sim._write_event("hall_exchange", 2, {a.id: parts[0], b.id: parts[1]},
		{"interaction": "argument", "cause": str(cause.get("id", ""))}, witnesses, "", false)
	outcome["audible"] = true
	outcome["read"] = true
	outcome["exchange_id"] = ""
	outcome["lines"] = sim.exchange_bank.fill({"lines": cause.get("lines", [])}, a, b, draw)
	sim.hall_exchanges.append(outcome)
	# The clerk hears it as it happens, as if they had listened in.
	var index := sim.hall_exchanges.size() - 1
	var key := Simulation.overheard_key(today, index)
	var words := PackedStringArray()
	for line: Dictionary in outcome["lines"]:
		if not str(line.get("text", "")).is_empty():
			words.append("%s: %s" % [line["name"], line["text"]])
	sim.overheard[key] = {"day": today, "index": index, "a": a.id, "b": b.id, "interaction": "argument",
		"lines": (outcome["lines"] as Array).duplicate(true), "event": int(outcome["event"]), "exchange_id": ""}
	sim.knowledge.add_overheard(today, key, [a.id, b.id], " ".join(words), int(outcome["event"]))
	quarrel = {"a": a.id, "b": b.id, "day": today, "cause": str(cause.get("id", "")), "event": int(outcome["event"]), "key": key}
	sim._log("%s and %s had words in the hall, loud enough for the desk to hear." % [a.name, b.name])


## True once either of them has been brought round.
func quarrel_settled() -> bool:
	if quarrel.is_empty():
		return false
	return not sim.known_fallings_out(str(quarrel["a"])).has(str(quarrel["b"])) \
		or not sim.known_fallings_out(str(quarrel["b"])).has(str(quarrel["a"]))


# --- Talking to the guide -----------------------------------------------------------------


## Under "The job": the crib pages written so far that the guide has not yet
## been asked about, newest first, each answered with the page in their voice.
func add_job_asks(member: Staff, out: Array[Dictionary], limit: int) -> void:
	if member.id != guide_id or member.gone:
		return
	for i: int in range(crib.size() - 1, -1, -1):
		if out.size() >= mini(limit, JOB_ASKS):
			return
		var page := crib[i]
		var ask_id := "job:%s" % page["lesson"]
		if member.flags.has("asked:%s" % ask_id):
			continue
		out.append({"id": ask_id, "text": "The job: %s" % str(page["title"]).to_lower(),
			"reply": [{"speaker": "self", "text": str(page["text"]).replace("\n", " ")}]})


# --- The rails ---------------------------------------------------------------------


## True through the tutorial week: nobody can die.
func no_deaths() -> bool:
	return active and sim.calendar.day <= last_day()


## The tier a party sent this week really gets. A quest whose record fixes a
## tier gets that one; a curated job never goes below the worst allowed; and
## while nobody can die, every party comes home.
func tier_for(quest: Quest, tier: Dictionary, fit: int) -> Dictionary:
	if not no_deaths():
		return tier
	var out := tier
	var block := block_of(quest.def_id)
	if block.has("tier"):
		out = Outcome.tier_by_id(str(block["tier"]), sim.tuning)
	elif is_curated(quest.def_id):
		var worst := str(block.get("tier_cap", sim.tuning.value("onboarding.curated_worst_tier")))
		if fit >= tuning_int("curated_safe_fit"):
			# A fair match comes home with the work done and nobody hurt.
			worst = str(sim.tuning.value("onboarding.curated_safe_tier"))
		if _tier_rank(str(out["id"])) > _tier_rank(worst):
			out = Outcome.tier_by_id(worst, sim.tuning)
	if not bool(out["returns"]):
		out = out.duplicate()
		out["returns"] = true
	return out


## Whether a job is one of the week's own, on which nobody presses on past a
## retreat and nobody is more than lightly hurt.
func is_gentle(quest: Quest) -> bool:
	return no_deaths() and is_curated(quest.def_id) and not block_of(quest.def_id).has("tier")


func _tier_rank(tier_id: String) -> int:
	var tiers := sim.tuning.tiers()
	for i: int in range(tiers.size()):
		if tiers[i]["id"] == tier_id:
			return i
	return tiers.size()


## While nobody can die, a death drawn for a party becomes a bad hurt.
func soften(fates: Dictionary, quest: Quest = null) -> void:
	if not no_deaths():
		return
	var gentle := quest != null and is_gentle(quest)
	for member_id: Variant in fates:
		if fates[member_id] == Outcome.FATE_DEAD:
			fates[member_id] = Outcome.FATE_BADLY_HURT
		if gentle and fates[member_id] == Outcome.FATE_BADLY_HURT:
			fates[member_id] = Outcome.FATE_HURT


## Whoever the guide's second party brought home hurt goes to the infirmary
## when sent this week, and takes what is ordered, without a word against it.
func goes_willingly(adventurer: Adventurer) -> bool:
	return no_deaths() and role("hurt_of_party_b") == adventurer


## A runner or a rescue sent after one of the guide's own parties comes home
## the morning that party does, so the week keeps its shape.
func search_home(target: Party, search: Party) -> void:
	if not active or not party_ids.values().has(target.id):
		return
	search.return_day = maxi(sim.calendar.day + 1, target.return_day)
	search.expected_return_day = search.return_day


## At the end of the last day: if the week's quota was missed, the guide
## covers it.
func cover_quota() -> void:
	var week := sim._current_week()
	if week.completed < Career.quota(sim, week.month):
		covered_week = week.week


## A week's figures, as its summary gives them: a covered week counts as met.
func covered(figures: Dictionary) -> void:
	if covered_week > 0 and int(figures.get("week", 0)) == covered_week:
		figures["quota_met"] = true
		figures["covered_by_guide"] = true


# --- The end ------------------------------------------------------------------------


## Before the night of each day of the week. On the last, the quota is
## settled and the guide goes: those who think well of them come to see
## them off, and they are off the staff for good.
func before_night() -> void:
	if not active:
		return
	if sim.calendar.day != last_day():
		Lessons.at_days_end(self)
		return
	cover_quota()
	Lessons.at_days_end(self)
	var member := guide()
	if member == null or member.gone:
		return
	# Those loyal to the guild come to the door: read from how they stand
	# today, never scripted.
	var loyal_at := tuning_int("see_off_loyalty")
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.is_in_town() and adventurer.on_roster and adventurer.loyalty >= loyal_at:
			seen_off.append(adventurer.id)
	var type := str(start().get("left_event", ""))
	if not EventLog.record(type).is_empty():
		var people := {}
		var hall := sim._in_hall(people)
		for adventurer_id: String in hall:
			people[adventurer_id] = "in_hall"
		for adventurer_id: String in seen_off:
			people[adventurer_id] = "saw_off"
		sim._write_event(type, 4, people, {"title": member.name}, hall)
	member.gone = true
	member.scene = {}
	guide_at = "gone"
	sim.notices.append({"type": "guide_left", "id": member.id, "name": member.name,
		"line": member.line("farewell") if not member.line("farewell").is_empty() else member.line("goodbye"),
		"seen_off": sim._names_of(seen_off), "covered": covered_week > 0})
	sim._carried_log.append("%s has left the guild. The desk is yours." % member.name)
	Lessons.update(self)


## The morning after the week: the schedule, the guard and the rails stop.
## The record stays, for the crib book.
func finish() -> void:
	active = false
	ended_day = sim.calendar.day
	guide_at = "gone"
	pointing.clear()
	Lessons.close(self)


# --- The debrief's odd line ----------------------------------------------------------


## The first sign: one odd line in the debrief of the party whose start
## record carries it, filed as something the clerk was told.
func _tell_first_sign(party_id: int) -> void:
	if first_sign_told:
		return
	for role: String in party_ids:
		var words := str((start().get(role, {}) as Dictionary).get("first_sign", ""))
		if int(party_ids[role]) != party_id or words.is_empty():
			continue
		var party := sim.find_party(party_id)
		var key := Simulation.debrief_key(party_id)
		var talk: Conversation = sim.conversations.get(key)
		var lead := sim.find_adventurer(party.lead_id) if party != null else null
		if talk == null or lead == null:
			return
		first_sign_told = true
		talk.transcript.append({"speaker": "party", "name": lead.name, "text": words})
		sim.knowledge.add_heard(sim.calendar.day, lead.id, key, talk.transcript.size() - 1, words,
			{"people": party.member_ids.duplicate(), "quests": [party.quest_id]})


# --- What the screen may see ---------------------------------------------------------


## The guide's state for the screen. Holds nothing hidden: who the guide is
## and where, what is waiting to be said, what the open lesson marks, and
## the crib book.
func view() -> Dictionary:
	var member := guide()
	var pages: Array[Dictionary] = []
	for page: Dictionary in crib:
		pages.append({"title": str(page["title"]), "text": str(page["text"]), "steps": page.get("steps", [])})
	return {
		"active": active,
		"mode": mode,
		"day": sim.calendar.day,
		"guide": {"id": guide_id, "name": member.name if member != null else "",
			"short_name": member.short_name if member != null else "",
			"figure": str(member.def.get("figure", "")) if member != null else "", "at": guide_at,
			"has_word": member != null and not member.gone and not member.scene.is_empty(),
			"word": str(member.scene.get("beat", "")) if member != null and not member.gone else ""},
		"say": say_queue.duplicate(true),
		"points_at": pointing.duplicate(),
		"crib": pages,
		"task": Lessons.task(self) if active else {},
		"standing": Lessons.standing(self) if active else {},
		"settled": Lessons.last_settled(self) if active else {},
		"undone_today": Lessons.undone_essentials(self) if active else 0,
		"end_check": str(start().get("end_check", "")),
		"letter": start().get("letter", {}),
		"seen_off": sim._names_of(seen_off),
	}


## Returns and clears the lines the screen has not shown yet.
func take_lines() -> Array[Dictionary]:
	var out := say_queue.duplicate(true)
	say_queue.clear()
	return out


func snapshot() -> Dictionary:
	return SaveState.write(self)


# --- Checks ----------------------------------------------------------------------------


## Every problem with data/onboarding/, in plain words for whoever wrote it.
##
## `laid_over` is the week as an overlay leaves it (with_overlays()),
## checked as the rest is (_overlay_problems()); left out, the week as
## written.
static func validate(data: GameData, laid_over: Dictionary = {}) -> Array[String]:
	var problems: Array[String] = []
	var doc := data.onboarding if laid_over.is_empty() else laid_over
	var start_record: Dictionary = doc.get("start", {})
	if start_record.is_empty():
		return problems  # no tutorial in this content
	var quests: Dictionary = doc.get("quests", {})
	var guides: Array = doc.get("staff", [])
	var holders := guides.filter(func(record: Variant) -> bool: return StaffPosts.lists(record, GUIDE_POST))
	if holders.size() != 1:
		problems.append("The tutorial needs exactly one member of staff with the post %s; %d have it." % [GUIDE_POST, holders.size()])
	elif str(start_record.get("guide", "")) != str((holders[0] as Dictionary).get("id", "")):
		problems.append("onboarding/start.json names the guide %s, who does not hold the post %s." % [start_record.get("guide", ""), GUIDE_POST])
	for record: Variant in guides:
		var label := str((record as Dictionary).get("id", "?"))
		for field: String in ["id", "name", "short_name", "post", "posts", "start", "voice"]:
			if not (record as Dictionary).has(field):
				problems.append("Staff %s is missing %s." % [label, field])
		for key: String in ["greeting", "goodbye", "farewell"]:
			var lines: Variant = ((record as Dictionary).get("voice", {}) as Dictionary).get(key)
			if not lines is Array or (lines as Array).is_empty():
				problems.append("Staff %s has no %s line." % [label, key])
		if StaffPosts.lists(record, GUIDE_POST):
			var beat := StaffStory.beat_of(record, str((record as Dictionary).get("opening_beat", "")))
			var choices: Array = beat.get("choices", [])
			var flags: Array = []
			for choice: Variant in choices:
				flags.append(str(((choice as Dictionary).get("effects", {}) as Dictionary).get("flag", "")).trim_prefix("mode_"))
			for mode_name: String in MODES:
				if not flags.has(mode_name):
					problems.append("Staff %s's opening beat has no answer that sets the mode %s." % [label, mode_name])
	for role: String in ["party_a", "party_b"]:
		var spec: Dictionary = start_record.get(role, {})
		if not PICKS.has(str(spec.get("pick", ""))):
			problems.append("onboarding/start.json's %s picks by an unknown rule: %s." % [role, spec.get("pick", "")])
		if not quests.has(str(spec.get("quest", ""))):
			problems.append("onboarding/start.json's %s is on an unknown quest: %s." % [role, spec.get("quest", "")])
		if Outcome.tier_by_id(str(spec.get("tier", "")), data.tuning).is_empty():
			problems.append("onboarding/start.json's %s has an unknown tier." % role)
		elif int(spec.get("return_day", 0)) < int(spec.get("expected_return_day", 0)):
			problems.append("onboarding/start.json's %s comes home before it is expected." % role)
	for quest_id: Variant in start_record.get("pinned", []):
		if not quests.has(str(quest_id)):
			problems.append("onboarding/start.json pins an unknown quest: %s." % quest_id)
	if data.quest_def(str(start_record.get("slip_w", ""))).is_empty() or quests.has(str(start_record.get("slip_w", ""))):
		problems.append("onboarding/start.json's slip_w must be an ordinary quest from data/quests/.")
	var as_quests := GameData.new()
	as_quests.ranks = data.ranks
	as_quests.tags = data.tags
	as_quests.places = data.places
	as_quests.townsfolk = data.townsfolk  # a curated client may be a townsperson's id
	for quest_id: String in quests:
		var record: Dictionary = (quests[quest_id] as Dictionary).duplicate()
		var block: Variant = record.get("onboarding")
		record.erase("onboarding")
		as_quests.quests.append(record)
		if not data._quests_by_id.get(quest_id, {}).is_empty():
			problems.append("Onboarding quest %s has the id of a quest in data/quests/." % quest_id)
		if not block is Dictionary:
			problems.append("Onboarding quest %s has no onboarding block." % quest_id)
			continue
		if not bool(block.get("fallback", false)) and not ARRIVALS.has(str(block.get("arrives", ""))):
			problems.append("Onboarding quest %s arrives in an unknown way: %s." % [quest_id, block.get("arrives", "")])
		for key: String in ["tier", "tier_cap"]:
			if block.has(key) and Outcome.tier_by_id(str(block[key]), data.tuning).is_empty():
				problems.append("Onboarding quest %s has an unknown %s." % [quest_id, key])
		var detail: Variant = block.get("detail", {})
		if detail is Dictionary and not (detail as Dictionary).is_empty():
			if not REVEALS.has(str(detail.get("reveals", ""))):
				problems.append("Onboarding quest %s's detail reveals something unknown: %s." % [quest_id, detail.get("reveals", "")])
			if not _intake_choices(data).has(str(detail.get("topic", ""))):
				problems.append("Onboarding quest %s's detail is turned up by a question clients are never asked: %s." % [quest_id, detail.get("topic", "")])
			if str(detail.get("reveals", "")) == "tag" and str(detail.get("line", "")).is_empty():
				problems.append("Onboarding quest %s's detail needs the client's line." % quest_id)
	problems.append_array(Quest.validate(as_quests))
	for pair: Array in doc.get("files", {}).get("quests", []):
		if pair[0] != pair[1]:
			problems.append("data/onboarding/quests/%s.json holds the id %s: name the file by its id." % [pair[0], pair[1]])
	for record: Variant in doc.get("fallbacks", []):
		var label := "Fallback %s" % (record as Dictionary).get("id", "?")
		if not FALLBACK_KINDS.has(str(record.get("kind", ""))):
			problems.append("%s is of an unknown kind: %s." % [label, record.get("kind", "")])
		if not BRINGS.has(str(record.get("brings", ""))):
			problems.append("%s brings something unknown: %s." % [label, record.get("brings", "")])
		match str(record.get("brings", "")):
			"client":
				var block: Variant = (quests.get(str(record.get("quest", "")), {}) as Dictionary).get("onboarding", {})
				if not block is Dictionary or not bool((block as Dictionary).get("fallback", false)):
					problems.append("%s brings a quest that is not a fallback quest in data/onboarding/quests/: %s." % [label, record.get("quest", "")])
			"request":
				if not (WorkRequest.KINDS as Array).has(str(record.get("request", ""))):
					problems.append("%s opens an unknown kind of request: %s." % [label, record.get("request", "")])
				if not Lessons.ROLES.has(str(record.get("who", ""))):
					problems.append("%s names an unknown role: %s." % [label, record.get("who", "")])
				if str(record.get("request", "")) == "unwell" and data.condition_def(str(record.get("condition", ""))).is_empty():
					problems.append("%s needs a condition the game knows for them to be unwell with." % label)
	for pair: Array in doc.get("files", {}).get("fallbacks", []):
		if pair[0] != pair[1]:
			problems.append("data/onboarding/fallbacks/%s.json holds the id %s: name the file by its id." % [pair[0], pair[1]])
	var quarrel_record: Dictionary = doc.get("quarrel", {})
	if (quarrel_record.get("causes", []) as Array).is_empty():
		problems.append("onboarding/quarrel.json names nothing a quarrel can start from.")
	for cause: Variant in quarrel_record.get("causes", []):
		if not QUARREL_BETWEEN.has(str((cause as Dictionary).get("between", ""))):
			problems.append("onboarding/quarrel.json's cause %s is between an unknown pair: %s." % [cause.get("id", "?"), cause.get("between", "")])
		if ((cause as Dictionary).get("lines", []) as Array).is_empty():
			problems.append("onboarding/quarrel.json's cause %s has no lines." % cause.get("id", "?"))
	for key: String in ["leaving_event", "left_event", "overdue_event"]:
		if EventLog.record(str(start_record.get(key, ""))).is_empty():
			problems.append("onboarding/start.json's %s is not an event type." % key)
	problems.append_array(Lessons.validate(data, laid_over))
	if laid_over.is_empty():
		problems.append_array(_overlay_problems(data, problems))
	return problems


## What is wrong with the overlays (segments.json, K7; automatic_rooms.json,
## K8): a part one may not change, a field of start.json, a quest or a lesson
## that is not there, and anything the week as one lays it, or as both do,
## gets wrong that the week as written does not.
static func _overlay_problems(data: GameData, found: Array[String]) -> Array[String]:
	var problems: Array[String] = []
	var doc := data.onboarding
	var told: Array[String] = found.duplicate()
	var laid: Array[String] = []
	for overlay: Array in OVERLAYS:
		var over: Dictionary = doc.get(str(overlay[0]), {})
		if over.is_empty():
			continue
		laid.append(str(overlay[0]))
		problems.append_array(_parts_problems(doc, over, "onboarding/%s" % overlay[1]))
		for problem: String in validate(data, with_overlays(doc, [overlay[0]])):
			if not told.has(problem):
				told.append(problem)
				problems.append("%s: %s" % [overlay[2], problem])
	if laid.size() > 1:
		for problem: String in validate(data, with_overlays(doc, laid)):
			if not told.has(problem):
				problems.append("With every overlay laid: %s" % problem)
	return problems


## What one overlay changes that it may not, or that is not there to change.
static func _parts_problems(doc: Dictionary, over: Dictionary, file: String) -> Array[String]:
	var problems: Array[String] = []
	for key: String in over:
		if not OVERLAY_PARTS.has(key) and not key in ["about", "draft"]:
			problems.append("%s may change only %s, not %s." % [file, ", ".join(PackedStringArray(OVERLAY_PARTS)), key])
	for key: String in over.get("start", {}):
		if not (doc.get("start", {}) as Dictionary).has(key):
			problems.append("%s changes start.json's %s, which start.json does not have." % [file, key])
	for quest_id: String in over.get("quests", {}):
		if not (doc.get("quests", {}) as Dictionary).has(quest_id):
			problems.append("%s changes the quest %s, which is not one of the week's." % [file, quest_id])
	var ids := (doc.get("lessons", []) as Array).map(func(record: Dictionary) -> String: return str(record.get("id", "")))
	for lesson_id: String in over.get("lessons", {}):
		if not ids.has(lesson_id):
			problems.append("%s changes the lesson %s, which is not a lesson." % [file, lesson_id])
		elif ((over["lessons"] as Dictionary)[lesson_id] as Dictionary).has("id"):
			problems.append("%s may not change the lesson %s's id." % [file, lesson_id])
	return problems


static func _intake_choices(data: GameData) -> Array:
	var graph: DialogScript = data.dialogs.get("quest_intake")
	var out: Array = []
	if graph == null:
		return out
	for node_id: Variant in graph.nodes:
		for choice: Variant in (graph.nodes[node_id] as Dictionary).get("choices", []):
			out.append(str((choice as Dictionary).get("id", "")))
	return out


## The draft lines and pages in data/onboarding/, for GameData.warnings().
static func drafts(data: GameData) -> Array[String]:
	var out: Array[String] = []
	var count := 0
	for lesson: Variant in data.onboarding.get("lessons", []):
		if bool((lesson as Dictionary).get("draft", false)):
			count += 1
	if count > 0:
		out.append("Draft: %d of the tutorial's lessons have draft lines." % count)
	for record: Variant in data.onboarding.get("staff", []):
		if bool((record as Dictionary).get("draft", false)):
			out.append("Draft: %s's sheet and lines." % (record as Dictionary).get("short_name", (record as Dictionary).get("id", "?")))
	if bool((data.onboarding.get("segments", {}) as Dictionary).get("draft", false)):
		out.append("Draft: the tutorial's words for the day in segments (onboarding/segments.json).")
	if bool((data.onboarding.get("automatic_rooms", {}) as Dictionary).get("draft", false)):
		out.append("Draft: the tutorial's words for the rooms that run themselves (onboarding/automatic_rooms.json).")
	return out
