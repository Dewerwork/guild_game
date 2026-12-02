class_name Adventurer
extends RefCounted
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

var id: String = ""
var name: String = ""
## The class on file. For an applicant, the class they say they are until signed.
var adventurer_class: String = ""
## The class they say they are.
var class_claimed: String = ""
## The class that truly suits them. Hidden.
var class_best: String = ""
var people: String = ""
var age: int = 0
var true_rank: int = 0
var claimed_rank: int = 0
## The rank the clerk put on file: the claim for the starting roster, the
## clerk's rating for anyone signed at the desk, 0 for an applicant.
var rank_on_file: int = 0
## Tag -> rating, 0 to 3. Hidden. A tag that is missing rates 0.
var skills: Dictionary = {}
var greetings: Array[String] = []
var goodbyes: Array[String] = []
## Their backstory, as facts the game can ask about: {"id", "kind", "privacy",
## "feeling", "people", "places", "brief", "tell"}. Read from the sheet; never
## written to. See GameData.FACT_KINDS.
var facts: Array[Dictionary] = []
var hints: Array[String] = []
## The worst of their healing wounds, sickness and fatigue conditions, as the
## old three: HEALTHY, HURT (severity 1 or 2) or BADLY_HURT (3 or 4). The
## truth, known or not. For what the clerk knows, use known_condition().
var condition: Condition:
	get:
		return _condition_from(false)
## Days in town left before the slowest of those conditions heals.
var heal_days_left: int:
	get:
		var most := 0
		for cond: Dictionary in conditions:
			if Conditions.is_body(cond):
				most = maxi(most, int(cond["heal_left"]))
		return most
var place: Place = Place.IN_TOWN
## The truth: false once the adventurer has died, whether or not anyone knows.
var alive: bool = true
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
## Every exam they have sat: {"run", "day", "rank", "margin", "band", "signed_by", "reexam", "called"}.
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
## Every condition they carry, as made by Conditions.make(), oldest first.
var conditions: Array[Dictionary] = []
## The uid the next condition they gain will take.
var next_condition_uid: int = 1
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
## "reasons", "rank_at", "run"}; warnings a report filed (RPT-7): {"day",
## "run", "kind", "words", "tags"}, "*" in tags bearing on any quest; the
## days they were booked for a test; whether the file knows they cannot
## read; and the test whose report they have not been told, or 0.
var readings: Array[Dictionary] = []
var warnings: Array[Dictionary] = []
var test_days: Array[int] = []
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
var yard_log: Array[Dictionary] = []
## The day they last drilled the Wrong Map (R6; PTY-5), or 0.
var map_drilled_day: int = 0
## What the Font showed of them (R7): {"source", "class", "spark"}, or {}.
var font_found: Dictionary = {}

# --- Hidden: spirits and money ----------------------------------------------------
## 0 to 100. Loyalty to the guild: whether they stay with it. What the
## guild does to them moves it.
var loyalty: int = 50
## 0 to 100. How they feel today. Each morning it drifts back toward where it
## settles: morale_base, moved by their memories (Memory.resting_point).
var morale: int = 50
var morale_base: int = 50
## 0 to 100. Their bond with the clerk, apart from loyalty to the guild.
## Trust: whether they believe the clerk. What the clerk chose or said moves it.
var trust: int = 50
## Liking: how much they like the clerk as a person.
var liking: int = 50
## Copper earned from completed quests, all told.
var earned: int = 0
## Their own copper: what they pay for themselves with. Hidden.
var coin: int = 0
## Fund id -> copper put toward it, such as the mill fund.
var funds: Dictionary = {}
## Tags they dread being sent on.
var dreads: Array[String] = []
## Tags of work they look for, and work they would rather not do.
var seeks: Array[String] = []
var avoids: Array[String] = []
## True if their answer to "How are you keeping?" never shows low spirits.
var masks_morale: bool = false
## Reactions marked "once" that have already happened.
var fired_once: Array[String] = []
## Everything in their character sheet, as loaded. Later systems read from here.
var sheet: Dictionary = {}

# --- Memory -----------------------------------------------------------------------
## Their memories of events, oldest first, never removed. See Memory.
var memories: Array[Dictionary] = []
## Events they were part of while away from town: {"event": id, "part": String}.
## They form the memory on the day they come back.
var pending_memories: Array[Dictionary] = []
## How long they hold on to things, as a percent of a memory's usual half-life.
var holds_on: int = 100

# --- Talk ---------------------------------------------------------------------------
## "<line id>#<variant>" -> the day the clerk last heard them say it.
var heard_lines: Dictionary = {}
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
var temperament_overrides: Dictionary = {}
var extra_talents: Array[String] = []
var voice_overrides: Dictionary = {}
## Their own copy of their inventory: each item's sheet entry plus "fixed": bool.
var kit: Array[Dictionary] = []

