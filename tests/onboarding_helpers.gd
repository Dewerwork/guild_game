extends RefCounted
## What the tutorial week's tests share: the game's features on, as a new
## campaign has them, on the tests' fixed tuning.

const H := preload("res://tests/helpers.gd")
const Clerk := preload("res://tools/tutorial_clerk.gd")

## Every feature on, as in the game (the fixture has them off).
const SETTINGS := {
	"tests.enabled": true,
	"training.enabled": true,
	"drills.enabled": true,
	"magic.enabled": true,
	"living.enabled": true,
	"gossip.enabled": true,
	"honesty.enabled": true,
	"career.enabled": true,
}

const SEED := 1234


static func data(overrides: Dictionary = {}) -> GameData:
	var all := SETTINGS.duplicate()
	all.merge(overrides, true)
	return H.content_data(all)


## A new campaign with the tutorial week.
static func tutorial(sim_seed: int = SEED, overrides: Dictionary = {}) -> Simulation:
	return Simulation.new(data(overrides), sim_seed, true, true)


## The same campaign without it.
static func plain(sim_seed: int = SEED, overrides: Dictionary = {}) -> Simulation:
	return Simulation.new(data(overrides), sim_seed)


static func ob(sim: Simulation) -> Onboarding:
	return sim.onboarding


## Plays whole days with the clerk who follows the guide, until the morning
## of a day.
static func play_to(sim: Simulation, day: int, mode: String = "full") -> Clerk:
	var clerk := Clerk.new(mode)
	while sim.calendar.day < day and not sim.campaign_over:
		clerk.play_day(sim)
	return clerk


static func dead(sim: Simulation) -> int:
	var count := 0
	for adventurer: Adventurer in sim.adventurers:
		if not adventurer.alive:
			count += 1
	return count


## The states of the lessons, by id.
static func lessons(sim: Simulation) -> Dictionary:
	var out := {}
	for lesson_id: String in ob(sim).lesson_state:
		out[lesson_id] = Lessons.state_of(ob(sim), lesson_id)
	return out
