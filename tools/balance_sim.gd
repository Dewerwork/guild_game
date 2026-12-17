extends RefCounted
## The balance tool's workings (quest resolution brief, section 6). Builds a
## party of each kind for every quest from the roster, by fixed rules,
## resolves each many times through Resolver with no Simulation, and writes
## what happened as a report. tools/balance.gd runs it from the command line;
## tests/test_balance_tool.gd checks it.
##
## Results show the rules, not one campaign's history: nobody has relations,
## chemistry comes only from the sheets (plus --cohesion), talents only from
## the sheets, and nobody is tired, hurt or misfiled beyond what the sheet says.

## Quest resolution's switches, in order (resolution.layers and the roll of
## 100 in Q2, and so on).
const RESOLUTION_SWITCHES: Array[String] = ["resolution.layers", "roll.max_drops_tier", "resolution.pooling",
	"resolution.hazards", "resolution.return", "resolution.medicine", "resolution.misfiled"]
## Every switch a rule set can turn: quest resolution's, then the regional
## map's (region.enabled in M1, route.enabled in M2, nav.enabled in M3,
## ORD-2). A rule set turns every switch off, then its own on.
const SWITCHES: Array[String] = ["resolution.layers", "roll.max_drops_tier", "resolution.pooling", "resolution.hazards",
	"resolution.return", "resolution.medicine", "resolution.misfiled", "region.enabled", "route.enabled", "nav.enabled",
	"resolution.puzzle"]
## Rule set -> the switches it turns on. "today" is the game as it is, with
## every rule quest resolution adds turned off, and no map. Each stage adds
## its own name here; "all" is every switch of quest resolution, the game as
## its brief left it (Q9 adds words only, so no switch of its own); "map"
## is all of that with quests placed on the region map (M1); "nav" is "map"
## with each trip walked on the shortest route the clerk's map shows (M3);
## "puzzle" is "all" with the dispatch puzzle (K1), played by
## tools/balance_puzzle.gd's own parties, with "today" beside it.
const RULE_SETS := {
	"today": [],
	"layers": ["resolution.layers", "roll.max_drops_tier"],
	"pooling": ["resolution.layers", "roll.max_drops_tier", "resolution.pooling"],
	"hazards": ["resolution.layers", "roll.max_drops_tier", "resolution.pooling", "resolution.hazards"],
	"return": ["resolution.layers", "roll.max_drops_tier", "resolution.pooling", "resolution.hazards", "resolution.return"],
	"medicine": ["resolution.layers", "roll.max_drops_tier", "resolution.pooling", "resolution.hazards", "resolution.return",
		"resolution.medicine"],
	"misfiled": ["resolution.layers", "roll.max_drops_tier", "resolution.pooling", "resolution.hazards", "resolution.return",
		"resolution.medicine", "resolution.misfiled"],
	"all": RESOLUTION_SWITCHES,
	"map": ["resolution.layers", "roll.max_drops_tier", "resolution.pooling", "resolution.hazards", "resolution.return",
		"resolution.medicine", "resolution.misfiled", "region.enabled"],
	"nav": ["resolution.layers", "roll.max_drops_tier", "resolution.pooling", "resolution.hazards", "resolution.return",
		"resolution.medicine", "resolution.misfiled", "region.enabled", "route.enabled", "nav.enabled"],
	"puzzle": ["resolution.layers", "roll.max_drops_tier", "resolution.pooling", "resolution.hazards", "resolution.return",
		"resolution.medicine", "resolution.misfiled", "resolution.puzzle"],
}
## The rule set the roster's parties do not play (BalancePuzzle does).
const PUZZLE := "puzzle"
const BalancePuzzle := preload("res://tools/balance_puzzle.gd")
const KINDS: Array[String] = ["fair", "weak", "strong", "thin"]
const KIT_CHOICES: Array[String] = ["none", "best", "full"]
const KIND_ABOUT := {
	"fair": "mean rank equal to the quest's, every visible tag covered, the slip's size",
	"weak": "as fair, one rank short",
	"strong": "as fair, one rank over",
	"thin": "as fair, but one visible tag uncovered",
}
const BAND_WIDTH := 10
## The field skill checks the brief's 8.5 reads in the report, for each rule
## set with pooling: the parties of one kind on the quests a check counts,
## played with the skill at 0 for every member and then with the first
## members given "with" (the rest at 0), with the same rolls both times.
## "where": "road_asks" (the road asks for a tag the skill supports on the
## road), "road" (any quest with a distance), or "gap_softened" (a visible
## tag nobody covers is one the skill softens). "alone": every other skill
## that softens a tag this one softens is at 0 too, both times, so the check
## shows this skill and not another doing the same (Perception softens Traps
## as well, and most of the cast pool it to 3).
## With hazards (Q4's 9.5), a check may also say: "needs": "hazards" (played
## only with hazards on); "also": {skill: [ratings]} (more skills set with
## the first); "quiet": [skills] (at 0 for everyone, both times); "where":
## "hazard" (the quest has a hidden hazard, of "tag" if given) or
## "hazard_uncovered" (one nobody in the party covers); "temperament" (set on
## every member, both times); and "vary": "kit", where the skills are set
## both times and what changes is the "kit" lent, nothing and then it. With
## trouble on the way home (Q5), "needs": "return" plays a check only with
## return trouble on.
const CAUTIOUS := {"courage": 30, "ambition": 30, "discipline": 70}
const SKILL_CHECKS: Array[Dictionary] = [
	{"label": "A Survival expert and a helper, on roads that ask for Wilderness", "kind": "fair", "skill": "survival",
		"with": [3, 1], "where": "road_asks"},
	{"label": "Someone at Athletics -2, on any road", "kind": "fair", "skill": "athletics", "with": [-2], "where": "road"},
	{"label": "A Locks and devices expert, the tag left uncovered one it softens, nothing else softening it", "kind": "thin",
		"skill": "locks_and_devices", "with": [3], "where": "gap_softened", "alone": true},
	{"label": "Nessa's eyes: Perception 2 and Lore 3 on one member, on quests with an Undead hazard, nothing else noticing",
		"kind": "fair", "skill": "perception", "with": [2], "also": {"lore": [3]}, "where": "hazard", "tag": "undead",
		"quiet": ["locks_and_devices", "animal_handling"], "needs": "hazards"},
	{"label": "A cautious party, one member at Perception 3, on quests with a hazard nobody covers", "kind": "fair",
		"skill": "perception", "with": [3], "where": "hazard_uncovered", "temperament": CAUTIOUS,
		"quiet": ["lore", "locks_and_devices", "animal_handling"], "needs": "hazards"},
	{"label": "The same party, lent a silvered blade, on quests with an Undead hazard nobody covers", "kind": "fair",
		"skill": "perception", "with": [3], "where": "hazard_uncovered", "tag": "undead", "temperament": CAUTIOUS,
		"quiet": ["lore", "locks_and_devices", "animal_handling"], "vary": "kit", "kit": ["silvered_blade"],
		"needs": "hazards"},
	{"label": "A Stealth expert and a helper, on any road", "kind": "fair", "skill": "stealth", "with": [3, 1],
		"where": "road", "needs": "return"},
	{"label": "A Medicine 2 member, and two members carrying draughts, on any job", "kind": "fair", "skill": "medicine",
		"with": [2], "where": "any", "vary": "both", "kit": ["healing_draught", "healing_draught"], "needs": "medicine"},
	{"label": "The same, in a weak party", "kind": "weak", "skill": "medicine", "with": [2], "where": "any", "vary": "both",
		"kit": ["healing_draught", "healing_draught"], "needs": "medicine"},
]
## The main tiers a bad job ends in, for the medicine check (11.6).
const BAD_WORK: Array[String] = ["bad_failure", "disaster", "wipe_out"]
const TIER_LABELS := {
	"triumph": "Triumph", "clean_success": "Clean", "costly_success": "Costly", "retreat": "Retreat",
	"bad_failure": "Bad failure", "disaster": "Disaster", "wipe_out": "Wipe-out",
}


static func default_options() -> Dictionary:
	return {"rules": ["today"], "runs": 200, "ranks": false, "kits": ["none"], "cohesion": [0.0], "seed": 1, "name": ""}


