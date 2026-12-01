extends RefCounted
## The golden master's campaigns: whole campaigns played by the random player
## with every feature switched on, and what is recorded of how each ended.
## tools/record_golden.gd writes tests/fixtures/golden_campaigns.json from
## these, and tests/test_golden_campaigns.gd checks the game still plays them
## out exactly the same. Both read this file, so they can never disagree on
## the settings.
##
## It uses the tests' fixed tuning (tests/fixtures/tuning_brief.json), so a
## change to the balance in data/tuning.json does not touch it. A change to
## the content (the cast, quests, staff and the like) or to the random player
## does, and then the fixture is recorded again.

const H := preload("res://tests/helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")

const FIXTURE := "res://tests/fixtures/golden_campaigns.json"

## Every feature on, over enough of a campaign for each room to be used.
const SETTINGS := {
	"tests.enabled": true,
	"training.enabled": true,
	"drills.enabled": true,
	"magic.enabled": true,
	"living.enabled": true,
	"calendar.months_in_campaign": 2,
}

## The campaigns, as {"sim_seed", "player_seed"}.
const CAMPAIGNS: Array[Dictionary] = [
	{"sim_seed": 1234, "player_seed": 99},
	{"sim_seed": 7, "player_seed": 3},
	{"sim_seed": 2026, "player_seed": 12},
]

## The kinds of run every recording must include somewhere.
const RUN_KINDS: Array[String] = ["exam", "test", "drill", "party_exam", "reading"]


static func data() -> GameData:
	return H.content_data(SETTINGS)


## Plays one campaign to its end and returns the simulation.
static func play(campaign: Dictionary) -> Simulation:
	var sim := Simulation.new(data(), int(campaign["sim_seed"]))
	RandomPlayer.new(int(campaign["player_seed"])).play_campaign(sim)
	return sim


## A digest of each part of the snapshot, by its key, so a change names the
## parts it touched. Keys are sorted inside each part, so the order a
## dictionary was built in never matters.
static func digests(sim: Simulation) -> Dictionary:
	var out := {}
	var snapshot := sim.snapshot()
	for key: String in snapshot:
		out[key] = JSON.stringify(snapshot[key], "", true).sha256_text()
	return out


## A few figures a person can read, to see at a glance what changed.
static func headline(sim: Simulation) -> Dictionary:
	var runs := {}
	for kind: String in RUN_KINDS:
		runs[kind] = 0
	for run: TestRun in sim.runs:
		runs[run.kind] = int(runs.get(run.kind, 0)) + 1
	var alive := 0
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.alive:
			alive += 1
	return {
		"day": sim.calendar.day,
		"desk_budget": sim.money.desk_budget,
		"purse": sim.money.purse,
		"actions": sim.action_log.size(),
		"alive": alive,
		"events": sim.events.events.size(),
		"runs": runs,
		"yard_log_lines": sim.yard_log.size(),
	}


## What the fixture holds for one campaign.
static func record(campaign: Dictionary, sim: Simulation) -> Dictionary:
	return {
		"sim_seed": int(campaign["sim_seed"]),
		"player_seed": int(campaign["player_seed"]),
		"headline": headline(sim),
		"digests": digests(sim),
	}
