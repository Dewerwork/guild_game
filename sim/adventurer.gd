class_name Adventurer
extends RefCounted
## One adventurer: on the guild's roster, or still applying at the desk.
##
## Two sets of facts live here. The truth, which the player never sees
## directly: best class, skills, true rank, loyalty, morale. And the file, which
## holds only what the clerk recorded: the class and rank put on file at
## sign-up, the notes from what they said, past quests, and a tested rank.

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
var condition: Condition = Condition.HEALTHY
## Days in town left before the current injury heals.
var heal_days_left: int = 0
var place: Place = Place.IN_TOWN
## The truth: false once the adventurer has died, whether or not anyone knows.
var alive: bool = true
## False once the desk takes them off the roster: reported dead, or marked
## dead. Also false for an applicant until they are signed.
var on_roster: bool = true
## True once they have sat a rank test. The result can go stale as they grow.
var tested: bool = false
## The rank they tested at, and the day of the test, or 0.
var tested_rank: int = 0
var tested_day: int = 0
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
	# Without a potential on their sheet, they stay at the rank they are.
	adventurer.potential = data.rank_value(str(def["potential"])) if def.has("potential") else adventurer.true_rank
	adventurer.growth_speed = str(def.get("growth", "steady"))
	var scores: Variant = def.get("attributes", {})
	if scores is Dictionary:
		for attribute_name: Variant in scores:
			var entry: Variant = scores[attribute_name]
			adventurer.attributes[str(attribute_name)] = int((entry as Dictionary).get("score", 0)) if entry is Dictionary else int(entry)
	for item: Variant in def.get("inventory", []):
		if item is Dictionary:
			var copy: Dictionary = (item as Dictionary).duplicate(true)
			copy["fixed"] = false
			adventurer.kit.append(copy)
	return adventurer


## In the hall: on the roster and not away on a quest.
func is_in_town() -> bool:
	return (on_roster or retired) and alive and (place == Place.IN_TOWN or place == Place.WAITING_DEBRIEF)


## Free to sit in the hall: in town, debriefed, not badly hurt and not
## resting. Someone retired sits too.
func can_sit() -> bool:
	return alive and (on_roster or retired) and place == Place.IN_TOWN and condition != Condition.BADLY_HURT and not resting


## Free to join a party: in town, debriefed, and not badly hurt.
func is_available() -> bool:
	return on_roster and alive and place == Place.IN_TOWN and condition != Condition.BADLY_HURT and not resting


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


func skill(tag: String) -> int:
	return int(skills.get(tag, 0))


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


## An attribute score, or attributes.baseline for anyone whose sheet has none.
func attribute(name_of: String, tuning: Tuning) -> int:
	return int(attributes.get(name_of, tuning.get_int("attributes.baseline")))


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


## Applies a new injury. A new injury restarts the healing count, and a
## lighter injury never replaces a worse one.
func injure(new_condition: Condition, tuning: Tuning) -> void:
	if new_condition == Condition.HEALTHY or new_condition < condition:
		return
	condition = new_condition
	if new_condition == Condition.HURT:
		heal_days_left = tuning.get_int("injury.hurt_heal_days")
	else:
		heal_days_left = tuning.get_int("injury.badly_hurt_heal_days")


func heal_one_day() -> void:
	if condition == Condition.HEALTHY:
		return
	heal_days_left -= 1
	if heal_days_left <= 0:
		heal_days_left = 0
		condition = Condition.HEALTHY


func snapshot() -> Dictionary:
	return {
		"id": id,
		"class": adventurer_class,
		"rank_on_file": rank_on_file,
		"condition": condition,
		"heal_days_left": heal_days_left,
		"place": place,
		"alive": alive,
		"on_roster": on_roster,
		"retired": retired,
		"grieving_until": grieving_until,
		"grieving_for": grieving_for,
		"grieving_bereaved": grieving_bereaved,
		"away_since": away_since,
		"promises": promises.duplicate(true),
		"tested": tested,
		"returned_day": returned_day,
		"history": history.duplicate(true),
		"notes": notes,
		"told_facts": told_facts.duplicate(),
		"chats": chats,
		"signed_day": signed_day,
		"form_open": form_open,
		"form_class": form_class,
		"form_rating": form_rating,
		"form_notes": form_notes.duplicate(),
		"rating_explained": rating_explained,
		"applicant_patience": applicant_patience,
		"loyalty": loyalty,
		"morale": morale,
		"trust": trust,
		"liking": liking,
		"memories": memories.duplicate(true),
		"pending_memories": pending_memories.duplicate(true),
		"heard_lines": heard_lines.duplicate(),
		"patience_left": patience_left,
		"talk_day": talk_day,
		"talk_trust_gained": talk_trust_gained,
		"talk_liking_gained": talk_liking_gained,
		"earned": earned,
		"funds": funds.duplicate(),
		"fired_once": fired_once.duplicate(),
		"last_request_day": last_request_day,
		"courier_month": courier_month,
		"tested_rank": tested_rank,
		"tested_day": tested_day,
		"true_rank_value": true_rank,
		"xp": xp,
		"attributes": attributes.duplicate(),
		"temperament_overrides": temperament_overrides.duplicate(),
		"extra_talents": extra_talents.duplicate(),
		"voice_overrides": voice_overrides.duplicate(true),
		"skills": skills.duplicate(),
		"dreads": dreads.duplicate(),
		"kit": kit.duplicate(true),
		"fired_beats": fired_beats.duplicate(),
		"story_flags": story_flags.duplicate(),
		"completed_quests": completed_quests,
		"resting_until": resting_until,
		"relations": relations.duplicate(true),
		"liking_start": liking_start.duplicate(),
		"fund_override": fund_override.duplicate(),
		"sends_home_override": sends_home_override,
		"story_beat": story_beat,
	}
