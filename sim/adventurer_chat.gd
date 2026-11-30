class_name AdventurerChat
extends RefCounted
## The context for chatting with an adventurer in the hall: their greeting,
## how they are keeping, how they feel about the guild, the stories of their
## past work (each told once a month), and their goodbye. Someone who has come
## to the counter wanting to talk can be heard out, and someone handing in
## their papers can be talked round, once a month. Runs data/dialog/adventurer_talk.json.
##
## How they say they are keeping shows their spirits, unless their sheet says
## they hide them (masks_morale): then low spirits never show.
##
## It holds no state of its own between calls. What they have already told
## you lives on the Adventurer; the rest lives on the Conversation.

const SPEC := {
	"public": ["condition", "has_unheard_stories", "request"],
	"private": ["has_story", "morale_band", "loyalty", "staying"],
	"effects": ["pick_story", "hear_out", "persuade"],
	"lookups": ["name", "greetings", "goodbyes", "hurt_lines", "badly_hurt_lines", "keeping_lines", "keeping_low_lines", "story"],
	"public_lookups": ["name"],
	"speakers": ["clerk", "adventurer"],
	"end_reasons": ["goodbye"],
	"required_choices": ["goodbye"],
	"notes": false,
	"patience_costs": "",
}

var adventurer: Adventurer
var data: GameData
var conversation: Conversation
## The story picked by pick_story, for the line that follows it in the same call.
var _story: String = ""


func _init(who: Adventurer, game_data: GameData, chat: Conversation) -> void:
	adventurer = who
	data = game_data
	conversation = chat


func spec() -> Dictionary:
	return SPEC


func speaker_name(role: String) -> String:
	return adventurer.name if role == "adventurer" else "You"


# --- Conditions ----------------------------------------------------------------


## {"condition": "healthy" | "hurt" | "badly_hurt"}
func pred_condition(arg: Variant) -> bool:
	return adventurer.condition_name().to_lower().replace(" ", "_") == str(arg)


func pred_has_unheard_stories(arg: Variant) -> bool:
	return (adventurer.heard_hints.size() < adventurer.hints.size()) == bool(arg)


func pred_has_story(arg: Variant) -> bool:
	return (not _story.is_empty()) == bool(arg)


## {"request": "talk" | "leaving" | ...}: what they came to the counter about.
## Public: you can see why they are standing there.
func pred_request(arg: Variant) -> bool:
	return adventurer.request_kind() == str(arg)


## {"morale_band": "high" | "steady" | "low"}: their spirits as they let them show.
func pred_morale_band(arg: Variant) -> bool:
	var band := Reactions.morale_band(adventurer.morale, data.tuning)
	if adventurer.masks_morale and band == "low":
		band = "high"
	return band == str(arg)


## {"loyalty": "high" | "middling" | "low"}
func pred_loyalty(arg: Variant) -> bool:
	return adventurer.loyalty_band(data.tuning) == str(arg)


## {"staying": true}: they are not, or no longer, handing in their papers.
func pred_staying(arg: Variant) -> bool:
	return (adventurer.request_kind() != "leaving") == bool(arg)


# --- Effects -------------------------------------------------------------------


## Picks a story they have not told yet this month, and remembers it is told.
func eff_pick_story(_arg: Variant) -> void:
	var unheard: Array[int] = []
	for i: int in range(adventurer.hints.size()):
		if not adventurer.heard_hints.has(i):
			unheard.append(i)
	if unheard.is_empty():
		_story = ""
		return
	var index := unheard[conversation.rng.randi_range(0, unheard.size() - 1)]
	adventurer.heard_hints.append(index)
	_story = adventurer.hints[index]


## Hearing out someone who came to the counter to talk lifts their morale.
func eff_hear_out(_arg: Variant) -> void:
	if adventurer.request_kind() != "talk":
		return
	Reactions.fire(adventurer, "heard_out", data.default_reactions)
	adventurer.request = {}


## Talking someone round who is handing in their papers. It works once a
## month: it lifts morale and loyalty, and if that is enough, they stay.
func eff_persuade(_arg: Variant) -> void:
	if adventurer.request_kind() != "leaving" or adventurer.persuaded:
		return
	adventurer.persuaded = true
	Reactions.fire(adventurer, "talked_round", data.default_reactions)
	if Spirits.leaving_reason(adventurer, data.tuning).is_empty():
		adventurer.request = {}


# --- Values and lists ----------------------------------------------------------


func lookup_name() -> String:
	return adventurer.name


func lookup_greetings() -> Array:
	return adventurer.greetings


func lookup_goodbyes() -> Array:
	return adventurer.goodbyes


func lookup_hurt_lines() -> Array:
	return _own_or(adventurer.voice_lines("hurt"), data.injury_lines.get("hurt", []))


func lookup_badly_hurt_lines() -> Array:
	return _own_or(adventurer.voice_lines("badly_hurt"), data.injury_lines.get("badly_hurt", []))


func lookup_keeping_lines() -> Array:
	return _own_or(adventurer.voice_lines("keeping"), data.default_voice.get("keeping", []))


func lookup_keeping_low_lines() -> Array:
	return _own_or(adventurer.voice_lines("keeping_low"), data.default_voice.get("keeping_low", []))


static func _own_or(own: Array, fallback: Variant) -> Array:
	if not own.is_empty():
		return own
	return fallback if fallback is Array else []


func lookup_story() -> String:
	return _story
