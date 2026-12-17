class_name Medicine
extends RefCounted
## Medicine and the kit (quest resolution Q6a: MED-1 to MED-7, MED-9, B16 to
## B19). With it on, the party treats its own at the end of each layer, after
## harm and talents: first field treatment by its pooled Medicine (MED-2), on
## one member or two at Medicine 3, then kit.uses_per_layer healing items
## from what the members carry (MED-6), each on the worst hurt first. A
## healing item is one of the things the armoury lends, one to a member as
## any kit (B17), and with Medicine 1 or more in the party it does its
## stronger heals_with_medicine (MED-1). A temple blessing is never chosen: it
## turns the first death into badly hurt by itself. An antidote waits for the
## conditions the trip brings home (B19). Herbs are found on a road whose tags
## a herbs skill (Survival) supports, by a party pooling it at
## herbs.survival_needed or more (MED-5). Healing leaves soak (B16): the
## surgeon's kit adds its medicine_bonus to the pooled Medicine instead.
## Monster remedies (Q6b, Remedies) are healing items too, reached for only
## when nothing ordinary would help; one may grow back a loss at arrival, and
## each may leave a side effect, drawn when it is used and given at arrival.
##
## A layer's "treated" list, and the party's, hold one entry for each thing
## done: {"layer", "by" (who chose), "item" (an item id, or "" for field
## treatment), "on" (a member id), "from", "to" (their fate before and
## after), "did" (an effect below), "shared" (true for the second member of a
## shared cup of tea)}, and for a remedy whose side effect struck, "side" (the
## condition it gives at arrival). One worked at arrival has "condition" too:
## the id of the condition it worked on.

## The kind a healing item has in items.json.
const KIND := "healing"
## The layer an antidote's work is put down to: at home, once the trip's
## conditions are known.
const AT_HOME := "home"
## Effects heals and heals_with_medicine may name.
## A hurt member is dressed: their heal days are halved at arrival.
const DRESS := "dress"
## A hurt member is healed.
const HEAL_HURT := "heal_hurt"
## A badly hurt member becomes hurt.
const EASE_BADLY := "ease_badly"
## A badly hurt member is healed (and a hurt one, if that is all there is).
const HEAL_BADLY := "heal_badly"
## A death becomes badly hurt, once, by itself (the temple blessing).
const SAVE_LIFE := "save_life"
## Takes fatigue.hard_going off one member's road fatigue; REST_TWO off two.
const REST := "rest"
const REST_TWO := "rest_two"
## A sickness gained on the trip heals in half the time; PURGE: not gained.
const PURGE_HALF := "purge_half"
const PURGE := "purge"
## One loss in the item's "grows_back" grows back, at arrival (a monster remedy).
const REGROW := "regrow"
const EFFECTS: Array[String] = [DRESS, HEAL_HURT, EASE_BADLY, HEAL_BADLY, SAVE_LIFE, REST, REST_TWO, PURGE_HALF,
	PURGE, REGROW]
## Effects that work at arrival or by themselves, never chosen at the end of a layer.
const NOT_CHOSEN: Array[String] = [SAVE_LIFE, PURGE_HALF, PURGE, REGROW]
## Effects that wait for arrival, on what the trip brought home or a loss.
const AT_ARRIVAL: Array[String] = [PURGE_HALF, PURGE, REGROW]
## Field treatment's own record, in place of an item id.
const FIELD := ""
## The condition kind an antidote works on.
const SICKNESS := "sickness"
## Where each layer's treatment happened, as the debrief tells it ({where}).
const WHERE := {LayerFit.TRAVEL: "on the road out", LayerFit.MAIN: "at the job", LayerFit.RETURN: "on the way home",
	AT_HOME: "once we were home"}
## What a healing item's used_line may hold.
const LINE_KEYS: Array[String] = ["on", "where", "last"]


## True when the party treats its own on the road: Q6's switch, which needs
## pooling (Q3's) on as well, since it reads pooled Medicine and Survival.
static func on(tuning: Tuning) -> bool:
	return Pooling.on(tuning) and bool(tuning.value("resolution.medicine"))


