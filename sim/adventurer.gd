class_name Adventurer
extends Person
## One adventurer: on the guild's roster, or still applying at the desk.
##
## Two sets of facts live here. The truth, which the player never sees
## directly: best class, skills, true rank, loyalty, morale. And the file, which
## holds only what the clerk recorded: the class and rank put on file at
## sign-up, the notes from what they said, past quests, and the exams they
## have sat. A certified rank is the guild's word on them: only an exam
## changes it.
##
## Injuries are named conditions (see Conditions). condition and
## heal_days_left are worked out from them, so code written before
## conditions had names keeps working.

enum Condition { HEALTHY, HURT, BADLY_HURT }
## APPLYING: at the front desk, waiting to be signed. LEFT: an applicant who
## went away without signing, or someone who has left the guild.
enum Place { IN_TOWN, AWAY, WAITING_DEBRIEF, APPLYING, LEFT }

const CONDITION_NAMES: Array[String] = ["Healthy", "Hurt", "Badly hurt"]

## The class on file. For an applicant, the class they say they are until signed.
var adventurer_class: String = ""
## The class they say they are.
var class_claimed: String = ""
## The class that truly suits them. Hidden.
var class_best: String = ""
var true_rank: int = 0
var claimed_rank: int = 0
## The rank the clerk put on file: the claim for the starting roster, the
## clerk's rating for anyone signed at the desk, 0 for an applicant.
var rank_on_file: int = 0
## Tag -> rating, 0 to 3. Hidden. A tag that is missing rates 0. The fit
## reads these; the dispatch puzzle reads skill_levels instead.
var skills: Dictionary = {}
## Skill id -> true level, 0 to skills.max_level (dispatch puzzle K0; see
## Skills). Hidden. Nothing in play reads it until resolution.puzzle.
var skill_levels: Dictionary = {}
## Skill id -> the clerk's view of it: {"state": proven or claimed, "level",
## "day", "by"} (Skills.first_knowledge). A skill with no entry is blank.
var skill_knowledge: Dictionary = {}
## Attribute -> what a stone read of it (dispatch puzzle K6; SheetKnowledge):
## {"score", "day", "by": the stone's id}, or for an odd reading {"odd": its
## words, "day", "by"}. An attribute no stone has read has no entry.
var attribute_knowledge: Dictionary = {}
## The room trial they are on (K6): {"skill", "room", "keeper", "booked",
## "ends": the day whose night proves it}, or {}.
var trial: Dictionary = {}
## The skill they are training (K8; SkillTraining): {"skill", "room",
## "keeper", "from", "ends": the day whose night raises it}, or {}.
var skill_training: Dictionary = {}
var greetings: Array[String] = []
var goodbyes: Array[String] = []
var hints: Array[String] = []
## The worst of their healing wounds, sickness and fatigue conditions, as the
## old three: HEALTHY, HURT (severity 1 or 2) or BADLY_HURT (3 or 4). The
## truth, known or not. For what the clerk knows, use known_condition().
var condition: Condition:
	get:
		return _condition_from(null)
## Days in town left before the slowest of those conditions heals.
var heal_days_left: int:
	get:
		var most := 0
		for cond: Dictionary in conditions:
			if Conditions.is_body(cond):
				most = maxi(most, int(cond["heal_left"]))
		return most
var place: Place = Place.IN_TOWN
## False once the desk takes them off the roster: reported dead, or marked
## dead. Also false for an applicant until they are signed.
var on_roster: bool = true
## The rank an exam last certified them at, or 0 if none has. The starting
## roster begins certified at the rank on file (D7).
var certified_rank: int = 0
## The rank they were first certified at, or 0, for Hugh's claim-on-file rule.
var first_certified_rank: int = 0
## The day and signer of their certification, or 0 and "".
var certified_day: int = 0
var certified_by: String = ""
## Who signed it: "clerk", a staff id, or "" for the starting roster.
var certified_signer: String = ""
## Every exam they have sat: {"run", "day", "rank", "band", "signed_by", "reexam", "called"}.
## The band is what the file shows; the margin behind it stays with the run.
var exams: Array[Dictionary] = []
## Rank letter -> the first day they may sit that exam again.
var exam_wait: Dictionary = {}
## Booked into a room until the morning of this day (D22), or 0.
var busy_until: int = 0
## Rank letter -> quests completed at that true rank, for an S petition.
var completed_at_rank: Dictionary = {}
## The day they last came back to town. Healing starts the morning after.
var returned_day: int = 0
## Past quests, in words: {"day", "quest", "outcome", "condition"}.
var history: Array[Dictionary] = []
var notes: String = ""
## Ids of the backstory facts they have told the clerk.
var told_facts: Array[String] = []
## How many chats you have started with them, to seed each one differently.
var chats: int = 0

