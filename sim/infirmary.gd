class_name Infirmary
extends RefCounted
## The infirmary's morning round, and with rooms.automatic the infirmary that
## runs itself (dispatch puzzle K8; brief 13; redesign 14). Switch:
## rooms.automatic.
##
## The round (rooms stage 1, moved out of Simulation to make room for K8):
## each night in a bed paid for, anyone with nothing left being treated sent
## home; anyone ambitious and restless may walk out of a bed; anyone in pain
## may walk in; and visitors.
##
## With the switch on:
##   Sister Thole sees to people herself. Each morning, anyone in town after
##       their debrief with a wound, sickness or fatigue on file that heals
##       and that nothing treats yet is looked over (her assessment, free,
##       nobody's order) and treated with the first treatment of theirs that
##       treatments.json marks "automatic" (bed rest, or care where rest does
##       nothing), for no fee: in a bed if one is free, at home at
##       infirmary.home_rest_percent of what it saves if not. Beds are paid
##       for by the night, as before. Nobody refuses, and no treated event is
##       written: it is nobody's order, as bed rest after a walk-in is not.
##   The temple (temple_heal): the desk pays money.temple_heal and every
##       known wound, sickness and fatigue they carry that heals takes half
##       the days it had left, rounded up. Once each.
##   Sent out hurt: someone hurt (not badly) counts cover.hurt_penalty lower
##       in every skill (Cover, hurt_ids). The resolver counts the truth; the
##       dispatch form counts what is on file.
##   The orders she no longer needs are refused: the assessment, and any
##       treatment treatments.json marks "automatic" (she gives it) or
##       "retired" (the temple replaces it). Wardwork, a fitted limb, sitting
##       with someone and the fitness slip ("send them out early") stay.
##
## With the switch off nothing here changes what happened before K8.


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("rooms.automatic"))


## data/reports/automatic_rooms.json.
static func words_of(data: GameData) -> Dictionary:
	return data.reports.get("automatic_rooms", {})


# --- The morning round -------------------------------------------------------


## The infirmary's morning round: beds paid for and freed, anyone who walks
## out, anyone who walks in, with the switch on anyone she sees to herself,
## and visitors.
static func round(sim: Simulation) -> void:
	var nurse := sim._infirmary_keeper()
	if nurse == null:
		return
	tend_beds(sim)
	walk_outs(sim, nurse)
	walk_ins(sim, nurse)
	see_to_the_hurt(sim, nurse)
	visits(sim)


## Each night in a bed is paid for by whoever pays for the treatment. Anyone
## with nothing left being treated goes home.
static func tend_beds(sim: Simulation) -> void:
	for adventurer_id: String in sim.beds.duplicate():
		var adventurer := sim.find_adventurer(adventurer_id)
		if adventurer == null or not adventurer.alive:
			sim.beds.erase(adventurer_id)
			continue
		var staying := false
		for cond: Dictionary in adventurer.conditions:
			if not (cond["treated"] as Array).is_empty() and (Conditions.heals(cond) or int(cond.get("cure_day", 0)) > 0):
				staying = true
		if not staying:
			sim._leave_bed(adventurer)
			sim._log("%s left the infirmary." % adventurer.name)
			continue
		sim.bed_nights += 1
		sim._pay(adventurer.bed_payer, adventurer, sim.tuning.get_int("money.bed_cost_per_day"))


## Someone ambitious and restless may walk out of a bed against her advice.
## She reports it the same day, by name.
static func walk_outs(sim: Simulation, nurse: Staff) -> void:
	var tuning := sim.tuning
	var chance := tuning.get_int("infirmary.walkout_percent")
	if chance <= 0:
		return
	for adventurer_id: String in sim.beds.duplicate():
		var adventurer := sim.find_adventurer(adventurer_id)
		if adventurer.temperament("ambition", tuning) < 60 or adventurer.temperament("discipline", tuning) >= 50:
			continue
		var picker := RandomNumberGenerator.new()
		picker.seed = ("%d|walkout:%s:%d" % [sim.rng_seed, adventurer_id, sim.calendar.day]).hash()
		if picker.randi_range(1, 100) > chance:
			continue
		sim._leave_bed(adventurer)
		if Bias.has(nurse, "walkout_report"):
			sim._log("%s reports that %s walked out of a bed this morning, against her advice." % [sim._name("infirmary_keeper"),
				adventurer.name])
			adventurer.reports.push_front({"day": sim.calendar.day, "kind": "walkout", "by": nurse.short_name,
				"title": "Walked out", "lines": [nurse.line("walkout"), nurse.line("signature")]})


