extends RefCounted
## Two small books made for the tests (dispatch puzzle K5a), so the game's
## own can be rewritten freely: six creatures and three perils in the shapes
## Books gives, with their signs. extras() hands them to H.custom_data or
## H.quiet_sim.

const BESTIARY := [
	{"id": "rat", "name": "Rat", "kind": "beast", "rarity": "common", "folk_names": ["cellar dog"],
		"signs": ["sacks_chewed", "a_cat_gone"], "lives_in": ["town"],
		"calls_for": {"by_force": [{"tag": "beasts", "level": 1, "count": "whole", "stake": "reward"}]},
		"group": {"usual": "few"}, "look_alikes": [], "parts": [{"id": "rat_tail", "name": "Rat's tail", "aspect": "body", "form": "raw"}],
		"lore": "Rats.", "draft": true},
	{"id": "spirit", "name": "Spirit", "kind": "undead", "rarity": "uncommon", "folk_names": ["the wet lady"],
		"signs": ["wet_prints", "rattling_chains", "a_bell_under_water", "cold_floor", "a_voice_below"],
		"lives_in": ["river", "town"],
		"calls_for": {"by_force": [{"tag": "undead", "level": 3, "count": "best", "stake": "blood"}]},
		"group": {"usual": "one"}, "look_alikes": ["lizard"], "parts": [{"id": "ectoplasm", "aspect": "soul", "form": "raw"}],
		"lore": "Drowned, and not done with it.", "draft": true},
	{"id": "lizard", "name": "Lizard", "kind": "monster", "rarity": "common", "folk_names": ["stone lizard"],
		"signs": ["stone_sheep", "long_as_a_cart"], "lives_in": ["hills"],
		"calls_for": {"by_force": [{"tag": "beasts", "level": 3, "count": "best", "stake": "blood"}]},
		"group": {"usual": "one"}, "look_alikes": ["bird"], "parts": [], "lore": "Slow, and in no hurry.", "draft": true},
	{"id": "bird", "name": "Bird", "kind": "monster", "rarity": "common", "folk_names": [],
		"signs": ["stone_sheep", "a_snakes_tail"], "lives_in": ["farmland"],
		"calls_for": {"by_force": [{"tag": "beasts", "level": 2, "count": "best", "stake": "blood"}]},
		"group": {"usual": "few"}, "look_alikes": ["lizard"], "parts": [], "lore": "A cockerel gone wrong.", "draft": true},
	{"id": "hydra", "name": "Hydra", "kind": "monster", "rarity": "rare", "folk_names": [], "hearsay": "Cut one, two grow.",
		"signs": ["many_heads"], "lives_in": ["marsh"],
		"calls_for": {"by_force": [{"tag": "beasts", "level": 5, "count": "best", "stake": "blood"},
			{"tag": "wilderness", "level": 2, "count": "whole", "stake": "time"}]},
		"group": {"usual": "one", "pack": 2}, "look_alikes": [], "parts": [], "lore": "Many heads.", "draft": true},
	{"id": "goblin", "name": "Goblin", "kind": "folk", "rarity": "common", "folk_names": [],
		"signs": ["pots_gone"], "lives_in": ["marsh"],
		"calls_for": {"by_force": [{"tag": "heavy_combat", "level": 1, "count": "whole", "stake": "time"},
			{"tag": "traps", "level": 1, "count": "whole", "stake": "time"}],
			"by_bargain": [{"tag": "negotiation", "level": 1, "count": "best", "stake": "time"}]},
		"group": {"usual": "pack"}, "look_alikes": [], "parts": [], "lore": "Small, quick, many.", "draft": true},
	{"id": "wasp", "name": "Wasp", "kind": "flyer", "rarity": "common", "folk_names": [],
		"signs": ["a_paper_nest"], "lives_in": ["farmland"],
		"calls_for": {"by_force": [{"tag": "flying", "level": 2, "count": "whole", "stake": "blood"}]},
		"group": {"usual": "many"}, "look_alikes": [], "parts": [], "lore": "A swarm.", "draft": true},
]

const BESTIARY_SIGNS := {
	"sacks_chewed": "sacks chewed through", "a_cat_gone": "a cat gone and not back",
	"wet_prints": "wet prints on a dry floor", "rattling_chains": "chains that rattle", "a_bell_under_water": "a bell under the water",
	"cold_floor": "a floor cold to stand on", "a_voice_below": "a voice under the floor",
	"stone_sheep": "sheep turned to stone", "long_as_a_cart": "as long as a cart", "a_snakes_tail": "a snake's tail",
	"many_heads": "many heads", "pots_gone": "pots gone from the yard", "a_paper_nest": "a paper nest",
}

const PERILS := [
	{"id": "tomb_traps", "name": "Tomb traps", "kind": "traps", "rarity": "common", "folk_names": ["monks' tricks"],
		"signs": ["hurt_inside", "sealed_long"], "found_in": ["tomb", "abbey"],
		"calls_for": [{"tag": "traps", "level": 2, "count": "best", "stake": "blood"}], "runs": "through",
		"look_alikes": [], "salvage": [{"id": "trap_spring", "name": "Trap spring", "aspect": "earth", "form": "raw"}],
		"lore": "The monks did not trust their locks.", "draft": true},
	{"id": "clasp", "name": "Cursed clasp", "kind": "wards", "rarity": "uncommon", "folk_names": ["the cold hand"],
		"signs": ["numb_hand", "sealed_long", "ink_moves", "a_ring_of_frost"], "found_in": ["anywhere"],
		"calls_for": [{"tag": "traps", "level": 1, "count": "best", "stake": "blood"},
			{"tag": "arcane", "level": 2, "count": "best", "stake": "blood"}], "runs": "spot",
		"look_alikes": ["tomb_traps"], "salvage": [], "lore": "Do not touch it.", "draft": true},
	{"id": "bog", "name": "Sucking bog", "kind": "ground", "rarity": "common", "folk_names": [],
		"signs": ["a_cow_lost"], "found_in": ["marsh"],
		"calls_for": [{"tag": "wilderness", "level": 2, "count": "whole", "stake": "blood"}], "runs": "through",
		"look_alikes": [], "salvage": [], "lore": "It takes what stands still.", "draft": true},
]

const PERIL_SIGNS := {
	"hurt_inside": "someone hurt inside who will not say how", "sealed_long": "sealed a long time",
	"numb_hand": "a hand gone numb at a touch", "ink_moves": "ink that moves", "a_ring_of_frost": "a ring of frost round it",
	"a_cow_lost": "a cow lost in the ground",
}


## The extras that put these books in place of the game's.
static func extras(bestiary: Array = BESTIARY, perils: Array = PERILS) -> Dictionary:
	return {"bestiary": bestiary.duplicate(true), "perils": perils.duplicate(true),
		"bestiary_signs": BESTIARY_SIGNS.duplicate(), "perils_signs": PERIL_SIGNS.duplicate()}
