extends "res://tools/random_player.gd"
## A second test player for the dialog work (dialog direction, stage 0): it
## plays the campaign as the random player does, except in the hall, where it
## talks to everyone there every day and asks after everything on offer, the
## topics it has asked this person about longest ago first, until they run
## out of patience. Anything they bring up that wants an answer is answered
## first. It never makes promises, gives advice, patches up quarrels or
## passes on, starts or quashes gossip, and it leaves kit and pay alone: it
## only listens. So "lines heard" reflects a curious player, and shows when
## each character runs out of fresh lines (tools/transcript_dump.gd). With
## leads (dialog D3) it follows every follow-up and lead first.

## Topics with consequences beyond hearing an answer, which it leaves alone.
const LEAVES: Array[String] = ["pass", "invent", "deny", "correct", "drop", "patch", "promise", "advice",
	"heard_otherwise", "file_says"]
## Graph choices it never says: business and the goodbye.
const NEVER_SAYS: Array[String] = ["see_to_kit", "carry_pay", "goodbye"]
## The most it asks in one chat, a guard against a conversation that never tires.
const MOST_ASKED := 30
## The approach it asks in.
const APPROACH := "warm"

## "<person id>|<topic id>" -> the day it last asked them about it.
var _asked: Dictionary = {}
## How many questions for the clerk it has answered.
var _answers_given: int = 0


func _hall_talk(sim: Simulation) -> void:
	var ids: Array[String] = []
	for row: Dictionary in sim.view()["hall"]:
		ids.append(str(row["id"]))
	for adventurer_id: String in ids:
		if not sim.talk(adventurer_id)["ok"]:
			continue
		_listen(sim, adventurer_id)


## Asks after everything on offer, answering first anything that wants an
## answer, until they have no patience left or nothing is left to ask.
func _listen(sim: Simulation, adventurer_id: String) -> void:
	var key := Simulation.chat_key(adventurer_id)
	var asked_now: Array[String] = []
	for step: int in range(MOST_ASKED):
		var view := sim.conversation_view(key)
		if view.is_empty() or view["ended"]:
			return
		var choices: Array = view["choices"]
		# Something they raised that wants an answer: the first reply on offer.
		var reply := _reply(choices)
		if not reply.is_empty():
			sim.choose(key, reply)
			continue
		var topic := _next_topic(sim, adventurer_id, choices, asked_now)
		if topic.is_empty():
			break
		asked_now.append(topic)
		_asked["%s|%s" % [adventurer_id, topic]] = sim.calendar.day
		sim.ask(key, topic, _approach(view))
	if _open(sim, key):
		sim.choose(key, "goodbye")


## The first choice that answers something they said: not a topic, not
## business and not the goodbye. "" if there is none. A question for the
## clerk (Questions) gets each answer in turn, so every answer is heard.
func _reply(choices: Array) -> String:
	var answers := choices.filter(func(c: Dictionary) -> bool: return str(c["id"]).begins_with("answer:"))
	if not answers.is_empty():
		_answers_given += 1
		return str(answers[(_answers_given - 1) % answers.size()]["id"])
	for choice: Dictionary in choices:
		if choice.get("topic", false) or choice.has("heading") and str(choice.get("heading", "")) == "Business":
			continue
		if NEVER_SAYS.has(str(choice["id"])):
			continue
		return str(choice["id"])
	return ""


## A follow-up to the last answer, or a lead, first (dialog D3: it follows
## every lead), in the order offered. Then the topic asked of them longest
## ago, or never: in the order offered among equals, not yet asked in this
## chat, and not one it leaves alone.
func _next_topic(sim: Simulation, adventurer_id: String, choices: Array, asked_now: Array[String]) -> String:
	for choice: Dictionary in choices:
		var id := str(choice["id"])
		if choice.get("topic", false) and (Leads.FOLLOW_TOPICS.has(id) or id.begins_with("lead:")):
			return id
	var best := ""
	var best_day := 1 << 30
	for choice: Dictionary in choices:
		if not choice.get("topic", false) or choice.has("picks"):
			continue
		var topic := str(choice["id"])
		if asked_now.has(topic) or LEAVES.has(topic.get_slice(":", 0)):
			continue
		var last := int(_asked.get("%s|%s" % [adventurer_id, topic], -1))
		if last < best_day:
			best = topic
			best_day = last
	return best


func _approach(view: Dictionary) -> String:
	for approach: Dictionary in view.get("approaches", []):
		if str(approach["id"]) == APPROACH:
			return APPROACH
	var offered: Array = view.get("approaches", [])
	return str(offered[0]["id"]) if not offered.is_empty() else APPROACH
