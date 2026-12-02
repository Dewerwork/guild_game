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

## What kind of thing each variable here is (FieldKinds).
const PERSON_FIELD_KINDS := {
	"id": "meta", "name": "content", "people": "content", "age": "content", "loyalty": "now", "morale": "now",
	"trust": "now", "liking": "now", "fired_beats": "then",
}
## The variables here that a save leaves out, and why (SaveState).
const PERSON_SAVE_SKIP := {
	"name": SaveState.FROM_DATA,
	"people": SaveState.FROM_DATA,
	"age": SaveState.FROM_DATA,
}
