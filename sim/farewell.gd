class_name Farewell
extends RefCounted
## The context for someone who has come to the desk to say they are leaving
## (REL-18). Runs data/dialog/farewell.json like a request: it costs no slot.
##
## They say why, in their own words. The clerk can let them go well, ask
## them to stay (farewell.appeal_percent, plus their trust above
## farewell.trust_at over 2), or promise something fitting the reason
## (farewell.promise_percent, plus the same): rest for grief, work soon for
## loyalty run out. Following someone and retiring cannot be talked round.
## The roll is made here, with the conversation's own generator, and the
## answer written on the Adventurer (request_answer) for the Simulation to
## act on: "gone:<choice>" or "stayed:<choice>".

const SPEC := {
	"public": ["reason", "can_stay", "offers"],
	"private": ["stayed"],
	"effects": ["answer"],
	"lookups": ["name", "why", "person", "promise_words", "stay_words", "go_words", "parting"],
	"public_lookups": ["person", "promise_words"],
	"speakers": ["clerk", "adventurer"],
	"end_reasons": ["gone", "done", "ignored"],
	"required_choices": ["let_go"],
	"notes": false,
	"patience_costs": "",
}
## Reasons someone comes to say goodbye for. A story beat's leaving has its own scene.
const REASONS: Array[String] = ["loyalty", "grief", "follows", "retired"]
## The ones the clerk can talk round.
const CAN_STAY: Array[String] = ["loyalty", "grief"]
## The promise that fits each reason, or "".
const PROMISE_FOR := {"loyalty": "work_soon", "grief": "rest"}

var data: GameData
var adventurer: Adventurer
var conversation: Conversation
var tuning: Tuning
var reason: String
## The name of whom they follow, or whom they lost.
var person_name: String
## The clerk's words for the promise that fits, filled, or "".
var promise_words: String


func _init(game_data: GameData, who: Adventurer, talk: Conversation, rules: Tuning, why: String, about: String,
		offer: String) -> void:
	data = game_data
	adventurer = who
	conversation = talk
	tuning = rules
	reason = why
	person_name = about
	promise_words = offer


func spec() -> Dictionary:
	return SPEC


func speaker_name(role: String) -> String:
	return adventurer.name if role == "adventurer" else "You"


static func promise_kind(why: String) -> String:
	return str(PROMISE_FOR.get(why, ""))


# --- Conditions --------------------------------------------------------------


func pred_reason(arg: Variant) -> bool:
	return reason == str(arg)


func pred_can_stay(arg: Variant) -> bool:
	return CAN_STAY.has(reason) == bool(arg)


func pred_offers(arg: Variant) -> bool:
	return (not promise_words.is_empty()) == bool(arg)


func pred_stayed(arg: Variant) -> bool:
	return adventurer.request_answer.begins_with("stayed") == bool(arg)


# --- Effects -------------------------------------------------------------------


## {"answer": "let_go" | "ask_stay" | "promise"}. Asking and promising roll here.
func eff_answer(arg: Variant) -> void:
	var choice := str(arg)
	if choice == "let_go" or not CAN_STAY.has(reason):
		adventurer.request_answer = "gone:" + choice
		return
	var base := tuning.get_int("farewell.appeal_percent") if choice == "ask_stay" else tuning.get_int("farewell.promise_percent")
	var percent := base + maxi(0, adventurer.trust - tuning.get_int("farewell.trust_at")) / 2
	var stayed := conversation.rng.randi_range(1, 100) <= percent
	adventurer.request_answer = ("stayed:" if stayed else "gone:") + choice


# --- Values ------------------------------------------------------------------------


func lookup_name() -> String:
	return adventurer.name


func lookup_person() -> String:
	return person_name


func lookup_promise_words() -> String:
	return promise_words


## Why they are going, by reason: the sheet's farewell_<reason> lines, or anyone's.
func lookup_why() -> Array:
	return _voice("farewell_" + reason)


func lookup_stay_words() -> Array:
	return _voice("farewell_stay")


func lookup_go_words() -> Array:
	return _voice("farewell_go")


## Their last word on leaving: the sheet's goodbyes, or anyone's parting line.
func lookup_parting() -> Array:
	if not adventurer.goodbyes.is_empty():
		return adventurer.goodbyes
	return _voice("farewell_parting")


func _voice(key: String) -> Array:
	var own := adventurer.voice_lines(key)
	return own if not own.is_empty() else data.default_voice.get(key, [])