## Reads the command line's options, as "--key value" or "--key=value":
## --rules today,layers  --runs 200  --ranks  --kit none,best,full
## --cohesion 0,20,-20  --seed 1  --name baseline. Returns the options, or
## {"error": text}.
static func parse_options(args: PackedStringArray) -> Dictionary:
	var out := default_options()
	var i := 0
	while i < args.size():
		var arg := args[i]
		var key := arg.trim_prefix("--")
		var value := ""
		if key.contains("="):
			value = key.get_slice("=", 1)
			key = key.get_slice("=", 0)
		elif key != "ranks" and i + 1 < args.size():
			i += 1
			value = args[i]
		match key:
			"rules":
				out["rules"] = _list(value)
				for rule: String in out["rules"]:
					if not RULE_SETS.has(rule):
						return {"error": "Unknown rule set %s. Known: %s." % [rule, ", ".join(RULE_SETS.keys())]}
			"runs":
				out["runs"] = maxi(1, int(value))
			"ranks":
				out["ranks"] = true
			"kit":
				out["kits"] = _list(value)
				for kit: String in out["kits"]:
					if not KIT_CHOICES.has(kit):
						return {"error": "Unknown kit %s. Known: %s." % [kit, ", ".join(KIT_CHOICES)]}
			"cohesion":
				var values: Array[float] = []
				for part: String in _list(value):
					values.append(float(part))
				out["cohesion"] = values
			"seed":
				out["seed"] = int(value)
			"name":
				out["name"] = value
			_:
				return {"error": "Unknown option %s." % arg}
		i += 1
	return out


static func _list(value: String) -> Array[String]:
	var out: Array[String] = []
	for part: String in value.split(",", false):
		out.append(part.strip_edges())
	return out


# --- The roster ---------------------------------------------------------------------


## The starting six and the twelve cast, from their sheets, at their true
## rank; with ranks, each also at one rank below and above, skills unchanged.
## Each entry: {"person": id, "adventurer": Adventurer, "rank": int, "shift": -1, 0 or 1}.
static func make_roster(data: GameData, ranks: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for def: Dictionary in data.adventurers:
		for shift: int in ([-1, 0, 1] if ranks else [0]):
			var adventurer := Adventurer.from_def(def, data)
			var rank := adventurer.true_rank + shift
			if rank < 1 or rank > data.ranks.size():
				continue
			adventurer.true_rank = rank
			out.append({"person": adventurer.id, "adventurer": adventurer, "rank": rank, "shift": shift})
	return out


## Every quest the game has: the board's and the tutorial week's.
static func all_quests(data: GameData) -> Array[Quest]:
	var out: Array[Quest] = []
	for def: Dictionary in data.quests:
		out.append(Quest.from_def(def, data, 1))
	var tutorial: Dictionary = data.onboarding.get("quests", {})
	var ids: Array = tutorial.keys()
	ids.sort()
	for quest_id: Variant in ids:
		out.append(Quest.from_def(tutorial[quest_id], data, 1))
	return out


## Each quest's distance as the rule set has it: the map's with the map on,
## the file's without (Routes.distance_days).
static func place_quests(quest_list: Array[Quest], data: GameData) -> void:
	var tutorial: Dictionary = data.onboarding.get("quests", {})
	for quest: Quest in quest_list:
		var def := data.quest_def(quest.def_id)
		if def.is_empty():
			def = tutorial.get(quest.def_id, {})
		if not def.is_empty():
			quest.distance_days = Quest.from_def(def, data, 1).distance_days


# --- Building parties -----------------------------------------------------------------


## The people the builder chooses among, with what it needs of each: their
## tags as bits (data.tags order) and their true rank. One entry per person.
static func make_people(roster: Array[Dictionary], data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in roster:
		if int(entry["shift"]) != 0:
			continue
		var adventurer: Adventurer = entry["adventurer"]
		var mask := 0
		var skills := adventurer.effective_skills()
		for i: int in range(data.tags.size()):
			if int(skills.get(data.tags[i], 0)) >= 1:
				mask |= 1 << i
		out.append({"person": adventurer.id, "mask": mask, "rank": adventurer.true_rank})
	return out


## Every way of choosing `size` people, as index lists, in a fixed order.
static func combinations(count: int, size: int) -> Array[Array]:
	var out: Array[Array] = []
	_combine(count, size, 0, [], out)
	return out


static func _combine(count: int, size: int, start: int, picked: Array, out: Array[Array]) -> void:
	if picked.size() == size:
		out.append(picked.duplicate())
		return
	for i: int in range(start, count - (size - picked.size()) + 1):
		picked.append(i)
		_combine(count, size, i + 1, picked, out)
		picked.pop_back()


## The target mean rank for a kind of party, or 0 if there is none (no
## party is one rank short of F).
static func target_rank(quest: Quest, kind: String, data: GameData) -> int:
	var rank := quest.true_rank + (-1 if kind == "weak" else 1 if kind == "strong" else 0)
	return rank if rank >= 1 and rank <= data.ranks.size() else 0


## The party of one kind for a quest: {"kind", "members": Array[Adventurer],
## "exact": bool (whether it meets the kind's rules, or is only the nearest
## the roster can make), "uncovered": int}, or {} if the kind has no party.
##
## The rules: the slip's party size; for fair, weak and strong, every visible
## tag covered; for thin, exactly one uncovered; and the mean true rank equal
## to the quest's (one short for weak, one over for strong). With ranks, any
## member may be played one rank below or above to get there. Among parties
## that meet the rules equally well, the one whose ranks sit closest together
## wins, then the first by id. cache keeps the combinations between calls.
static func build_party(quest: Quest, kind: String, roster: Array[Dictionary], people: Array[Dictionary],
		data: GameData, ranks: bool, cache: Dictionary = {}) -> Dictionary:
	var target := target_rank(quest, kind, data)
	if target == 0:
		return {}
	var size := mini(quest.party_size, people.size())
	var wanted := 0
	for tag: String in quest.visible_tags:
		wanted |= 1 << data.tags.find(tag)
	var tag_count := quest.visible_tags.size()
	var best: Array = []
	var best_score: Array = []
	if not cache.has(size):
		cache[size] = combinations(people.size(), size)
	for picked: Array in cache[size]:
		var mask := 0
		var sum := 0
		var low := 999
		var high := 0
		var names: Array[String] = []
		for index: int in picked:
			var person: Dictionary = people[index]
			mask |= int(person["mask"])
			sum += int(person["rank"])
			low = mini(low, int(person["rank"]))
			high = maxi(high, int(person["rank"]))
			names.append(str(person["person"]))
		var uncovered := tag_count - _bits(mask & wanted)
		var shortfall := absi(uncovered - 1) if kind == "thin" else uncovered
		var gap := target * size - sum
		var distance := absi(gap)
		if ranks:
			var reach := _reach(picked, people, gap, data)
			distance = absi(gap - reach)
		var score := [shortfall, distance, high - low, ",".join(names)]
		if best_score.is_empty() or _less(score, best_score):
			best_score = score
			best = picked
	if best.is_empty():
		return {}
	var chosen: Array[Dictionary] = []
	for index: int in best:
		chosen.append(people[index])
	var shifts := _shifts(chosen, target * size - _rank_sum(chosen), data) if ranks else {}
	var members: Array[Adventurer] = []
	for person: Dictionary in chosen:
		members.append(_version(roster, str(person["person"]), int(shifts.get(person["person"], 0))))
	return {
		"kind": kind,
		"members": members,
		"exact": int(best_score[0]) == 0 and int(best_score[1]) == 0,
		"uncovered": tag_count - _bits(_mask_of(chosen) & wanted),
	}


## How much of a rank gap playing members a rank up or down can close.
static func _reach(picked: Array, people: Array[Dictionary], gap: int, data: GameData) -> int:
	var room := 0
	for index: int in picked:
		var rank := int(people[index]["rank"])
		if gap > 0 and rank < data.ranks.size():
			room += 1
		elif gap < 0 and rank > 1:
			room -= 1
	return clampi(gap, mini(0, room), maxi(0, room))


## Who is played a rank up or down to close a gap: the lowest ranked first
## when raising, the highest first when lowering, then by id.
static func _shifts(chosen: Array[Dictionary], gap: int, data: GameData) -> Dictionary:
	var order := chosen.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["rank"]) != int(b["rank"]):
			return int(a["rank"]) < int(b["rank"]) if gap > 0 else int(a["rank"]) > int(b["rank"])
		return str(a["person"]) < str(b["person"]))
	var out := {}
	for person: Dictionary in order:
		if gap == 0:
			break
		var step := 1 if gap > 0 else -1
		var rank := int(person["rank"]) + step
		if rank < 1 or rank > data.ranks.size():
			continue
		out[person["person"]] = step
		gap -= step
	return out


