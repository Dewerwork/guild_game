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

# --- Their story --------------------------------------------------------------
## Ids of the story beats that have happened to them.
var fired_beats: Array[String] = []

## Flags their story and the rules have set, such as "solo_only".
var flags: Array[String] = []
## Temperament scores a milestone has changed: trait -> 0 to 100.
var temperament_overrides: Dictionary = {}

## The four spirits, in the order they are written everywhere.
const SPIRITS: Array[String] = ["loyalty", "morale", "trust", "liking"]


## The content record they were made from: an adventurer's sheet, a member
## of staff's record. Read it; never change it.
func record() -> Dictionary:
	return {}


## Moves their spirits by {"loyalty", "morale", "trust", "liking"}, each kept
## within 0 to 100. Returns how far each really moved.
func shift(changes: Dictionary) -> Dictionary:
	var moved := {}
	for spirit: String in SPIRITS:
		var old: int = get(spirit)
		set(spirit, clampi(old + int(changes.get(spirit, 0)), 0, 100))
		moved[spirit] = int(get(spirit)) - old
	return moved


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
	var scores: Variant = record().get("temperament", {})
	if scores is Dictionary and (scores as Dictionary).has(trait_name):
		return int(scores[trait_name])
	return tuning.get_int("temperament.default")


## What kind of thing each variable here is (FieldKinds).
const PERSON_FIELD_KINDS := {
	"id": "meta", "name": "content", "people": "content", "age": "content", "loyalty": "now", "morale": "now",
	"trust": "now", "liking": "now", "fired_beats": "then", "flags": "now",
	"temperament_overrides": "now",
}
## The variables here that a save leaves out, and why (SaveState).
const PERSON_SAVE_SKIP := {
	"name": SaveState.FROM_DATA,
	"people": SaveState.FROM_DATA,
	"age": SaveState.FROM_DATA,
}
