class_name Journeys
extends RefCounted
## The Simulation's side of a trip in layers (quest resolution Q2): who
## carries what out of the armoury, what the layers did copied onto the
## party, the fatigue and harm they bring home, where the tracking book says
## they are, and the word a client sends when the job is done and the party
## never came back (LAY-9). Simulation keeps thin calls into it.


## Who carries which armoury item (B46): member id -> uid, from kit_uids lined
## up with member_ids, 0 for nobody. A list shorter than the party leaves the
## last members carrying nothing, as before the pairing was kept.
static func pairing(member_ids: Array, kit_uids: Array) -> Dictionary:
	var out := {}
	var given := {}
	for i: int in range(mini(member_ids.size(), kit_uids.size())):
		var uid := int(kit_uids[i])
		var member_id := str(member_ids[i])
		if uid == 0 or given.has(uid) or out.has(member_id):
			continue
		out[member_id] = uid
		given[uid] = true
	return out


## The armoury uids in a kit list, without the 0s that mark nobody.
static func kit_uids(values: Array) -> Array[int]:
	var out: Array[int] = []
	for value: Variant in values:
		if int(value) != 0 and not out.has(int(value)):
			out.append(int(value))
	return out


## The pairing as a kit list lined up with ids, as the desk sends it.
static func lined_up(ids: Array[String], kit_pairing: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for member_id: String in ids:
		out.append(int(kit_pairing.get(member_id, 0)))
	while not out.is_empty() and out[out.size() - 1] == 0:
		out.pop_back()
	return out


## The pairing by item: member id -> item id. Empty with layers off, where the
## kit is the party's and nobody carries anything in particular.
static func carried_items(sim: Simulation, kit_pairing: Dictionary) -> Dictionary:
	var out := {}
	if not Resolver.layers_on(sim.tuning):
		return out
	for member_id: Variant in kit_pairing:
		var entry := sim.find_stored(int(kit_pairing[member_id]))
		if not entry.is_empty():
			out[member_id] = str(entry["item"])
	return out


## A party sent on a quest, its outcome decided now and in secret
## (Simulation.dispatch): the context gathered, the main roll drawn, and what
## Resolver.resolve gives copied onto it. uids: the armoury's pieces, whose
## enchantments go as they are now (K2: what Hunger has left, a curse lifted).
static func resolve_party(sim: Simulation, quest: Quest, members: Array[Adventurer], kit: Array[String],
		carried: Dictionary, uids: Array[int] = []) -> Party:
	var party := Party.new()
	party.id = sim._next_party_id
	sim._next_party_id += 1
	party.quest_id = quest.id
	for adventurer: Adventurer in members:
		party.member_ids.append(adventurer.id)
	party.kit = kit.duplicate()
	party.carried = carried
	party.depart_day = sim.calendar.day
	party.talents = Talents.combine(members, sim.data)
	# The route it takes, chosen before it sets out, for the walk (regional map M2, M3).
	RoutePlans.note_dispatch(sim, quest, party, members)
	var ctx := sim._resolve_context(quest, members, kit, party.talents, party.id)
	if Enchant.on(sim.tuning) and not uids.is_empty():
		ctx["enchants"] = Enchant.kit_of_uids(sim, uids)
	ctx["main_roll"] = sim._next_roll()
	add_context(sim, ctx, party)
	var result := Resolver.resolve(ctx)
	party.fit = result["fit"]
	party.roll = int(result["roll"])
	party.margin = int(result["margin"])
	party.tier = result["tier"]
	party.pressed_on_by = str(result["pressed_on_by"])
	party.work_days = int(result["work_days"])
	party.fates = result["fates"]
	party.spared.assign(result["spared"])
	party.soaked = int(result["soaked"])
	party.returns = bool(result["returns"])
	party.return_day = int(result["return_day"])
	party.expected_return_day = int(result["expected_return_day"])
	copy_result(sim, party, quest, result)
	return party


## What the layers read that only the desk knows: who carries what, the road
## as it is today, with whatever has raised its danger (RoadNotes, RD-4), and
## any rolls a test has fixed (Simulation.forced_layer_rolls).
static func add_context(sim: Simulation, ctx: Dictionary, party: Party) -> void:
	ctx["carried"] = party.carried
	if Resolver.layers_on(sim.tuning):
		ctx["road_state"] = RoadNotes.state(sim)
		ctx["road"] = Roads.for_quest(ctx["quest"], sim.data, ctx["road_state"])
		# The route the party takes, for the walk (regional map M3).
		ctx["route"] = Navigation.route_of(sim, ctx["quest"], party)
	if not sim.forced_layer_rolls.is_empty():
		ctx["layer_rolls"] = sim.forced_layer_rolls.pop_front()
	# Who goes out hurt counts a level lower (K8): the truth, and what is on file.
	if Infirmary.on(sim.tuning):
		ctx["hurt"] = Infirmary.hurt_ids(ctx["members"], null, sim.tuning)
		ctx["hurt_known"] = Infirmary.hurt_ids(ctx["members"], sim.knowledge, sim.tuning)


## Copies what the layers did onto the party, and when word will come if the
## job was done and they never come home.
static func copy_result(sim: Simulation, party: Party, quest: Quest, result: Dictionary) -> void:
	party.layers.assign(result.get("layers", []))
	party.road_id = str(result.get("road_id", ""))
	party.trip = result.get("trip", {})
	party.reached_work = bool(result.get("reached_work", true))
	party.loot_lost = bool(result.get("loot_lost", false))
	party.harm_tags = result.get("harm_tags", {})
	party.road_fatigue = result.get("fatigue", {})
	party.medicine = result.get("medicine", {})
	party.puzzle = result.get("puzzle", {})
	if not party.returns and party.reached_work and bool(party.tier.get("completed", false)) and not quest.retrieve \
			and not party.layers.is_empty():
		party.word_day = party.expected_return_day + sim.tuning.get_int("overdue.job_done_word_days")


## The tags a member's harm came from, for the conditions they bring home:
## the layer's where their worst harm happened, or the quest's own.
static func harm_tags(party: Party, member_id: String, quest: Quest) -> Array:
	if party.harm_tags.has(member_id):
		return party.harm_tags[member_id]
	return quest.visible_tags + quest.hidden_hazards


## Where a party is on its trip, from the expected dates only (TIM-3), so a
## slow party never shows itself early: "on the road out", "at the work" or
## "on the way home". "" for a trip of one roll or a search. With the clerk's
## map growing (M4) and sim given, on the road also where it should be on
## the route the clerk planned: "on the road out, near Westcombe" (FIX-3).
static func where(party: Party, quest: Quest, day: int, tuning: Tuning, sim: Simulation = null) -> String:
	if not Resolver.layers_on(tuning) or party.is_search() or quest.distance_days <= 0:
		return ""
	var at_work := party.depart_day + quest.distance_days
	var near := MapNotes.near(sim, party, quest, day) if sim != null else ""
	var on_road := ", " + near if not near.is_empty() else ""
	if day < at_work:
		return "on the road out" + on_road
	if day < at_work + quest.work_days:
		return "at the work"
	return "on the way home" + on_road


## What the party's Deception did for their loot (SKL-6), from the work's
## pooled rating: {"chance": percent of one more piece, when the work
## succeeded, "better": a step better wear on a triumph's}. Nothing for a
## trip of one roll, or without pooling.
static func deception(party: Party, data: GameData) -> Dictionary:
	var out := {"chance": 0, "better": false}
	for layer: Dictionary in party.layers:
		if str(layer["layer"]) != LayerFit.MAIN:
			continue
		var pools: Dictionary = (layer["fit"] as Dictionary).get("pools", {})
		if pools.is_empty() or not bool(party.tier.get("completed", false)):
			return out
		out["chance"] = SimMath.round_half_up(FieldSkills.amount("loot", pools, data))
		var best: Dictionary = data.tuning.tiers()[0]
		out["better"] = str(party.tier.get("id", "")) == str(best["id"]) \
			and FieldSkills.best_with("loot", pools, data) >= data.tuning.get_int("deception.better_loot_at")
	return out


## The morale each member brings home from the party's Lore (SKL-7): what
## each road layer they finished gave.
static func lore_morale(party: Party) -> int:
	var total := 0
	for layer: Dictionary in party.layers:
		total += int(layer.get("lore_morale", 0))
	return total


## The road a slip names, with nothing of its danger: "By the Fenn road", or
## "" for a job in town or a trip of one roll.
static func road_words(quest: Quest, data: GameData) -> String:
	if not Resolver.layers_on(data.tuning) or quest.distance_days <= 0:
		return ""
	return "By %s" % str(Roads.for_quest(quest, data).get("name", "the road"))


## What the debrief settles for a party whose quest was settled while they
## were away: by the client's word, or by being marked dead.
static func settled_result(party: Party) -> String:
	return "word_came" if party.word_day > 0 and party.word_paid else "written_off"


## Each morning: word from the client for any party that did the job and has
## not come home, the day it is due. The quest pays once, and counts toward
## this week's quota. The party stays missing (B40).
static func word_from_clients(sim: Simulation) -> void:
	for party: Party in sim.parties:
		if party.word_day != sim.calendar.day or party.word_paid or party.is_search():
			continue
		var quest: Quest = sim.quests[party.quest_id]
		if not [Quest.Status.AWAY, Quest.Status.POSTED].has(quest.status) or _another_away(sim, party):
			continue
		# A request of the guild's own has no client to send word.
		if Causes.is_request(quest.def_id):
			continue
		party.word_paid = true
		party.quest_settled = true
		sim.board.erase(quest.id)
		sim.desk_slips.erase(quest.id)
		var week := sim._current_week()
		# Done when the slip said the work would be, not when word came.
		var done_day := party.expected_return_day - quest.distance_days
		var payment := 0
		if quest.has_deadline() and done_day > quest.deadline_day():
			quest.status = Quest.Status.EXPIRED
			week.expired += 1
		else:
			payment = Money.client_payment(quest.agreed_reward, {"pay_multiplier": sim._pay_multiplier(party)})
			var fee := Money.guild_fee(payment, sim.tuning)
			var commission := Career.commission(sim, sim.tuning.get_int("money.commission_per_quest"))
			sim.money.earn(fee)
			sim.money.pay_commission(commission)
			week.earnings += fee
			week.completed += 1
			quest.status = Quest.Status.COMPLETED
		# A plot job's band, from the client's word (plot P3 brief, 8.3).
		PlotResults.settle_by_word(sim, party, quest)
		var people := {EventLog.CLERK: "got_word"}
		for member_id: String in party.member_ids:
			people[member_id] = "not_seen_since"
		var hall := sim._in_hall(people)
		for adventurer_id: String in hall:
			people[adventurer_id] = "in_hall"
		sim._write_event("job_done_word", 4, people, {}, hall, quest.id)
		sim.notices.append({"type": "job_done_word", "party_id": party.id, "quest_title": quest.title,
			"client": quest.client_name, "payment": payment, "names": sim._names_of(party.member_ids)})
		sim._log("Word from %s: the job on \"%s\" is done. Nobody has seen %s since." % [
			quest.client_name, quest.title, sim._join_names(sim._names_of(party.member_ids))])


static func _another_away(sim: Simulation, party: Party) -> bool:
	for other: Party in sim.parties:
		if other != party and other.quest_id == party.quest_id and not other.is_search() \
				and other.state == Party.State.AWAY:
			return true
	return false


## One line per layer, for the debug view: "travel: Smooth (fit 72, roll 53)".
static func layer_lines(party: Party) -> Array[String]:
	var out: Array[String] = []
	for layer: Dictionary in party.layers:
		out.append("%s: %s (fit %d, roll %d)" % [layer["layer"], (layer["tier"] as Dictionary).get("name", ""),
			int((layer["fit"] as Dictionary).get("fit", 0)), int(layer["roll"])])
	return out
