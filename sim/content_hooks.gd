class_name ContentHooks
extends RefCounted
## The content ids the rules rely on. Code never names a person, place or
## quest (tests/test_no_content_ids.gd), but some rules make or look for one
## particular condition, treatment, talent, drill or test format. Each is
## listed here with why, so that:
##   - GameData.validate() tells an author who removes or renames one;
##   - the test fails on any such id in code that is not listed, and on any
##     listed id the code no longer uses.
## New rules should not add to this list: give the record a flag or a tag the
## rule can ask for instead (as "bout_weakness" and "returning_test" do).

const HOOKS := {
	"conditions": {
		"hurt": "the lighter harm a quest, an exam or a drill leaves, and its lines",
		"badly_hurt": "the heavier harm a quest, an exam or a drill leaves, and its lines",
		"exhaustion": "made when fatigue reaches its limit on a job",
		"shaken": "made in the mind by a bad job",
		"battle_shock": "made in the mind by a worse one, for the less brave",
		"nightmares": "made in the mind by a worse one, for the brave",
		"grief": "made by a death close to them; also a reason to leave",
		"grave_cold": "caught from the undead",
		"bruised_ribs": "a strain from training",
		"sprained_ankle": "a strain from training",
		"twisted_knee": "a strain from training",
		"bargain_mark": "what the Lantern looks for on a warlock",
		"wild_magic_burns": "left by an accident in the Magic Room",
		"curse": "carried by a cursed item taken on a job",
	},
	"treatments": {
		"rest": "bed rest, which walk-ins and promises of rest are given",
	},
	"talents": {
		"mentor": "lets someone be a mentor whatever their empathy",
		"quick_fingers": "counts as knowing locks in the drills",
	},
	"drills": {
		"supper": "the free drill: watching the party eat",
		"carry": "one of the party exam's three drills",
		"wrong_map": "one of the party exam's three drills, with its own reading of the leader",
		"long_watch": "one of the party exam's three drills",
	},
	"twists": {
		"lose_leader": "each twist's effect is written in code",
		"pull_healer": "each twist's effect is written in code",
		"add_stranger": "each twist's effect is written in code",
		"lights_out": "each twist's effect is written in code",
		"rush_it": "each twist's effect is written in code",
	},
	"tests": {
		"paper": "a tidy format, for the bias that favours them",
		"oral": "a tidy format, for the bias that favours them",
	},
}


## Every hook that the content no longer has.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var have := {"conditions": data.conditions, "treatments": data.treatments, "talents": data.talents,
		"drills": data.drills, "twists": data.drill_twists, "tests": data.tests}
	for kind: String in HOOKS:
		for id: String in HOOKS[kind]:
			if not (have[kind] as Dictionary).has(id):
				problems.append("The rules need the %s %s (%s), and the content has none." % [kind.trim_suffix("s"), id, HOOKS[kind][id]])
	return problems