# --- Arrival and sign-up ---------------------------------------------------------
## The day they walk in to sign up, or 0 for someone on the roster from the start.
var arrives_day: int = 0
## For someone whose sheet is not among the adventurers but on a member of
## staff's record (their "returning"): that member's id. "" for everyone else.
var sheet_from: String = ""
## The day they were signed at the desk, or 0.
var signed_day: int = 0
## The sign-up form: true once they have given their pitch.
var form_open: bool = false
## The class and rank (as a number) written on the sign-up form, or "" and 0.
var form_class: String = ""
var form_rating: int = 0
## What the clerk wrote down from their own words at the desk.
var form_notes: Array[String] = []
## True once the clerk has explained a rating below their claim.
var rating_explained: bool = false
## Their patience at the desk, drawn when they arrive.
var applicant_patience: int = 0

# --- Conditions and fatigue --------------------------------------------------------
## 0 to 100. Rises with work, falls with rest. Hidden; the file shows a word.
var fatigue: int = 0
## Sister Thole is keeping them back: she has assessed or treated them and
## not yet signed them fit for duty.
var held: bool = false
## True if she rated anything badly hurt while keeping them back, which adds
## a day to her clearing.
var hold_bad: bool = false
## The day she will sign them fit, once every known condition that heals has
## healed; 0 until then.
var clear_day: int = 0
## True once the clerk has signed them fit over her advice. Lasts until they
## next leave town.
var signed_fit: bool = false
## True while in a bed in the infirmary.
var in_bed: bool = false
## Who pays for their bed: "desk", or their own id.
var bed_payer: String = "desk"
## Sister Thole cleared them since they last went out.
var cleared_by_staff: bool = false
## Written reports about them, newest first: {"day", "kind", "by", "title", "lines"}.
var reports: Array[Dictionary] = []
## The day the clerk last sat with them, or 0.
var sat_with_day: int = 0
## Where they spend today (R3; RM-3): "hall", "yard", "magic", "infirmary",
## or the room of an exam they sit; "" before the day's choice, or with
## rooms.daily_places off (everyone in town is in the hall).
var room_today: String = ""
## Attribute tests (R4): the readings on file, newest first: {"attribute",
## "reading", "low_band", "high_band", "floor", "day", "format", "proctor",
## "reasons", "run"}; warnings a report filed (RPT-7): {"day",
## "run", "kind", "words", "tags"}, "*" in tags bearing on any quest; the
## days they were booked for a test; whether the file knows they cannot
## read; and the test whose report they have not been told, or 0.
var readings: Array[Dictionary] = []
var warnings: Array[Dictionary] = []
var reads_known: bool = false
var untold_run: int = 0
## Training (R5): the focus set for them, {"focus": "attribute:dexterity" (or
## "field:", "skill:", "class:"), "until_week", "by": "clerk"}, or {}; days in
## the yard this week; progress toward a skill's next rating ("field:x",
## "skill:x") and weeks retraining toward a class ("class:x"); field skill
## ratings gained by training; and Jory's yard log lines about them, newest
## first: {"week", "day", "line"}.
var training_focus: Dictionary = {}
var yard_days: int = 0
var training_progress: Dictionary = {}
var trained_skills: Dictionary = {}
## The day they last drilled the Wrong Map (R6; PTY-5), or 0.
var map_drilled_day: int = 0
## Downtime (town-build-brief section 9). What they like to do with free
## time and what they avoid: {"likes": [activity ids], "avoids": [...]},
## from the sheet's "downtime" and any new taste since.
var downtime_tastes: Dictionary = {}
## Thirds of a day's training or rest an evening has added: "train" ->
## 0 to 2, "rest" -> 0 to 2. A third third counts as a whole day.
var town_thirds: Dictionary = {}
## The day they last mended their gear, or 0 (Downtime.tended_fit).
var kit_tended_day: int = 0
## The place they spent this evening at, or "", for the rest of the night's
## steps; cleared each morning.
var evening_at: String = ""
## What the Font showed of them (R7): {"source", "class", "spark"}, or {}.
var font_found: Dictionary = {}

# --- Hidden: spirits and money ----------------------------------------------------
## True if their answer to "How are you keeping?" never shows low spirits.
var masks_morale: bool = false

