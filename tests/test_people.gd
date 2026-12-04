extends GutTest
## Who People means (town-build-brief 6.3, 7.2): the guild is the adventurers
## and the staff; everyone is the guild and then the town.

const H := preload("res://tests/helpers.gd")


func test_the_guild_is_the_adventurers_then_the_staff() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var guild := People.guild(sim)
	assert_eq(guild.size(), sim.adventurers.size() + sim.staff.size())
	for i: int in range(sim.adventurers.size()):
		assert_eq(guild[i], sim.adventurers[i], "adventurers first, in their order")
	var staff := guild.slice(sim.adventurers.size())
	assert_eq(staff, sim.staff.values(), "then the staff, in theirs")
	assert_true(staff.all(func(person: Person) -> bool: return person is Staff))


func test_everyone_is_the_guild_then_the_town() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var everyone := People.everyone(sim)
	var guild := People.guild(sim)
	assert_gt(sim.town.size(), 0, "people live in town")
	assert_eq(everyone.slice(0, guild.size()), guild, "the guild first")
	assert_eq(everyone.slice(guild.size()), sim.town.values(), "then the town, in its order")


func test_find_finds_townspeople_and_nobody_else() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	for id: String in ["landlady", "reeve", "town:1"]:
		assert_null(People.find(sim, id), "%s is nobody the game holds" % id)
	for person: Townsperson in sim.town.values():
		assert_eq(People.find(sim, person.id), person)
		assert_eq(People.find_not_staff(sim, person.id), person, "a townsperson is not staff")
		assert_eq(People.name_of(sim, person.id), person.name)


## The memory step finds whoever an event names, but never staff, who stay
## as they are (town-build-brief, rule 3).
func test_an_event_leaves_no_memory_with_staff() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var member: Staff = sim.staff.values()[0]
	var witness: Adventurer = null
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.on_roster and adventurer.is_in_town() and adventurer.alive:
			witness = adventurer
			break
	var before := witness.memories.size()
	var hurt := sim._write_event("hurt", 3, {member.id: "hurt", witness.id: "saw"}, {"condition": "Hurt"}, [witness.id])
	assert_eq(witness.memories.size(), before + 1, "the adventurer who saw it remembers it")
	assert_false(member.memories.any(func(memory: Dictionary) -> bool: return int(memory["event"]) == hurt),
		"the member of staff does not")
	assert_true(member.pending_memories.is_empty())
