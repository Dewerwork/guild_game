class_name PlotWorld
extends RefCounted
## The plots' World tables (plot build brief, section 11): the world flags,
## the running plot, the plots that have ended, and the villain. Made when
## the first plot starts (Simulation.plot_world is null until then); Plots
## writes every table. The fallen places are the town's, in
## Simulation.fallen_places, written only by Places.fall.
##
## Every field but history, known, passing, custom, ripples_on and visits is a truth
## the clerk is never told (Visibility.HIDDEN). Fields added after P2 may be missing from an
## older save: SaveState leaves them at their empties.

## What kind of thing each variable is (FieldKinds).
const FIELD_KINDS := {
	"flags": "now", "running": "now", "next": "now", "awareness": "now", "agents": "now", "hunt": "now",
	"history": "then", "reactions_fired": "then", "lessons": "then", "known": "clerk", "passing": "now",
	"withdrawn": "now", "quests": "now", "causes": "now", "custom": "now", "ripples": "now",
	"ripples_waiting": "now", "ripples_on": "now", "visits": "now", "held": "now", "effects": "now", "night": "now",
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
## The finale's night, from the morning of the night's day until the plot
## ends: {"plot", ...} and the night's state (PlotFinale; plot P7 brief, 7).
## Played at the desk, so the clerk sees it: kept apart from running, which
## the clerk never does.
var night: Dictionary = {}
## The plot that follows, between plots: {"plot", "day", "worse_percent"},
## or {} when none follows or one is running. When it is the hunt, the plot
## it displaced waits in it, and then in running, as "after_hunt" (plot P8
## brief, PB139).
var next: Dictionary = {}
## One entry per plot ended: {"plot", "start_day", "end_day", "result",
## "places_lost", "flags", "lessons", "people"}; people are the townsfolk the
## night hurt or killed, {id: {"harm", "place"}}.
var history: Array = []
## How aware the villain is of the guild: a percentage, 0 to 100, kept from
## plot to plot.
var awareness: int = 0
## The awareness levels whose reaction has fired, each once: the villain's
## as numbers, an agent's as "agent:level" (plot P8 brief, PB141).
var reactions_fired: Array = []
## The villain's lessons learned, by id, each once (plot P8 brief, PB134).
var lessons: Array = []
## Agent id -> "unseen", "active", "caught", "dead" or "gone".
var agents: Dictionary = {}
## Whether the guild may hunt the villain (plot P8 brief, 6.3): "closed",
## "open" once the clerk knows what the hunt needs, then the hunt's ending:
## "caught", "killed" or "escaped".
var hunt: String = "closed"
## The plot facts the clerk knows (plot P3 brief, 9.1; PB57): fact key
## ("plot/fact", or "villain/fact") -> {"how", "from", "day", "confidence",
## "sources": [from ids], "stale": false}. A clerk table: what the clerk
## wrote down.
var known: Dictionary = {}
## Passing talk (8.7; PB59): a stranger's line at the counter end of the
## hall, [{"from_day", "until_day", "who", "text", "heard": false}].
var passing: Array = []
## The quests from data/quests/ held back from the intake while the plot
## that withdrew them runs (RUN-13; PB63).
var withdrawn: Array = []
## Each plot quest sent (8.1, 8.3): quest id -> {"facts_at_dispatch": {party
## id: [fact keys the clerk knew when they were sent]}, "attempts": times
## sent, "bands": {party id: the band their trip settled}}. A party's band
## is applied once, whichever way word of it comes.
var quests: Dictionary = {}
## The causes left open by a hollow result (10.1; CAU-1): cause key
## ("plot:beat:slip") -> {"opened": day, "closed": "" | "dealt" | "gone",
## "closed_day": day or -1}.
var causes: Dictionary = {}
## The requests of the guild's own written (10.2; CAU-5): quest id
## ("custom:<n>") -> {"place", "kind": "look" | "deal", "day", "cause": the
## cause open there when it was written, or "", "known": the fact keys the
## clerk knew when the party was sent, "band": what their trip came to, once
## settled, or ""}.
var custom: Dictionary = {}
## How often each ripple has surfaced (plot P5 brief, 7; PB100): ripple key
## ("plot:ripple") -> {"times", "last_day"}.
var ripples: Dictionary = {}
## The ripples placed and not yet surfaced: quest ripples waiting for an
## ordinary job, and notices for the next morning: [{"plot", "ripple",
## "clarity", "day": the day placed, "attach"}].
var ripples_waiting: Array = []
## The ordinary jobs a ripple surfaced on: quest id -> {"plot", "ripple",
## "clarity", "settled": whether its debrief line and find have come}. Seen
## through its surfaces: the client's question, the line, the find.
var ripples_on: Dictionary = {}
## The plot's visitors at the desk now (plot P6 brief, 7; PB116): visit id
## (the beat's id, or "held_<agent>") -> {"plot", "beat", "agent": the agent
## held, or "", "visitor": the villain's or an agent's id, "day"}. Seen: they
## stand at the counter.
var visits: Dictionary = {}
## The agents caught (VIS-8; PB111): agent id -> {"day": the day caught,
## "questioned": whether their if_caught facts have been given}.
var held: Dictionary = {}
## What a plot does to the town that lasts, and the postings to come (plot
## P10 brief, 6; WorldEffects): [{"effect", "plot": its plot, or "" for a
## reaction between plots, "stage": the stage it lasts for, or "", "day":
## the day it came, "due": a posting's day, -1 for one that lasts}].
var effects: Array = []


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
