class_name FinaleTalk
extends RefCounted
## The context for the finale's talks at the desk (PlotFinale; plot P7 brief,
## 6.2 to 6.6): the guild master's morning visit when the clerk was
## forewarned, and the night itself, from dusk to dawn. Runs the plot_finale
## graph PlotFinale makes from the content. What happens is PlotFinale's,
## called from the graph's effects; the reports are said into the talk.

const SPEC := {
	"public": ["forewarned"],
	"private": [],
	"effects": ["watch_list", "pick", "send", "again", "picked", "helper", "settle_wave", "first_light"],
	"lookups": [],
	"public_lookups": [],
	"speakers": ["clerk", "master", "sergeant", "runner", "narrator"],
	"end_reasons": ["heard", "first_light", "gone"],
	"required_choices": [],
	"notes": false,
	"patience_costs": "",
}

var sim: Simulation
var plot_id: String
var conversation: Conversation


func _init(the_sim: Simulation, id: String, talk: Conversation) -> void:
	sim = the_sim
	plot_id = id
	conversation = talk


func spec() -> Dictionary:
	return SPEC


func _plot() -> Dictionary:
	return PlotContent.plot(sim.data, plot_id)


func speaker_name(role: String) -> String:
	match role:
		"master", "sergeant", "runner":
			return PlotFinale.name_of(sim, plot_id, role)
		"narrator":
			return ""
	return "You"


## The plan and the pick: whom to send where, and where the helpers go.
func more_choices(node_id: String) -> Array:
	return PlotFinale.choices(sim, _plot(), node_id)


## Says a report into the talk.
func say_line(speaker: String, text: String) -> void:
	conversation.say(speaker, text, self)


# --- Conditions --------------------------------------------------------------


func pred_forewarned(arg: Variant) -> bool:
	return PlotFinale.forewarned(sim) == bool(arg)


# --- Effects -------------------------------------------------------------------


func eff_watch_list(_arg: Variant) -> void:
	PlotFinale.watch_list(sim, _plot(), say_line)


## {"pick": a part id}: the clerk chooses who goes there.
func eff_pick(arg: Variant) -> void:
	PlotFinale.pick(sim, str(arg))


## {"send": an adventurer's id}.
func eff_send(arg: Variant) -> void:
	PlotFinale.send(sim, str(arg))


## {"again": the first id of a party back}.
func eff_again(arg: Variant) -> void:
	PlotFinale.again(sim, str(arg))


func eff_picked(_arg: Variant) -> void:
	PlotFinale.picked(sim)


## {"helper": "<helper>/<part>"}.
func eff_helper(arg: Variant) -> void:
	PlotFinale.place_helper(sim, str(arg))


func eff_settle_wave(_arg: Variant) -> void:
	PlotFinale.settle_wave(sim, _plot(), say_line)


## Dawn: the result, said.
func eff_first_light(_arg: Variant) -> void:
	PlotFinale.dawn(sim, _plot(), say_line)
