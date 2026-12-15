class_name Growth
extends RefCounted
## How adventurers grow. Each debrief gives every survivor experience: more
## for a completed job, more for a job above their rank, faster or slower by
## their growth speed, and faster with Quick study or a Mentor in the party.
## Enough experience lifts their true rank by one, up to their potential.
##
## A rank-up raises each attribute by 1 with the chance its sheet gives, from
## a generator of its own, and applies the milestone for the new rank. Nothing
## here writes to the shared sheet: changes go on the Adventurer.
##
## Misfiled (quest resolution Q8, MIS-1): with resolution.misfiled, someone
## filed in a class that does not suit them grows at half: they rise only
## half the ranks from where they started to their potential, rounded down;
## their growth speed is a step slower (fast to steady, steady to slow, slow
## to half of slow); and their attributes grow at half their chance, at a
## rank-up and in training. It is read from is_misfiled() each time, so
## refiling them, or retraining them into the class on file, gives it all
## back at once (MIS-2). The fit penalty goes with it (FIT-5, Fit).

const SPEEDS: Array[String] = ["slow", "steady", "fast"]
## What a milestone may change. "when_filed" holds more of the same, applied
## only if they are filed in the class it names.
const MILESTONE_KEYS: Array[String] = ["skills", "talents", "temperament", "voice", "dreads_remove", "when_filed"]


## True when misfiling costs growth rather than fit: Q8's switch.
static func misfiling_slows(tuning: Tuning) -> bool:
	return bool(tuning.value("resolution.misfiled"))


## True while their growth is halved: misfiled, with the switch on (MIS-1).
static func held_back(adventurer: Adventurer, tuning: Tuning) -> bool:
	return misfiling_slows(tuning) and adventurer.is_misfiled()


## The highest true rank they can rise to now: their potential, or, held
## back, half the ranks from the rank they started at to their potential,
## rounded down (Bram, starting at E with potential C, stops at D).
static func ceiling(adventurer: Adventurer, data: GameData) -> int:
	if not held_back(adventurer, data.tuning):
		return adventurer.potential
	var start := starting_rank(adventurer, data)
	return start + floori(float(maxi(0, adventurer.potential - start)) / 2.0)


## The true rank on their sheet when they came: where their growth is
## counted from. Their rank now if the sheet does not say.
static func starting_rank(adventurer: Adventurer, data: GameData) -> int:
	var letter := str(adventurer.sheet.get("true_rank", ""))
	return data.rank_value(letter) if data.ranks.has(letter) else adventurer.true_rank


## Their growth speed's factor: growth.speed's for their speed, a step
## slower while held back, and half of slow below slow.
static func speed_factor(adventurer: Adventurer, tuning: Tuning) -> float:
	var speed := adventurer.growth_speed if SPEEDS.has(adventurer.growth_speed) else "steady"
	if not held_back(adventurer, tuning):
		return tuning.get_float("growth.speed." + speed)
	var index := SPEEDS.find(speed)
	if index > 0:
		return tuning.get_float("growth.speed." + SPEEDS[index - 1])
	return tuning.get_float("growth.speed." + speed) / 2.0


## The chance in 100 that an attribute grows, at a rank-up or (times the
## training factor) in a week's training: its sheet's growth, halved while
## held back.
static func attribute_chance(adventurer: Adventurer, attribute: String, tuning: Tuning) -> float:
	var defs: Variant = adventurer.sheet.get("attributes", {})
	var chance := 0.0
	if defs is Dictionary and (defs as Dictionary).get(attribute) is Dictionary:
		chance = float(int(defs[attribute].get("growth", 0)))
	return chance / 2.0 if held_back(adventurer, tuning) else chance


## Experience for one survivor of a debriefed quest, before talents.
static func base_xp(adventurer: Adventurer, quest_true_rank: int, completed: bool, tuning: Tuning) -> float:
	var amount := tuning.get_float("growth.xp_completed" if completed else "growth.xp_failed")
	var factor := clampf(1.0 + tuning.get_float("growth.per_rank_above") * float(quest_true_rank - adventurer.true_rank),
		tuning.get_float("growth.least_factor"), tuning.get_float("growth.most_factor"))
	return amount * factor * speed_factor(adventurer, tuning)


## Their own extra percent (Quick study), and what they give their partners (Mentor).
static func talent_percents(adventurer: Adventurer, data: GameData) -> Dictionary:
	var own := 0
	var partners := 0
	for effects: Dictionary in Talents.effects_of(adventurer, data):
		var growth: Variant = effects.get("growth", {})
		if growth is Dictionary:
			own += int((growth as Dictionary).get("xp_percent", 0))
			partners += int((growth as Dictionary).get("partner_xp_percent", 0))
	return {"own": own, "partners": partners}


## Experience needed to go from this rank to the next.
static func xp_to_next(rank: int, tuning: Tuning) -> int:
	var steps := tuning.get_list("growth.xp_to_next")
	if rank < 1 or rank > steps.size():
		return 0
	return int(steps[rank - 1])