static func _version(roster: Array[Dictionary], person: String, shift: int) -> Adventurer:
	for entry: Dictionary in roster:
		if entry["person"] == person and int(entry["shift"]) == shift:
			return entry["adventurer"]
	return null


static func _rank_sum(chosen: Array[Dictionary]) -> int:
	var sum := 0
	for person: Dictionary in chosen:
		sum += int(person["rank"])
	return sum


static func _mask_of(chosen: Array[Dictionary]) -> int:
	var mask := 0
	for person: Dictionary in chosen:
		mask |= int(person["mask"])
	return mask


static func _bits(value: int) -> int:
	var count := 0
	while value != 0:
		count += value & 1
		value >>= 1
	return count


static func _less(a: Array, b: Array) -> bool:
	for i: int in range(a.size()):
		if a[i] != b[i]:
			return a[i] < b[i]
	return false


## The kit a party carries: none; the one armoury item that helps most with
## the quest's real demands (best); or a helping item for every member,
## the best first and round again (full). Only what the armoury lends: gear
## and consumables.
static func kit_for(quest: Quest, size: int, choice: String, data: GameData) -> Array[String]:
	var out: Array[String] = []
	if choice == "none":
		return out
	var demands: Array = quest.visible_tags + quest.hidden_hazards
	var helping: Array[Dictionary] = []
	var ids: Array = data.items.keys()
	ids.sort()
	for item_id: Variant in ids:
		var item := data.item_def(str(item_id))
		if not ["gear", "consumable"].has(str(item.get("kind", ""))):
			continue
		if int(item.get("bonus", 0)) > 0 and Loot.helps_with(str(item_id), demands, data):
			helping.append({"id": str(item_id), "bonus": int(item["bonus"])})
	if helping.is_empty():
		return out
	helping.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["bonus"]) > int(b["bonus"]) if int(a["bonus"]) != int(b["bonus"]) else str(a["id"]) < str(b["id"]))
	var count := 1 if choice == "best" else size
	for i: int in range(count):
		out.append(str(helping[i % helping.size()]["id"]))
	return out


# --- Running --------------------------------------------------------------------------


## Runs every rule set, kit and chemistry the options ask for. Returns
## {"options", "parties": {kind: {"made", "exact"}}, "quests": int,
## "roster": int, "rows": {key: stats}, "checks": {key: stats}}, where a
## row's key is "rules|kit|cohesion|kind|band" and band is "all" or a fit
## band's floor, and a check's is "rules|check|setting" (SKILL_CHECKS' index;
## "none" or "set"), with "rules|check|parties" the parties it played and
## "rules|check|skipped" for a check its rule set cannot play (one that needs
## hidden hazards, in a rule set without them). "trouble" counts the roads
## home walked with return trouble on, by the job's true rank and whether
## the party carried something: "rules|kit|cohesion|rank letter|carrying"
## ("loot" or "none"), each a row of trouble_row's.
static func run(options: Dictionary, data: GameData) -> Dictionary:
	var base_tuning := data.tuning
	var roster := make_roster(data, bool(options["ranks"]))
	var people := make_people(roster, data)
	var quest_list := all_quests(data)
	var parties: Array[Dictionary] = []
	var made := {}
	var cache := {}
	for kind: String in KINDS:
		made[kind] = {"made": 0, "exact": 0}
	for quest: Quest in quest_list:
		for kind: String in KINDS:
			var party := build_party(quest, kind, roster, people, data, bool(options["ranks"]), cache)
			if party.is_empty():
				continue
			party["quest"] = quest
			parties.append(party)
			made[kind]["made"] += 1
			made[kind]["exact"] += 1 if bool(party["exact"]) else 0
	var rows := {}
	var checks := {}
	var trouble := {}
	for rules: String in roster_rules(options):
		data.tuning = base_tuning.with_overrides(rule_overrides(rules))
		place_quests(quest_list, data)
		for kit_choice: String in options["kits"]:
			for cohesion: float in options["cohesion"]:
				for party: Dictionary in parties:
					_run_party(party, rules, kit_choice, cohesion, options, data, rows, "", null, trouble)
		if Pooling.on(data.tuning):
			for index: int in range(SKILL_CHECKS.size()):
				if not check_playable(SKILL_CHECKS[index], data.tuning):
					checks["%s|%d|skipped" % [rules, index]] = true
					continue
				for party: Dictionary in parties:
					if str(party["kind"]) == str(SKILL_CHECKS[index]["kind"]) and check_applies(SKILL_CHECKS[index], party, data):
						_run_check(party, index, rules, options, data, checks)
	var puzzle := {}
	if (options["rules"] as Array).has(PUZZLE):
		data.tuning = base_tuning.with_overrides(rule_overrides(PUZZLE))
		place_quests(quest_list, data)
		puzzle = BalancePuzzle.run(options, data, quest_list)
	data.tuning = base_tuning
	return {"options": options, "parties": made, "quests": quest_list.size(), "roster": roster.size(), "rows": rows,
		"checks": checks, "trouble": trouble, "puzzle": puzzle}


## The rule sets the roster's parties play: all asked for but the puzzle,
## and "today" with it, since the puzzle's targets are against today's.
static func roster_rules(options: Dictionary) -> Array:
	var out := (options["rules"] as Array).filter(func(rule: Variant) -> bool: return str(rule) != PUZZLE)
	if (options["rules"] as Array).has(PUZZLE) and not out.has("today"):
		out.push_front("today")
	return out


## Whether a rule set with this tuning can play a check: one that needs hidden
## hazards or return trouble only with them on.
static func check_playable(check: Dictionary, tuning: Tuning) -> bool:
	match str(check.get("needs", "")):
		"hazards":
			return Hazards.on(tuning)
		"return":
			return ReturnTrouble.on(tuning)
		"medicine":
			return Medicine.on(tuning)
	return true


## The tuning a rule set plays with: every switch off, then its own on.
static func rule_overrides(rules: String) -> Dictionary:
	var out := {}
	for switch: String in SWITCHES:
		out[switch] = false
	for switch: Variant in RULE_SETS[rules]:
		out[str(switch)] = true
	return out


## Plays one party the options' number of runs. With check_key, every run
## counts in that one row and nowhere else. kit, if given, is lent in place of
## kit_choice's. Without check_key, each road home walked with return trouble
## on also counts in trouble (run's "trouble").
static func _run_party(party: Dictionary, rules: String, kit_choice: String, cohesion: float, options: Dictionary,
		data: GameData, rows: Dictionary, check_key: String = "", kit_given: Variant = null,
		trouble: Dictionary = {}) -> void:
	var quest: Quest = party["quest"]
	var members: Array[Adventurer] = party["members"]
	var talents := Talents.combine(members, data)
	var extras := Resolver.party_extras(members, quest, talents, data)
	extras["cohesion"] = float(extras["cohesion"]) + cohesion
	var kit := kit_for(quest, members.size(), kit_choice, data)
	if kit_given != null:
		kit.assign(kit_given)
	var kind := str(party["kind"])
	var prefix := "%s|%s|%s|%s|" % [rules, kit_choice, _number(cohesion), kind]
	var easy := easy_road(quest, members, data)
	var route := Navigation.plain_route(quest, data) if Navigation.on(data.tuning) else {}
	for run_index: int in range(int(options["runs"])):
		var rng := RandomNumberGenerator.new()
		rng.seed = ("%d|%s|%s|%d" % [int(options["seed"]), quest.id, kind, run_index]).hash()
		var main_roll := rng.randi_range(data.tuning.get_int("roll.min"), data.tuning.get_int("roll.max"))
		var result := Resolver.resolve({
			"quest": quest, "members": members, "kit": kit, "talents": talents, "extras": extras,
			"rival_pairs": 0, "day": 1, "seed": int(options["seed"]), "party_id": run_index + 1,
			"main_roll": main_roll, "rng": rng, "onboarding": null, "data": data, "route": route,
		})
		if not check_key.is_empty():
			_count(rows, check_key, result, easy)
			continue
		var band := floori(float((result["fit"] as Dictionary).get("fit", 0)) / BAND_WIDTH) * BAND_WIDTH
		_count(rows, prefix + "all", result, easy)
		_count(rows, prefix + str(band), result, easy)
		_count_trouble(trouble, "%s|%s|%s|%s|" % [rules, kit_choice, _number(cohesion), data.rank_letter(quest.true_rank)],
			result)


