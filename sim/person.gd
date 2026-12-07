class_name Person
extends RefCounted
## Anyone in the world: what an adventurer and a member of staff have in
## common, and what townspeople and clients will share when the town needs
## them (architecture 2.2). Rules that need only what is here take a Person,
## so they work for anyone.
##
## A class that extends this lists only its own variables in its tables
## (FIELD_KINDS, MIXED, SAVE_SKIP); the tables here cover the rest. They have
## their own names because a class cannot declare a constant its base has.

var id: String = ""
var name: String = ""
var people: String = ""
var age: int = 0

# --- Spirits ------------------------------------------------------------------
## 0 to 100. Loyalty to the guild: whether they stay with it. What the
## guild does to them moves it.
var loyalty: int = 50
## 0 to 100. How they feel today.
var morale: int = 50
## 0 to 100. Their bond with the clerk, apart from loyalty to the guild.
## Trust: whether they believe the clerk. What the clerk chose or said moves it.
var trust: int = 50
## Liking: how much they like the clerk as a person.
var liking: int = 50
## Trust and liking lost that come back by themselves, a point a week, until
## repaid: {"trust": n, "liking": n}. Only for learning the clerk was caught
## out (Gossip.caught_costs, Gossip.repay_week).
var owed_back: Dictionary = {}

# --- Their story --------------------------------------------------------------
## Ids of the story beats that have happened to them.
var fired_beats: Array[String] = []

## The content record they were made from, as loaded: an adventurer's
## sheet, a member of staff's record. Read it; never change it. A plain
## variable, not a method: it is read in the game's hottest loops.
var sheet: Dictionary = {}
## Flags their story and the rules have set, such as "solo_only".
var flags: Array[String] = []
## Temperament scores a milestone has changed: trait -> 0 to 100.
var temperament_overrides: Dictionary = {}


# --- Life, tastes, bonds, memories, conditions and coin -------------------------
# Staff carry these empty until the game gives them a use.
## Their backstory, as facts the game can ask about: {"id", "kind", "privacy",
## "feeling", "people", "places", "brief", "tell"}. Read from the sheet; never
## written to. See GameData.FACT_KINDS.
var facts: Array[Dictionary] = []
## The same backstory as events before day 1, one for each fact
## (make_backstory). The Journal gives each its id. Not saved.
var backstory: Array[Dictionary] = []
## The truth: false once they have died, whether or not anyone knows.
var alive: bool = true
## Every condition they carry, as made by Conditions.make(), oldest first.
var conditions: Array[Dictionary] = []
## The uid the next condition they gain will take.
var next_condition_uid: int = 1
## Where morale settles: each morning it drifts back toward this, moved by
## their memories (Memory.resting_point).
var morale_base: int = 50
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
## Reactions marked "once" that have already happened.
var fired_once: Array[String] = []
## Their memories of events, oldest first, never removed. See Memory.
var memories: Array[Dictionary] = []
## Events they were part of while away from town: {"event": id, "part": String}.
## They form the memory on the day they come back.
var pending_memories: Array[Dictionary] = []
## How long they hold on to things, as a percent of a memory's usual half-life.
var holds_on: int = 100
## Their view of the clerk (Reputation), -reputation.cap to +reputation.cap,
## as worked out on clerk_view_day. Hidden: the clerk hears it only in words.
var clerk_view: int = 0
## The day clerk_view was worked out, or -1 when it must be worked out again.
var clerk_view_day: int = -1
## Their news worth passing on (Gossip.news_of), kept from day to day:
## their memories of something told that had not faded on unfaded_day,
## oldest first, each with the day it fades; and how many memories they
## had then. A memory once faded stays faded, as nothing makes one
## stronger again, so only newer ones are looked at again.
var unfaded: Array[Dictionary] = []
var unfaded_seen: int = 0
var unfaded_day: int = -1
## The same for what pulls their morale (Memory.memory_pull): their memories
## not faded on pulling_day, oldest first, each with the day it fades; and
## how many memories they had then.
var pulling: Array[Dictionary] = []
var pulling_seen: int = 0
var pulling_day: int = -1
## Their memories of something the clerk did that counts toward clerk_view:
## {"at": index in memories, "amount": its own or others value}.
var clerk_memories: Array[Dictionary] = []
## How they feel about each other person on the roster: id -> {"liking",
## "trust", "respect", "attraction"}. Made when the second of them signs on. See Relations.
var relations: Dictionary = {}
## Id -> where their liking for that person started, for drift.
var liking_start: Dictionary = {}
## What they owe, oldest first: {"to": a person's id, "amount": copper,
## "since": the day it began}, and "written": true once it has been unpaid
## for town.debt_days. Hidden. Paid from coin at the week's end
## (Downtime.debts_week).
var debts: Array[Dictionary] = []

