class_name Alchemy
extends RefCounted
## The alchemy bench at the desk (dispatch puzzle K10; brief 15; redesign
## 20). It turns materials into reagents for the glass and into redesign
## 20.3's healing and other items, by aspect and form.
##
## A material is a thing in the stores whose record in data/items.json names
## an aspect and whether it is dry: the hides, parts, salvage and herbs a
## party brings home (data/processes.json's categories), and the herbs picked
## by the road (K-68). A process
## (data/processes.json) takes one or two of them from the stores and makes
## one measure of its form, of their aspect, into the bench's stocks:
##
##   grind   the mortar    one dry material          powder
##   steep   the kettle    one material              tincture
##   distil  the still     two of the same aspect    essence
##   burn    the crucible  any one material          ash
##
## The stocks are counts on the simulation, by form and aspect
## (alchemy_stocks), saved under their own name once there are any. A recipe
## (data/recipes.json) is a product and the stocks it needs, each a form and
## an aspect: an aspect named, "opposite" for the opposite of the recipe's own
## (Soul is its own), or none for any. A recipe never names a material, so
## any stocks that answer it will do. What it makes goes into the stores, on
## the desk, as a thing bought would, and is worth what its materials cost at
## the least, and a quarter on top (worth(); K-67).
##
## Every tool is there from day one. Nothing fails and nothing spoils, and the
## bench spends no segment and no stamp (K-31): the materials are the limit.
##
## With the bench on, a material no longer serves under the glass by itself
## (Reading.measures): the desk makes its reagents here (K-56).
##
## Only with items.alchemy and reading at the desk on (on()).

## The steps use_bench takes: a process on materials, or a recipe from stocks.
const STEPS: Array[String] = ["process", "make"]
## A recipe's need for the opposite of the recipe's own aspect.
const OPPOSITE := "opposite"


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("items.alchemy")) and Reading.on(tuning)


# --- Content -------------------------------------------------------------------------


static func processes(data: GameData) -> Array:
	return data.processes.get("processes", [])


## A process's record by its id, or {}.
static func process(data: GameData, id: String) -> Dictionary:
	for record: Variant in processes(data):
		if record is Dictionary and str((record as Dictionary).get("id", "")) == id:
			return record
	return {}


## The forms the processes make, in the processes' order.
static func forms(data: GameData) -> Array[String]:
	var out: Array[String] = []
	for record: Variant in processes(data):
		if record is Dictionary and not out.has(str((record as Dictionary).get("form", ""))):
			out.append(str((record as Dictionary).get("form", "")))
	return out


static func recipes(data: GameData) -> Array:
	return data.recipes.get("recipes", [])


## A recipe's record by its id, or {}.
static func recipe(data: GameData, id: String) -> Dictionary:
	for record: Variant in recipes(data):
		if record is Dictionary and str((record as Dictionary).get("id", "")) == id:
			return record
	return {}


## True if a recipe makes the item.
static func makes(data: GameData, item_id: String) -> bool:
	for record: Variant in recipes(data):
		if record is Dictionary and str((record as Dictionary).get("makes", "")) == item_id:
			return true
	return false


## True for an item record that is a material: it names an aspect.
static func is_material(item: Dictionary) -> bool:
	return item.get("aspect") is String and not str(item["aspect"]).is_empty()