# --- Their story ------------------------------------------------------------------
## Ids of the story beats that have happened to them.
var fired_beats: Array[String] = []
## Flags their story has set, such as "solo_only".
var story_flags: Array[String] = []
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
## How they feel about each other person on the roster: id -> {"liking",
## "trust", "respect", "attraction"}. Made when the second of them signs on. See Relations.
var relations: Dictionary = {}
## Id -> where their liking for that person started, for drift.
var liking_start: Dictionary = {}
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
	adventurer.greetings.assign(def["greetings"])
	adventurer.goodbyes.assign(def["goodbyes"])
	for fact: Variant in def.get("facts", []):
		if fact is Dictionary:
			adventurer.facts.append(fact)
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
		cond["known"] = not bool(cond["hidden"])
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
	return is_offered() and not is_barred(false)


## What the dispatch form offers: as is_available(), but reading only the
## conditions the clerk knows of (D27). Nobody booked into a room today.
func is_offered() -> bool:
	return on_roster and alive and place == Place.IN_TOWN and not resting and not in_bed and not is_barred(true) \
		and not is_busy()


## Booked for a test or exam until tomorrow morning, or away sitting one.
func is_busy() -> bool:
	return busy_until > 0


## True if an exam certified the rank on file: then only an exam changes it (D6).
func is_examined() -> bool:
	return certified_rank > 0 and certified_rank == rank_on_file


## True if a condition stops them going out: any, or only known ones.
func is_barred(known_only: bool) -> bool:
	for cond: Dictionary in conditions:
		if cond["bars_dispatch"] and (cond["known"] or not known_only):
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
func known_condition() -> Condition:
	return _condition_from(true)


func known_condition_name() -> String:
	return CONDITION_NAMES[known_condition()]


func _condition_from(known_only: bool) -> Condition:
	var worst := 0
	for cond: Dictionary in conditions:
		if Conditions.is_body(cond) and (cond["known"] or not known_only):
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
func condition_fit(tuning: Tuning) -> float:
	var total := float(tuning.get_int("fatigue.fit.%d" % fatigue_band(tuning)))
	for cond: Dictionary in conditions:
		total += Conditions.fit_of(cond)
	return total


## 0 rested, 1 tired, 2 worn out, 3 exhausted.
func fatigue_band(tuning: Tuning) -> int:
	var band := 0
	for i: int in range(3):
		if fatigue >= tuning.get_int("fatigue.bands.%d" % i):
			band = i + 1
	return band


## Adds a new condition of this definition and returns it.
func add_condition(def: Dictionary, where: String, day: int, source: String) -> Dictionary:
	var cond := Conditions.make(def, where, day, source, next_condition_uid)
	next_condition_uid += 1
	conditions.append(cond)
	return cond


func find_condition(uid: int) -> Dictionary:
	for cond: Dictionary in conditions:
		if int(cond["uid"]) == uid:
			return cond
	return {}


func remove_condition(uid: int) -> void:
	for i: int in range(conditions.size()):
		if int(conditions[i]["uid"]) == uid:
			conditions.remove_at(i)
			return


func known_conditions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cond: Dictionary in conditions:
		if cond["known"]:
			out.append(cond)
	return out


## A temperament score, 0 to 100: as a milestone changed it, from their
## sheet, or temperament.default for anyone whose sheet does not give one.
func temperament(trait_name: String, tuning: Tuning) -> int:
	if temperament_overrides.has(trait_name):
		return int(temperament_overrides[trait_name])
	var scores: Variant = sheet.get("temperament", {})
	if scores is Dictionary and (scores as Dictionary).has(trait_name):
		return int(scores[trait_name])
	return tuning.get_int("temperament.default")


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


