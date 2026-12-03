extends GutTest
## Lies, dodges and holding back (Honesty; build brief section 9): the four
## answers, the gates they replace, lies kept and told again, contradictions,
## catching a lie by rank, and the debrief, which moved over unchanged.

const H := preload("res://tests/helpers.gd")
const Golden := preload("res://tools/golden.gd")

const ON := {"honesty.enabled": true, "gossip.enabled": true}


# --- The debrief moved over ---------------------------------------------------------------


func test_at_a_debrief_only_the_dishonest_lie_whatever_their_trust_and_loyalty() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], ON)
	var a1 := sim.find_adventurer("a1")
	for honesty: int in [0, 30, 49, 50, 51, 80, 100]:
		a1.temperament_overrides["honesty"] = honesty
		for trust: int in [0, 50, 100]:
			for loyalty: int in [0, 50, 100]:
				a1.trust = trust
				a1.loyalty = loyalty
				assert_eq(DebriefTalk.tells_true(a1, sim.tuning), Honesty.is_honest(a1, sim.tuning),
					"honesty %d, trust %d, loyalty %d" % [honesty, trust, loyalty])