# --- Memory -----------------------------------------------------------------------

# --- Talk ---------------------------------------------------------------------------
## "<line id>#<variant>" -> the day the clerk last heard them say it.
var heard_lines: Dictionary = {}
## "<line id>#<variant>" -> how many times the clerk has heard them say it,
## for how long it is spent (SpentLines, dialog D5).
var heard_times: Dictionary = {}
## Their turning points taken: turn id -> the day (Turns, dialog D6). Lines
## of theirs those replaced are not said again.
var turned: Dictionary = {}
## The questions they have asked the clerk, and what the clerk said
## (Questions, dialog D7): question id -> {"day", "answer" (the answer's id,
## or "" for none), "about", "later" (the day it came back, or -1), and
## "quest" for a question about a job}.
var asked_clerk: Dictionary = {}
## How the clerk last saw them in a chat (HallTalk.SEEN_STATE: their
## condition, their spirits, how they held the clerk), so a stage direction
## comes only when one of those has changed (dialog.asides_on_change).
var seen_at_desk: Dictionary = {}
## Patience left for talking today, refilled each morning.
var patience_left: int = 0
## The day trust and liking last moved from talk, and how much each has
## risen that day, against talk.bond_cap_per_day.
var talk_day: int = 0
var talk_trust_gained: int = 0
var talk_liking_gained: int = 0

# --- Asking for work, and the courier -------------------------------------------
## The day they last came to the desk asking for work.
var last_request_day: int = -1000
## The day they last brought the clerk the one thing on their mind: a story
## scene, a request at the desk, or a memory they opened a chat with (OnMind,
## dialog D2). At most one a day.
var mind_day: int = -1000
## "Something on their mind" from events (Minds, dispatch puzzle K9): the
## scene waiting for them at the desk, or {}; how long the event log was when
## the clerk last talked with them, so only what they have learned since is
## on their mind; and a request the clerk put off, {"event", "kind", "due"},
## or {}. Each saved only when set (save_extra).
var mind_scene: Dictionary = {}
var mind_mark: int = 0
var mind_later: Dictionary = {}
## How the clerk answered their request today: one of WorkRequest.ANSWERS, or "".
var request_answer: String = ""
## The month the guild last carried their pay home, or 0.
var courier_month: int = 0
## True between asking the guild to carry their pay and the desk paying for it.
var courier_pending: bool = false
## Set by the kit chat choice, for the desk to pay: the cost of seeing to an item, or 0.
var kit_cost_pending: int = 0
## Set by the kit chat choice when they agree: the item seen to, for the desk to record.
var kit_seen_to_pending: String = ""

# --- Growth ---------------------------------------------------------------------
## Experience towards the next rank. Hidden.
var xp: int = 0
## The highest rank they can reach, as a number. Hidden.
var potential: int = 0
## "slow", "steady" or "fast".
var growth_speed: String = "steady"
## Attribute name -> score, such as "strength": 15. Grows with each rank.
var attributes: Dictionary = {}
## What milestones have changed. These win over the sheet, which is shared
## and never written to.
var extra_talents: Array[String] = []
var voice_overrides: Dictionary = {}
## Their own copy of their inventory: each item's sheet entry plus "fixed": bool.
var kit: Array[Dictionary] = []

# --- Their story ------------------------------------------------------------------
## Completed quests, all told.
var completed_quests: int = 0
## What their last debrief was like, for story beats that follow one:
## {"day", "tags", "hidden", "completed", "self_hurt", "others_hurt", "badly_hurt", "partners"}.
var last_debrief: Dictionary = {}
## The day they are back from rest or leave, or 0. In town, but not free to go out.
var resting_until: int = 0
## True while resting. Kept up to date each morning.
var resting: bool = false
## Off the roster to keep house with their spouse, but still about the hall (Romance).
var retired: bool = false
## Why they left the guild ("story", "loyalty", "grief", "follows"...), or "".
var left_reason: String = ""
## Grieving until this day (exclusive), for whom, and whether they lost a
## spouse, partner, kin or like kin (Grief).
var grieving_until: int = 0
var grieving_for: String = ""
var grieving_bereaved: bool = false
## The day they last left town with a party.
var away_since: int = 0
## Promises the clerk has made them, open: {"kind", "person", "tag", "until", "made", "words", "event"} (Promises).
var promises: Array[Dictionary] = []
## The clerk's advice on how to spend their free time, while it holds:
## {"activity", "against", "until", "made", "approach", "done"} (Advice), or {}.
var advice: Dictionary = {}
## A fund their story has given them, or closed: replaces the sheet's.
var fund_override: Dictionary = {}
## The share of their pay sent toward their fund, if their story changed it, or -1.
var sends_home_override: int = -1
## The beat waiting at the desk for an answer: which branch it took, and the choice picked.
var story_beat: String = ""
var story_branch: int = -1
var story_pick: int = -1