## Whether a check counts this party's quest (SKILL_CHECKS' "where").
static func check_applies(check: Dictionary, party: Dictionary, data: GameData) -> bool:
	var quest: Quest = party["quest"]
	var def := FieldSkills.def_of(str(check["skill"]), data)
	match str(check["where"]):
		"any":
			return true
		"road":
			return quest.distance_days > 0
		"road_asks":
			if quest.distance_days <= 0:
				return false
			var road := Roads.for_quest(quest, data)
			for support: Dictionary in def.get("supports", []):
				var layers: Array = support["layers"]
				if ((road["tags_out"] as Array).has(support["tag"]) and layers.has(LayerFit.TRAVEL)) \
						or ((road["tags_back"] as Array).has(support["tag"]) and layers.has(LayerFit.RETURN)):
					return true
			return false
		"gap_softened":
			var members: Array[Adventurer] = party["members"]
			for tag: String in quest.visible_tags:
				var covered := members.any(func(a: Adventurer) -> bool: return int(a.effective_skills().get(tag, 0)) >= 1)
				if not covered and (def.get("softens", []) as Array).has(tag):
					return true
			return false
		"hazard", "hazard_uncovered":
			var members: Array[Adventurer] = party["members"]
			var tags: Array[String] = quest.hidden_hazards.duplicate()
			for entry: Dictionary in quest.road_hazards:
				tags.append(str(entry["tag"]))
			for tag: String in tags:
				if check.has("tag") and tag != str(check["tag"]):
					continue
				if str(check["where"]) == "hazard" \
						or not members.any(func(a: Adventurer) -> bool: return int(a.effective_skills().get(tag, 0)) >= 1):
					return true
			return false
	return false


## Plays a party for a check twice, the skill at 0 for everyone and then set,
## with the options' first kit and chemistry; a check that varies the kit
## keeps the skill set and lends its kit only the second time, and one that
## varies both does both. Each member's sheet and training are put back as
## they were.
static func _run_check(party: Dictionary, index: int, rules: String, options: Dictionary, data: GameData,
		checks: Dictionary) -> void:
	var check: Dictionary = SKILL_CHECKS[index]
	var members: Array[Adventurer] = party["members"]
	var sheets: Array[Dictionary] = []
	var trained: Array[Dictionary] = []
	for adventurer: Adventurer in members:
		sheets.append(adventurer.sheet)
		trained.append(adventurer.trained_skills)
	var setting_skills := {str(check["skill"]): check["with"]}
	setting_skills.merge(check.get("also", {}))
	var quiet := _quieted(check, data)
	var by_kit := str(check.get("vary", "")) == "kit"
	var by_both := str(check.get("vary", "")) == "both"
	for setting: String in ["none", "set"]:
		for i: int in range(members.size()):
			var scores: Dictionary = (sheets[i].get("field_skills", {}) as Dictionary).duplicate()
			for skill_name: String in quiet:
				scores[skill_name] = 0
			for skill_name: String in setting_skills:
				var given: Array = setting_skills[skill_name]
				scores[skill_name] = int(given[i]) if (setting == "set" or by_kit) and i < given.size() else 0
			members[i].sheet = sheets[i].duplicate()
			members[i].sheet["field_skills"] = scores
			if check.has("temperament"):
				var temper: Dictionary = (sheets[i].get("temperament", {}) as Dictionary).duplicate()
				temper.merge(check["temperament"], true)
				members[i].sheet["temperament"] = temper
			members[i].trained_skills = {}
		var kit: Variant = null
		if by_kit or by_both:
			kit = check["kit"] if setting == "set" else []
		_run_party(party, rules, str(options["kits"][0]), float(options["cohesion"][0]), options, data, checks,
			"%s|%d|%s" % [rules, index, setting], kit)
	for i: int in range(members.size()):
		members[i].sheet = sheets[i]
		members[i].trained_skills = trained[i]
	var parties_key := "%s|%d|parties" % [rules, index]
	checks[parties_key] = int(checks.get(parties_key, 0)) + 1


## The other field skills a check sets to 0 for everyone: those it names in
## "quiet", and with "alone" every other skill that softens what it softens.
static func _quieted(check: Dictionary, data: GameData) -> Array[String]:
	var out: Array[String] = []
	out.assign(check.get("quiet", []))
	if not bool(check.get("alone", false)):
		return out
	var softens: Array = FieldSkills.def_of(str(check["skill"]), data).get("softens", [])
	for skill_name: String in FieldSkills.ALL:
		if skill_name == str(check["skill"]):
			continue
		for tag: Variant in FieldSkills.def_of(skill_name, data).get("softens", []):
			if softens.has(tag) and not out.has(skill_name):
				out.append(skill_name)
	return out


## A road the target in 6.4 counts: one or two days out, its danger at or
## below the party's mean true rank.
static func easy_road(quest: Quest, members: Array[Adventurer], data: GameData) -> bool:
	if quest.distance_days < 1 or quest.distance_days > 2 or members.is_empty():
		return false
	var road := Roads.for_quest(quest, data)
	var total := 0
	for adventurer: Adventurer in members:
		total += adventurer.true_rank
	return int(road.get("danger_rank", 1)) * members.size() <= total


## A row with nothing counted yet. walked: roads home walked with return
## trouble on; followed: those something followed home; chance: their
## chances added up.
static func empty_row() -> Dictionary:
	return {"n": 0, "completed": 0, "tiers": {}, "hurt": 0, "badly": 0, "deaths": 0, "days": 0, "home": 0,
		"turned_back": 0, "work_failed": 0, "lost_home": 0, "easy": 0, "easy_turned": 0, "met": 0, "seen": 0,
		"pushed": 0, "hazard_back": 0, "hazard_back_safe": 0, "split": 0, "walked": 0, "followed": 0, "chance": 0,
		"badly_members": 0, "bad_work": 0, "bad_work_badly": 0, "healing_used": 0, "field_treated": 0}


## A trouble row with nothing counted yet: roads home walked, those something
## followed home, their chances added up, what followed by where it came
## from (ReturnTrouble's FROM_QUEST, FROM_ROAD and FROM_LOOT), and how many
## of those followed came home hurt or turned back from it.
static func trouble_row() -> Dictionary:
	return {"walked": 0, "followed": 0, "chance": 0, ReturnTrouble.FROM_QUEST: 0, ReturnTrouble.FROM_ROAD: 0,
		ReturnTrouble.FROM_LOOT: 0}


## Counts a run's road home, if it was walked with return trouble on, in
## trouble's row for prefix and whether the party carried something.
static func _count_trouble(trouble: Dictionary, prefix: String, result: Dictionary) -> void:
	for layer: Dictionary in result.get("layers", []):
		if str(layer["layer"]) != LayerFit.RETURN or not layer.has("encounter_chance"):
			continue
		var key := prefix + ("loot" if bool(layer.get("encounter_carrying", false)) else "none")
		if not trouble.has(key):
			trouble[key] = trouble_row()
		var row: Dictionary = trouble[key]
		var encounter: Dictionary = layer["encounter"]
		row["walked"] += 1
		row["chance"] += int(layer["encounter_chance"])
		if not encounter.is_empty():
			row["followed"] += 1
			row[str(encounter["from"])] += 1