## Anyone in town with something they know hurts may come in on their own:
## likelier the more it hurts, less for the brave, the proud and the short of
## coin. They are assessed without a stamp, and put to bed if one is free.
static func walk_ins(sim: Simulation, nurse: Staff) -> void:
	var tuning := sim.tuning
	var base := tuning.get_int("infirmary.walk_in_percent")
	if base <= 0:
		return
	for adventurer: Adventurer in sim.adventurers:
		if not adventurer.on_roster or not adventurer.alive or adventurer.place != Adventurer.Place.IN_TOWN or adventurer.in_bed:
			continue
		var worst: Dictionary = {}
		for cond: Dictionary in adventurer.conditions:
			if cond["aware"] and Conditions.heals(cond) and int(cond["severity"]) >= 2 and (cond["treated"] as Array).is_empty() \
					and (worst.is_empty() or int(cond["pain"]) > int(worst["pain"])):
				worst = cond
		if worst.is_empty():
			continue
		var chance := base + int(worst["pain"]) * 10 \
			- floori(float(adventurer.temperament("courage", tuning) - 50) / 2.0) \
			- floori(float(adventurer.temperament("ambition", tuning) - 50) / 2.0)
		if sim._payer_for(adventurer, worst) != "desk" and adventurer.coin < tuning.get_int("money.care_cost"):
			chance -= 30
		var picker := RandomNumberGenerator.new()
		picker.seed = ("%d|walk_in:%s:%d" % [sim.rng_seed, adventurer.id, sim.calendar.day]).hash()
		if picker.randi_range(1, 100) > chance:
			continue
		sim._assess(adventurer, nurse, "")
		sim._log("%s came into the infirmary on their own, and %s had a look at them." % [adventurer.name, sim._name("infirmary_keeper")])
		if sim.beds.size() < sim._bed_count() and (sim.data.condition_def(str(worst["id"])).get("treatments", {}) as Dictionary).has("rest"):
			var rest: Dictionary = sim.data.condition_def(str(worst["id"]))["treatments"]["rest"]
			(worst["treated"] as Array).append("rest")
			worst["bonus_left"] = int(worst["bonus_left"]) + int(rest.get("days_saved", 0))
			sim._admit(adventurer, sim._payer_for(adventurer, worst))


## Anyone in a bed may be visited by someone in town who is fond of them,
## which lifts their spirits.
static func visits(sim: Simulation) -> void:
	var tuning := sim.tuning
	for adventurer_id: String in sim.beds:
		var patient := sim.find_adventurer(adventurer_id)
		for visitor: Adventurer in sim.adventurers:
			if visitor == patient or not visitor.is_in_town() or visitor.in_bed:
				continue
			if Chemistry.feeling(visitor, patient, tuning) < tuning.get_float("infirmary.visit_feeling_at"):
				continue
			patient.morale = clampi(patient.morale + tuning.get_int("infirmary.visit_morale"), 0, 100)
			sim._log("%s visited %s in the infirmary." % [visitor.name, patient.name])
			break


# --- Sister Thole sees to them herself (K8) ---------------------------------