static func from_def(def: Dictionary, data: GameData) -> Adventurer:
	var adventurer := Adventurer.new()
	adventurer.sheet = def
	adventurer.id = str(def["id"])
	adventurer.name = str(def["name"])
	adventurer.class_claimed = str(def["class_claimed"])
	adventurer.class_best = str(def["class_best"])
	adventurer.adventurer_class = adventurer.class_claimed
	adventurer.people = str(def.get("people", "Human"))
	adventurer.age = int(def.get("age", 0))
	adventurer.true_rank = data.rank_value(str(def["true_rank"]))
	adventurer.claimed_rank = data.rank_value(str(def["claimed_rank"]))
	adventurer.skills = (def["skills"] as Dictionary).duplicate()
	adventurer.skill_levels = Skills.true_levels(def, data)
	adventurer.skill_knowledge = Skills.first_knowledge(def, adventurer.skill_levels, data)
	adventurer.greetings.assign(def["greetings"])
	adventurer.goodbyes.assign(def["goodbyes"])
	for fact: Variant in def.get("facts", []):
		if fact is Dictionary:
			adventurer.facts.append(fact)
	adventurer.make_backstory()
	adventurer.arrives_day = int(def.get("arrives_day", 0))
	adventurer.loyalty = int(def.get("loyalty", data.tuning.get_int("loyalty.default_start")))
	adventurer.morale = int(def.get("morale", data.tuning.get_int("morale.default_start")))
	adventurer.dreads.assign(def.get("dreads", []))
	adventurer.seeks.assign(def.get("seeks", []))
	adventurer.avoids.assign(def.get("avoids", []))
	adventurer.holds_on = int(def.get("holds_on", 100))
	adventurer.morale_base = Memory.base_for(adventurer.morale, adventurer, data.tuning)
	var social := int((def.get("temperament", {}) as Dictionary).get("sociability", data.tuning.get_int("temperament.default"))) \
		if def.get("temperament") is Dictionary else data.tuning.get_int("temperament.default")
	adventurer.trust = clampi(int(def.get("trust", data.tuning.get_int("bond.trust_start"))), 0, 100)
	adventurer.liking = clampi(int(def.get("liking", data.tuning.get_int("bond.liking_start")
		+ roundi(float(social - 50) / data.tuning.get_float("bond.liking_per_sociability")))), 0, 100)
	adventurer.masks_morale = bool(def.get("masks_morale", false))
	var tastes: Variant = def.get("downtime", {})
	if tastes is Dictionary:
		adventurer.downtime_tastes = {"likes": (tastes as Dictionary).get("likes", []).duplicate(),
			"avoids": (tastes as Dictionary).get("avoids", []).duplicate()}
	if adventurer.arrives_day > 0:
		adventurer.place = Place.APPLYING
		adventurer.on_roster = false
	else:
		adventurer.rank_on_file = adventurer.claimed_rank
		adventurer.certified_rank = adventurer.rank_on_file
		adventurer.first_certified_rank = adventurer.rank_on_file
	# Without a potential on their sheet, they stay at the rank they are.
	adventurer.potential = data.rank_value(str(def["potential"])) if def.has("potential") else adventurer.true_rank
	adventurer.growth_speed = str(def.get("growth", "steady"))
	var scores: Variant = def.get("attributes", {})
	if scores is Dictionary:
		for attribute_name: Variant in scores:
			var entry: Variant = scores[attribute_name]
			adventurer.attributes[str(attribute_name)] = int((entry as Dictionary).get("score", 0)) if entry is Dictionary else int(entry)
	adventurer.coin = data.tuning.get_int("coin.default_start")
	for item: Variant in def.get("inventory", []):
		if item is Dictionary:
			var copy: Dictionary = (item as Dictionary).duplicate(true)
			copy["fixed"] = false
			adventurer.kit.append(copy)
			if str(copy.get("item", "")) == "Coin":
				adventurer.coin = int(copy.get("value", 0))
	# Old harm they arrive with: they know of it, and keep it to themselves.
	for entry: Variant in def.get("conditions", []):
		var cond_def := data.condition_def(str((entry as Dictionary).get("id", "")))
		if cond_def.is_empty():
			continue
		var place := str((entry as Dictionary).get("place", (cond_def["places"] as Array)[0]))
		var cond := adventurer.add_condition(cond_def, place, 0, "own")
		cond["aware"] = true
		cond["hidden"] = bool((entry as Dictionary).get("hidden", true))
	return adventurer


