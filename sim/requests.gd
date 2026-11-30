class_name Requests
extends RefCounted
## Whether someone does as the clerk asks when sent to one of the guild's
## rooms: to be assessed, to be treated, and later to be tested, trained or
## read. Loyalty stands in for trust in the clerk until the conversation
## system adds that bond (D3); discipline helps. The answer comes from a
## generator of its own, keyed by person, room, purpose and day, so asking
## twice in a day gets the same answer, and no other roll moves.


## {"follows": bool, "chance": int}.
static func follows(adventurer: Adventurer, room: String, purpose: String, sim_seed: int, day: int,
		tuning: Tuning) -> Dictionary:
	var chance := tuning.get_int("requests.follow_base") \
		+ floori(float(adventurer.loyalty - 50) * tuning.get_float("requests.loyalty_weight_percent") / 100.0) \
		+ floori(float(adventurer.temperament("discipline", tuning) - 50) * tuning.get_float("requests.discipline_weight_percent") / 100.0)
	chance = clampi(chance, tuning.get_int("requests.follow_min"), 100)
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|follows:%s:%s:%s:%d" % [sim_seed, adventurer.id, room, purpose, day]).hash()
	return {"follows": picker.randi_range(1, 100) <= chance, "chance": chance}
