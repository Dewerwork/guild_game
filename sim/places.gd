class_name Places
extends RefCounted
## The places of the world (TWN-3): the town the guild stands in, its
## districts and buildings, and the country round it. One record per file in
## data/places/, named by its id:
##
##   {"id": "thornwick", "name": "Thornwick", "kind": "town", "in": "",
##    "home": true, "meets": 3, "offers": [], "about": "..."}
##
## "in" is the place it lies in, or "" for none. Exactly one place is home:
## the town the guild stands in. meets is how many people can fall into talk
## there at once: its table size, from 2 to 6. offers is the activities that
## can be done there (Activities), checked against each activity's "at".
## Adventurers go out to them (Downtime); quests and townsfolk name them.

## The kinds of place there are.
const KINDS: Array[String] = ["town", "district", "building", "wild"]
## The fields every place has.
const FIELDS: Array[String] = ["id", "name", "kind", "in", "home", "meets", "about"]
## Fields a place may have: the activities it offers, checked by Activities.
const OPTIONAL: Array[String] = ["offers"]
## The smallest and largest table a place can have.
const MEETS_LEAST := 2
const MEETS_MOST := 6


## Every problem with the places, in plain words for whoever wrote them.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var seen := {}
	var homes: Array[String] = []
	for place: Dictionary in data.places:
		var label := str(place.get("id", "?"))
		for field: String in FIELDS:
			if not place.has(field):
				problems.append("Place %s is missing %s." % [label, field])
		for field: Variant in place:
			if not FIELDS.has(str(field)) and not OPTIONAL.has(str(field)):
				problems.append("Place %s has an unknown field, %s." % [label, field])
		if seen.has(label):
			problems.append("Place id %s is used twice." % label)
		seen[label] = true
		if place.has("name") and str(place["name"]).is_empty():
			problems.append("Place %s needs a name." % label)
		if place.has("kind") and not KINDS.has(str(place["kind"])):
			problems.append("Place %s is of kind %s; a place is one of %s." % [label, place["kind"], ", ".join(KINDS)])
		var home: Variant = place.get("home", false)
		if not home is bool:
			problems.append("Place %s: home must be true or false." % label)
		elif home:
			homes.append(label)
		var meets: Variant = place.get("meets", 0)
		if place.has("meets") and (not (meets is int or meets is float) or int(meets) != meets
				or int(meets) < MEETS_LEAST or int(meets) > MEETS_MOST):
			problems.append("Place %s: meets is a table size, a whole number from %d to %d." % [label, MEETS_LEAST, MEETS_MOST])
		problems.append_array(_inside_problems(data, place, label))
	if not data.places.is_empty() and homes.size() != 1:
		problems.append("Exactly one place must be home, the town the guild stands in; %d are%s." % [
			homes.size(), "" if homes.is_empty() else " (%s)" % ", ".join(homes)])
	return problems


## Whether a place is the town, or lies in it by way of "in".
static func lies_in(data: GameData, place: String, town: String) -> bool:
	var at := place
	for i: int in range(data.places.size() + 1):
		if at == town:
			return true
		at = str(data.place_def(at).get("in", ""))
		if at.is_empty():
			return false
	return false


## A place falls to a plot's finale (FIN-9; plot build brief, 11.5): it is
## marked fallen, with the plot and the day, in the town's table of fallen
## places (Simulation.fallen_places), which nothing but this writes. A place
## falls once; it stays fallen until something clears it, and nothing does
## yet (PB25).
static func fall(fallen_places: Dictionary, place: String, plot: String, day: int) -> void:
	if not fallen_places.has(place):
		fallen_places[place] = {"plot": plot, "day": day}


## The place it lies in must be a place, and following "in" must never lead
## back to it.
static func _inside_problems(data: GameData, place: Dictionary, label: String) -> Array[String]:
	var problems: Array[String] = []
	var inside := str(place.get("in", ""))
	if inside.is_empty():
		return problems
	if data.place_def(inside).is_empty():
		problems.append("Place %s is in %s, which is not a place." % [label, inside])
		return problems
	var at := inside
	for i: int in range(data.places.size()):
		if at == label:
			problems.append("Place %s lies inside itself, by way of %s." % [label, inside])
			break
		at = str(data.place_def(at).get("in", ""))
		if at.is_empty():
			break
	return problems