## In the hall: on the roster and not away on a quest.
func is_in_town() -> bool:
	return (on_roster or retired) and alive and (place == Place.IN_TOWN or place == Place.WAITING_DEBRIEF)


## Free to sit in the hall: in town, debriefed, not badly hurt and not
## resting. Someone retired sits too.
func can_sit() -> bool:
	return alive and (on_roster or retired) and place == Place.IN_TOWN and condition != Condition.BADLY_HURT and not resting


## Free to join a party: in town, debriefed, out of bed, not resting, and
## with nothing that stops them going out. The truth: an unknown condition
## that bars dispatch counts here.
func is_available() -> bool:
	return _is_free() and not is_barred()


## What the dispatch form offers: as is_available(), but reading only the
## conditions the clerk knows of (D27). Nobody booked into a room today.
func is_offered(file: ClerkKnowledge) -> bool:
	return _is_free() and not is_barred(file)


## In town, on the roster, up and about, and not booked today.
func _is_free() -> bool:
	return on_roster and alive and place == Place.IN_TOWN and not resting and not in_bed and not is_busy()


## Booked for a test or exam until tomorrow morning, or away sitting one.
func is_busy() -> bool:
	return busy_until > 0


## True if an exam certified the rank on file: then only an exam changes it (D6).
func is_examined() -> bool:
	return certified_rank > 0 and certified_rank == rank_on_file


## True if a condition stops them going out: any of them, or, given the
## clerk's knowledge, only those on the clerk's file.
func is_barred(file: ClerkKnowledge = null) -> bool:
	for cond: Dictionary in conditions:
		if cond["bars_dispatch"] and (file == null or file.knows_condition(cond)):
			return true
	return false


## Waiting at the front desk to be signed.
func is_applying() -> bool:
	return place == Place.APPLYING


## Gone from the guild for good, as far as the desk knows: left, turned away,
## or taken off the roster after being signed.
func is_gone() -> bool:
	if retired:
		return false
	return place == Place.LEFT or (not on_roster and place != Place.APPLYING)


func condition_name() -> String:
	return CONDITION_NAMES[condition]


## The old three, from the conditions the clerk knows of.
func known_condition(file: ClerkKnowledge) -> Condition:
	return _condition_from(file)


func known_condition_name(file: ClerkKnowledge) -> String:
	return CONDITION_NAMES[known_condition(file)]


func _condition_from(file: ClerkKnowledge) -> Condition:
	var worst := 0
	for cond: Dictionary in conditions:
		if Conditions.is_body(cond) and (file == null or file.knows_condition(cond)):
			worst = maxi(worst, int(cond["severity"]))
	if worst == 0:
		return Condition.HEALTHY
	return Condition.HURT if worst <= 2 else Condition.BADLY_HURT


## A tag skill, less what their conditions take off it, from 0 to 3.
func skill(tag: String) -> int:
	var rating := int(skills.get(tag, 0))
	for cond: Dictionary in conditions:
		rating += Conditions.skill_of(cond, tag)
	return clampi(rating, 0, 3)


## Every tag skill, after their conditions.
func effective_skills() -> Dictionary:
	var out := skills.duplicate()
	for cond: Dictionary in conditions:
		for tag: Variant in (cond["effects"] as Dictionary).get("skills", {}):
			out[str(tag)] = int(out.get(str(tag), 0))
	for tag: Variant in out:
		out[tag] = skill(str(tag))
	return out


## What their conditions and fatigue take off a party's fit.
## extra_fatigue: fatigue gained since they set out, on a hard road (quest
## resolution 5.5), which counts in the layers after it.
func condition_fit(tuning: Tuning, extra_fatigue: int = 0) -> float:
	var total := float(tuning.get_int("fatigue.fit.%d" % fatigue_band_of(fatigue + extra_fatigue, tuning)))
	for cond: Dictionary in conditions:
		total += Conditions.fit_of(cond)
	return total


## 0 rested, 1 tired, 2 worn out, 3 exhausted.
func fatigue_band(tuning: Tuning) -> int:
	return fatigue_band_of(fatigue, tuning)