## The known wounds, sicknesses and fatigue they carry that heal and that
## nothing treats yet: what she sees to herself.
static func untreated(sim: Simulation, adventurer: Adventurer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cond: Dictionary in adventurer.known_conditions(sim.knowledge):
		if Conditions.is_body(cond) and Conditions.heals(cond) and (cond["treated"] as Array).is_empty() \
				and int(cond.get("cure_day", 0)) == 0:
			out.append(cond)
	return out


## The treatment she gives a condition herself: the first of the condition's
## treatments that treatments.json marks "automatic", or "".
static func treatment_for(data: GameData, cond: Dictionary) -> String:
	for treatment_id: Variant in data.condition_def(str(cond["id"])).get("treatments", {}):
		if bool((data.treatments.get(str(treatment_id), {}) as Dictionary).get("automatic", false)):
			return str(treatment_id)
	return ""


## With the switch on, each morning: everyone in town after their debrief
## with a known wound, sickness or fatigue that heals and that nothing
## treats is looked over and treated (see the head of this file).
static func see_to_the_hurt(sim: Simulation, nurse: Staff) -> void:
	if not on(sim.tuning):
		return
	var words := words_of(sim.data)
	for adventurer: Adventurer in sim.adventurers:
		if not adventurer.on_roster or not adventurer.alive or adventurer.place != Adventurer.Place.IN_TOWN:
			continue
		if untreated(sim, adventurer).is_empty():
			continue
		sim._assess(adventurer, nurse, "")
		var given: Array[String] = []
		var payer := ""
		var in_bed := adventurer.in_bed or sim.beds.size() < sim._bed_count()
		for cond: Dictionary in untreated(sim, adventurer):
			var treatment_id := treatment_for(sim.data, cond)
			if treatment_id.is_empty():
				continue
			var effect: Dictionary = sim.data.condition_def(str(cond["id"]))["treatments"][treatment_id]
			var saved := int(effect.get("days_saved", 0))
			if not in_bed:
				saved = floori(float(saved) * float(sim.tuning.get_int("infirmary.home_rest_percent")) / 100.0)
			(cond["treated"] as Array).append(treatment_id)
			cond["bonus_left"] = int(cond["bonus_left"]) + saved
			given.append(Conditions.label(cond).to_lower())
			if payer.is_empty() or sim._payer_for(adventurer, cond) == "desk":
				payer = sim._payer_for(adventurer, cond)
		if given.is_empty():
			continue
		if in_bed and not adventurer.in_bed:
			sim._admit(adventurer, payer)
		sim._log(str(words.get("seen_to", "")).format({"nurse": nurse.short_name, "name": adventurer.name,
			"conditions": ", ".join(PackedStringArray(given)),
			"where": str(words.get("in_bed" if adventurer.in_bed else "at_home", ""))}))


# --- The temple (K8) -----------------------------------------------------------


## The days a condition has left to heal: one a day, two while a treatment
## still has days to save (Adventurer.heal_one_day).
static func days_left(cond: Dictionary) -> int:
	var left := int(cond["heal_left"])
	return maxi(left - int(cond["bonus_left"]), ceili(float(left) / 2.0))


## What the temple would halve: the known wounds, sicknesses and fatigue they
## carry that heal, that the temple has not halved and that are not already
## being cured.
static func temple_would_halve(sim: Simulation, adventurer: Adventurer) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cond: Dictionary in adventurer.known_conditions(sim.knowledge):
		if Conditions.is_body(cond) and Conditions.heals(cond) and not bool(cond.get("halved", false)) \
				and int(cond.get("cure_day", 0)) == 0 and days_left(cond) > 1:
			out.append(cond)
	return out


## Why the temple cannot be sent for them, or "".
static func temple_refusal(sim: Simulation, adventurer: Adventurer) -> String:
	var refused: Dictionary = words_of(sim.data).get("refused", {})
	if not on(sim.tuning):
		return str(refused.get("off", ""))
	if adventurer == null or not adventurer.is_in_town():
		return str(refused.get("not_here", "")).format({"name": adventurer.name if adventurer != null else ""})
	if temple_would_halve(sim, adventurer).is_empty():
		return str(refused.get("temple_nothing", "")).format({"name": adventurer.name})
	if not sim.money.can_afford(sim.tuning.get_int("money.temple_heal")):
		return str(refused.get("temple_budget", ""))
	return ""


## The action: the temple sees them, paid from the desk budget, and each
## condition it would halve takes half the days it had left, rounded up.
## Free of any stamp or segment.
static func temple_heal(sim: Simulation, adventurer_id: String) -> Dictionary:
	sim._record("temple_heal", [adventurer_id])
	if sim.campaign_over:
		return sim._refuse(Simulation.CAMPAIGN_OVER)
	var adventurer := sim.find_adventurer(adventurer_id)
	var why := temple_refusal(sim, adventurer)
	if not why.is_empty():
		return sim._refuse(why)
	var cost := sim.tuning.get_int("money.temple_heal")
	sim.money.spend(cost)
	sim._current_week().spending += cost
	var halved: Array[String] = []
	for cond: Dictionary in temple_would_halve(sim, adventurer):
		cond["heal_left"] = ceili(float(days_left(cond)) / 2.0)
		cond["bonus_left"] = 0
		cond["halved"] = true
		halved.append(Conditions.label(cond).to_lower())
	adventurer.clear_day = 0
	var words := words_of(sim.data)
	var conditions := ", ".join(PackedStringArray(halved))
	sim._write_event("treated", 1, {adventurer.id: "treated", EventLog.CLERK: "had_them_treated"},
		{"condition": conditions, "words": str(words.get("temple_words", "")), "paid_by": "guild", "at_home": not adventurer.in_bed,
			"treatment": "", "uid": 0})
	sim._react(adventurer, "cared_for")
	sim._log(str(words.get("temple_done", "")).format({"name": adventurer.name, "cost": cost, "conditions": conditions}))
	return sim._done({"adventurer_id": adventurer.id, "spent": cost, "halved": halved.size()})


## The infirmary's view with the switch on: "automatic", the order book's
## note ("note"), and the temple ("temple_heal": {"cost", "text", "people":
## {id: "" if it could be sent for, else why}}). Only what is on file.
static func view(sim: Simulation) -> Dictionary:
	if not on(sim.tuning):
		return {}
	var people := {}
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.is_in_town() and not adventurer.known_conditions(sim.knowledge).is_empty():
			people[adventurer.id] = temple_refusal(sim, adventurer)
	var cost := sim.tuning.get_int("money.temple_heal")
	var words := words_of(sim.data)
	return {"temple_heal": {"cost": cost, "text": str(words.get("temple_text", "")).format({"cost": cost}), "people": people},
		"automatic": true, "note": str(words.get("paper_note", "")).format({"nurse": sim._name("infirmary_keeper")})}


# --- Sent out hurt (K8) -------------------------------------------------------


## The members who count cover.hurt_penalty lower in every skill: those hurt,
## not badly, with the switch on. From the truth when file is null; from what
## is on file otherwise.
static func hurt_ids(members: Array[Adventurer], file: ClerkKnowledge, tuning: Tuning) -> Array[String]:
	var out: Array[String] = []
	if not on(tuning) or tuning.get_int("cover.hurt_penalty") <= 0:
		return out
	for adventurer: Adventurer in members:
		var condition := adventurer.condition if file == null else adventurer.known_condition(file)
		if condition == Adventurer.Condition.HURT:
			out.append(adventurer.id)
	return out


# --- The orders she no longer needs (K8) -----------------------------------------


## Why an order the switch retires is refused, or "" with the switch off or
## for an order it keeps. what: "assess", or a treatment's id.
static func retired(sim: Simulation, what: String) -> String:
	if not on(sim.tuning):
		return ""
	var refused: Dictionary = words_of(sim.data).get("refused", {})
	var nurse := sim._name("infirmary_keeper")
	if what == "assess":
		return str(refused.get("assess", "")).format({"nurse": nurse})
	var how: Dictionary = sim.data.treatments.get(what, {})
	if bool(how.get("automatic", false)):
		return str(refused.get("treat_automatic", "")).format({"nurse": nurse, "treatment": str(how.get("name", what)).to_lower()})
	if bool(how.get("retired", false)):
		return str(refused.get("treat_retired", "")).format({"treatment": str(how.get("name", what)).to_lower()})
	return ""


## The words, and the treatments' flags.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var words := words_of(data)
	for key: String in ["seen_to", "in_bed", "at_home", "temple_text", "temple_words", "temple_done", "paper_note"]:
		if str(words.get(key, "")).strip_edges().is_empty():
			problems.append("automatic_rooms.json needs %s." % key)
	var refused: Variant = words.get("refused", {})
	for key: String in ["off", "not_here", "temple_nothing", "temple_budget", "assess", "treat_automatic", "treat_retired",
			"appraise"]:
		if not refused is Dictionary or str((refused as Dictionary).get(key, "")).strip_edges().is_empty():
			problems.append("automatic_rooms.json's refused needs %s." % key)
	for def: Dictionary in data.conditions.values():
		if Conditions.BODY_KINDS.has(str(def.get("kind", ""))) and def.get("heal_days") != null \
				and treatment_for(data, def).is_empty():
			problems.append("The infirmary gives nothing for %s itself: mark one of its treatments automatic." % str(def.get("id", "?")))
	return problems
