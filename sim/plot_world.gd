class_name PlotWorld
extends RefCounted
## The plots' World tables (plot build brief, section 11): the world flags,
## the running plot, the plots that have ended, and the villain. Made when
## the first plot starts (Simulation.plot_world is null until then); Plots
## writes every table. The fallen places are the town's, in
## Simulation.fallen_places, written only by Places.fall.
##
## Every field but history is a truth the clerk is never told
## (Visibility.HIDDEN).

## What kind of thing each variable is (FieldKinds).
const FIELD_KINDS := {
	"flags": "now", "running": "now", "next": "now", "awareness": "now", "agents": "now", "hunt": "now",
	"history": "then", "reactions_fired": "then", "lessons": "then",
}
const SAVE_SKIP := {}
const SAVE_OBJECTS := {}

## World flag -> the day it was set. A flag is never unset.
var flags: Dictionary = {}
## The plot running now, or {} between plots:
##   {"plot", "start_day", "worse_percent",
##    "tracks": {track: {"value", "by_route": {route: amount}, "route", "route_day"}},
##    "progress", "best_progress", "stage", "stage_day",
##    "beats": {beat: {"anchor_day", "day", "appeared", "slips": {slip: {"band", "day"}}}},
##    "groups": {group: beat}, "flags_set": [flag], "finale": {} or {"set_day", "night"}}
## Days not yet known are -1.
var running: Dictionary = {}
## The plot that follows, between plots: {"plot", "day", "worse_percent"},
## or {} when none follows or one is running.
var next: Dictionary = {}
## One entry per plot ended: {"plot", "start_day", "end_day", "result",
## "places_lost", "flags", "lessons"}.
var history: Array = []
## How aware the villain is of the guild: a percentage, 0 to 100, kept from
## plot to plot.
var awareness: int = 0
## The awareness levels whose reaction has fired, each once.
var reactions_fired: Array = []
## The villain's lessons learned (stage P8).
var lessons: Array = []
## Agent id -> "unseen", "active", "caught", "dead" or "gone".
var agents: Dictionary = {}
## Whether the guild may hunt the villain: "closed" until stage P8.
var hunt: String = "closed"


## A world for a villain: every agent unseen.
static func made_for(villain: Dictionary) -> PlotWorld:
	var world := PlotWorld.new()
	for agent: Variant in villain.get("agents", []):
		if agent is Dictionary:
			world.agents[str(agent.get("id", ""))] = "unseen"
	return world


## Whether a world flag is set.
func has_flag(flag: String) -> bool:
	return flags.has(flag)
