extends SceneTree
const H := preload("res://tests/helpers.gd")
const NAMES := {"corvin": "corvin_ashby", "ivo": "ivo_kesh", "hob": "hob_garrity", "dunmore": "dunmore_pike", "hal": "hal_dray", "isaura": "isaura_vell", "a04": "a04"}
func _init() -> void:
	for seed_value in [1, 2, 3]:
		var data := GameData.load_default()
		data.tuning = data.tuning.with_overrides(H.QUIET.merged({"calendar.months_in_campaign": 2}))
		var sim := Simulation.new(data, seed_value)
		var pairs := {"corvin+ivo": [0, 0], "hob+dunmore": [0, 0], "hal+corvin": [0, 0], "isaura+a04": [0, 0]}
		var stood := {}
		for day in range(2, 43):
			for applicant in sim.view()["applicants"]:
				H.sign(sim, applicant["id"], applicant["class"], applicant["claimed_rank"])
			sim.end_day()
			for key in pairs:
				var ids: Array = key.split("+")
				var x: String = NAMES[ids[0]]
				var y: String = NAMES[ids[1]]
				var ax := sim.find_adventurer(x)
				var ay := sim.find_adventurer(y)
				if ax != null and ay != null and ax.can_sit() and ay.can_sit():
					pairs[key][1] += 1
					for table in sim.hall_tables:
						if table.has(x) and table.has(y):
							pairs[key][0] += 1
			for id in sim.hall_standing:
				stood[id] = int(stood.get(id, 0)) + 1
		var c := sim.find_adventurer("corvin_ashby")
		print("seed %d: %s stood=%s" % [seed_value, str(pairs), str(stood)])
		print("   attraction corvin>tamsin %s, hal>maren %s; compat corvin|tamsin %s hal|maren %s" % [
			c.relations.get("tamsin_ferrow", {}).get("attraction"), sim.find_adventurer("hal_dray").relations.get("maren_voss", {}).get("attraction"),
			sim.relations.pair_of("corvin_ashby", "tamsin_ferrow").get("compatibility"), sim.relations.pair_of("hal_dray", "maren_voss").get("compatibility")])
	quit(0)
