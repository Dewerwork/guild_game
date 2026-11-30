class_name Adventurer
extends RefCounted
## One adventurer on the guild's roster.

enum Condition { HEALTHY, HURT, BADLY_HURT }
enum Place { IN_TOWN, AWAY, WAITING_DEBRIEF }

const CONDITION_NAMES: Array[String] = ["Healthy", "Hurt", "Badly hurt"]

var id: String = ""
var name: String = ""
var adventurer_class: String = ""
var true_rank: int = 0
var claimed_rank: int = 0
var greetings: Array[String] = []
var goodbyes: Array[String] = []
var hints: Array[String] = []
var condition: Condition = Condition.HEALTHY
## Days in town left before the current injury heals.
var heal_days_left: int = 0
var place: Place = Place.IN_TOWN
## The truth: false once the adventurer has died, whether or not anyone knows.
var alive: bool = true
## False once the desk takes them off the roster: reported dead, or marked dead.
var on_roster: bool = true
var tested: bool = false
## The day they last came back to town. Healing starts the morning after.
var returned_day: int = 0
## Past quests, in words: {"day", "quest", "outcome", "condition"}.
var history: Array[Dictionary] = []
var notes: String = ""
## Indexes into hints of the stories they have told you this month.
var heard_hints: Array[int] = []
## How many chats you have started with them, to seed each one differently.
var chats: int = 0

# --- Spirits: hidden, shown only as a mood word and in what they say ------------
## How they feel about the adventuring life, 0 to 100. Too low and they quit.
var morale: int = 60
## How they feel about the guild, 0 to 100. Too low and they leave for another.
var loyalty: int = 50
## Days in a row they have spent in the hall, fit to go, without being sent out.
var idle_days: int = 0
## What they have come to the counter about, or empty. Keys: "kind" ("slip",
## "work", "accepted", "talk", "leaving"), "day", "text", and for some kinds
## "quest_id", "tag", "reason".
var request: Dictionary = {}
## True once you have talked them out of leaving this month. It works once.
var persuaded: bool = false
## Why they are no longer on the roster, if they left alive: "quit" or "left".
var departed: String = ""


static func from_def(def: Dictionary, data: GameData) -> Adventurer:
	var adventurer := Adventurer.new()
	adventurer.id = str(def["id"])
	adventurer.name = str(def["name"])
	adventurer.adventurer_class = str(def["class"])
	adventurer.true_rank = data.rank_value(str(def["true_rank"]))
	adventurer.claimed_rank = data.rank_value(str(def["claimed_rank"]))
	adventurer.greetings.assign(def["greetings"])
	adventurer.goodbyes.assign(def["goodbyes"])
	adventurer.hints.assign(def["hints"])
	var tuning := data.tuning
	adventurer.morale = clampi(int(def.get("morale", tuning.get_int("spirits.start_morale"))), 0, 100)
	adventurer.loyalty = clampi(int(def.get("loyalty", tuning.get_int("spirits.start_loyalty"))), 0, 100)
	return adventurer


## In the hall: on the roster and not away on a quest.
func is_in_town() -> bool:
	return on_roster and alive and place != Place.AWAY


## Free to join a party: in town, debriefed, and not badly hurt.
func is_available() -> bool:
	return on_roster and alive and place == Place.IN_TOWN and condition != Condition.BADLY_HURT


func condition_name() -> String:
	return CONDITION_NAMES[condition]


## Moves morale and loyalty, keeping both between 0 and 100.
func cheer(morale_change: int, loyalty_change: int = 0) -> void:
	morale = clampi(morale + morale_change, 0, 100)
	loyalty = clampi(loyalty + loyalty_change, 0, 100)


## The word the file shows for their morale: Eager, Content, Restless or Low.
func mood_name(tuning: Tuning) -> String:
	if morale >= tuning.get_int("spirits.eager_from"):
		return "Eager"
	if morale >= tuning.get_int("spirits.content_from"):
		return "Content"
	if morale >= tuning.get_int("spirits.restless_from"):
		return "Restless"
	return "Low"


## How they feel about the guild, for what they say: "high", "middling" or "low".
func loyalty_band(tuning: Tuning) -> String:
	if loyalty >= tuning.get_int("spirits.loyal_from"):
		return "high"
	if loyalty >= tuning.get_int("spirits.steady_from"):
		return "middling"
	return "low"


func has_request() -> bool:
	return not request.is_empty()


func request_kind() -> String:
	return str(request.get("kind", ""))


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
		"condition": condition,
		"heal_days_left": heal_days_left,
		"place": place,
		"alive": alive,
		"on_roster": on_roster,
		"tested": tested,
		"returned_day": returned_day,
		"history": history.duplicate(true),
		"notes": notes,
		"heard_hints": heard_hints.duplicate(),
		"chats": chats,
		"morale": morale,
		"loyalty": loyalty,
		"idle_days": idle_days,
		"request": request.duplicate(true),
		"persuaded": persuaded,
		"departed": departed,
	}
