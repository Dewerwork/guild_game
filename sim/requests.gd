class_name Requests
extends RefCounted
## Whether someone does as the clerk asks when sent to one of the guild's
## rooms: to be assessed, to be treated, and later to be tested, trained or
## read. How far they trust the clerk decides it (N2: the bond replaced
## loyalty, which stood in for it under rooms D3); discipline helps. The
## answer comes from a generator of its own, keyed by person, room, purpose
## and day, so asking twice in a day gets the same answer, and no other roll
## moves. Their regard for the room's member of staff counts too (WAT-5).

## Who keeps each room, whose regard counts when someone is sent there.
const KEEPERS := {"infirmary": "margery_thole", "yard": "jory_brask", "testing": "hugh_tallis",
	"magic": "hester_lune", "cellar": "hugh_tallis"}


## {"follows": bool, "chance": int}.
static func follows(adventurer: Adventurer, room: String, purpose: String, sim_seed: int, day: int,
		tuning: Tuning) -> Dictionary:
	var chance := tuning.get_int("requests.follow_base") \
		+ floori(float(adventurer.trust - 50) * tuning.get_float("requests.trust_weight_percent") / 100.0) \
		+ floori(float(adventurer.temperament("discipline", tuning) - 50) * tuning.get_float("requests.discipline_weight_percent") / 100.0)
	if KEEPERS.has(room):
		chance += floori(float(adventurer.regard_for(str(KEEPERS[room])) - 50)
			* tuning.get_float("requests.regard_weight_percent") / 100.0)
	chance = clampi(chance, tuning.get_int("requests.follow_min"), 100)
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|follows:%s:%s:%s:%d" % [sim_seed, adventurer.id, room, purpose, day]).hash()
	return {"follows": picker.randi_range(1, 100) <= chance, "chance": chance}