static func _count(rows: Dictionary, key: String, result: Dictionary, easy: bool = false) -> void:
	if not rows.has(key):
		rows[key] = empty_row()
	var row: Dictionary = rows[key]
	var tier: Dictionary = result["tier"]
	var turned := not bool(result.get("reached_work", true))
	row["n"] += 1
	row["turned_back"] += 1 if turned else 0
	for layer: Dictionary in result.get("layers", []):
		if str(layer["layer"]) == LayerFit.MAIN and not bool(layer["tier"]["completed"]):
			row["work_failed"] += 1
	row["lost_home"] += 1 if bool(result.get("loot_lost", false)) else 0
	row["easy"] += 1 if easy else 0
	row["easy_turned"] += 1 if easy and turned else 0
	row["completed"] += 1 if bool(tier["completed"]) else 0
	row["tiers"][str(tier["id"])] = int(row["tiers"].get(str(tier["id"]), 0)) + 1
	var hurt := false
	var badly := false
	for fate: Variant in (result["fates"] as Dictionary).values():
		hurt = hurt or fate == Outcome.FATE_HURT or fate == Outcome.FATE_BADLY_HURT
		badly = badly or fate == Outcome.FATE_BADLY_HURT
		row["deaths"] += 1 if fate == Outcome.FATE_DEAD else 0
	row["hurt"] += 1 if hurt else 0
	row["badly"] += 1 if badly else 0
	var badly_members := (result["fates"] as Dictionary).values().filter(
		func(fate: Variant) -> bool: return fate == Outcome.FATE_BADLY_HURT).size()
	row["badly_members"] += badly_members
	for layer: Dictionary in result.get("layers", []):
		if str(layer["layer"]) == LayerFit.MAIN and BAD_WORK.has(str(layer["tier"]["id"])):
			row["bad_work"] += 1
			row["bad_work_badly"] += badly_members
	var medicine: Dictionary = result.get("medicine", {})
	row["healing_used"] += (medicine.get("used", []) as Array).size()
	for entry: Dictionary in medicine.get("treated", []):
		row["field_treated"] += 1 if str(entry["item"]) == Medicine.FIELD else 0
	for layer: Dictionary in result.get("layers", []):
		for seen: Dictionary in layer.get("hazards", []):
			row["met"] += 1
			row["seen"] += 1 if bool(seen["discovered"]) else 0
	for layer: Dictionary in result.get("layers", []):
		if str(layer["layer"]) == LayerFit.RETURN and layer.has("encounter_chance"):
			row["walked"] += 1
			row["chance"] += int(layer["encounter_chance"])
			row["followed"] += 0 if (layer["encounter"] as Dictionary).is_empty() else 1
	match str(Hazards.what_happened(result.get("layers", [])).get("choice", "")):
		Hazards.PUSHED_ON:
			row["pushed"] += 1
		Hazards.TURNED_BACK:
			row["hazard_back"] += 1
			row["hazard_back_safe"] += 1 if not hurt and not (result["fates"] as Dictionary).values().has(Outcome.FATE_DEAD) else 0
		"split":
			row["split"] += 1
	if bool(result["returns"]):
		row["home"] += 1
		row["days"] += int(result["return_day"]) - 1


# --- The report ------------------------------------------------------------------------


## The report, in Markdown.
static func report(results: Dictionary) -> String:
	var options: Dictionary = results["options"]
	var rules: Array = roster_rules(options)
	var out: Array[String] = []
	out.append("# Balance report: %s" % ", ".join(options["rules"]))
	out.append("")
	out.append("Written by `tools/balance.gd` with `%s`." % command_line(options))
	out.append("")
	out.append("Roster: %d adventurers (the starting six and the twelve cast, from their sheets) at their true rank%s. " % [
		results["roster"], ", and each one rank below and above" if bool(options["ranks"]) else ""]
		+ "No relations; chemistry and talents from the sheets only. Quests: %d (the board's and the tutorial week's). " % results["quests"]
		+ "%d runs for each party, each with its own roll." % int(options["runs"]))
	out.append("")
	out.append("Parties, built by fixed rules for each quest. \"Nearest\" counts the parties that could not meet the rules exactly and are the closest the roster can make.")
	out.append("")
	out.append("| Kind | Rule | Parties | Nearest |")
	out.append("| --- | --- | --- | --- |")
	for kind: String in KINDS:
		var made: Dictionary = results["parties"][kind]
		out.append("| %s | %s | %d | %d |" % [kind, KIND_ABOUT[kind], int(made["made"]), int(made["made"]) - int(made["exact"])])
	out.append("")
	out.append("Hurt and Badly hurt are the share of dispatches where at least one member came home hurt (or badly hurt), and badly hurt. Deaths are per 100 dispatches. Days away count only parties that came home. Turned back on the road and loot lost on the way home happen only with the layers.")
	out.append("")
	var cohesion: Array = options["cohesion"]
	var kits: Array = options["kits"]
	if rules.size() > 1:
		out.append("## Against today")
		out.append("")
		out.append_array(_against(results, rules, kits[0], cohesion[0]))
		out.append("")
		out.append("## Where it went wrong")
		out.append("")
		out.append("Share of dispatches that never reached the work, reached it and failed, or lost their loot on the way home (worse than a Retreat there).")
		out.append("")
		out.append_array(_where(results, rules, kits[0], cohesion[0]))
		out.append("")
		for rule: Variant in rules:
			if str(rule) == "today":
				continue
			out.append("### Targets: %s" % rule)
			out.append("")
			out.append("The brief's targets (section 6.4, B31): a rule set passes when it meets every one.")
			out.append("")
			out.append("| Measure | Today | Now | Target | Met |")
			out.append("| --- | --- | --- | --- | --- |")
			for check: Dictionary in target_checks(results, str(rule), kits[0], cohesion[0]):
				var met: Variant = check["met"]
				out.append("| %s | %s | %s | %s | %s |" % [check["measure"], _figure(check["today"]), _figure(check["now"]),
					check["target"], "n/a" if met == null else ("yes" if bool(met) else "**no**")])
			out.append("")
	for rule: Variant in rules:
		if not (RULE_SETS[str(rule)] as Array).has("resolution.hazards"):
			continue
		out.append("## Hidden hazards: %s" % rule)
		out.append("")
		out.append("Hazards met is per dispatch; Seen is the share of them discovered. Pushed on, Turned back and Split are shares of dispatches: the party went on past a hazard it saw and could not cover, all turned back from one, or some went on while the rest held back. Safe is the share of those turned back with nobody hurt. Kit %s, chemistry %s." % [
			kits[0], _number(float(cohesion[0]))])
		out.append("")
		out.append_array(_hazards_table(results, str(rule), kits[0], cohesion[0]))
		out.append("")
	for rule: Variant in rules:
		if not (RULE_SETS[str(rule)] as Array).has("resolution.return"):
			continue
		out.append("## Trouble on the way home: %s" % rule)
		out.append("")
		out.append("Of the roads home walked: the share something followed home, and the mean chance it would (RET-2). Kit %s, chemistry %s." % [
			kits[0], _number(float(cohesion[0]))])
		out.append("")
		out.append_array(_trouble_kinds(results, str(rule), kits[0], cohesion[0]))
		out.append("")
		out.append("By the job's true rank, and whether the party carried what it went for or notable loot. From the job, the road and the loot share out what followed.")
		out.append("")
		out.append_array(_trouble_ranks(results, str(rule), kits[0], cohesion[0]))
		out.append("")
	for rule: Variant in rules:
		if not _any_check(results, str(rule)):
			continue
		out.append("## Field skills: %s" % rule)
		out.append("")
		out.append("The brief's checks (8.5): the same parties and the same rolls, played with one field skill at 0 for every member and then with the first members given it (the rest at 0), with kit %s and chemistry %s." % [
			kits[0], _number(float(cohesion[0]))])
		out.append("")
		out.append_array(_checks_table(results, str(rule)))
		out.append("")
	for rule: Variant in rules:
		if not (RULE_SETS[str(rule)] as Array).has("resolution.medicine") or not _any_check(results, str(rule)):
			continue
		out.append("## Medicine and the kit: %s" % rule)
		out.append("")
		out.append("The brief's done when (11.6): the medicine checks' parties, played with nobody's Medicine and no kit, and then with the first member at Medicine 2 and the first two carrying draughts. A bad job is one whose work ends worse than a Retreat; Badly hurt counts the members who come home badly hurt, per dispatch. Items used and Field treatment are per dispatch.")
		out.append("")
		out.append_array(_medicine_table(results, str(rule)))
		out.append("")
	if kits.size() > 1:
		out.append("## Kit")
		out.append("")
		out.append("What lent kit adds to a fair and a weak party (not gated).")
		out.append("")
		out.append_array(_compare(results, rules, "kit", kits, cohesion[0], kits[0]))
		out.append("")
	if cohesion.size() > 1:
		out.append("## Chemistry")
		out.append("")
		out.append("What chemistry added to every party does (not gated). The fit term is held at plus or minus `fit.cohesion_limit`.")
		out.append("")
		out.append_array(_compare(results, rules, "cohesion", cohesion, kits[0], cohesion[0]))
		out.append("")
	for rule: String in rules:
		for kit: Variant in kits:
			for value: Variant in cohesion:
				out.append("## %s, kit %s, chemistry %s" % [rule, kit, _number(float(value))])
				out.append("")
				out.append("### By party kind")
				out.append("")
				out.append_array(_table("Kind", results, "%s|%s|%s|" % [rule, kit, _number(float(value))], KINDS, "all"))
				out.append("")
				out.append("### By fit band, every kind")
				out.append("")
				out.append_array(_band_table(results, "%s|%s|%s|" % [rule, kit, _number(float(value))]))
				out.append("")
	if not (results.get("puzzle", {}) as Dictionary).is_empty():
		var today := "today|%s|%s|" % [kits[0], _number(float(cohesion[0]))]
		out.append_array(BalancePuzzle.report(results["puzzle"], _rate(results["rows"].get(today + "fair|all", {}), "completed"),
			_rate(results["rows"].get(today + "weak|all", {}), "deaths")))
		out.append("")
	return "\n".join(out)