## The materials in the stores, in the stores' order: things not lent out
## and not lost whose records are materials.
static func materials(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry: Dictionary in sim.armoury:
		if int(entry["lent"]) == 0 and not bool(entry["lost"]) and is_material(sim.data.item_def(str(entry["item"]))):
			out.append(entry)
	return out


# --- The stocks ----------------------------------------------------------------------


## How many measures of a form and aspect the bench holds.
static func stock(sim: Simulation, form: String, aspect: String) -> int:
	return int((sim.alchemy_stocks.get(form, {}) as Dictionary).get(aspect, 0))


static func _add(sim: Simulation, form: String, aspect: String, count: int) -> void:
	if not sim.alchemy_stocks.has(form):
		sim.alchemy_stocks[form] = {}
	var left := stock(sim, form, aspect) + count
	if left > 0:
		sim.alchemy_stocks[form][aspect] = left
		return
	(sim.alchemy_stocks[form] as Dictionary).erase(aspect)
	if (sim.alchemy_stocks[form] as Dictionary).is_empty():
		sim.alchemy_stocks.erase(form)


## What the save keeps: the stocks, only once there are any.
static func saved(sim: Simulation) -> Dictionary:
	return {"alchemy_stocks": sim.alchemy_stocks.duplicate(true)} if not sim.alchemy_stocks.is_empty() else {}


static func loaded(sim: Simulation, saved_extra: Dictionary) -> void:
	var stocks: Variant = saved_extra.get("alchemy_stocks")
	sim.alchemy_stocks = (stocks as Dictionary).duplicate(true) if stocks is Dictionary else {}


# --- Recipes -------------------------------------------------------------------------


## The aspect a recipe's need asks for: the one it names, the recipe's
## opposite, or "" for any.
static func need_aspect(data: GameData, record: Dictionary, need: Dictionary) -> String:
	var aspect := str(need.get("aspect", ""))
	if aspect == OPPOSITE:
		return str((data.aspects.get(str(record.get("aspect", "")), {}) as Dictionary).get("opposite", ""))
	return aspect


## The stocks a recipe would use, need by need, as [form, aspect] pairs; []
## if the stocks do not answer it. A need for any aspect takes the one with
## the most left, then the first in data/aspects.json.
static func plan(sim: Simulation, record: Dictionary) -> Array:
	var left := sim.alchemy_stocks.duplicate(true)
	var out: Array = []
	for need: Variant in record.get("needs", []):
		var form := str((need as Dictionary).get("form", ""))
		var aspect := need_aspect(sim.data, record, need)
		var held: Dictionary = left.get(form, {})
		if aspect.is_empty():
			for each: String in sim.data.aspects:
				if int(held.get(each, 0)) > int(held.get(aspect, 0)):
					aspect = each
		if int(held.get(aspect, 0)) <= 0:
			return []
		held[aspect] = int(held[aspect]) - 1
		left[form] = held
		out.append([form, aspect])
	return out


# --- Worth ---------------------------------------------------------------------------


## The least one measure of a form and aspect costs in materials, by their
## worth in data/items.json: the cheapest the process that makes the form
## can take, as many as it takes; -1 if no material makes it.
static func measure_cost(data: GameData, form: String, aspect: String) -> int:
	var record := {}
	for each: Variant in processes(data):
		if each is Dictionary and str((each as Dictionary).get("form", "")) == form:
			record = each
	var cheapest := -1
	for id: String in data.items:
		var item: Dictionary = data.items[id]
		if not is_material(item) or str(item["aspect"]) != aspect or bool(item.get("draft", false)):
			continue
		if bool(record.get("dry", false)) and not bool(item.get("dry", false)):
			continue
		if cheapest < 0 or int(item.get("value", 0)) < cheapest:
			cheapest = int(item.get("value", 0))
	if record.is_empty() or cheapest < 0:
		return -1
	return cheapest * int(record.get("takes", 1))


## The least a recipe's materials cost: each need at its cheapest measure, a
## need for any aspect at the cheapest aspect; -1 if a need has none.
static func cost(data: GameData, record: Dictionary) -> int:
	var total := 0
	for need: Variant in record.get("needs", []):
		var form := str((need as Dictionary).get("form", ""))
		var aspect := need_aspect(data, record, need)
		var least := -1
		for each: String in data.aspects if aspect.is_empty() else [aspect]:
			var price := measure_cost(data, form, each)
			if price >= 0 and (least < 0 or price < least):
				least = price
		if least < 0:
			return -1
		total += least
	return total


## What a recipe's product is worth: the least its materials cost, and
## items.alchemy_worth_percent of that (K-67).
static func worth(data: GameData, record: Dictionary) -> int:
	return SimMath.round_half_up(cost(data, record) * data.tuning.get_float("items.alchemy_worth_percent") / 100.0)


# --- The view ------------------------------------------------------------------------


## What the alchemy kit shows (Simulation.bench_view; kept out of view(),
## which the golden masters trace day by day), or {} with the bench off:
##   "aspects": [{"id", "name"}], in data/aspects.json's order;
##   "processes": [{"id", "picture", "name", "tool", "form", "form_name", "takes", "dry",
##     "same_aspect"}];
##   "materials": [{"item", "name", "aspect", "dry", "uids"}], one for each kind
##     of material in the stores, in the stores' order, with every one's uid;
##   "stocks": {form: {aspect: count}}, the measures the bench holds;
##   "recipes": [{"id", "makes", "name", "aspect", "needs": [{"form", "aspect"}]
##     ("" for any, the opposite worked out), "ready", "in_store"}], ready
##     when the stocks answer it, with how many of what it makes the stores
##     hold.
static func view(sim: Simulation) -> Dictionary:
	if not on(sim.tuning):
		return {}
	var data := sim.data
	var aspects: Array[Dictionary] = []
	for id: String in data.aspects:
		aspects.append({"id": id, "name": str((data.aspects[id] as Dictionary).get("name", id))})
	var steps: Array[Dictionary] = []
	for record: Variant in processes(data):
		var each: Dictionary = record
		steps.append({"id": str(each["id"]), "picture": str(each["picture"]), "name": str(each["name"]),
			"tool": str(each["tool"]), "form": str(each["form"]),
			"form_name": str(each["form_name"]), "takes": int(each["takes"]), "dry": bool(each["dry"]),
			"same_aspect": bool(each["same_aspect"])})
	var kinds: Array[Dictionary] = []
	var by_item := {}
	for entry: Dictionary in materials(sim):
		var item_id := str(entry["item"])
		if not by_item.has(item_id):
			var item := data.item_def(item_id)
			by_item[item_id] = {"item": item_id, "name": str(item.get("name", item_id)), "aspect": str(item["aspect"]),
				"dry": bool(item.get("dry", false)), "uids": []}
			kinds.append(by_item[item_id])
		(by_item[item_id]["uids"] as Array).append(int(entry["uid"]))
	var made: Array[Dictionary] = []
	var held := {}
	for entry: Dictionary in sim.armoury:
		if int(entry["lent"]) == 0 and not bool(entry["lost"]):
			held[str(entry["item"])] = int(held.get(str(entry["item"]), 0)) + 1
	for record: Variant in recipes(data):
		var each: Dictionary = record
		var needs: Array[Dictionary] = []
		for need: Variant in each.get("needs", []):
			needs.append({"form": str((need as Dictionary).get("form", "")), "aspect": need_aspect(data, each, need)})
		made.append({"id": str(each["id"]), "makes": str(each["makes"]),
			"name": str(data.item_def(str(each["makes"])).get("name", each["makes"])), "aspect": str(each["aspect"]),
			"needs": needs, "ready": not plan(sim, each).is_empty(), "in_store": int(held.get(str(each["makes"]), 0))})
	return {"aspects": aspects, "processes": steps, "materials": kinds, "stocks": sim.alchemy_stocks.duplicate(true),
		"recipes": made}


# --- The action ----------------------------------------------------------------------


## The action (Simulation.use_bench): step is "process" (args: the process's
## id and an array of the materials' uids) or "make" (args: the recipe's id).
static func act(sim: Simulation, step: String, args: Array) -> Dictionary:
	sim._record("use_bench", [step, args])
	if sim.campaign_over:
		return sim._refuse(Simulation.CAMPAIGN_OVER)
	if not on(sim.tuning):
		return sim._refuse("There is no bench at the desk yet.")
	match step:
		"process":
			if args.size() != 2 or not args[1] is Array:
				return sim._refuse("Name the process and the materials.")
			return _process(sim, str(args[0]), args[1])
		"make":
			if args.size() != 1:
				return sim._refuse("Name the recipe to make.")
			return _make(sim, str(args[0]))
	return sim._refuse("The bench does not do that.")


static func _process(sim: Simulation, process_id: String, uids: Array) -> Dictionary:
	var record := process(sim.data, process_id)
	if record.is_empty():
		return sim._refuse("There is no such process.")
	var takes := int(record.get("takes", 1))
	if uids.size() != takes:
		return sim._refuse("%s takes %s material%s." % [str(record["name"]), Simulation.NUMBER_WORDS[mini(takes, 8)],
			"" if takes == 1 else "s"])
	var entries: Array[Dictionary] = []
	for uid: Variant in uids:
		var entry := sim.find_stored(int(uid))
		if entry.is_empty() or int(entry["lent"]) != 0 or bool(entry["lost"]) or entries.has(entry):
			return sim._refuse("That is not in the guild's stores.")
		var item := sim.data.item_def(str(entry["item"]))
		if not is_material(item):
			return sim._refuse("%s is no material for the bench." % str(item.get("name", "That")))
		if bool(record.get("dry", false)) and not bool(item.get("dry", false)):
			return sim._refuse("%s is not dry enough for %s." % [str(item.get("name", "That")), str(record["tool"]).to_lower()])
		entries.append(entry)
	var aspect := str(sim.data.item_def(str(entries[0]["item"]))["aspect"])
	for entry: Dictionary in entries:
		if bool(record.get("same_aspect", false)) and str(sim.data.item_def(str(entry["item"]))["aspect"]) != aspect:
			return sim._refuse("%s needs materials of one aspect." % str(record["name"]))
	for entry: Dictionary in entries:
		sim.armoury.remove_at(sim._stored_index(int(entry["uid"])))
	var form := str(record["form"])
	_add(sim, form, aspect, 1)
	return sim._done({"form": form, "aspect": aspect})


static func _make(sim: Simulation, recipe_id: String) -> Dictionary:
	var record := recipe(sim.data, recipe_id)
	if record.is_empty():
		return sim._refuse("There is no such recipe.")
	var used := plan(sim, record)
	if used.is_empty():
		return sim._refuse("The bench does not have the stocks for that.")
	for pair: Array in used:
		_add(sim, str(pair[0]), str(pair[1]), -1)
	var item_id := str(record["makes"])
	sim._store(item_id)
	return sim._done({"item": item_id, "uid": int(sim.armoury.back()["uid"]), "used": used})


# --- Checks --------------------------------------------------------------------------


## The problems with data/processes.json, data/recipes.json and the
## materials: each process with a name, a tool and a form of its own, taking
## one material or more; each recipe making a known item, with an aspect, and
## needing forms the processes make and aspects that are known, "opposite" or
## none, each made by some material, its product worth what worth() says; a
## recipe for each reagent, at its own aspect; every loot record in
## the materials' categories a material, with a known aspect and dry said,
## agreeing with the reagent it serves for and with the books' parts.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var ids: Array[String] = []
	var made: Array[String] = []
	for record: Variant in processes(data):
		if not record is Dictionary:
			problems.append("data/processes.json has a process that is not a record.")
			continue
		var id := str(record.get("id", ""))
		if id.is_empty() or ids.has(id):
			problems.append("data/processes.json has a process with no id, or %s twice." % id)
		ids.append(id)
		for key: String in ["name", "tool", "form", "form_name", "picture"]:
			if str(record.get(key, "")).is_empty():
				problems.append("The process %s has no %s." % [id, key])
		if made.has(str(record.get("form", ""))):
			problems.append("The process %s makes %s, which another process makes." % [id, record.get("form", "")])
		made.append(str(record.get("form", "")))
		if int(record.get("takes", 0)) < 1:
			problems.append("The process %s takes no material." % id)
		for key: String in ["dry", "same_aspect"]:
			if not record.get(key) is bool:
				problems.append("The process %s does not say %s." % [id, key])
	if made.is_empty():
		problems.append("data/processes.json has no processes.")
	var recipe_ids: Array[String] = []
	for record: Variant in recipes(data):
		if not record is Dictionary:
			problems.append("data/recipes.json has a recipe that is not a record.")
			continue
		var id := str(record.get("id", ""))
		if id.is_empty() or recipe_ids.has(id):
			problems.append("data/recipes.json has a recipe with no id, or %s twice." % id)
		recipe_ids.append(id)
		var item := data.item_def(str(record.get("makes", "")))
		if item.is_empty():
			problems.append("The recipe %s makes %s, which is no item." % [id, record.get("makes", "")])
		var aspect := str(record.get("aspect", ""))
		if not data.aspects.has(aspect):
			problems.append("The recipe %s has no aspect of its own." % id)
		elif item.has("reagent") and str(item["reagent"]) != aspect:
			problems.append("The recipe %s makes the reagent for %s at %s." % [id, item["reagent"], aspect])
		var needs: Variant = record.get("needs")
		if not needs is Array or (needs as Array).is_empty():
			problems.append("The recipe %s needs nothing." % id)
			continue
		for need: Variant in needs:
			if not need is Dictionary or not made.has(str((need as Dictionary).get("form", ""))):
				problems.append("The recipe %s needs a form no process makes." % id)
				continue
			var wants := str((need as Dictionary).get("aspect", ""))
			if not wants.is_empty() and wants != OPPOSITE and not data.aspects.has(wants):
				problems.append("The recipe %s needs %s, which is no aspect." % [id, wants])
		if item.is_empty() or not data.aspects.has(aspect):
			continue
		var least := cost(data, record)
		if least < 0:
			problems.append("The recipe %s needs a measure no material makes." % id)
		elif int(item.get("value", 0)) != worth(data, record):
			problems.append("The recipe %s makes %s, worth %d; its materials cost %d at the least, so it is worth %d." % [
				id, item.get("id", ""), int(item.get("value", 0)), least, worth(data, record)])
	for reagent: Variant in Reading.reagents(data):
		if reagent is Dictionary and not makes(data, str((reagent as Dictionary).get("id", ""))):
			problems.append("data/recipes.json makes no %s." % (reagent as Dictionary).get("id", ""))
	problems.append_array(_validate_materials(data))
	return problems


static func _validate_materials(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var categories: Array = data.processes.get("categories", [])
	for id: String in data.items:
		var item: Dictionary = data.items[id]
		var listed := str(item.get("kind", "")) == "loot" and categories.has(str(item.get("category", ""))) \
			and Enchant.of_item(item).is_empty()
		if not listed and not item.has("aspect"):
			continue
		if not data.aspects.has(str(item.get("aspect", ""))):
			problems.append("The material %s has no aspect, or one that is none." % id)
		elif item.has("reagent") and str(item["reagent"]) != str(item["aspect"]):
			problems.append("The material %s is %s but serves for %s under the glass." % [id, item["aspect"], item["reagent"]])
		if not item.get("dry") is bool:
			problems.append("The material %s does not say whether it is dry." % id)
	for book: Array in [[data.bestiary, "parts"], [data.perils, "salvage"]]:
		for entry: Variant in book[0]:
			for part: Variant in (entry as Dictionary).get(book[1], []) if entry is Dictionary else []:
				var item := data.item_def(str((part as Dictionary).get("id", ""))) if part is Dictionary else {}
				if is_material(item) and str(item["aspect"]) != str((part as Dictionary).get("aspect", "")):
					problems.append("%s's %s is %s in the book and %s as a material." % [
						(entry as Dictionary).get("id", ""), (part as Dictionary)["id"], part.get("aspect", ""), item["aspect"]])
	return problems