## The band a fatigue of this much is in.
static func fatigue_band_of(value: int, tuning: Tuning) -> int:
	var band := 0
	for i: int in range(3):
		if value >= tuning.get_int("fatigue.bands.%d" % i):
			band = i + 1
	return band


## Every talent they have: those on their sheet, and any gained since.
func talent_ids() -> Array[String]:
	var out: Array[String] = []
	for talent_id: Variant in sheet.get("talents", []):
		out.append(str(talent_id))
	for talent_id: String in extra_talents:
		if not out.has(talent_id):
			out.append(talent_id)
	return out


## How they regard a member of staff, 0 to 100 (WAT-5): the sheet's
## "staff_regard" for them, or 50. Nothing moves it yet.
func regard_for(staff_id: String) -> int:
	var regard: Variant = sheet.get("staff_regard", {})
	if regard is Dictionary and (regard as Dictionary).has(staff_id):
		return clampi(int(regard[staff_id]), 0, 100)
	return 50


## An attribute score, or attributes.default_score for anyone whose sheet
## has none, less what their conditions take off it.
func attribute(name_of: String, tuning: Tuning) -> int:
	var score := int(attributes.get(name_of, tuning.get_int("attributes.default_score")))
	for cond: Dictionary in conditions:
		score += Conditions.attribute_of(cond, name_of)
	return score


## How much their unfixed kit costs the fit, as a negative number or 0.
func kit_fit() -> int:
	var total := 0
	for item: Dictionary in kit:
		if not item.get("fixed", false):
			total += int(item.get("fit", 0))
	return total


## What the armour and shields they own soak for them on a trip (quest
## resolution 5.8): {"any": points, "badly_hurt": points that only turn badly
## hurt into hurt}.
func kit_soak() -> Dictionary:
	var out := {"any": 0, "badly_hurt": 0}
	for item: Dictionary in kit:
		var points := int(item.get("soak", 0))
		if points <= 0:
			continue
		var bucket := "badly_hurt" if str(item.get("soak_only", "")) == Gear.SOAK_ONLY_BADLY_HURT else "any"
		out[bucket] = int(out[bucket]) + points
	return out


## Each piece's content from the sheet again, after a load: the sheet may
## have changed since it was saved (a soak, a new type, B41). Only whether a
## piece has been seen to is their own. A piece the sheet has gained since
## (the starting six's kit, quest resolution B36) is added, not yet seen to.
func refresh_kit() -> void:
	var on_sheet := {}
	for entry: Variant in sheet.get("inventory", []):
		if entry is Dictionary:
			on_sheet[str((entry as Dictionary).get("item", ""))] = entry
	var held := {}
	for i: int in range(kit.size()):
		held[str(kit[i].get("item", ""))] = true
		var entry: Variant = on_sheet.get(str(kit[i].get("item", "")))
		if entry is Dictionary:
			var copy: Dictionary = (entry as Dictionary).duplicate(true)
			copy["fixed"] = bool(kit[i].get("fixed", false))
			kit[i] = copy
	for item_name: Variant in on_sheet:
		if not held.has(item_name):
			var copy: Dictionary = (on_sheet[item_name] as Dictionary).duplicate(true)
			copy["fixed"] = false
			kit.append(copy)


## After a load: any attribute the sheet has gained since it was saved (the
## starting six's, quest resolution B36) at the sheet's score. Scores they
## had are theirs.
func refresh_attributes() -> void:
	var scores: Variant = sheet.get("attributes", {})
	if not scores is Dictionary:
		return
	for attribute_name: Variant in scores:
		if not attributes.has(str(attribute_name)):
			var entry: Variant = scores[attribute_name]
			attributes[str(attribute_name)] = int((entry as Dictionary).get("score", 0)) if entry is Dictionary else int(entry)


## Filed in a class that does not suit them.
func is_misfiled() -> bool:
	return adventurer_class != class_best


## Lines in their own voice, such as "success": as a milestone changed them,
## from their sheet, or [] if they have none.
func voice_lines(key: String) -> Array:
	if voice_overrides.get(key) is Array:
		return voice_overrides[key]
	var voice: Variant = sheet.get("voice", {})
	if voice is Dictionary and (voice as Dictionary).get(key) is Array:
		return voice[key]
	return []


## Their own lines for the sign-up desk, such as "pitch", or [] if they have none.
func sign_up_lines(key: String) -> Array:
	var lines: Variant = sheet.get("sign_up", {})
	if lines is Dictionary and (lines as Dictionary).get(key) is Array:
		return lines[key]
	return []


