class_name Remedies
extends RefCounted
## Monster remedies (quest resolution Q6b, MED-8): healing items a
## tradesperson makes from a monster part, offered only once the guild holds
## the part. Each is data/remedies/<id>.json: {"id", "name", "picture",
## "category", "part" (a loot item id), "maker" (a trader id), "cost",
## "effect" and "with_medicine" (Medicine's effects; Medicine.REGROW grows
## back one of the loss conditions in "restores"), "side_effect":
## {"condition" or "mark": a condition id (a mark is a lasting one),
## "percent"}, "description", "used_line"}. GameData makes each an item of
## Medicine's kind, so the armoury lends it as any healing item, and a party
## reaches for it only when nothing ordinary would help (Medicine).

## What a remedy file may hold.
const FIELDS: Array[String] = ["id", "draft", "name", "picture", "category", "part", "maker", "cost", "effect",
	"with_medicine", "restores", "side_effect", "description", "used_line"]


## The item a remedy is, for items.json's list: a healing item worth its
## cost, marked "remedy", carrying its side effect and the losses it grows
## back ("grows_back": a limb's "restores" is another thing).
static func item_of(remedy: Dictionary) -> Dictionary:
	return {
		"id": str(remedy.get("id", "")),
		"picture": remedy.get("picture", []),
		"name": str(remedy.get("name", "")),
		"kind": Medicine.KIND,
		"category": str(remedy.get("category", "")),
		"value": int(remedy.get("cost", 0)),
		"helps": [],
		"bonus": 0,
		"soak": 0,
		"heals": str(remedy.get("effect", "")),
		"heals_with_medicine": str(remedy.get("with_medicine", "")),
		"grows_back": remedy.get("restores", []),
		"side_effect": remedy.get("side_effect", {}),
		"remedy": true,
		"description": str(remedy.get("description", "")),
		"used_line": str(remedy.get("used_line", "")),
	}


## The condition a remedy's side effect gives, or "" for none.
static func side_condition(item: Dictionary) -> String:
	var side: Dictionary = item.get("side_effect", {})
	return str(side.get("condition", side.get("mark", "")))


## Whether a side effect strikes, on the generator given.
static func strikes(item: Dictionary, rng: RandomNumberGenerator) -> bool:
	if side_condition(item).is_empty():
		return false
	return rng.randi_range(1, 100) <= int((item["side_effect"] as Dictionary).get("percent", 0))


## MED-8: a tradesperson visiting with medicine on offers to make each of
## their remedies whose part the guild holds, one of each, beside their goods.
static func offer(sim: Simulation, trader: Market.Trader) -> void:
	if not Medicine.on(sim.tuning):
		return
	for remedy: Dictionary in sim.data.remedies:
		var part := str(remedy["part"])
		if str(remedy["maker"]) != trader.id or not holds(sim, part):
			continue
		trader.stock.append({"uid": sim._new_uid(), "item": str(remedy["id"])})
		sim._log("%s saw the guild's %s and offered to make %s from it." % [trader.name,
			str(sim.data.item_def(part).get("name", part)).to_lower(), str(remedy["name"]).to_lower()])


## True when the guild has the item in its stores, not lent or lost.
static func holds(sim: Simulation, item_id: String) -> bool:
	for entry: Dictionary in sim.armoury:
		if str(entry["item"]) == item_id and int(entry["lent"]) == 0 and not bool(entry["lost"]):
			return true
	return false


## Problems with data/remedies/: every field known, the part a loot item,
## the maker a trader, a cost above 0, a category known, effects Medicine
## knows (REGROW with loss conditions to restore), a side effect's condition
## known (a mark's a lasting one) with a percent from 0 to 100, and no
## remedy sharing an id with an item.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	for remedy: Dictionary in data.remedies:
		var label := str(remedy.get("id", "?"))
		for field: Variant in remedy:
			if not FIELDS.has(str(field)):
				problems.append("Remedy %s has an unknown field, %s." % [label, field])
		if not bool(data.item_def(label).get("remedy", false)):
			problems.append("Remedy %s shares its id with an item in items.json." % label)
		var part := data.item_def(str(remedy.get("part", "")))
		if str(part.get("kind", "")) != "loot":
			problems.append("Remedy %s is made from %s, which is not a loot item." % [label, remedy.get("part", "")])
		if data.trader_def(str(remedy.get("maker", ""))).is_empty():
			problems.append("Remedy %s is made by %s, who is not a trader." % [label, remedy.get("maker", "")])
		if int(remedy.get("cost", 0)) <= 0:
			problems.append("Remedy %s needs a cost above 0." % label)
		if not data.item_categories.has(str(remedy.get("category", ""))):
			problems.append("Remedy %s has an unknown category." % label)
		for field: String in ["effect", "with_medicine"]:
			if str(remedy.get(field, "")) == Medicine.REGROW:
				var restores: Variant = remedy.get("restores", [])
				if not restores is Array or (restores as Array).is_empty():
					problems.append("Remedy %s grows nothing back: it needs restores." % label)
				else:
					for cond_id: Variant in restores:
						if str(data.condition_def(str(cond_id)).get("kind", "")) != "loss":
							problems.append("Remedy %s restores %s, which is not a loss." % [label, cond_id])
		var side: Variant = remedy.get("side_effect", {})
		if not side is Dictionary:
			problems.append("Remedy %s's side_effect must be {condition or mark, percent}." % label)
			continue
		var cond_id := side_condition({"side_effect": side})
		if cond_id.is_empty():
			continue
		var def := data.condition_def(cond_id)
		if def.is_empty():
			problems.append("Remedy %s's side effect gives %s, which is not a condition." % [label, cond_id])
		elif (side as Dictionary).has("mark") and str(def.get("kind", "")) != "lasting":
			problems.append("Remedy %s leaves the mark %s, which is not a lasting condition." % [label, cond_id])
		var percent: Variant = (side as Dictionary).get("percent")
		if not (percent is int or percent is float) or int(percent) < 0 or int(percent) > 100:
			problems.append("Remedy %s's side effect needs a percent from 0 to 100." % label)
	return problems
