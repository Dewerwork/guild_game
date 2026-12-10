class_name PlotInterview
extends RefCounted
## A plot client's own questions at the posting interview (plot P4 brief,
## section 7; INT-1 to INT-6, SCR-1).
##
## The slip's questions are topics of the intake's hub, asked in an approach
## through the tone dial (PB69). Only the questions open now are offered: not
## yet asked, and with their gate open (INT-2). A question costs its patience,
## moved by the approach as a chat's topic is, read on the client's
## temperament (PB72, PB73). The clerk's side is one line of narration made
## from the question's topic (PB70); the client answers with the line written
## for the mood, or the plain answer (PB74); an answer that reveals a fact
## writes it in the case notes, heard from the client at the desk (PB75).
##
## A question may be a lie, which the writer decided (PB76). The truth comes
## instead when the clerk asks pressingly a question that gives_pressing, or
## knows the fact it gives_fact (INT-5; PB77), and teaches its truth_fact;
## pressing is the dial alone, and a question is asked once (PB78). Otherwise
## the lie is said, teaching nothing, and marked as the clerk can read it
## against interview.liar_charisma, as a chat's lie is (PB79, PB80).
##
## What was asked is kept as the conversation's flags, slip_asked:<id> (PB71),
## so Quest gains nothing and a client kept overnight remembers.
##
## Static functions taking the simulation, as Plots' are. With no plot running
## a quest has no questions, and nothing here changes an intake.

## A slip question's topic id is "slip:<question id>", and its words are the
## "slip" entry of data/talk/topics.json.
const TOPIC := "slip"
## The flag a question asked sets on its conversation.
const ASKED := "slip_asked:"
## The client's side of the transcript.
const CLIENT := "client"
## The approach a client who gives_pressing gives way to.
const PRESSING := "pressing"
## The kind of the shared lines (data/lines/generic.json) that mark a lie the
## clerk reads.
const SHIFTY := "shifty"


## The questions a quest carries (PB88): a plot slip's, and the question of
## a ripple on an ordinary job (plot P5 brief, 6.3), or none.
static func questions(sim: Simulation, quest: Quest) -> Array:
	if sim.plot_world == null or quest == null:
		return []
	var slip := PlotDesk.slip_for(sim.data, quest.def_id)
	var out: Array = (slip.get("interview", {}) as Dictionary).get("questions", [])
	var ripple := Ripples.question(sim, quest)
	if not ripple.is_empty():
		out = out.duplicate()
		out.append(ripple)
	return out


## Whether a question has been asked in this conversation.
static func asked(conversation: Conversation, question_id: String) -> bool:
	return conversation.flags.has(ASKED + question_id)