## A healing item no trader sells and no armoury stocks: herbs, found on the
## road (an item of this kind marked "found").
static func found_only(item: Dictionary) -> bool:
	return str(item.get("kind", "")) == KIND and bool(item.get("found", false))


## The item herbs found on the road become: the first found-only healing
## item, or "" for none.
static func herbs_item(data: GameData) -> String:
	var ids: Array = data.items.keys()
	ids.sort()
	for item_id: Variant in ids:
		if found_only(data.item_def(str(item_id))):
			return str(item_id)
	return ""


## The healing items the armoury holds on day 1 as well, with medicine on.
static func starting_stock(data: GameData) -> Array[String]:
	var out: Array[String] = []
	if on(data.tuning):
		out.assign(data.starting_armoury_medicine)
	return out


## True when the armoury lends a healing item and takes it back unused, as it
## does gear, with medicine on; with it off it leaves at dispatch, as a
## consumable does.
static func lent(item: Dictionary, tuning: Tuning) -> bool:
	return on(tuning) and str(item.get("kind", "")) == KIND


## What an item does for this party: its heals_with_medicine with Medicine 1
## or more (MED-1), its heals without; "" for an item that heals nothing.
static func effect_of(item: Dictionary, level: int) -> String:
	if str(item.get("kind", "")) != KIND:
		return ""
	return str(item.get("heals_with_medicine" if level >= 1 else "heals", ""))


# --- The pooled rating -------------------------------------------------------------


## The party's Medicine now (MED-2): the best pooled rating among the field
## skills with the medicine effect, from those on their feet, plus each
## carried item's medicine_bonus whose carrier is alive and with the party,
## held at pool.max, never below 0. Nobody on their feet treats nobody.
static func level(ctx: Dictionary, state: Dictionary) -> int:
	var data: GameData = ctx["data"]
	var members := Resolver._with_a_say(ctx, state)
	if members.is_empty():
		return 0
	var total := FieldSkills.best_with("medicine", FieldSkills.pools(members, data), data)
	var carried: Dictionary = state["carried"]
	for member_id: Variant in carried:
		if _with_party(state, str(member_id)):
			total += int(data.item_def(str(carried[member_id])).get("medicine_bonus", 0))
	return clampi(total, 0, data.tuning.get_int("pool.max"))


## Who chooses what is used (MED-6): the member on their feet with the best
## Medicine rating, first in the party on a tie; or, if nobody has any, the
## most hurt still alive and with the party.
static func chooser(ctx: Dictionary, state: Dictionary) -> String:
	var data: GameData = ctx["data"]
	var best := ""
	var best_rating := 0
	for adventurer: Adventurer in Resolver._with_a_say(ctx, state):
		var rating := FieldSkills.for_quest(adventurer, "medicine", data)
		if rating > best_rating:
			best = adventurer.id
			best_rating = rating
	if not best.is_empty():
		return best
	var worst := -1
	for adventurer: Adventurer in Resolver._members(ctx):
		if not _with_party(state, adventurer.id):
			continue
		var rank := _hurt_rank(str(state["fates"][adventurer.id]))
		if rank > worst:
			best = adventurer.id
			worst = rank
	return best


# --- Herbs -----------------------------------------------------------------------------


## MED-5: on a road layer whose tags a herbs skill supports there, a party
## pooling that skill at herbs.survival_needed or more finds one bundle of
## herbs, to use or carry home. Adds to state["herbs"] and the layer's
## "found".
static func gather(layer: Dictionary, road_tags: Array, data: GameData, state: Dictionary) -> void:
	var item_id := herbs_item(data)
	if item_id.is_empty():
		return
	var pools: Dictionary = (layer.get("fit", {}) as Dictionary).get("pools", {})
	var layer_name := str(layer["layer"])
	for skill_name: String in FieldSkills.ALL:
		var def := FieldSkills.def_of(skill_name, data)
		if not bool(def.get("herbs", false)) or int(pools.get(skill_name, 0)) < data.tuning.get_int("herbs.survival_needed"):
			continue
		for entry: Variant in def.get("supports", []):
			var support: Dictionary = entry
			if road_tags.has(str(support.get("tag", ""))) and (support.get("layers", []) as Array).has(layer_name):
				state["herbs"] = int(state.get("herbs", 0)) + 1
				(layer["found"] as Array).append({"item": item_id, "skill": skill_name})
				return