## The fund their pay goes toward, such as {"id": "mill_fund", ...}, or {}.
func fund_def() -> Dictionary:
	if not fund_override.is_empty():
		return {} if fund_override.get("closed", false) else fund_override
	var fund: Variant = sheet.get("fund", {})
	return fund if fund is Dictionary else {}


## The share of their pay, in percent, that goes toward their fund.
func sends_home_percent() -> int:
	return sends_home_override if sends_home_override >= 0 else int(sheet.get("sends_home_percent", 100))


## Applies a general injury, as before conditions had names: a known Hurt or
## Badly hurt. A new injury restarts the healing count, and a lighter injury
## never replaces a worse one. Returns the condition added, or {}.
func injure(new_condition: Condition, tuning: Tuning, source: String = "", day: int = 0,
		file: ClerkKnowledge = null) -> Dictionary:
	if new_condition == Condition.HEALTHY or new_condition < condition:
		return {}
	for i: int in range(conditions.size() - 1, -1, -1):
		if ["hurt", "badly_hurt"].has(str(conditions[i]["id"])):
			if file != null:
				file.forget_condition(conditions[i])
			conditions.remove_at(i)
	var hurt := new_condition == Condition.HURT
	var def := {
		"id": "hurt" if hurt else "badly_hurt",
		"name": "Hurt" if hurt else "Badly hurt",
		"kind": "wound",
		"severity": 1 if hurt else 3,
		"heal_days": tuning.get_int("injury.hurt_heal_days" if hurt else "injury.badly_hurt_heal_days"),
		"effects": {"fit": tuning.get_int("fit.per_hurt_member") * (1 if hurt else 2)},
		"bars_dispatch": not hurt,
		"visible": true,
		"pain": 1 if hurt else 2,
	}
	var cond := add_condition(def, "body", day, source)
	cond["aware"] = true
	if file != null:
		file.file_condition(cond)
	return cond


## A day in town: every condition that heals is a day nearer healed, two if
## a treatment still has days to save. Returns the conditions that healed.
func heal_one_day() -> Array[Dictionary]:
	var healed: Array[Dictionary] = []
	for cond: Dictionary in conditions:
		if not Conditions.heals(cond):
			continue
		var step := 1
		if int(cond["bonus_left"]) > 0:
			cond["bonus_left"] = int(cond["bonus_left"]) - 1
			step += 1
		cond["heal_left"] = maxi(0, int(cond["heal_left"]) - step)
		if int(cond["heal_left"]) == 0:
			healed.append(cond)
	for cond: Dictionary in healed:
		remove_condition(int(cond["uid"]))
	return healed


## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"adventurer_class": "clerk", "class_claimed": "content", "class_best": "now", "true_rank": "now",
	"claimed_rank": "content", "rank_on_file": "clerk", "skills": "now", "skill_levels": "now",
	"skill_knowledge": "clerk", "attribute_knowledge": "clerk", "trial": "now", "skill_training": "now", "greetings": "content", "goodbyes": "content",
	"hints": "content", "condition": "derived", "heal_days_left": "derived", "place": "now", "on_roster": "now",
	"certified_rank": "clerk", "first_certified_rank": "clerk", "certified_day": "clerk", "certified_by": "clerk",
	"certified_signer": "clerk", "exams": "clerk", "exam_wait": "now", "busy_until": "temporary",
	"completed_at_rank": "derived", "returned_day": "then", "history": "clerk", "notes": "clerk", "told_facts": "clerk",
	"chats": "then", "arrives_day": "then", "sheet_from": "then", "signed_day": "then", "form_open": "temporary",
	"form_class": "temporary", "form_rating": "temporary", "form_notes": "clerk", "rating_explained": "temporary",
	"applicant_patience": "temporary", "fatigue": "now", "held": "clerk", "hold_bad": "clerk", "clear_day": "clerk",
	"signed_fit": "clerk", "in_bed": "now", "bed_payer": "now", "cleared_by_staff": "clerk", "reports": "clerk",
	"sat_with_day": "then", "room_today": "temporary", "readings": "clerk", "warnings": "clerk", "reads_known": "clerk",
	"untold_run": "temporary", "training_focus": "now", "yard_days": "now", "training_progress": "now",
	"trained_skills": "now", "map_drilled_day": "then", "downtime_tastes": "now", "town_thirds": "now",
	"kit_tended_day": "now", "evening_at": "temporary", "font_found": "clerk", "masks_morale": "now",
	"heard_lines": "then", "heard_times": "then", "turned": "then", "asked_clerk": "then", "seen_at_desk": "clerk", "patience_left": "temporary", "talk_day": "temporary",
	"talk_trust_gained": "temporary", "talk_liking_gained": "temporary", "last_request_day": "then", "mind_day": "then",
	"mind_scene": "temporary", "mind_mark": "then", "mind_later": "now",
	"request_answer": "temporary", "courier_month": "then", "courier_pending": "temporary",
	"kit_cost_pending": "temporary", "kit_seen_to_pending": "temporary", "xp": "now", "potential": "content",
	"growth_speed": "content", "attributes": "now", "extra_talents": "now", "voice_overrides": "now", "kit": "now",
	"completed_quests": "derived", "last_debrief": "then", "resting_until": "now", "resting": "now", "retired": "now",
	"left_reason": "then", "grieving_until": "now", "grieving_for": "now", "grieving_bereaved": "now",
	"away_since": "then", "promises": "now", "advice": "now", "fund_override": "now", "sends_home_override": "now",
	"story_beat": "temporary", "story_branch": "temporary", "story_pick": "temporary",
}
## Variables whose records mix two kinds, and what they mix. They are split
## when knowledge is built (architecture, phase 5).
const MIXED := {
	"history": "what the Journal has of each quest, and what they admitted to at the debrief",
	"promises": "what is owed now, and when and how it was promised",
}
## The variables a save leaves out, and why (SaveState).
const SAVE_SKIP := {
	"class_claimed": SaveState.FROM_DATA,
	"claimed_rank": SaveState.FROM_DATA,
	"greetings": SaveState.FROM_DATA,
	"goodbyes": SaveState.FROM_DATA,
	"hints": SaveState.FROM_DATA,
	"potential": SaveState.FROM_DATA,
	"growth_speed": SaveState.FROM_DATA,
	"condition": SaveState.COMPUTED,
	"heal_days_left": SaveState.COMPUTED,
	"evening_at": "where they spent the evening, for the night's steps only; cleared each morning",
	"attribute_knowledge": "what the stones have read of them, saved only when there is any (save_extra)",
	"trial": "the room trial they are on, saved only while there is one (save_extra)",
	"skill_training": "the skill they are training, saved only while they are (save_extra)",
	"mind_scene": "something on their mind waiting at the desk, saved only while there is one (save_extra)",
	"mind_mark": "when the clerk last talked with them, for what is on their mind, saved only once set (save_extra)",
	"mind_later": "a request put off, saved only while there is one (save_extra)",
}


func snapshot() -> Dictionary:
	return SaveState.write(self)


## What the stones have read and the trial they are on (K6), and the skill
## they are training (K8), each only when there is one, so a save without
## them is as it was before K6.
## What the stones have read and the trial they are on (K6), and what is on
## their mind (K9), each only when there is one, so a save without them is
## as it was before.
func save_extra() -> Dictionary:
	var out := {}
	if not attribute_knowledge.is_empty():
		out["attribute_knowledge"] = attribute_knowledge.duplicate(true)
	if not trial.is_empty():
		out["trial"] = trial.duplicate(true)
	if not skill_training.is_empty():
		out["skill_training"] = skill_training.duplicate(true)
	if not mind_scene.is_empty():
		out["mind_scene"] = mind_scene.duplicate(true)
	if mind_mark > 0:
		out["mind_mark"] = mind_mark
	if not mind_later.is_empty():
		out["mind_later"] = mind_later.duplicate(true)
	return out


func load_extra(saved: Dictionary) -> void:
	var read: Variant = saved.get("attribute_knowledge", {})
	attribute_knowledge = (read as Dictionary).duplicate(true) if read is Dictionary else {}
	var booked: Variant = saved.get("trial", {})
	trial = (booked as Dictionary).duplicate(true) if booked is Dictionary else {}
	var training: Variant = saved.get("skill_training", {})
	skill_training = (training as Dictionary).duplicate(true) if training is Dictionary else {}


## The room a trial (K6) or a skill's training (K8) keeps them in, or "".
func booked_room() -> String:
	if not trial.is_empty():
		return str(trial.get("room", ""))
	return str(skill_training.get("room", ""))
	var scene: Variant = saved.get("mind_scene", {})
	mind_scene = (scene as Dictionary).duplicate(true) if scene is Dictionary else {}
	mind_mark = int(saved.get("mind_mark", 0))
	var later: Variant = saved.get("mind_later", {})
	mind_later = (later as Dictionary).duplicate(true) if later is Dictionary else {}
