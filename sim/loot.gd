class_name Loot
extends RefCounted
## What a returning party brings back, and what the kit it carried did for it.
##
## Loot comes from the quest's real demands: its visible tags and its hidden
## hazards. Each tier has a loot count, and harder quests add one more piece
## for every few ranks. A party that comes back with nobody alive brings nothing.
## Loot draws from its own generator, seeded from the party, so it never moves
## the rolls that decide outcomes.


## extra_chance: the percent chance of one more piece when the tier completed
## the job (Deception, quest resolution SKL-6), drawn after the rest from the
## same generator, so the rest never change. A tier's "loot_factor" (an
## Unlucky item in the kit, K2) cuts the count, rounded down; a piece with a
## "rank" (an enchanted find) comes only from a job of that rank or above.
static func roll(quest: Quest, tier: Dictionary, survivors: int, data: GameData, seed_text: String,
		extra_chance: int = 0) -> Array[String]:
	var out: Array[String] = []
	if survivors <= 0:
		return out
	var count := int(tier.get("loot", 0))
	if count > 0:
		count += int((quest.true_rank - 1) / maxf(1.0, data.tuning.get_float("loot.extra_per_ranks")))
		count = floori(float(count) * float(tier.get("loot_factor", 1.0)))
	var pool: Array[String] = []
	for tag: String in quest.visible_tags + quest.hidden_hazards:
		for item_id: String in data.loot_tables.get(tag, []):
			var item := data.item_def(item_id)
			if found_now(item, data.tuning) and (not item.has("rank") or data.rank_value(str(item["rank"])) <= quest.true_rank):
				pool.append(item_id)
	if pool.is_empty():
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_text.hash()
	for i: int in range(count):
		out.append(pool[rng.randi_range(0, pool.size() - 1)])
	if extra_chance > 0 and bool(tier.get("completed", false)) and rng.randi_range(1, 100) <= extra_chance:
		out.append(pool[rng.randi_range(0, pool.size() - 1)])
	out.sort()
	return out


## True unless the piece is loot only with a resolution switch that is off
## ("needs": the monster parts the remedies are made from, Q6b).
static func found_now(item: Dictionary, tuning: Tuning) -> bool:
	return not item.has("needs") or bool(tuning.value(str(item["needs"])))


## The state of each piece a party brought back, in the order of roll()'s
## list: "worn", "sound" or "fine". Drawn from a generator of its own, so the
## pieces themselves never change. better: each a step better (Deception at
## its best on a triumph, SKL-6), worn to sound and sound to fine.
static func roll_wear(count: int, tuning: Tuning, seed_text: String, better: bool = false) -> Array[String]:
	var out: Array[String] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_text.hash()
	var worn := tuning.get_int("loot.worn_percent")
	var fine := tuning.get_int("loot.fine_percent")
	for i: int in range(count):
		var draw := rng.randi_range(1, 100)
		if draw <= worn:
			out.append("sound" if better else "worn")
		elif draw <= worn + fine:
			out.append("fine")
		else:
			out.append("fine" if better else "sound")
	return out


## Which of the quest's real demands a piece of loot came from: the first tag,
## visible or hidden, whose loot table lists it, or "".
static func source_tag(item_id: String, quest: Quest, data: GameData) -> String:
	for tag: String in quest.visible_tags + quest.hidden_hazards:
		if (data.loot_tables.get(tag, []) as Array).has(item_id):
			return tag
	return ""


## The fit points a party's kit earns on a quest: each item that helps with one
## of the quest's real demands adds its bonus, up to the tuning's cap.
static func kit_bonus(kit: Array, demands: Array, data: GameData) -> int:
	var total := 0
	for item_id: Variant in kit:
		if helps_with(str(item_id), demands, data):
			total += int(data.item_def(str(item_id)).get("bonus", 0))
	return mini(total, data.tuning.get_int("fit.max_armoury_bonus"))


static func helps_with(item_id: String, demands: Array, data: GameData) -> bool:
	for tag: Variant in data.item_def(item_id).get("helps", []):
		if demands.has(tag):
			return true
	return false


## The soak the party's kit gives the party as a whole: the surgeon's kit and
## the like. A shield soaks only for whoever carries it ("soak_for":
## "wearer"), which Gear works out with layers on; with one roll for the
## whole trip it soaks nothing, as before it had soak.
static func soak(kit: Array, data: GameData) -> int:
	var total := 0
	for item_id: Variant in kit:
		var item := data.item_def(str(item_id))
		if str(item.get("soak_for", "")) != Gear.SOAK_FOR_WEARER:
			total += int(item.get("soak", 0))
	return total


## Softens the harm a tier did: each point of soak lifts the worst-hurt living
## member one step (badly hurt to hurt, hurt to unhurt). It never undoes a death.
## Returns how many steps it took off.
static func apply_soak(fates: Dictionary, member_ids: Array[String], points: int) -> int:
	var used := 0
	for i: int in range(points):
		var worst := ""
		for member_id: String in member_ids:
			var fate: String = fates[member_id]
			if fate == Outcome.FATE_BADLY_HURT:
				worst = member_id
				break
			if fate == Outcome.FATE_HURT and worst.is_empty():
				worst = member_id
		if worst.is_empty():
			break
		fates[worst] = Outcome.FATE_HURT if fates[worst] == Outcome.FATE_BADLY_HURT else Outcome.FATE_NONE
		used += 1
	return used