# --- Treatment at the end of a layer -----------------------------------------------


## The end of a layer (MED-2, MED-3, MED-6): field treatment by the party's
## Medicine, then kit.uses_per_layer items, each on the worst hurt first.
## Changes fates, state["dressed"], state["fatigue"] and what is spent in
## place; writes the layer's "treated".
static func treat(layer: Dictionary, ctx: Dictionary, state: Dictionary) -> void:
	var data: GameData = ctx["data"]
	var treated: Array = layer["treated"]
	var layer_name := str(layer["layer"])
	var rating := level(ctx, state)
	var by := chooser(ctx, state)
	if by.is_empty():
		return
	# Field treatment (MED-2).
	if rating == 1:
		var target := _worst(ctx, state, [Outcome.FATE_HURT], true)
		if not target.is_empty():
			treated.append(_apply(state, target, DRESS, FIELD, by, layer_name))
	elif rating >= 2:
		var done: Array[String] = []
		for i: int in range(2 if rating >= 3 else 1):
			var target := _worst(ctx, state, [Outcome.FATE_BADLY_HURT, Outcome.FATE_HURT], false, done)
			if target.is_empty():
				break
			done.append(target)
			var fate := str(state["fates"][target])
			treated.append(_apply(state, target, EASE_BADLY if fate == Outcome.FATE_BADLY_HURT else HEAL_HURT, FIELD, by,
				layer_name))
	# The kit (MED-6).
	for i: int in range(data.tuning.get_int("kit.uses_per_layer")):
		var entries := _use_one(ctx, state, rating, by, layer_name)
		if entries.is_empty():
			break
		treated.append_array(entries)


## One item used, if any helps anyone: the worst hurt first, each given the
## item that does most for them, the cheapest of those (herbs are free), and
## a monster remedy only when nothing ordinary would help them (Q6b); if none
## helps anyone hurt, tea for the most tired. Returns its entries.
static func _use_one(ctx: Dictionary, state: Dictionary, rating: int, by: String, layer_name: String) -> Array[Dictionary]:
	var data: GameData = ctx["data"]
	var kit := _kit_in_hand(ctx, state, data)
	var out: Array[Dictionary] = []
	for target: String in _hurt_in_order(ctx, state):
		var best := _best_for(target, kit, false, state, data, rating)
		if best.is_empty():
			best = _best_for(target, kit, true, state, data, rating)
		if not best.is_empty():
			_spend(state, best)
			var item := data.item_def(str(best["item"]))
			var entry := _apply(state, target, effect_of(item, rating), str(best["item"]), by, layer_name)
			var side := _side(ctx, state, item)
			if not side.is_empty():
				entry["side"] = side
			out.append(entry)
			return out
	# Nobody hurt that anything helps: tea for whoever the road tired most.
	for option: Dictionary in kit:
		var did := effect_of(data.item_def(str(option["item"])), rating)
		if did != REST and did != REST_TWO:
			continue
		var tired := _most_tired(ctx, state, 2 if did == REST_TWO else 1)
		if tired.is_empty():
			return out
		_spend(state, option)
		for i: int in range(tired.size()):
			var entry := _apply(state, tired[i], did, str(option["item"]), by, layer_name,
				data.tuning.get_int("fatigue.hard_going"))
			if i > 0:
				entry["shared"] = true
			out.append(entry)
		return out
	return out


