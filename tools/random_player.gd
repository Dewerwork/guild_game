extends RefCounted
## Plays the month by choosing random legal actions, the way a careless clerk
## might. Used by the headless month script and by tests.
##
## It has its own random number generator, so the simulation's generator only
## ever drives the simulation. It never uses Godot's global random functions.

var rng := RandomNumberGenerator.new()


func _init(player_seed: int) -> void:
	rng.seed = player_seed


func play_month(sim: Simulation) -> void:
	while not sim.month_over:
		play_day(sim)


## Takes a random handful of legal actions, then ends the day.
func play_day(sim: Simulation) -> void:
	for party: Dictionary in sim.view()["waiting_debrief"]:
		if _slots(sim) > 0 and rng.randf() < 0.9:
			sim.debrief(int(party["id"]))

	for slip: Dictionary in sim.view()["intake"]:
		var roll := rng.randf()
		if roll < 0.2:
			sim.reject_quest(str(slip["id"]))
		elif roll < 0.9 and _slots(sim) > 0:
			sim.post_quest(str(slip["id"]), sim.data.ranks[rng.randi_range(0, sim.data.ranks.size() - 1)])

	for party: Dictionary in sim.view()["tracking"]:
		if _slots(sim) == 0:
			break
		if party["status"] == "Overdue" and rng.randf() < 0.3:
			sim.mark_missing(int(party["id"]))
		elif party["status"] == "Missing" and rng.randf() < 0.3:
			sim.mark_dead(int(party["id"]))

	if rng.randf() < 0.3:
		var hall: Array = sim.view()["hall"]
		if not hall.is_empty():
			sim.talk(str(hall[rng.randi_range(0, hall.size() - 1)]["id"]))

	if _slots(sim) > 0 and rng.randf() < 0.15:
		var untested: Array[String] = []
		for adventurer: Dictionary in sim.view()["hall"]:
			if not adventurer.has("tested_rank"):
				untested.append(str(adventurer["id"]))
		if not untested.is_empty() and sim.money.can_afford(sim.tuning.get_int("money.rank_test_cost")):
			sim.rank_test(untested[rng.randi_range(0, untested.size() - 1)])

	for quest: Dictionary in sim.view()["board"]:
		if _slots(sim) == 0:
			break
		if rng.randf() > 0.6:
			continue
		var available: Array[String] = []
		for adventurer: Dictionary in sim.view()["hall"]:
			if adventurer["available"]:
				available.append(str(adventurer["id"]))
		if available.is_empty():
			break
		_shuffle(available)
		var max_size := mini(sim.tuning.get_int("party.max_size"), available.size())
		var size := rng.randi_range(sim.tuning.get_int("party.min_size"), max_size)
		sim.dispatch(str(quest["id"]), available.slice(0, size))

	sim.end_day()


func _slots(sim: Simulation) -> int:
	return int(sim.view()["slots_left"])


## Fisher-Yates shuffle with this player's own generator.
func _shuffle(items: Array[String]) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held := items[i]
		items[i] = items[j]
		items[j] = held