## The options as a command line that makes the same report.
static func command_line(options: Dictionary) -> String:
	var parts: Array[String] = ["--rules " + ",".join(options["rules"]), "--runs %d" % int(options["runs"]),
		"--kit " + ",".join(options["kits"])]
	var values: Array[String] = []
	for value: Variant in options["cohesion"]:
		values.append(_number(float(value)))
	parts.append("--cohesion " + ",".join(values))
	parts.append("--seed %d" % int(options["seed"]))
	if bool(options["ranks"]):
		parts.append("--ranks")
	return "godot --headless -s tools/balance.gd --path . -- " + " ".join(parts)


const COLUMNS: Array[String] = ["Dispatches", "Completed", "Triumph", "Clean", "Costly", "Retreat", "Bad failure",
	"Disaster", "Wipe-out", "Hurt", "Badly hurt", "Deaths per 100", "Days away", "Turned back on the road",
	"Loot lost on the way home"]


static func _table(label: String, results: Dictionary, prefix: String, keys: Array, suffix: String) -> Array[String]:
	var out: Array[String] = []
	out.append("| %s | %s |" % [label, " | ".join(COLUMNS)])
	out.append("| --- |%s" % " --- |".repeat(COLUMNS.size()))
	for key: Variant in keys:
		var row: Dictionary = results["rows"].get(prefix + str(key) + "|" + suffix, {})
		if row.is_empty():
			continue
		out.append("| %s | %s |" % [key, " | ".join(cells(row))])
	return out


static func _band_table(results: Dictionary, prefix: String) -> Array[String]:
	var bands := {}
	for kind: String in KINDS:
		for key: String in results["rows"]:
			if key.begins_with(prefix + kind + "|") and not key.ends_with("|all"):
				var band := int(key.get_slice("|", 4))
				if not bands.has(band):
					bands[band] = empty_row()
				_add(bands[band], results["rows"][key])
	var order: Array = bands.keys()
	order.sort()
	var out: Array[String] = []
	out.append("| Fit | %s |" % " | ".join(COLUMNS))
	out.append("| --- |%s" % " --- |".repeat(COLUMNS.size()))
	for band: Variant in order:
		out.append("| %d to %d | %s |" % [int(band), int(band) + BAND_WIDTH - 1, " | ".join(cells(bands[band]))])
	return out


static func _add(into: Dictionary, row: Dictionary) -> void:
	for field: String in ["n", "completed", "hurt", "badly", "deaths", "days", "home", "turned_back", "work_failed",
			"lost_home", "easy", "easy_turned", "met", "seen", "pushed", "hazard_back", "hazard_back_safe", "split",
			"walked", "followed", "chance", "badly_members", "bad_work", "bad_work_badly", "healing_used", "field_treated"]:
		into[field] += int(row.get(field, 0))
	for tier: String in row["tiers"]:
		into["tiers"][tier] = int(into["tiers"].get(tier, 0)) + int(row["tiers"][tier])


## A row's figures, in COLUMNS' order.
static func cells(row: Dictionary) -> Array[String]:
	var n := maxi(1, int(row["n"]))
	var out: Array[String] = [str(int(row["n"])), _percent(int(row["completed"]), n)]
	for tier: String in TIER_LABELS:
		out.append(_percent(int(row["tiers"].get(tier, 0)), n))
	out.append(_percent(int(row["hurt"]), n))
	out.append(_percent(int(row["badly"]), n))
	out.append("%.1f" % (100.0 * float(row["deaths"]) / float(n)))
	out.append("%.1f" % (float(row["days"]) / float(row["home"])) if int(row["home"]) > 0 else "n/a")
	out.append(_percent(int(row.get("turned_back", 0)), n))
	out.append(_percent(int(row.get("lost_home", 0)), n))
	return out


static func _percent(count: int, n: int) -> String:
	return "%.1f%%" % (100.0 * float(count) / float(n))


static func _number(value: float) -> String:
	return str(int(value)) if is_equal_approx(value, roundf(value)) else "%.1f" % value


static func _any_check(results: Dictionary, rule: String) -> bool:
	for index: int in range(SKILL_CHECKS.size()):
		if results.get("checks", {}).has("%s|%d|parties" % [rule, index]):
			return true
	return false


