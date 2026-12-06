class_name People
extends RefCounted
## Finding anyone by id, whoever they are. Adventurers, staff and the town
## are still kept in their own lists on Simulation; this asks each, so a rule
## that works on a Person need not know which list someone is in.


## The person with this id, or null: an adventurer, a member of staff, or a
## townsperson. Like the lists themselves, it answers for the dead and for
## those who have left; ask the person whether they are still here.
static func find(sim: Simulation, id: String) -> Person:
	var adventurer := sim.find_adventurer(id)
	if adventurer != null:
		return adventurer
	var member: Staff = sim.staff.get(id)
	if member != null:
		return member
	return sim.town.get(id)


## The person with this id, or null, never a member of staff: an
## adventurer or a townsperson. Gossip, the memories events leave and the
## town reach these. Staff stay as they are
## (town-build-brief, rule 3), so a look-up widened from adventurers to
## people uses this, not find.
static func find_not_staff(sim: Simulation, id: String) -> Person:
	var person := find(sim, id)
	return null if person is Staff else person


## Their name, or the id itself for nobody the game knows.
static func name_of(sim: Simulation, id: String) -> String:
	var person := find(sim, id)
	return person.name if person != null else id


## Someone joins the game: what they arrive with and do not hide goes on
## the clerk's file, and their backstory into the Journal.
static func settle(sim: Simulation, adventurer: Adventurer) -> void:
	sim.knowledge.file_open_conditions(adventurer)
	sim.events.add_backstory(adventurer)


## After a load: what is built again from the rest. Their backstory, and
## what counts toward their view of the clerk (Reputation).
static func after_load(sim: Simulation) -> void:
	rebuild_backstory(sim)
	Reputation.rebuild(sim)
	Repute.rebuild(sim)


## Everyone's backstory, built again from the content.
static func rebuild_backstory(sim: Simulation) -> void:
	sim.events.before.clear()
	for adventurer: Adventurer in sim.adventurers:
		sim.events.add_backstory(adventurer)


## The guild: adventurers first and then staff, each in their list's order.
static func guild(sim: Simulation) -> Array[Person]:
	var out: Array[Person] = []
	out.assign(sim.adventurers)
	out.append_array(sim.staff.values())
	return out


## Everyone the game holds: the guild, then the town, in the town's order. A
## caller says which it means: the review's average is the guild's, and the
## views worked out again after a load are everyone's.
static func everyone(sim: Simulation) -> Array[Person]:
	var out := guild(sim)
	out.append_array(sim.town.values())
	return out