## The option in kit that does most for target, the cheapest of those:
## among the monster remedies, or among the rest. {} if none helps.
static func _best_for(target: String, kit: Array[Dictionary], remedies: bool, state: Dictionary, data: GameData,
		rating: int) -> Dictionary:
	var best := {}
	var best_score := 0
	for option: Dictionary in kit:
		if bool(option["remedy"]) != remedies:
			continue
		var score := _score(effect_of(data.item_def(str(option["item"])), rating), str(state["fates"][target]),
			(state["dressed"] as Dictionary).has(target))
		if score > best_score or (score == best_score and score > 0 and int(option["value"]) < int(best["value"])):
			best = option
			best_score = score
	return best


## The condition a remedy's side effect gives, if it strikes, drawn as it is
## used from a generator of the party's own, one for each draw
## ("%d|remedy<n>:%d"); "" for none, and for an item with no side effect.
static func _side(ctx: Dictionary, state: Dictionary, item: Dictionary) -> String:
	var cond_id := Remedies.side_condition(item)
	if cond_id.is_empty():
		return ""
	var draws := int(state.get("side_draws", 0))
	state["side_draws"] = draws + 1
	return cond_id if Remedies.strikes(item, Resolver._generator(ctx, "remedy%d" % draws)) else ""


## What an effect does for a member, in half-steps of harm: dressing is half
## a step, healing a hurt one step, a badly hurt member eased one step and
## healed two. 0 for nothing.
static func _score(did: String, fate: String, dressed: bool) -> int:
	match did:
		DRESS:
			return 1 if fate == Outcome.FATE_HURT and not dressed else 0
		HEAL_HURT:
			return 2 if fate == Outcome.FATE_HURT else 0
		EASE_BADLY:
			return 2 if fate == Outcome.FATE_BADLY_HURT else 0
		HEAL_BADLY:
			if fate == Outcome.FATE_BADLY_HURT:
				return 4
			return 2 if fate == Outcome.FATE_HURT else 0
	return 0


## Does one effect to one member, and its entry. rest: the fatigue tea takes off.
static func _apply(state: Dictionary, target: String, did: String, item_id: String, by: String,
		layer_name: String, rest: int = 0) -> Dictionary:
	var fates: Dictionary = state["fates"]
	var dressed: Dictionary = state["dressed"]
	var before := str(fates[target])
	match did:
		DRESS:
			dressed[target] = true
		HEAL_HURT:
			fates[target] = Outcome.FATE_NONE
		EASE_BADLY:
			fates[target] = Outcome.FATE_HURT if before == Outcome.FATE_BADLY_HURT else before
		HEAL_BADLY:
			fates[target] = Outcome.FATE_NONE
		REST, REST_TWO:
			var fatigue: Dictionary = state["fatigue"]
			fatigue[target] = maxi(0, int(fatigue.get(target, 0)) - rest)
			if int(fatigue[target]) == 0:
				fatigue.erase(target)
	if str(fates[target]) != Outcome.FATE_HURT:
		dressed.erase(target)
	return {"layer": layer_name, "by": by, "item": item_id, "on": target, "from": before, "to": str(fates[target]),
		"did": did, "shared": false}


