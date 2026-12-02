class_name Townsfolk
extends RefCounted
## The people of the town who are neither adventurers nor staff (TWN-1): the
## innkeeper, a rival's sweetheart, an adventurer's mother. One record per
## file in data/townsfolk/, named by its id:
##
##   {"id": "...", "name": "...", "people": "Human", "age": 40,
##    "work": "goatherd", "lives_at": "", "works_at": "",
##    "ties": [{"to": "<who>", "kind": "kin", "words": "his uncle"}],
##    "temperament": {"courage": 50, ...}, "about": "..."}
##
## Everyone is tied to at least one adventurer, member of staff, trader,
## client (by the quest they posted) or other townsperson (TWN-2). lives_at
## and works_at are places, or "". gender and drawn_to may be given as on a
## character sheet (PPL-7). Nothing in the game uses townsfolk yet.

## The fields every townsperson has.
const FIELDS: Array[String] = ["id", "name", "people", "age", "work", "lives_at", "works_at", "ties", "temperament",
	"about"]
## Fields a townsperson may have.
const OPTIONAL: Array[String] = ["gender", "drawn_to"]
## The fields every tie has.
const TIE_FIELDS: Array[String] = ["to", "kind", "words"]


## Every problem with the townsfolk, in plain words for whoever wrote them.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var seen := {}
	for person: Dictionary in data.townsfolk:
		var label := str(person.get("id", "?"))
		for field: String in FIELDS:
			if not person.has(field):
				problems.append("Townsperson %s is missing %s." % [label, field])
		for field: Variant in person:
			if not FIELDS.has(str(field)) and not OPTIONAL.has(str(field)):
				problems.append("Townsperson %s has an unknown field, %s." % [label, field])
		if seen.has(label):
			problems.append("Townsperson id %s is used twice." % label)
		seen[label] = true
		if not data.adventurer_def(label).is_empty() or not data.staff_def(label).is_empty():
			problems.append("Townsperson %s has the id of an adventurer or a member of staff." % label)
		for field: String in ["name", "people", "work"]:
			if person.has(field) and str(person[field]).is_empty():
				problems.append("Townsperson %s needs a %s." % [label, field])
		var age: Variant = person.get("age", 0)
		if not (age is int or age is float) or float(age) < 0.0:
			problems.append("Townsperson %s: age must be a number of years." % label)
		for field: String in ["lives_at", "works_at"]:
			var place := str(person.get(field, ""))
			if not place.is_empty() and data.place_def(place).is_empty():
				problems.append("Townsperson %s %s %s, which is not a place." % [label,
					"lives at" if field == "lives_at" else "works at", place])
		problems.append_array(_tie_problems(data, person, label))
		problems.append_array(_temperament_problems(person, label))
		if person.has("gender") and str(person["gender"]).is_empty():
			problems.append("Townsperson %s: gender, if given, must not be empty." % label)
		if person.has("drawn_to") and not person["drawn_to"] is Array:
			problems.append("Townsperson %s: drawn_to must be a list." % label)
	return problems


static func _tie_problems(data: GameData, person: Dictionary, label: String) -> Array[String]:
	var problems: Array[String] = []
	var ties: Variant = person.get("ties", [])
	if not ties is Array or (ties as Array).is_empty():
		problems.append("Townsperson %s needs at least one tie to an adventurer, a member of staff, a trader, a client or another townsperson (TWN-2)." % label)
		return problems
	for tie: Variant in ties:
		if not tie is Dictionary:
			problems.append("Townsperson %s has a tie that is not an object." % label)
			continue
		for field: String in TIE_FIELDS:
			if str((tie as Dictionary).get(field, "")).is_empty():
				problems.append("Townsperson %s has a tie without %s." % [label, field])
		var to := str((tie as Dictionary).get("to", ""))
		if to.is_empty():
			continue
		if to == label:
			problems.append("Townsperson %s is tied to themselves." % label)
		elif not is_known_person(data, to):
			problems.append("Townsperson %s is tied to %s, who is nobody the game knows." % [label, to])
	return problems


static func _temperament_problems(person: Dictionary, label: String) -> Array[String]:
	var problems: Array[String] = []
	var scores: Variant = person.get("temperament", {})
	if not scores is Dictionary:
		problems.append("Townsperson %s: temperament must be an object of trait -> score." % label)
		return problems
	for trait_name: String in GameData.TEMPERAMENT:
		var score: Variant = (scores as Dictionary).get(trait_name)
		if not (score is int or score is float) or float(score) < 0.0 or float(score) > 100.0:
			problems.append("Townsperson %s needs a %s score from 0 to 100." % [label, trait_name])
	for trait_name: Variant in scores:
		if not GameData.TEMPERAMENT.has(str(trait_name)):
			problems.append("Townsperson %s has an unknown temperament trait, %s." % [label, trait_name])
	return problems


## Whether an id names someone a townsperson can be tied to: an adventurer,
## a member of staff, a trader, another townsperson, or a quest's client.
static func is_known_person(data: GameData, id: String) -> bool:
	return not data.adventurer_def(id).is_empty() or not data.staff_def(id).is_empty() \
		or not data.trader_def(id).is_empty() or not data.townsperson_def(id).is_empty() \
		or not data.quest_def(id).is_empty()