## An attribute score, or attributes.baseline for anyone whose sheet has
## none, less what their conditions take off it.
func attribute(name_of: String, tuning: Tuning) -> int:
	var score := int(attributes.get(name_of, tuning.get_int("attributes.baseline")))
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
func injure(new_condition: Condition, tuning: Tuning, source: String = "", day: int = 0) -> Dictionary:
	if new_condition == Condition.HEALTHY or new_condition < condition:
		return {}
	for i: int in range(conditions.size() - 1, -1, -1):
		if ["hurt", "badly_hurt"].has(str(conditions[i]["id"])):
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
	cond["known"] = true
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
	"id": "now", "name": "content", "adventurer_class": "clerk", "class_claimed": "content", "class_best": "now",
	"people": "content", "age": "content", "true_rank": "now", "claimed_rank": "content", "rank_on_file": "clerk",
	"skills": "now", "greetings": "content", "goodbyes": "content", "facts": "content", "hints": "content",
	"condition": "derived", "heal_days_left": "derived", "place": "now", "alive": "now", "on_roster": "now",
	"certified_rank": "clerk", "first_certified_rank": "clerk", "certified_day": "clerk", "certified_by": "clerk",
	"certified_signer": "clerk", "exams": "clerk", "exam_wait": "now", "busy_until": "temporary",
	"completed_at_rank": "derived", "returned_day": "then", "history": "clerk", "notes": "clerk", "told_facts": "clerk",
	"chats": "then", "arrives_day": "then", "sheet_from": "then", "signed_day": "then", "form_open": "temporary",
	"form_class": "temporary", "form_rating": "temporary", "form_notes": "clerk", "rating_explained": "temporary",
	"applicant_patience": "temporary", "conditions": "now", "next_condition_uid": "meta", "fatigue": "now",
	"held": "clerk", "hold_bad": "clerk", "clear_day": "clerk", "signed_fit": "clerk", "in_bed": "now",
	"bed_payer": "now", "cleared_by_staff": "clerk", "reports": "clerk", "sat_with_day": "then",
	"room_today": "temporary", "readings": "clerk", "warnings": "clerk", "test_days": "then", "reads_known": "clerk",
	"untold_run": "temporary", "training_focus": "now", "yard_days": "now", "training_progress": "now",
	"trained_skills": "now", "yard_log": "clerk", "map_drilled_day": "then", "font_found": "clerk", "loyalty": "now",
	"morale": "now", "morale_base": "content", "trust": "now", "liking": "now", "earned": "derived", "coin": "now",
	"funds": "now", "dreads": "now", "seeks": "content", "avoids": "content", "masks_morale": "now",
	"fired_once": "then", "sheet": "content", "memories": "then", "pending_memories": "temporary",
	"holds_on": "content", "heard_lines": "then", "patience_left": "temporary", "talk_day": "temporary",
	"talk_trust_gained": "temporary", "talk_liking_gained": "temporary", "last_request_day": "then",
	"request_answer": "temporary", "courier_month": "then", "courier_pending": "temporary",
	"kit_cost_pending": "temporary", "kit_seen_to_pending": "temporary", "xp": "now", "potential": "content",
	"growth_speed": "content", "attributes": "now", "temperament_overrides": "now", "extra_talents": "now",
	"voice_overrides": "now", "kit": "now", "fired_beats": "then", "story_flags": "now", "completed_quests": "derived",
	"last_debrief": "then", "resting_until": "now", "resting": "now", "retired": "now", "left_reason": "then",
	"grieving_until": "now", "grieving_for": "now", "grieving_bereaved": "now", "away_since": "then", "promises": "now",
	"relations": "now", "liking_start": "then", "fund_override": "now", "sends_home_override": "now",
	"story_beat": "temporary", "story_branch": "temporary", "story_pick": "temporary",
}
## Variables whose records mix two kinds, and what they mix. They are split
## when knowledge is built (architecture, phase 5).
const MIXED := {
	"conditions": "the truth of each condition, and whether the clerk knows it (known, named, hidden)",
	"exams": "the file's record of each exam, and its hidden margin",
	"readings": "the file's reading, and the true rank it was taken at",
	"memories": "what they remember, and whether they have told the clerk",
	"history": "what the Journal has of each quest, and what they admitted to at the debrief",
	"promises": "what is owed now, and when and how it was promised",
	"relations": "how they feel now",
}
## The variables a save leaves out, and why (SaveState).
const SAVE_SKIP := {
	"name": SaveState.FROM_DATA,
	"class_claimed": SaveState.FROM_DATA,
	"people": SaveState.FROM_DATA,
	"age": SaveState.FROM_DATA,
	"claimed_rank": SaveState.FROM_DATA,
	"greetings": SaveState.FROM_DATA,
	"goodbyes": SaveState.FROM_DATA,
	"facts": SaveState.FROM_DATA,
	"hints": SaveState.FROM_DATA,
	"morale_base": SaveState.FROM_DATA,
	"seeks": SaveState.FROM_DATA,
	"avoids": SaveState.FROM_DATA,
	"sheet": SaveState.FROM_DATA,
	"holds_on": SaveState.FROM_DATA,
	"potential": SaveState.FROM_DATA,
	"growth_speed": SaveState.FROM_DATA,
	"condition": SaveState.COMPUTED,
	"heal_days_left": SaveState.COMPUTED,
}


func snapshot() -> Dictionary:
	return SaveState.write(self)