## Adds experience and makes any rank-ups it pays for, up to their ceiling.
## Returns the ranks gained. Held back at their ceiling, they gain nothing,
## and keep what they had for when they are refiled.
static func gain(adventurer: Adventurer, amount: int, sim_seed: int, data: GameData) -> int:
	var top := ceiling(adventurer, data)
	if adventurer.true_rank >= top:
		return 0
	adventurer.xp += amount
	var gained := 0
	while adventurer.true_rank < top:
		var needed := xp_to_next(adventurer.true_rank, data.tuning)
		if needed <= 0 or adventurer.xp < needed:
			break
		adventurer.xp -= needed
		rank_up(adventurer, sim_seed, data)
		gained += 1
	if adventurer.true_rank >= adventurer.potential:
		adventurer.xp = 0
	return gained


## One rank higher: attributes may grow, and the new rank's milestone applies.
static func rank_up(adventurer: Adventurer, sim_seed: int, data: GameData) -> void:
	adventurer.true_rank += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d|grow:%s:%d" % [sim_seed, adventurer.id, adventurer.true_rank]).hash()
	var names := adventurer.attributes.keys()
	names.sort()
	for attribute: Variant in names:
		var chance := attribute_chance(adventurer, str(attribute), data.tuning)
		if float(rng.randi_range(1, 100)) <= chance:
			adventurer.attributes[attribute] = int(adventurer.attributes[attribute]) + 1
	var milestones: Variant = adventurer.sheet.get("milestone_effects", {})
	var letter := data.rank_letter(adventurer.true_rank)
	var milestone: Dictionary = {}
	if milestones is Dictionary and (milestones as Dictionary).get(letter) is Dictionary:
		milestone = milestones[letter]
		apply_milestone(adventurer, milestone)
	if Puzzle.on(data.tuning):
		Skills.rank_up(adventurer, milestone, data)


## Applies one milestone's effects to the adventurer's own copies.
static func apply_milestone(adventurer: Adventurer, effects: Dictionary) -> void:
	var skills: Variant = effects.get("skills", {})
	if skills is Dictionary:
		for tag: Variant in skills:
			adventurer.skills[str(tag)] = maxi(adventurer.skill(str(tag)), int(skills[tag]))
	for talent_id: Variant in effects.get("talents", []):
		if not adventurer.talent_ids().has(str(talent_id)):
			adventurer.extra_talents.append(str(talent_id))
	var temperament: Variant = effects.get("temperament", {})
	if temperament is Dictionary:
		for trait_name: Variant in temperament:
			adventurer.temperament_overrides[str(trait_name)] = int(temperament[trait_name])
	var voice: Variant = effects.get("voice", {})
	if voice is Dictionary:
		for key: Variant in voice:
			adventurer.voice_overrides[str(key)] = (voice[key] as Array).duplicate()
	for tag: Variant in effects.get("dreads_remove", []):
		adventurer.dreads.erase(str(tag))
	var filed: Variant = effects.get("when_filed", {})
	if filed is Dictionary and str((filed as Dictionary).get("class", "")) == adventurer.adventurer_class:
		var rest := (filed as Dictionary).duplicate()
		rest.erase("class")
		apply_milestone(adventurer, rest)


## Checks one sheet's milestone_effects. Returns the problems found.
static func validate(label: String, def: Dictionary, data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var milestones: Variant = def.get("milestone_effects", {})
	if not milestones is Dictionary:
		problems.append("Cast member %s: milestone_effects must be an object of rank -> effects." % label)
		return problems
	var lowest := data.rank_value(str(def.get("true_rank", "F")))
	var highest := data.rank_value(str(def.get("potential", def.get("true_rank", "F"))))
	for letter: Variant in milestones:
		if not data.ranks.has(str(letter)):
			problems.append("Cast member %s has a milestone for unknown rank %s." % [label, letter])
			continue
		var rank := data.rank_value(str(letter))
		if rank <= lowest or rank > highest:
			problems.append("Cast member %s has a milestone at %s, outside the ranks they can rise to." % [label, letter])
		problems.append_array(_validate_effects(label, str(letter), milestones[letter], data, true))
	return problems


static func _validate_effects(label: String, letter: String, effects: Variant, data: GameData, top: bool) -> Array[String]:
	var problems: Array[String] = []
	if not effects is Dictionary:
		problems.append("Cast member %s's %s milestone must be an object." % [label, letter])
		return problems
	for key: Variant in effects:
		if str(key) == "class" and not top:
			if not data.classes.has(str(effects[key])):
				problems.append("Cast member %s's %s milestone names unknown class %s." % [label, letter, effects[key]])
			continue
		if not MILESTONE_KEYS.has(str(key)) or (str(key) == "when_filed" and not top):
			problems.append("Cast member %s's %s milestone has unknown effect %s." % [label, letter, key])
	for tag: Variant in (effects as Dictionary).get("skills", {}):
		if not data.tags.has(str(tag)):
			problems.append("Cast member %s's %s milestone rates unknown tag %s." % [label, letter, tag])
	for tag: Variant in (effects as Dictionary).get("dreads_remove", []):
		if not data.tags.has(str(tag)):
			problems.append("Cast member %s's %s milestone removes unknown dread %s." % [label, letter, tag])
	for talent_id: Variant in (effects as Dictionary).get("talents", []):
		if not data.talents.has(str(talent_id)):
			problems.append("Cast member %s's %s milestone gives unknown talent %s." % [label, letter, talent_id])
	var filed: Variant = (effects as Dictionary).get("when_filed")
	if filed != null:
		problems.append_array(_validate_effects(label, letter, filed, data, false))
	return problems
