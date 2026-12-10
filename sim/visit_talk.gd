class_name VisitTalk
extends RefCounted
## The context for the plot's visitor at the desk (PlotVisits; plot P6 brief,
## 6.2 to 6.4): the villain or an agent come of their own accord, or a caught
## agent brought by the watch. Runs the plot_visits graph PlotVisits makes
## from the content. Hearing them costs no candle (PB106); sending someone
## after them is stamped. What happens is PlotVisits', called from the
## graph's effects.

const SPEC := {
	"public": ["can_chase"],
	"private": [],
	"effects": ["reveal", "set_flags", "let_go", "chase", "questioned"],
	"lookups": ["visitor", "chase_text"],
	"public_lookups": [],
	"speakers": ["clerk", "visitor", "narrator"],
	"end_reasons": ["let_go", "chased", "questioned", "unheard", "gone"],
	"required_choices": [],
	"notes": false,
	"patience_costs": "",
}

var sim: Simulation
## The visit's id: the beat's, or "held_<agent>".
var visit_id: String
var conversation: Conversation
## What the chase came to, said as narration once it is run.
var chase_text: String = ""


func _init(the_sim: Simulation, id: String, talk: Conversation) -> void:
	sim = the_sim
	visit_id = id
	conversation = talk


func spec() -> Dictionary:
	return SPEC


func speaker_name(role: String) -> String:
	match role:
		"visitor":
			return PlotVisits.shown_name(sim, visit_id)
		"narrator":
			return ""
	return "You"


## At the send step, one choice per adventurer in the hall.
func more_choices(node_id: String) -> Array:
	return PlotVisits.send_choices(sim, visit_id) if node_id.ends_with("/send") else []


# --- Conditions --------------------------------------------------------------


func pred_can_chase(arg: Variant) -> bool:
	return PlotVisits.can_chase(sim, visit_id) == bool(arg)


# --- Effects -------------------------------------------------------------------


## {"reveal": a fact id}: a scene's choice teaches it.
func eff_reveal(arg: Variant) -> void:
	PlotVisits.reveal(sim, visit_id, str(arg))


## {"set_flags": [flags]}.
func eff_set_flags(arg: Variant) -> void:
	PlotVisits.set_flags(sim, arg)


func eff_let_go(_arg: Variant) -> void:
	PlotVisits.let_go(sim, visit_id)


## {"chase": the pursuer's id}: the chase is run, and what it came to is said.
func eff_chase(arg: Variant) -> void:
	chase_text = PlotVisits.chase(sim, visit_id, str(arg))


func eff_questioned(_arg: Variant) -> void:
	PlotVisits.questioned(sim, visit_id)


# --- Values ------------------------------------------------------------------------


func lookup_visitor() -> String:
	return PlotVisits.shown_name(sim, visit_id)


func lookup_chase_text() -> String:
	return chase_text
