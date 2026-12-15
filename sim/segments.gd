class_name Segments
extends RefCounted
## The day in three segments (dispatch puzzle K7; brief 12; redesign 12). With
## calendar.segments on, a day is calendar.slots_per_day segments (three:
## morning, afternoon and evening, named in data/reports/segments.json), and
## only the actions in SPENDING use one up: sending a party out, reading an
## item at the desk and writing a quest of the desk's own. Every other stamp
## is free: interviews, posting, debriefs, trade, the rooms' orders and the
## rest. The clerk may end the day with segments left, and End Day plays out
## the rest of it as before.
##
## Reading an item under the glass (K3) spends one the first time a piece
## is opened in a day (Reading). The desk's own quests (K8) are not built
## yet.
##
## The calendar is unchanged: its slots_left counts the segments left, so a
## save holds nothing new. With the switch off every stamp costs its
## slot_costs entry, as before.

## The actions that use up a segment.
const SPENDING: Array[String] = ["dispatch", "read_item", "custom_quest"]
## left_for()'s answer for an action that costs nothing: more than a day holds.
const FREE := 99


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("calendar.segments"))


## What a stamp for the action costs today: with the switch on one segment
## for an action in SPENDING and nothing for any other; with it off, its
## slot_costs entry.
static func cost(action_name: String, tuning: Tuning) -> int:
	if not on(tuning):
		return tuning.get_int("slot_costs." + action_name)
	return 1 if SPENDING.has(action_name) else 0


## Spends what the action costs, and false if the day has not that much left.
## A stamp that went through is counted for the tutorial week (its lessons'
## clock under segments: Lessons.tick()), whatever it cost.
static func stamp(sim: Simulation, action_name: String) -> bool:
	if not sim.calendar.spend(cost(action_name, sim.tuning)):
		return false
	Onboarding.tell(sim.onboarding, &"stamped")
	return true


## How many more times the desk could do the action today, by the view: the
## segments left for one that spends a segment, and FREE for any other while
## the day is in segments. With the switch off, the slots left, as before.
## The screen and the random player ask this, not slots_left.
static func left_for(view: Dictionary, action_name: String) -> int:
	if view.has("segments") and not SPENDING.has(action_name):
		return FREE
	return int(view["slots_left"])


## The view's "segments" (only with the switch on): {"names", "now", "index",
## "spends", "tooltip", "none_left"}. "now" is the name of the segment the day is in, or the
## words for a day with none left; "index" counts the segments spent.
static func view(sim: Simulation) -> Dictionary:
	var words := words_of(sim.data)
	var names: Array = words.get("names", [])
	var spent := clampi(sim.calendar.slots_per_day - sim.calendar.slots_left, 0, names.size())
	return {
		"names": names.duplicate(),
		"index": spent,
		"now": str(names[spent]) if spent < names.size() else str(words.get("spent", "")),
		"spends": SPENDING.duplicate(),
		"tooltip": str(words.get("tooltip", "")),
		"none_left": none_left(sim),
	}


## Why a stamp was refused for want of time: with the switch on, that no
## segment is left to send anyone; with it off, no time slot.
static func none_left(sim: Simulation) -> String:
	return str(words_of(sim.data).get("none_left", "")) if on(sim.tuning) else Simulation.NO_SLOTS


## data/reports/segments.json.
static func words_of(data: GameData) -> Dictionary:
	return data.reports.get("segments", {})


static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var words := words_of(data)
	var names: Variant = words.get("names")
	if not names is Array or (names as Array).is_empty():
		problems.append("reports/segments.json gives no names for the day's segments.")
		return problems
	for name: Variant in names:
		if not name is String or str(name).strip_edges().is_empty():
			problems.append("reports/segments.json has a segment with no name.")
	for field: String in ["spent", "tooltip", "none_left"]:
		if str(words.get(field, "")).strip_edges().is_empty():
			problems.append("reports/segments.json is missing %s." % field)
	if data.tuning.has("calendar.segments") and on(data.tuning) \
			and data.tuning.get_int("calendar.slots_per_day") != (names as Array).size():
		problems.append("With calendar.segments on, calendar.slots_per_day (%d) should be the %d segments named in reports/segments.json." \
			% [data.tuning.get_int("calendar.slots_per_day"), (names as Array).size()])
	return problems
