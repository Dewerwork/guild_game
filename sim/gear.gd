class_name Gear
extends RefCounted
## What carried things do in each layer of a trip, with layers on (quest
## resolution 5.8): wherever a layer asks whether the party is ready for a
## tag, an item that helps that tag answers too. Every matching item adds its
## bonus, with no cap; gear works in every layer it matches and a consumable in
## the first only. Shields and armour soak for whoever wears them, once a
## trip. With layers off, Loot.kit_bonus and Loot.soak keep today's rules.

## An item that soaks only for whoever carries it, such as a shield.
const SOAK_FOR_WEARER := "wearer"
## Armour whose soak only turns badly hurt into hurt.
const SOAK_ONLY_BADLY_HURT := "badly_hurt"


## Who carries which lent item: member id -> item id. Taken from the context's
## "carried" when the desk kept the pairing (B46); otherwise the kit is handed
## out in member order, one each, as the balance tool does.
static func pairing(member_ids: Array[String], kit: Array, carried: Dictionary) -> Dictionary:
	if not carried.is_empty():
		return carried.duplicate()
	var out := {}
	for i: int in range(mini(member_ids.size(), kit.size())):
		out[member_ids[i]] = str(kit[i])
	return out


## What the carried items add to one layer's fit: every item whose helps meet
## the layer's tags or hazards adds its bonus. Nobody's item counts once they
## are dead; a badly hurt member's still does, as someone picks it up (B48).
## A consumable is spent where it first helps. spent (member id -> true) is
## read and written. Returns {"bonus": int, "used": [{"item", "tag", "did",
## "spent"}]}.
static func layer_bonus(carried: Dictionary, fates: Dictionary, tags: Array, hazards: Array, spent: Dictionary,
		data: GameData) -> Dictionary:
	var bonus := 0
	var used: Array[Dictionary] = []
	for member_id: Variant in carried:
		if str(fates.get(member_id, Outcome.FATE_NONE)) == Outcome.FATE_DEAD or spent.has(member_id):
			continue
		var item_id := str(carried[member_id])
		var item := data.item_def(item_id)
		var tag := _first_match(item, tags + hazards)
		if tag.is_empty():
			continue
		bonus += int(item.get("bonus", 0))
		var is_spent := str(item.get("kind", "")) == "consumable"
		if is_spent:
			spent[member_id] = true
		used.append({"item": item_id, "tag": tag, "did": "bonus", "spent": is_spent})
	return {"bonus": bonus, "used": used}


## Each member's own soak for the trip: {member id: {"any": n, "badly_hurt": n}},
## from the armour and shields on their sheet and a shield lent from the
## armoury, at most armour.max_soak_per_member each. "badly_hurt" points only
## turn badly hurt into hurt (basic armour).
static func wearer_soak(members: Array[Adventurer], carried: Dictionary, data: GameData) -> Dictionary:
	var cap := data.tuning.get_int("armour.max_soak_per_member")
	var out := {}
	for adventurer: Adventurer in members:
		var own := adventurer.kit_soak()
		var any := int(own["any"])
		var item := data.item_def(str(carried.get(adventurer.id, "")))
		if str(item.get("soak_for", "")) == SOAK_FOR_WEARER:
			any += int(item.get("soak", 0))
		any = mini(any, cap)
		out[adventurer.id] = {"any": any, "badly_hurt": mini(int(own["badly_hurt"]), cap - any)}
	return out


## Takes steps off one layer's new harm with each member's own soak, never a
## death. Points spent are gone for the trip. Changes fates and soak in place.
## Returns [{"id", "item": "armour", "from", "to"}] for each step taken.
static func soak_harm(fates: Dictionary, soak: Dictionary) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	for member_id: Variant in fates:
		var left: Dictionary = soak.get(member_id, {})
		if left.is_empty():
			continue
		var fate := str(fates[member_id])
		if fate == Outcome.FATE_BADLY_HURT:
			var bucket := "badly_hurt" if int(left["badly_hurt"]) > 0 else "any"
			if int(left[bucket]) > 0:
				left[bucket] = int(left[bucket]) - 1
				fates[member_id] = Outcome.FATE_HURT
				steps.append({"id": str(member_id), "from": fate, "to": Outcome.FATE_HURT})
				fate = Outcome.FATE_HURT
		if fate == Outcome.FATE_HURT and int(left["any"]) > 0:
			left["any"] = int(left["any"]) - 1
			fates[member_id] = Outcome.FATE_NONE
			steps.append({"id": str(member_id), "from": fate, "to": Outcome.FATE_NONE})
	return steps


## The soak the carried kit gives the party as a whole (Loot.soak: the
## surgeon's kit, the healing draught), from items whose carrier is alive.
static func party_soak(carried: Dictionary, fates: Dictionary, data: GameData) -> int:
	var kit: Array = []
	for member_id: Variant in carried:
		if str(fates.get(member_id, Outcome.FATE_NONE)) != Outcome.FATE_DEAD:
			kit.append(carried[member_id])
	return Loot.soak(kit, data)


## A soak entry's problems: soak a whole number of 0 or more, and soak_for and
## soak_only, if given, a value this file knows.
static func validate_soak(label: String, entry: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	if entry.has("soak"):
		var value: Variant = entry["soak"]
		if not (value is int or value is float) or float(value) < 0.0 or float(value) != floorf(float(value)):
			problems.append("%s has soak %s; it must be a whole number of 0 or more." % [label, value])
	if entry.has("soak_for") and str(entry["soak_for"]) != SOAK_FOR_WEARER:
		problems.append("%s has soak_for %s; the only one is %s." % [label, entry["soak_for"], SOAK_FOR_WEARER])
	if entry.has("soak_only") and str(entry["soak_only"]) != SOAK_ONLY_BADLY_HURT:
		problems.append("%s has soak_only %s; the only one is %s." % [label, entry["soak_only"], SOAK_ONLY_BADLY_HURT])
	return problems


static func _first_match(item: Dictionary, demands: Array) -> String:
	for tag: Variant in item.get("helps", []):
		if demands.has(tag):
			return str(tag)
	return ""
