class_name KinTalk
extends RefCounted
## The context for someone come to the desk about a death (KinVisits,
## town-build-brief 12): family or a friend of the dead, from the town. Runs
## data/dialog/kin.json like a request: it costs no slot. They say who they
## are and whom they have come about. The clerk tells it plainly, softens
## it, or tells it plainly and says the guild will see to the burying,
## offered only while the desk can afford town.kin_payment. The answer is
## written on the visit (Simulation.kin_visits) for KinVisits to act on once
## the talk is over.

const SPEC := {
	"public": ["can_pay"],
	"private": ["blamed"],
	"effects": ["answer"],
	"lookups": ["visitor", "dead", "tie", "telling", "blamed_name"],
	"public_lookups": ["telling"],
	"speakers": ["clerk", "visitor"],
	"end_reasons": ["done", "ignored"],
	"required_choices": ["plain", "soften", "pay"],
	"notes": false,
	"patience_costs": "",
}

## The visit, as Simulation.kin_visits keeps it: the answer goes on it.
var visit: Dictionary
var conversation: Conversation
var visitor_name: String
var dead_name: String
## How the visitor speaks of the dead: "my daughter".
var tie: String
## What the clerk says, telling it plainly (KinVisits.telling).
var telling: String
## The name of whom the clerk's version blames, if not the dead, or "".
var blamed_name: String
## Whether the desk can pay for the burying.
var can_pay: bool


func _init(the_visit: Dictionary, talk: Conversation, visitor: String, dead: String, tie_words: String, told: String,
		blamed: String, afford: bool) -> void:
	visit = the_visit
	conversation = talk
	visitor_name = visitor
	dead_name = dead
	tie = tie_words
	telling = told
	blamed_name = blamed
	can_pay = afford


func spec() -> Dictionary:
	return SPEC


func speaker_name(role: String) -> String:
	return visitor_name if role == "visitor" else "You"


# --- Conditions --------------------------------------------------------------


func pred_can_pay(arg: Variant) -> bool:
	return can_pay == bool(arg)


func pred_blamed(arg: Variant) -> bool:
	return (not blamed_name.is_empty()) == bool(arg)


# --- Effects -------------------------------------------------------------------


## {"answer": "plain" | "soften" | "pay"}.
func eff_answer(arg: Variant) -> void:
	visit["answer"] = str(arg)


# --- Values ------------------------------------------------------------------------


func lookup_visitor() -> String:
	return visitor_name


func lookup_dead() -> String:
	return dead_name


func lookup_tie() -> String:
	return tie


func lookup_telling() -> String:
	return telling


func lookup_blamed_name() -> String:
	return blamed_name