## The healing items to hand, each {"item", "value", "carrier", "remedy"}:
## what the members alive and with the party carry and have not used, but
## those never chosen (the blessing, the antidote, a remedy that grows a loss
## back), and one bundle of herbs if the party has any ("carrier" "").
static func _kit_in_hand(ctx: Dictionary, state: Dictionary, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var carried: Dictionary = state["carried"]
	for adventurer: Adventurer in Resolver._members(ctx):
		if not carried.has(adventurer.id) or not _with_party(state, adventurer.id) \
				or (state["spent"] as Dictionary).has(adventurer.id):
			continue
		var item := data.item_def(str(carried[adventurer.id]))
		if str(item.get("kind", "")) != KIND or NOT_CHOSEN.has(str(item.get("heals", ""))):
			continue
		out.append({"item": str(carried[adventurer.id]), "value": int(Market.value_of(item, data.tuning)), "carrier": adventurer.id,
			"remedy": bool(item.get("remedy", false))})
	var herbs := herbs_item(data)
	if int(state.get("herbs", 0)) > 0 and not herbs.is_empty():
		out.append({"item": herbs, "value": int(Market.value_of(data.item_def(herbs), data.tuning)), "carrier": "", "remedy": false})
	return out


static func _spend(state: Dictionary, option: Dictionary) -> void:
	if str(option["carrier"]).is_empty():
		state["herbs"] = int(state["herbs"]) - 1
		return
	(state["spent"] as Dictionary)[str(option["carrier"])] = true
	(state["used"] as Array).append(str(option["item"]))


## Those alive and with the party who are hurt, worst first: badly hurt, then
## hurt and not dressed, then hurt and dressed, each in party order.
static func _hurt_in_order(ctx: Dictionary, state: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var dressed: Dictionary = state["dressed"]
	for step: Array in [[Outcome.FATE_BADLY_HURT, false], [Outcome.FATE_HURT, false], [Outcome.FATE_HURT, true]]:
		for adventurer: Adventurer in Resolver._members(ctx):
			if _with_party(state, adventurer.id) and str(state["fates"][adventurer.id]) == str(step[0]) \
					and dressed.has(adventurer.id) == bool(step[1]):
				out.append(adventurer.id)
	return out


## The worst hurt with one of these fates, alive and with the party, not in
## skip; with undressed_only, only someone not yet dressed. "" for none.
static func _worst(ctx: Dictionary, state: Dictionary, fates: Array, undressed_only: bool,
		skip: Array[String] = []) -> String:
	for target: String in _hurt_in_order(ctx, state):
		if skip.has(target) or not fates.has(str(state["fates"][target])):
			continue
		if undressed_only and (state["dressed"] as Dictionary).has(target):
			continue
		return target
	return ""


## Up to count members the road tired, most tired first, in party order on a tie.
static func _most_tired(ctx: Dictionary, state: Dictionary, count: int) -> Array[String]:
	var fatigue: Dictionary = state["fatigue"]
	var tired: Array[String] = []
	for adventurer: Adventurer in Resolver._members(ctx):
		if _with_party(state, adventurer.id) and int(fatigue.get(adventurer.id, 0)) > 0:
			tired.append(adventurer.id)
	tired.sort_custom(func(a: String, b: String) -> bool: return int(fatigue[a]) > int(fatigue[b]))
	return tired.slice(0, count)


static func _hurt_rank(fate: String) -> int:
	match fate:
		Outcome.FATE_BADLY_HURT:
			return 2
		Outcome.FATE_HURT:
			return 1
	return 0


## Alive and not held back.
static func _with_party(state: Dictionary, member_id: String) -> bool:
	return str(state["fates"].get(member_id, Outcome.FATE_DEAD)) != Outcome.FATE_DEAD \
		and not (state.get("held_back", {}) as Dictionary).has(member_id)


# --- Saving a life -------------------------------------------------------------------


## A member who would die (MED-2 at 3, MED-4's blessing), in a layer whose
## tier brings the party home: once a quest, a party at Medicine 3 has
## medicine.save_life_percent to bring them home badly hurt instead, drawn
## from its own generator ("%d|medicine:%d"); failing that, a temple blessing
## carried by anyone with the party works by itself and is spent. rating: the
## party's Medicine as the layer's harm landed. Call it before the member is
## marked dead. Returns the entry, or {} if they die.
static func save(ctx: Dictionary, state: Dictionary, member_id: String, rating: int, layer_name: String) -> Dictionary:
	var data: GameData = ctx["data"]
	if rating >= 3 and not bool(state.get("life_chance_used", false)):
		state["life_chance_used"] = true
		var rng := Resolver._generator(ctx, "medicine")
		if rng.randi_range(1, 100) <= data.tuning.get_int("medicine.save_life_percent"):
			return {"layer": layer_name, "by": chooser(ctx, state), "item": FIELD, "on": member_id,
				"from": Outcome.FATE_DEAD, "to": Outcome.FATE_BADLY_HURT, "did": SAVE_LIFE, "shared": false}
	var carried: Dictionary = state["carried"]
	for adventurer: Adventurer in Resolver._members(ctx):
		# The one dying is not yet marked dead, so their own blessing works.
		var carrier := adventurer.id
		if not carried.has(carrier) or (state["spent"] as Dictionary).has(carrier) or not _with_party(state, carrier):
			continue
		var item_id := str(carried[carrier])
		if effect_of(data.item_def(item_id), rating) != SAVE_LIFE:
			continue
		(state["spent"] as Dictionary)[carrier] = true
		(state["used"] as Array).append(item_id)
		return {"layer": layer_name, "by": carrier, "item": item_id, "on": member_id, "from": Outcome.FATE_DEAD,
			"to": Outcome.FATE_BADLY_HURT, "did": SAVE_LIFE, "shared": false}
	return {}


# --- Coming home ---------------------------------------------------------------------


## What the party brings home of its treatment, for the dispatch record
## (Party.medicine): {"treated": every entry, "dressed": [ids], "herbs":
## bundles carried home, "used": item ids used up, "on_arrival": the items that
## wait for arrival (AT_ARRIVAL: an antidote, a remedy that grows a loss
## back), one for each living carrier who has not used theirs, in party
## order, each {"item", "did", "by" (the carrier), and "side" if its side
## effect will strike (drawn now, as _side)}}.
static func result(ctx: Dictionary, state: Dictionary, layers: Array) -> Dictionary:
	var data: GameData = ctx["data"]
	var treated: Array[Dictionary] = []
	for layer: Dictionary in layers:
		treated.append_array(layer.get("treated", []))
	var dressed: Array[String] = []
	for member_id: Variant in state["dressed"]:
		if str(state["fates"][member_id]) == Outcome.FATE_HURT:
			dressed.append(str(member_id))
	var on_arrival: Array[Dictionary] = []
	var rating := level(ctx, state)
	var carried: Dictionary = state["carried"]
	for adventurer: Adventurer in Resolver._members(ctx):
		if not carried.has(adventurer.id) or (state["spent"] as Dictionary).has(adventurer.id) \
				or str(state["fates"][adventurer.id]) == Outcome.FATE_DEAD:
			continue
		var item := data.item_def(str(carried[adventurer.id]))
		var did := effect_of(item, rating)
		if not AT_ARRIVAL.has(did):
			continue
		var waiting := {"item": str(carried[adventurer.id]), "did": did, "by": adventurer.id}
		var side := _side(ctx, state, item)
		if not side.is_empty():
			waiting["side"] = side
		on_arrival.append(waiting)
	return {"treated": treated, "dressed": dressed, "herbs": int(state.get("herbs", 0)),
		"used": (state["used"] as Array).duplicate(), "on_arrival": on_arrival}


## At arrival, for one survivor and the conditions the trip gave them: a
## member dressed on the road heals in half the time; each item waiting for
## arrival (result's "on_arrival") works on the first survivor it can, in party
## order: an antidote on a sickness the trip brought home, halving it, or,
## with Medicine, taking it away (B19); a remedy that grows a loss back takes
## away one of its "grows_back" losses, old or new. Then the side effects of
## the remedies used on this survivor are given (Q6b). Changes the
## conditions, and gained, in place.
static func after_trip(sim: Simulation, party: Party, adventurer: Adventurer, gained: Array[Dictionary]) -> void:
	if party.medicine.is_empty():
		return
	if (party.medicine.get("dressed", []) as Array).has(adventurer.id):
		for cond: Dictionary in gained:
			if Conditions.heals(cond):
				cond["heal_left"] = maxi(1, (int(cond["heal_left"]) + 1) / 2)
	var treated: Array = party.medicine.get("treated", [])
	var fate := str(party.fates.get(adventurer.id, Outcome.FATE_NONE))
	var done: Array[int] = []
	for waiting: Dictionary in party.medicine.get("on_arrival", []):
		if waiting.has("on"):
			continue
		var cond := _waiting_for(sim, waiting, adventurer, gained, done)
		if cond.is_empty():
			continue
		done.append(int(cond["uid"]))
		if str(waiting["did"]) == PURGE_HALF:
			if Conditions.heals(cond):
				cond["heal_left"] = maxi(1, (int(cond["heal_left"]) + 1) / 2)
		else:
			adventurer.remove_condition(int(cond["uid"]))
			sim.knowledge.forget_condition(cond)
			gained.erase(cond)
		waiting["on"] = adventurer.id
		(party.medicine["used"] as Array).append(str(waiting["item"]))
		var entry := {"layer": AT_HOME, "by": str(waiting["by"]), "item": str(waiting["item"]), "on": adventurer.id,
			"from": fate, "to": fate, "did": str(waiting["did"]), "shared": false, "condition": str(cond["id"])}
		if waiting.has("side"):
			entry["side"] = str(waiting["side"])
			_give(sim, adventurer, str(waiting["side"]), str(cond["place"]), party, gained)
		treated.append(entry)
	for entry: Dictionary in treated:
		if str(entry["on"]) == adventurer.id and entry.has("side") and str(entry["layer"]) != AT_HOME:
			_give(sim, adventurer, str(entry["side"]), "", party, gained)


## The condition an item waiting for arrival would work on for this
## survivor, not one in done: the first sickness the trip gave them, for an
## antidote; the first of their losses the item grows back, for a remedy.
## {} for none.
static func _waiting_for(sim: Simulation, waiting: Dictionary, adventurer: Adventurer, gained: Array[Dictionary],
		done: Array[int]) -> Dictionary:
	if str(waiting["did"]) == REGROW:
		var grows: Array = sim.data.item_def(str(waiting["item"])).get("grows_back", [])
		for cond: Dictionary in adventurer.conditions:
			if grows.has(str(cond["id"])) and not done.has(int(cond["uid"])):
				return cond
		return {}
	for cond: Dictionary in gained:
		if str(sim.data.condition_def(str(cond["id"])).get("kind", "")) == SICKNESS and not done.has(int(cond["uid"])):
			return cond
	return {}


## Gives a remedy's side effect at arrival: the condition, on the place it
## names (place, if the condition can be there; else its first), filed as a
## condition the trip gave them. Added to gained.
static func _give(sim: Simulation, adventurer: Adventurer, cond_id: String, place: String, party: Party,
		gained: Array[Dictionary]) -> void:
	var def := sim.data.condition_def(cond_id)
	if def.is_empty():
		return
	var places: Array = def.get("places", ["body"])
	var cond := adventurer.add_condition(def, place if places.has(place) else str(places[0]), sim.calendar.day,
		"quest:%d" % party.id)
	cond["hidden"] = Conditions.hides(adventurer, cond, sim.tuning)
	sim.knowledge.set_condition_filed(cond, bool(cond["aware"]) and not bool(cond["hidden"]))
	gained.append(cond)


## At arrival, the healing items the party was lent: what was used is gone
## from the armoury, and the rest comes back with the gear; herbs carried
## home go on the counter, to spoil after herbs.spoil_days.
static func settle_kit(sim: Simulation, party: Party) -> void:
	if party.medicine.is_empty():
		return
	for item_id: Variant in party.medicine.get("used", []):
		for i: int in range(sim.armoury.size()):
			var entry: Dictionary = sim.armoury[i]
			if int(entry["lent"]) == party.id and str(entry["item"]) == str(item_id):
				sim.armoury.remove_at(i)
				party.gear_uids.erase(int(entry["uid"]))
				break
	var herbs := herbs_item(sim.data)
	if herbs.is_empty():
		return
	for i: int in range(int(party.medicine.get("herbs", 0))):
		sim._store(herbs, "sound", "counter")
		sim.armoury.back()["spoils_day"] = sim.calendar.day + sim.tuning.get_int("herbs.spoil_days")


## Each morning: herbs in the armoury past their day are thrown out.
static func spoil(sim: Simulation) -> void:
	for i: int in range(sim.armoury.size() - 1, -1, -1):
		var entry: Dictionary = sim.armoury[i]
		if entry.has("spoils_day") and int(entry["lent"]) == 0 and sim.calendar.day >= int(entry["spoils_day"]):
			sim.armoury.remove_at(i)


# --- The debrief ---------------------------------------------------------------------


## MED-9: one line for each healing item the party used, in the order used,
## from each item's used_line: {on} (who it was used on, both names for a
## shared cup of tea), {where} (WHERE's words for the layer) and {last} ("the
## last" when no more of that item was left in the party, "a" when there
## was). name_of: member id -> the name to say. only_layer: the lines for
## one layer only, for a part of the debrief (Q9), or "" for all.
static func used_lines(party: Party, data: GameData, name_of: Callable, only_layer: String = "") -> Array[String]:
	var out: Array[String] = []
	var treated: Array = party.medicine.get("treated", [])
	var left := {}
	for member_id: Variant in party.carried:
		var carried_id := str(party.carried[member_id])
		left[carried_id] = int(left.get(carried_id, 0)) + 1
	for i: int in range(treated.size()):
		var entry: Dictionary = treated[i]
		var item_id := str(entry["item"])
		if item_id == FIELD or bool(entry.get("shared", false)):
			continue
		var names: Array = [name_of.call(str(entry["on"]))]
		for j: int in range(i + 1, treated.size()):
			var next: Dictionary = treated[j]
			if not bool(next.get("shared", false)) or str(next["item"]) != item_id:
				break
			names.append(name_of.call(str(next["on"])))
		left[item_id] = int(left.get(item_id, 0)) - 1
		var line := str(data.item_def(item_id).get("used_line", ""))
		if line.is_empty() or (not only_layer.is_empty() and str(entry["layer"]) != only_layer):
			continue
		out.append(line.format({"on": Debrief._join_names(names), "where": str(WHERE.get(str(entry["layer"]), "")),
			"last": "the last" if int(left[item_id]) <= 0 else "a"}))
	return out


# --- Data ------------------------------------------------------------------------------


## Problems with the healing items: each names an effect this file knows for
## heals and heals_with_medicine, the blessing and the antidote keep theirs
## with Medicine, a medicine_bonus is a whole number of 0 or more, and there
## is at most one found-only item.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var found := 0
	for item_id: Variant in data.items:
		var item := data.item_def(str(item_id))
		if item.has("medicine_bonus"):
			var bonus: Variant = item["medicine_bonus"]
			if not (bonus is int or bonus is float) or float(bonus) < 0.0 or float(bonus) != floorf(float(bonus)):
				problems.append("Item %s has medicine_bonus %s; it must be a whole number of 0 or more." % [item_id, bonus])
		if str(item.get("kind", "")) != KIND:
			if item.has("heals") or item.has("heals_with_medicine"):
				problems.append("Item %s heals, but is not a healing item." % item_id)
			continue
		if found_only(item):
			found += 1
		for field: String in ["heals", "heals_with_medicine"]:
			if not EFFECTS.has(str(item.get(field, ""))):
				problems.append("Healing item %s's %s should be one of %s." % [item_id, field, ", ".join(EFFECTS)])
		var line := str(item.get("used_line", ""))
		if line.strip_edges().is_empty():
			problems.append("Healing item %s has no used_line for the debrief." % item_id)
		for key: String in _placeholders(line):
			if not LINE_KEYS.has(key):
				problems.append("Healing item %s's used_line names {%s}; it may name %s." % [item_id, key, ", ".join(LINE_KEYS)])
		var plain := str(item.get("heals", ""))
		var stronger := str(item.get("heals_with_medicine", ""))
		if NOT_CHOSEN.has(plain) != NOT_CHOSEN.has(stronger) or (plain == SAVE_LIFE) != (stronger == SAVE_LIFE):
			problems.append("Healing item %s works differently with Medicine: %s and %s." % [item_id, plain, stronger])
	if found > 1:
		problems.append("items.json has %d healing items found on the road; herbs are one." % found)
	return problems


static func _placeholders(line: String) -> Array[String]:
	var out: Array[String] = []
	var regex := RegEx.create_from_string("\\{([a-z_]+)\\}")
	for found: RegExMatch in regex.search_all(line):
		out.append(found.get_string(1))
	return out