## The four spirits, in the order they are written everywhere.
const SPIRITS: Array[String] = ["loyalty", "morale", "trust", "liking"]


## Moves their spirits by {"loyalty", "morale", "trust", "liking"}, each kept
## within 0 to 100. Returns how far each really moved.
func shift(changes: Dictionary) -> Dictionary:
	var moved := {}
	for spirit: String in SPIRITS:
		var old: int = get(spirit)
		set(spirit, clampi(old + int(changes.get(spirit, 0)), 0, 100))
		moved[spirit] = int(get(spirit)) - old
	return moved


## Adds a new condition of this definition and returns it.
func add_condition(def: Dictionary, where: String, day: int, source: String) -> Dictionary:
	var cond := Conditions.make(def, where, day, source, next_condition_uid)
	cond["holder"] = id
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


## The conditions on the clerk's file, by what the clerk knows.
func known_conditions(file: ClerkKnowledge) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cond: Dictionary in conditions:
		if file.knows_condition(cond):
			out.append(cond)
	return out


## Makes their backstory into events before day 1, one for each fact:
##   {"id": 0 until the Journal takes it, "day": 0, "type": "backstory",
##    "size": 1, "people": {their id: "lived"}, "quest": "", "witnesses": [],
##    "facts": {"fact": the fact's id, "kind", "privacy", and "feeling" if
##              the sheet gives one}}
func make_backstory() -> void:
	backstory.clear()
	for fact: Dictionary in facts:
		var about := {"fact": str(fact.get("id", "")), "kind": str(fact.get("kind", "")), "privacy": str(fact.get("privacy", ""))}
		if fact.has("feeling"):
			about["feeling"] = fact["feeling"]
		backstory.append({"id": 0, "day": 0, "type": "backstory", "size": 1, "people": {id: "lived"}, "quest": "",
			"facts": about, "witnesses": []})


## Sets a flag, once.
func set_flag(flag: String) -> void:
	if not flags.has(flag):
		flags.append(flag)


func clear_flag(flag: String) -> void:
	flags.erase(flag)


## A temperament score, 0 to 100: as a milestone changed it, from their
## record, or temperament.default for anyone whose record does not give one.
func temperament(trait_name: String, tuning: Tuning) -> int:
	if temperament_overrides.has(trait_name):
		return int(temperament_overrides[trait_name])
	var scores: Variant = sheet.get("temperament", {})
	if scores is Dictionary and (scores as Dictionary).has(trait_name):
		return int(scores[trait_name])
	return tuning.get_int("temperament.default")


## What kind of thing each variable here is (FieldKinds).
const PERSON_FIELD_KINDS := {
	"id": "meta", "name": "content", "people": "content", "age": "content", "loyalty": "now", "morale": "now",
	"trust": "now", "liking": "now", "fired_beats": "then", "sheet": "content", "flags": "now",
	"temperament_overrides": "now",
	"facts": "content", "alive": "now", "conditions": "now", "next_condition_uid": "meta", "morale_base": "content",
	"earned": "derived", "coin": "now", "funds": "now", "dreads": "now", "seeks": "content", "avoids": "content",
	"fired_once": "then", "memories": "then", "pending_memories": "temporary", "holds_on": "content", "relations":
	"now", "liking_start": "then",
	"backstory": "content", "owed_back": "now", "clerk_view": "temporary", "clerk_view_day": "derived",
	"clerk_memories": "derived", "debts": "now", "unfaded": "derived", "unfaded_seen": "derived",
	"unfaded_day": "derived", "pulling": "derived", "pulling_seen": "derived", "pulling_day": "derived",
}
## Variables here whose records mix two kinds, and what they mix. They are
## split when knowledge is built (architecture, phase 5).
const PERSON_MIXED := {
	"relations": "how they feel now",
}
## The variables here that a save leaves out, and why (SaveState).
const PERSON_SAVE_SKIP := {
	"name": SaveState.FROM_DATA,
	"people": SaveState.FROM_DATA,
	"age": SaveState.FROM_DATA,
	"sheet": SaveState.FROM_DATA,
	"facts": SaveState.FROM_DATA,
	"morale_base": SaveState.FROM_DATA,
	"seeks": SaveState.FROM_DATA,
	"avoids": SaveState.FROM_DATA,
	"holds_on": SaveState.FROM_DATA,
	"backstory": SaveState.FROM_DATA,
	"clerk_view": "today's view, worked out again from clerk_memories on the first read of a day (Reputation.of)",
	"clerk_view_day": SaveState.DERIVED,
	"clerk_memories": SaveState.DERIVED,
	"unfaded": SaveState.DERIVED,
	"unfaded_seen": SaveState.DERIVED,
	"unfaded_day": SaveState.DERIVED,
	"pulling": SaveState.DERIVED,
	"pulling_seen": SaveState.DERIVED,
	"pulling_day": SaveState.DERIVED,
}
