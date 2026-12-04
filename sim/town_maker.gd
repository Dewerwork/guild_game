class_name TownMaker
extends RefCounted
## Makes the town once, when a campaign starts (town-build-brief 7.4): the
## written townspeople from data/townsfolk/, and the ties between them and
## everyone else. It reads only the content and the seed, so the same seed
## gives the same town, and a save from before the town (SaveFile, version 8)
## gains the town a new campaign would have.


## Fills sim.town and gives every tie its feelings.
static func make(sim: Simulation) -> void:
	for record: Dictionary in sim.data.townsfolk:
		var person := Townsperson.from_def(record)
		sim.town[person.id] = person
	for person: Townsperson in sim.town.values():
		for tie: Dictionary in person.ties:
			_tie(sim, person, tie)


## A tie gives both sides a starting liking by its kind (town.tie_liking.*,
## town design 1.3): the townsperson toward whoever they are tied to, and
## back. Neither side's liking drifts from it (liking_start). A tie to a
## trader or to a quest's client gives none: neither is a person yet. A
## feeling already there is kept, so a pair tied twice keeps the first.
static func _tie(sim: Simulation, person: Townsperson, tie: Dictionary) -> void:
	var other := People.find(sim, str(tie["to"]))
	if other == null or other == person:
		return
	var liking := sim.tuning.get_int("town.tie_liking." + str(tie["kind"]))
	_feel(person, other.id, liking, sim.tuning)
	_feel(other, person.id, liking, sim.tuning)


static func _feel(from: Person, to_id: String, liking: int, tuning: Tuning) -> void:
	if from.relations.has(to_id):
		return
	from.relations[to_id] = {"liking": liking, "trust": tuning.get_int("relations.trust_start"),
		"respect": tuning.get_int("relations.respect_start"), "attraction": 0}
	from.liking_start[to_id] = liking
