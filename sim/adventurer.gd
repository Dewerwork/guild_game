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
	return adventurer


## In the hall: on the roster and not away on a quest.
func is_in_town() -> bool:
	return on_roster and alive and place != Place.AWAY


## Free to join a party: in town, debriefed, and not badly hurt.
func is_available() -> bool:
	return on_roster and alive and place == Place.IN_TOWN and condition != Condition.BADLY_HURT


func condition_name() -> String:
	return CONDITION_NAMES[condition]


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
	}
