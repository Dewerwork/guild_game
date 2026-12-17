class_name ItemRows
extends RefCounted
## A thing's row in the views (Simulation.view): the armoury ledger, a
## tradesperson's stock and what they would buy. Moved out of Simulation, to
## make room for the alchemy bench (dispatch puzzle K10).


static func of(sim: Simulation, entry: Dictionary, extra: Dictionary) -> Dictionary:
	var item := sim.data.item_def(str(entry["item"]))
	var row := {
		"uid": int(entry["uid"]),
		"item": str(entry["item"]),
		"name": str(item.get("name", "")),
		# With medicine off, a healing item is used up at dispatch, as before (Q6).
		"kind": "consumable" if str(item.get("kind", "")) == Medicine.KIND and not Medicine.lent(item, sim.tuning) \
			else str(item.get("kind", "")),
		"category": str(sim.data.item_categories.get(str(item.get("category", "")), "")),
		"description": str(item.get("description", "")),
		"wear": str(entry.get("wear", "sound")),
		"room": str(entry.get("room", "armoury")),
	}
	if item.get("restores") is Dictionary:
		row["restores"] = ((item["restores"] as Dictionary).get("conditions", []) as Array).duplicate()
	# Magic (R7): what a thing does, and whether it is cursed, show only once
	# Mirabel has appraised it. A magical thing can be lent, like gear.
	row["magical"] = bool(item.get("magical", false))
	row["appraised"] = bool(entry.get("appraised", false))
	row["lendable"] = str(item.get("kind", "")) == "gear" or row["magical"]
	if row["magical"]:
		row["does"] = Appraisal.words(item) if row["appraised"] else "Unknown until appraised."
	row.merge(Appraisal.row(sim, item, row["appraised"]))
	row.merge(extra)
	row.merge(Enchant.row(sim, entry), true)
	return row