## Each check's two settings, side by side. "Turned back" is on the road, for
## any reason; "From a hazard" is the whole party turning back from one it
## saw, in any layer, and "safe" the share of those with nobody hurt.
static func _checks_table(results: Dictionary, rule: String) -> Array[String]:
	var out: Array[String] = []
	out.append("| Check | Kind | Parties | Skill | Dispatches | Completed | Turned back | From a hazard | Safe | Followed home | Hurt | Deaths per 100 | Days away |")
	out.append("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
	for index: int in range(SKILL_CHECKS.size()):
		var check: Dictionary = SKILL_CHECKS[index]
		if results["checks"].has("%s|%d|skipped" % [rule, index]):
			continue
		var parties := int(results["checks"].get("%s|%d|parties" % [rule, index], 0))
		if parties == 0:
			out.append("| %s | %s | 0 | | | | | | | | | | |" % [check["label"], check["kind"]])
			continue
		for setting: String in ["none", "set"]:
			var row: Dictionary = results["checks"]["%s|%d|%s" % [rule, index, setting]]
			var n := maxi(1, int(row["n"]))
			out.append("| %s | %s | %s | %s | %d | %s | %s | %s | %s | %s | %s | %.1f | %s |" % [
				check["label"] if setting == "none" else "", check["kind"] if setting == "none" else "",
				str(parties) if setting == "none" else "", _check_words(check, setting), int(row["n"]),
				_percent(int(row["completed"]), n), _percent(int(row["turned_back"]), n),
				_percent(int(row.get("hazard_back", 0)), n),
				_percent(int(row.get("hazard_back_safe", 0)), maxi(1, int(row.get("hazard_back", 0)))),
				_percent(int(row.get("followed", 0)), maxi(1, int(row.get("walked", 0)))) if int(row.get("walked", 0)) > 0 else "n/a",
				_percent(int(row["hurt"]), n), 100.0 * float(row["deaths"]) / float(n),
				"%.1f" % (float(row["days"]) / float(row["home"])) if int(row["home"]) > 0 else "n/a"])
	return out


## The medicine checks (SKILL_CHECKS whose skill is Medicine), each setting
## side by side: bad jobs, and members badly hurt after them and overall.
static func _medicine_table(results: Dictionary, rule: String) -> Array[String]:
	var out: Array[String] = []
	out.append("| Check | Kind | Setting | Dispatches | Bad jobs | Badly hurt after a bad job | Badly hurt | Deaths per 100 | Items used | Field treatment |")
	out.append("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
	for index: int in range(SKILL_CHECKS.size()):
		var check: Dictionary = SKILL_CHECKS[index]
		if str(check["skill"]) != "medicine" or not results["checks"].has("%s|%d|none" % [rule, index]):
			continue
		for setting: String in ["none", "set"]:
			var row: Dictionary = results["checks"]["%s|%d|%s" % [rule, index, setting]]
			var n := maxi(1, int(row["n"]))
			var bad := int(row["bad_work"])
			out.append("| %s | %s | %s | %d | %s | %s | %.2f | %.1f | %.2f | %.2f |" % [
				check["label"] if setting == "none" else "", check["kind"] if setting == "none" else "",
				_check_words(check, setting), int(row["n"]), _percent(bad, n),
				"%.2f" % (float(row["bad_work_badly"]) / float(bad)) if bad > 0 else "n/a",
				float(row["badly_members"]) / float(n), 100.0 * float(row["deaths"]) / float(n),
				float(row["healing_used"]) / float(n), float(row["field_treated"]) / float(n)])
	return out


## Mean members badly hurt after a bad job for one medicine check's setting,
## or -1 with no bad job played.
static func badly_after_bad_work(results: Dictionary, rule: String, index: int, setting: String) -> float:
	var row: Dictionary = results.get("checks", {}).get("%s|%d|%s" % [rule, index, setting], {})
	if int(row.get("bad_work", 0)) == 0:
		return -1.0
	return float(row["bad_work_badly"]) / float(row["bad_work"])


## What a check's setting gives, in a few words: "0 for all", "3 and 1", or
## with more skills or a kit, each named.
static func _check_words(check: Dictionary, setting: String) -> String:
	var by_kit := str(check.get("vary", "")) == "kit"
	if setting == "none" and str(check.get("vary", "")) == "both":
		return "0 for all, no kit"
	if setting == "none" and not by_kit:
		return "0 for all"
	var given: Array = check["with"]
	var words := " and ".join(given.map(func(v: Variant) -> String: return str(v)))
	if str(check.get("vary", "")) == "both":
		return "%s %s, %s" % [str(check["skill"]), words, ", ".join(check["kit"]).replace("_", " ")]
	if check.has("also") or by_kit:
		var parts: Array[String] = ["%s %s" % [check["skill"], words]]
		for skill_name: String in check.get("also", {}):
			parts.append("%s %s" % [skill_name, " and ".join((check["also"][skill_name] as Array).map(
				func(v: Variant) -> String: return str(v)))])
		if by_kit:
			parts.append(", ".join(check["kit"]) if setting == "set" else "no kit")
		words = ", ".join(parts).replace("_", " ")
	return words


## How a rule set's hazards went, by party kind: how many each dispatch met,
## how many were seen, and what the party chose when it saw one it could not
## deal with.
static func _hazards_table(results: Dictionary, rule: String, kit: Variant, cohesion: Variant) -> Array[String]:
	var out: Array[String] = []
	out.append("| Kind | Dispatches | Hazards met per dispatch | Seen | Pushed on | Turned back | Safe | Split |")
	out.append("| --- | --- | --- | --- | --- | --- | --- | --- |")
	for kind: String in KINDS:
		var row: Dictionary = results["rows"].get("%s|%s|%s|%s|all" % [rule, kit, _number(float(cohesion)), kind], {})
		if row.is_empty():
			continue
		var n := maxi(1, int(row["n"]))
		out.append("| %s | %d | %.2f | %s | %s | %s | %s | %s |" % [kind, int(row["n"]), float(row["met"]) / float(n),
			_percent(int(row["seen"]), maxi(1, int(row["met"]))), _percent(int(row["pushed"]), n),
			_percent(int(row["hazard_back"]), n), _percent(int(row["hazard_back_safe"]), maxi(1, int(row["hazard_back"]))),
			_percent(int(row["split"]), n)])
	return out


## Return trouble by party kind: roads home walked, the share followed and
## the mean chance.
static func _trouble_kinds(results: Dictionary, rule: String, kit: Variant, cohesion: Variant) -> Array[String]:
	var out: Array[String] = []
	out.append("| Kind | Dispatches | Roads home walked | Followed home | Mean chance |")
	out.append("| --- | --- | --- | --- | --- |")
	for kind: String in KINDS:
		var row: Dictionary = results["rows"].get("%s|%s|%s|%s|all" % [rule, kit, _number(float(cohesion)), kind], {})
		if row.is_empty():
			continue
		var walked := maxi(1, int(row["walked"]))
		out.append("| %s | %d | %d | %s | %.1f |" % [kind, int(row["n"]), int(row["walked"]),
			_percent(int(row["followed"]), walked), float(row["chance"]) / float(walked)])
	return out


## Return trouble by the job's true rank and whether the party carried
## something, every kind together: the brief's check that loot from a C job
## draws more trouble than an F job's.
static func _trouble_ranks(results: Dictionary, rule: String, kit: Variant, cohesion: Variant) -> Array[String]:
	var out: Array[String] = []
	out.append("| True rank | Carrying | Roads home walked | Followed home | Mean chance | From the job | From the road | From the loot |")
	out.append("| --- | --- | --- | --- | --- | --- | --- | --- |")
	var trouble: Dictionary = results.get("trouble", {})
	var prefix := "%s|%s|%s|" % [rule, kit, _number(float(cohesion))]
	var ranks: Array[String] = []
	for key: String in trouble:
		if key.begins_with(prefix) and not ranks.has(key.get_slice("|", 3)):
			ranks.append(key.get_slice("|", 3))
	ranks.sort_custom(func(a: String, b: String) -> bool: return _rank_order(a) < _rank_order(b))
	for rank: String in ranks:
		for carrying: String in ["loot", "none"]:
			var row: Dictionary = trouble.get(prefix + rank + "|" + carrying, {})
			if row.is_empty():
				continue
			var walked := maxi(1, int(row["walked"]))
			var followed := maxi(1, int(row["followed"]))
			out.append("| %s | %s | %d | %s | %.1f | %s | %s | %s |" % [rank, "yes" if carrying == "loot" else "no",
				int(row["walked"]), _percent(int(row["followed"]), walked), float(row["chance"]) / float(walked),
				_percent(int(row[ReturnTrouble.FROM_QUEST]), followed), _percent(int(row[ReturnTrouble.FROM_ROAD]), followed),
				_percent(int(row[ReturnTrouble.FROM_LOOT]), followed)])
	return out


## A rank letter's place, F lowest.
static func _rank_order(letter: String) -> int:
	return "FEDCBAS".find(letter)


## For one rank letter and carrying ("loot", "none" or "any" for both),
## every kind together: the share of the roads home walked that something
## followed (field "followed"), or their mean chance ("chance"); null with
## none walked.
static func trouble_rate(results: Dictionary, rule: String, kit: Variant, cohesion: Variant, rank: String,
		carrying: String, field: String = "followed") -> Variant:
	var walked := 0
	var count := 0
	for each: String in (["loot", "none"] if carrying == "any" else [carrying]):
		var row: Dictionary = (results.get("trouble", {}) as Dictionary).get(
			"%s|%s|%s|%s|%s" % [rule, kit, _number(float(cohesion)), rank, each], {})
		walked += int(row.get("walked", 0))
		count += int(row.get(field, 0))
	if walked == 0:
		return null
	return (100.0 if field == "followed" else 1.0) * float(count) / float(walked)


## Completed, deaths, hurt and days by kind for each rule set, against today.
static func _against(results: Dictionary, rules: Array, kit: Variant, cohesion: Variant) -> Array[String]:
	var out: Array[String] = []
	out.append("| Rule set | Kind | Completed | Deaths per 100 | Hurt | Badly hurt | Days away |")
	out.append("| --- | --- | --- | --- | --- | --- | --- |")
	for rule: Variant in rules:
		if str(rule) == "today":
			continue
		for kind: String in KINDS:
			var now: Dictionary = results["rows"].get("%s|%s|%s|%s|all" % [rule, kit, _number(float(cohesion)), kind], {})
			var then: Dictionary = results["rows"].get("today|%s|%s|%s|all" % [kit, _number(float(cohesion)), kind], {})
			if now.is_empty() or then.is_empty():
				continue
			out.append("| %s | %s | %s |" % [rule, kind, " | ".join(_changes(now, then))])
	return out


## Where each kind's trips went wrong, for each rule set with the layers.
static func _where(results: Dictionary, rules: Array, kit: Variant, cohesion: Variant) -> Array[String]:
	var out: Array[String] = []
	out.append("| Rule set | Kind | Turned back on the road | Failed at the work | Loot lost on the way home |")
	out.append("| --- | --- | --- | --- | --- |")
	for rule: Variant in rules:
		if str(rule) == "today":
			continue
		for kind: String in KINDS:
			var row: Dictionary = results["rows"].get("%s|%s|%s|%s|all" % [rule, kit, _number(float(cohesion)), kind], {})
			if row.is_empty():
				continue
			var n := maxi(1, int(row["n"]))
			out.append("| %s | %s | %s | %s | %s |" % [rule, kind, _percent(int(row["turned_back"]), n),
				_percent(int(row["work_failed"]), n), _percent(int(row["lost_home"]), n)])
	return out


## Fair and weak parties' completion and deaths for each value of one
## option, against the first value.
static func _compare(results: Dictionary, rules: Array, axis: String, values: Array, other: Variant,
		first: Variant) -> Array[String]:
	var out: Array[String] = []
	out.append("| Rule set | %s | Kind | Completed | Deaths per 100 | Hurt | Badly hurt | Days away |" % axis.capitalize())
	out.append("| --- | --- | --- | --- | --- | --- | --- | --- |")
	for rule: Variant in rules:
		for value: Variant in values:
			for kind: String in ["fair", "weak"]:
				var key := _key(rule, axis, value, other, kind)
				var base := _key(rule, axis, first, other, kind)
				var now: Dictionary = results["rows"].get(key, {})
				var then: Dictionary = results["rows"].get(base, {})
				if now.is_empty() or then.is_empty():
					continue
				var shown: Variant = _number(float(value)) if axis == "cohesion" else value
				out.append("| %s | %s | %s | %s |" % [rule, shown, kind, " | ".join(_changes(now, then))])
	return out


## The brief's targets (section 6.4, B31) for one rule set against today:
## [{"measure", "today", "now", "target", "met"}]. A figure is null, and met
## is null, where the rule set has none yet (turned back needs the layers).
static func target_checks(results: Dictionary, rule: String, kit: Variant, cohesion: Variant) -> Array[Dictionary]:
	var c := _number(float(cohesion))
	var now := func(kind: String, field: String) -> Variant:
		return _rate(results["rows"].get("%s|%s|%s|%s|all" % [rule, kit, c, kind], {}), field)
	var then := func(kind: String, field: String) -> Variant:
		return _rate(results["rows"].get("today|%s|%s|%s|all" % [kit, c, kind], {}), field)
	var out: Array[Dictionary] = []
	var checks := [
		["Fair party, completed", "fair", "completed", "within 5 points of today"],
		["Fair party, deaths per 100 dispatches", "fair", "deaths", "no more than today plus 0.5"],
		["Strong party, completed", "strong", "completed", "at least today's"],
		["Weak party, deaths per 100 dispatches", "weak", "deaths", "no more than 1.5 times today"],
	]
	for i: int in range(checks.size()):
		var check: Array = checks[i]
		var a: Variant = now.call(check[1], check[2])
		var b: Variant = then.call(check[1], check[2])
		var met: Variant = null
		if a != null and b != null:
			match i:
				0: met = absf(float(a) - float(b)) <= 5.0 + 1e-9
				1: met = float(a) <= float(b) + 0.5 + 1e-9
				2: met = float(a) >= float(b) - 1e-9
				3: met = float(a) <= 1.5 * float(b) + 1e-9
		out.append({"measure": check[0], "today": b, "now": a, "target": check[3], "met": met})
	var fair: Dictionary = results["rows"].get("%s|%s|%s|fair|all" % [rule, kit, c], {})
	var turned: Variant = null
	if int(fair.get("easy", 0)) > 0:
		turned = 100.0 * float(fair["easy_turned"]) / float(fair["easy"])
	out.append({"measure": "Fair party on a 1 or 2 day road at or below its rank, turned back on the road",
		"today": null, "now": turned, "target": "8% or less", "met": null if turned == null else float(turned) <= 8.0 + 1e-9})
	return out


## A row's completed rate or deaths per 100, as a number out of 100, or null
## with no row.
static func _rate(row: Dictionary, field: String) -> Variant:
	if row.is_empty():
		return null
	return 100.0 * float(row[field]) / float(maxi(1, int(row["n"])))


static func _figure(value: Variant) -> String:
	return "n/a" if value == null else "%.1f" % float(value)


static func _key(rule: Variant, axis: String, value: Variant, other: Variant, kind: String) -> String:
	if axis == "kit":
		return "%s|%s|%s|%s|all" % [rule, value, _number(float(other)), kind]
	return "%s|%s|%s|%s|all" % [rule, other, _number(float(value)), kind]


static func _changes(now: Dictionary, then: Dictionary) -> Array[String]:
	var figures := func(row: Dictionary) -> Array:
		var n := float(maxi(1, int(row["n"])))
		return [100.0 * float(row["completed"]) / n, 100.0 * float(row["deaths"]) / n,
			100.0 * float(row["hurt"]) / n, 100.0 * float(row["badly"]) / n,
			float(row["days"]) / float(maxi(1, int(row["home"])))]
	var a: Array = figures.call(now)
	var b: Array = figures.call(then)
	var out: Array[String] = []
	for i: int in range(a.size()):
		var unit := "%" if i in [0, 2, 3] else ""
		var change := float(a[i]) - float(b[i])
		out.append("%.1f%s (%s%.1f)" % [float(a[i]), unit, "+" if change >= 0.0 else "", change])
	return out


## The same figures as CSV, one row per rule set, kit, chemistry, kind and band.
static func csv(results: Dictionary) -> String:
	var header: Array[String] = ["rules", "kit", "cohesion", "kind", "band", "dispatches", "completed"]
	for tier: String in TIER_LABELS:
		header.append(tier)
	header.append_array(["hurt", "badly_hurt", "deaths_per_100", "days_away", "turned_back", "work_failed", "loot_lost_home",
		"easy_road_dispatches", "easy_road_turned_back", "roads_home_walked", "followed_home"])
	var out: Array[String] = [",".join(header)]
	var keys: Array = results["rows"].keys()
	keys.sort()
	for key: String in keys:
		var row: Dictionary = results["rows"][key]
		var n := float(maxi(1, int(row["n"])))
		var fields: Array[String] = []
		fields.assign(key.split("|"))
		fields.append(str(int(row["n"])))
		fields.append("%.4f" % (float(row["completed"]) / n))
		for tier: String in TIER_LABELS:
			fields.append("%.4f" % (float(row["tiers"].get(tier, 0)) / n))
		fields.append("%.4f" % (float(row["hurt"]) / n))
		fields.append("%.4f" % (float(row["badly"]) / n))
		fields.append("%.2f" % (100.0 * float(row["deaths"]) / n))
		fields.append("%.2f" % (float(row["days"]) / float(row["home"])) if int(row["home"]) > 0 else "")
		fields.append("%.4f" % (float(row["turned_back"]) / n))
		fields.append("%.4f" % (float(row["work_failed"]) / n))
		fields.append("%.4f" % (float(row["lost_home"]) / n))
		fields.append(str(int(row["easy"])))
		fields.append(str(int(row["easy_turned"])))
		fields.append(str(int(row["walked"])))
		fields.append(str(int(row["followed"])))
		out.append(",".join(fields))
	return "\n".join(out) + "\n"
