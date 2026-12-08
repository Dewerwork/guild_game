class_name StaffTalk
extends RefCounted
## Talking to a member of staff (R8; RM-5, R8-2): runs data/dialog/staff_talk.json,
## a small graph of its own until the conversation system's topics are
## widened to staff. Free.
##
## They greet the clerk, or, if a scene of their story is waiting, play it
## (StaffStory). A scene with choices waits for the clerk's answer, and the
## reply and its effects follow. Then the clerk can ask how the room is, ask
## what their record's "talk" lets them be asked (once each), or say goodbye.

const SPEC := {
	"public": ["scene_choice", "scene_open", "has_ask"],
	"private": [],
	"effects": ["play", "pick", "ask"],
	"lookups": ["first_choice", "second_choice", "third_choice", "first_ask", "second_ask", "third_ask"],
	"public_lookups": ["first_choice", "second_choice", "third_choice", "first_ask", "second_ask", "third_ask"],
	"speakers": ["clerk", "staff", "other", "narrator"],
	"end_reasons": ["done"],
	"required_choices": ["goodbye"],
	"notes": false,
	"patience_costs": "",
}
## How many asks the graph offers at once.
const MAX_ASKS := 3

var sim: Simulation
var member: Staff
var conversation: Conversation


func _init(simulation: Simulation, who: Staff, talk: Conversation) -> void:
	sim = simulation
	member = who
	conversation = talk


func spec() -> Dictionary:
	return SPEC


func speaker_name(role: String) -> String:
	match role:
		"clerk":
			return "You"
		"staff":
			return member.name
		"other":
			var beat := StaffStory.beat_of(member.def, str(member.scene.get("beat", "")))
			var other := sim.find_adventurer(str(beat.get("with", "")))
			return other.name if other != null else ""
	return ""


## The asks the clerk can put to them now: their record's "talk" asks whose
## conditions hold, not asked before.
func asks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if sim.onboarding != null:
		sim.onboarding.add_job_asks(member, out, MAX_ASKS)
	for entry: Variant in (member.def.get("talk", {}) as Dictionary).get("asks", []):
		var ask: Dictionary = entry
		if member.flags.has("asked:%s" % ask["id"]):
			continue
		if not StaffStory.holds(sim, member, ask.get("when", {})):
			continue
		if out.size() >= MAX_ASKS:
			break
		out.append(ask)
	return out


# --- Conditions --------------------------------------------------------------


## {"scene_choice": n}: true if the waiting scene's nth choice is open.
func pred_scene_choice(arg: Variant) -> bool:
	return not member.scene.is_empty() and (member.scene.get("choices", []) as Array).size() >= int(arg)


## {"scene_open": bool}: whether a scene is waiting for the clerk's answer.
func pred_scene_open(arg: Variant) -> bool:
	return (not member.scene.is_empty() and not (member.scene.get("choices", []) as Array).is_empty()) == bool(arg)


## {"has_ask": n}: true if there is an nth thing to ask them now.
func pred_has_ask(arg: Variant) -> bool:
	return asks().size() >= int(arg)


# --- Effects -------------------------------------------------------------------


## {"play": "opening" | "room" | "goodbye"}: the waiting scene (heard now, if
## it has no choices) or their greeting; how the room is; their goodbye.
func eff_play(arg: Variant) -> void:
	match str(arg):
		"opening":
			if member.scene.is_empty():
				conversation.say("staff", member.line("greeting", sim.staff_greeting_fill(member)), self)
				return
			for line: Variant in member.scene["lines"]:
				conversation.say(_role(str(line["speaker"])), str(line["text"]), self)
			member.scene["played"] = true
			if (member.scene.get("choices", []) as Array).is_empty():
				member.scene = {}
		"room":
			var lines: Array = (member.def.get("talk", {}) as Dictionary).get("room", [])
			conversation.say("staff", str(lines[0]) if not lines.is_empty() else member.line("report"), self)
		"goodbye":
			conversation.say("staff", member.line("goodbye"), self)


## {"pick": n}: the clerk answers the waiting scene with its nth choice; the
## reply is said and the choice's effects apply.
func eff_pick(arg: Variant) -> void:
	for line: Dictionary in StaffStory.answer(sim, member, int(arg) - 1):
		conversation.say(_role(str(line["speaker"])), str(line["text"]), self)


## {"ask": n}: the clerk asks the nth thing; they answer, and it moves them
## as their record says. Something with a cost is paid from the desk.
func eff_ask(arg: Variant) -> void:
	var open := asks()
	var index := int(arg) - 1
	if index < 0 or index >= open.size():
		return
	var ask: Dictionary = open[index]
	var cost := int(ask.get("cost", 0))
	if cost > 0 and not sim.money.can_afford(cost):
		conversation.say("staff", "Not out of this desk's purse, Clerk. It's thinner than mine.", self)
		return
	member.flags.append("asked:%s" % ask["id"])
	if cost > 0:
		sim.money.spend(cost)
		sim._current_week().spending += cost
		sim._log("The desk paid %d copper for %s." % [cost, member.name])
	for line: Variant in ask.get("reply", []):
		conversation.say(_role(str((line as Dictionary)["speaker"])), str((line as Dictionary)["text"]), self)
	if ask.has("move"):
		member.move(str(ask["move"]))
	var by_trust: Dictionary = ask.get("move_by_trust", {})
	if not by_trust.is_empty():
		member.move(str(by_trust["above"] if member.trust >= int(by_trust["at"]) else by_trust["below"]))


# --- Values ------------------------------------------------------------------------


func lookup_first_choice() -> String:
	return _choice(0)


func lookup_second_choice() -> String:
	return _choice(1)


func lookup_third_choice() -> String:
	return _choice(2)


func lookup_first_ask() -> String:
	return _ask(0)


func lookup_second_ask() -> String:
	return _ask(1)


func lookup_third_ask() -> String:
	return _ask(2)


func _choice(index: int) -> String:
	var choices: Array = member.scene.get("choices", [])
	return str(choices[index]) if index < choices.size() else ""


func _ask(index: int) -> String:
	var open := asks()
	return str(open[index]["text"]) if index < open.size() else ""


static func _role(speaker: String) -> String:
	return "staff" if speaker == "self" else speaker