## The questions open now, in the slip's order (INT-2): not yet asked, and
## with no gate, or with any (after_mode "any") or every ("all") question it
## names asked and fact it names known. A fact counts at any confidence and
## from any source (FCT-8).
static func open(sim: Simulation, quest: Quest, conversation: Conversation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for question: Variant in questions(sim, quest):
		var def: Dictionary = question
		if not asked(conversation, str(def["id"])) and _gate_open(sim, quest, conversation, def):
			out.append(def)
	return out


## The topics the sheet shows for them: each open question by its prompt,
## under the slip entry's heading, marked long when it costs 2 or more (PB86).
static func choices(sim: Simulation, quest: Quest, conversation: Conversation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var def := _topic_def(sim)
	for question: Dictionary in open(sim, quest, conversation):
		out.append({"id": "%s:%s" % [TOPIC, question["id"]],
			"text": str(def.get("label", "{prompt}")).replace("{prompt}", str(question.get("prompt", ""))),
			"heading": str(def.get("heading", "")), "topic": true, "more": false,
			"long": int(question.get("cost", 1)) >= 2})
	return out


## Whether a topic is one of the questions open now.
static func offers(sim: Simulation, quest: Quest, conversation: Conversation, topic_id: String) -> bool:
	return not _open_question(sim, quest, conversation, topic_id).is_empty()


## Asks a question in an approach: spends the patience, marks it asked, and
## gives the lines said: the narration, then the client's answer. Learns the
## fact the answer teaches.
static func ask(sim: Simulation, quest: Quest, conversation: Conversation, topic_id: String,
		approach: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var question := _open_question(sim, quest, conversation, topic_id)
	if question.is_empty():
		return out
	conversation.spend_patience(cost(sim, quest, question, approach))
	conversation.flags.append(ASKED + str(question["id"]))
	var def := _topic_def(sim)
	out.append({"speaker": "narrator" if bool(def.get("narrated", false)) else conversation.graph.player,
		"text": _narration(def, conversation, question, approach)})
	out.append(_reply(sim, quest, conversation, question, approach))
	return out


## Whether a lying client gives the truth (INT-5; PB77, PB78): asked
## pressingly when the question gives_pressing, or in any approach once the
## clerk knows its gives_fact, at any confidence and from any source.
static func gives_truth(sim: Simulation, quest: Quest, question: Dictionary, approach: String) -> bool:
	if approach == PRESSING and bool(question.get("gives_pressing", false)):
		return true
	var fact := str(question.get("gives_fact", ""))
	var names := Quest.slip_of(quest.def_id)
	return not fact.is_empty() and not names.is_empty() \
		and CaseNotes.knows(sim, CaseNotes.key_for(sim.data, names[0], fact))


## What a question costs in an approach (INT-3; PB72): its cost, plus the
## approach's own patience and that of each of its rules the client's
## temperament meets; never below 1, unless its cost is 0, when it is free.
## Only patience moves: a client has no bond with the clerk.
static func cost(sim: Simulation, quest: Quest, question: Dictionary, approach: String) -> int:
	var base := int(question.get("cost", 1))
	var def := sim.approach_def(approach)
	var total := base + int(def.get("patience", 0))
	for rule: Variant in def.get("rules", []):
		var score := temperament(sim, quest, str((rule as Dictionary)["trait"]))
		if rule.has("at_least") and score < int(rule["at_least"]):
			continue
		if rule.has("below") and score >= int(rule["below"]):
			continue
		total += int(rule.get("patience", 0))
	return maxi(1, total) if base > 0 else 0


## The client's temperament in a trait: a townsperson's or a member of
## staff's own, or the default for someone seen only once (PB73).
static func temperament(sim: Simulation, quest: Quest, trait_name: String) -> int:
	var id := client_id(sim, quest)
	var person: Variant = sim.town.get(id, sim.staff.get(id)) if not id.is_empty() else null
	if person is Person:
		return (person as Person).temperament(trait_name, sim.tuning)
	return sim.tuning.get_int("temperament.default")


## The id of the client, a townsperson or a member of staff, as the slip
## names them; "" for someone seen only once. A member of staff is not the
## quest's client_id, which is the town's (Clients), so it is read from the slip.
static func client_id(sim: Simulation, quest: Quest) -> String:
	if not quest.client_id.is_empty():
		return quest.client_id
	var named: Variant = PlotDesk.slip_for(sim.data, quest.def_id).get("client", {})
	return str(named) if named is String else ""


## The clerk learns a plot fact from the client (INT-6; PB75): heard, from
## the client, at the question's confidence. The fact is the slip's plot's,
## or the plot a ripple's question names.
static func learn(sim: Simulation, quest: Quest, fact_id: String, confidence: String, plot_id: String = "") -> void:
	var names := Quest.slip_of(quest.def_id)
	if plot_id.is_empty() and not names.is_empty():
		plot_id = names[0]
	if fact_id.is_empty() or plot_id.is_empty():
		return
	CaseNotes.learn(sim, CaseNotes.key_for(sim.data, plot_id, fact_id), CaseNotes.HEARD, source(sim, quest), confidence)


## Who a fact was heard from: the client's id, or for someone seen only once,
## "quest:<quest id>", so two strangers are two sources (FCT-3).
static func source(sim: Simulation, quest: Quest) -> String:
	var id := client_id(sim, quest)
	return id if not id.is_empty() else "quest:" + quest.id


## The client's answer, learning what it teaches. A lie that gives way says
## its truth and teaches truth_fact; one that holds is said as a lie, "lie"
## in the transcript's hidden part and the mark the clerk can read, and
## teaches nothing (CON-2). Any other answer teaches what it reveals.
static func _reply(sim: Simulation, quest: Quest, conversation: Conversation, question: Dictionary,
		approach: String) -> Dictionary:
	var conf := str(question.get("conf", ""))
	if not bool(question.get("lie", false)):
		learn(sim, quest, str(question.get("reveals", "")), conf, str(question.get("plot", "")))
		return {"speaker": CLIENT, "text": PlotLines.say(_answer_line(question, approach), sim.plot_world)}
	if gives_truth(sim, quest, question, approach):
		learn(sim, quest, str(question.get("truth_fact", "")), conf)
		return {"speaker": CLIENT, "text": PlotLines.say(question.get("truth", ""), sim.plot_world)}
	var line := {"speaker": CLIENT, "text": PlotLines.say(_answer_line(question, approach), sim.plot_world), "lie": true}
	var mark := Honesty.mark_at(sim, sim.tuning.get_int("interview.liar_charisma"))
	if not mark.is_empty():
		line["mark"] = mark
	if mark == "aside":
		line["aside"] = _shifty(sim, quest, conversation)
	return line


## The shared aside on a lie the clerk reads (PB80): one of the shifty lines,
## with the client's name.
static func _shifty(sim: Simulation, quest: Quest, conversation: Conversation) -> String:
	var texts: Array = []
	for line: Variant in sim.data.lines_generic.get("lines", []):
		if line is Dictionary and str((line as Dictionary).get("kind", "")) == SHIFTY:
			var text: Variant = (line as Dictionary).get("text", [])
			texts.append_array(text if text is Array else [text])
	if texts.is_empty():
		return ""
	return LineBank.fill(str(texts[conversation.rng.randi_range(0, texts.size() - 1)]), {"name": quest.client_name})


static func _gate_open(sim: Simulation, quest: Quest, conversation: Conversation, question: Dictionary) -> bool:
	var met: Array[bool] = []
	for node: Variant in question.get("after_nodes", []):
		met.append(asked(conversation, str(node)))
	var names := Quest.slip_of(quest.def_id)
	for fact: Variant in question.get("after_facts", []):
		met.append(not names.is_empty() and CaseNotes.knows(sim, CaseNotes.key_for(sim.data, names[0], str(fact))))
	if met.is_empty():
		return true
	if str(question.get("after_mode", "any")) == "all":
		return not met.has(false)
	return met.has(true)


static func _open_question(sim: Simulation, quest: Quest, conversation: Conversation, topic_id: String) -> Dictionary:
	if not topic_id.begins_with(TOPIC + ":"):
		return {}
	var question_id := topic_id.trim_prefix(TOPIC + ":")
	for question: Dictionary in open(sim, quest, conversation):
		if str(question["id"]) == question_id:
			return question
	return {}


## The line written for the mood when there is one (warm or pressing), else
## the plain answer: a mood line replaces it, never adds to it (PB74).
static func _answer_line(question: Dictionary, approach: String) -> Variant:
	if question.has(approach) and not PlotLines.is_blank(question[approach]):
		return question[approach]
	return question.get("answer", "")


## The clerk's side of a question, in the approach's words, made from its
## topic: "You ask about the horse." (PB70).
static func _narration(def: Dictionary, conversation: Conversation, question: Dictionary, approach: String) -> String:
	var lines: Array = (def.get("ask", {}) as Dictionary).get(approach, [])
	var text := "You ask {topic}." if lines.is_empty() else str(lines[conversation.rng.randi_range(0, lines.size() - 1)])
	return text.replace("{topic}", str(question.get("topic", "")))


static func _topic_def(sim: Simulation) -> Dictionary:
	return (sim.data.talk_topics.get("topics", {}) as Dictionary).get(TOPIC, {})
