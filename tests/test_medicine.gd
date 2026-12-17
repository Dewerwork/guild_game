extends GutTest
## Medicine and the kit (quest resolution Q6a, MED-1 to MED-7, MED-9, B16 to
## B19): each Medicine level, each healing item with and without Medicine,
## the blessing's moment, one use a layer, who chooses, herbs found and
## spoiling, one thing a member with healing items among them, the kit lent
## and what comes back, the antidote at arrival and the debrief's line.

const H := preload("res://tests/helpers.gd")
const MEDICINE_ON := {"resolution.layers": true, "roll.max_drops_tier": true, "resolution.pooling": true,
	"resolution.hazards": true, "resolution.return": true, "resolution.medicine": true, "sheet.field_min": -3}
## Every field skill at 0, so a test sets the ones it means.
const NONE := {"athletics": 0, "animal_handling": 0, "locks_and_devices": 0, "survival": 0, "medicine": 0,
	"perception": 0, "persuasion": 0, "stealth": 0, "lore": 0, "deception": 0}
## A D-rank job on the North Road (F): two days out, nothing hidden.
const JOB := {"visible_tags": ["heavy_combat"], "distance_days": 2, "road": "north_road"}

var _data: GameData


func before_each() -> void:
	_data = H.content_data(MEDICINE_ON)


func _member(id: String, skills: Dictionary = {}) -> Adventurer:
	var all := NONE.duplicate()
	all.merge(skills, true)
	return Adventurer.from_def(GameData._complete_sheet(H.adventurer(id, "Fighter", "D", {"field_skills": all}),
		_data.classes), _data)


## The context the resolver reads. rolls: {"travel", "main", "return"} and
## any of the hooks the layers read ("encounter" and the like).
func _ctx(members: Array, quest_fields: Dictionary = JOB, rolls: Dictionary = {}, kit: Array = []) -> Dictionary:
	var typed: Array[Adventurer] = []
	typed.assign(members)
	var quest := Quest.from_def(H.quest("q1", quest_fields), _data, 1)
	var talents := Talents.combine(typed, _data)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var layer_rolls := rolls.duplicate(true)
	layer_rolls.erase("main")
	var kit_ids: Array[String] = []
	kit_ids.assign(kit)
	return {"quest": quest, "members": typed, "kit": kit_ids, "talents": talents,
		"extras": Resolver.party_extras(typed, quest, talents, _data), "rival_pairs": 0, "day": 1, "seed": 3,
		"party_id": 1, "main_roll": int(rolls.get("main", 5)), "rng": rng, "onboarding": null, "data": _data,
		"layer_rolls": layer_rolls}


## The state at the end of a layer: fates (anyone not named is unhurt) and
## who carries what.
func _state(ctx: Dictionary, fates: Dictionary = {}, carried: Dictionary = {}) -> Dictionary:
	var all := {}
	for adventurer: Adventurer in ctx["members"]:
		all[adventurer.id] = fates.get(adventurer.id, Outcome.FATE_NONE)
	return {"fates": all, "fatigue": {}, "carried": carried.duplicate(), "spent": {}, "held_back": {}, "dressed": {},
		"herbs": 0, "used": []}


## One end of a layer's treatment. Returns the layer's treated list.
func _treat(ctx: Dictionary, state: Dictionary, layer_name: String = LayerFit.MAIN) -> Array:
	var layer := {"layer": layer_name, "treated": [], "found": []}
	Medicine.treat(layer, ctx, state)
	return layer["treated"]


func _tune(overrides: Dictionary) -> void:
	_data.tuning = _data.tuning.with_overrides(overrides)


## Every main tier as given: its harm, coming home, and nobody dying of it.
func _every_tier(harm: String) -> void:
	var overrides := {"harm.stacked_death_percent": 0}
	for index: int in range(_data.tuning.tiers().size()):
		overrides["tiers.%d.harm" % index] = harm
		overrides["tiers.%d.returns" % index] = true
		overrides["tiers.%d.death_chance_percent" % index] = 0
	_tune(overrides)


func _count(fates: Dictionary, fate: String) -> int:
	return fates.values().filter(func(each: Variant) -> bool: return str(each) == fate).size()


# --- The switch and the pooled rating ---------------------------------------------------


func test_the_switch_needs_pooling() -> void:
	assert_true(Medicine.on(_data.tuning))
	_tune({"resolution.pooling": false})
	assert_false(Medicine.on(_data.tuning), "it reads pooled Medicine and Survival")
	_tune({"resolution.pooling": true, "resolution.medicine": false})
	assert_false(Medicine.on(_data.tuning))


func test_pooled_medicine_comes_from_those_on_their_feet_and_the_surgeons_kit() -> void:
	var ctx := _ctx([_member("a", {"medicine": 2}), _member("b")])
	assert_eq(Medicine.level(ctx, _state(ctx)), 2)
	assert_eq(Medicine.level(ctx, _state(ctx, {"a": Outcome.FATE_BADLY_HURT})), 0, "a badly hurt medic treats nobody")
	assert_eq(Medicine.level(ctx, _state(ctx, {}, {"b": "surgeons_kit"})), 3, "the surgeon's kit is +1 (B16)")
	var plain := _ctx([_member("a"), _member("b")])
	assert_eq(Medicine.level(plain, _state(plain, {}, {"b": "surgeons_kit"})), 1, "the kit alone is Medicine 1")
	assert_eq(Medicine.level(plain, _state(plain, {"b": Outcome.FATE_DEAD}, {"b": "surgeons_kit"})), 0,
		"nobody's kit counts once they are dead")
	var expert := _ctx([_member("a", {"medicine": 3}), _member("b")])
	assert_eq(Medicine.level(expert, _state(expert, {}, {"b": "surgeons_kit"})), 3, "held at pool.max")


# --- Field treatment (MED-2, MED-3) -----------------------------------------------------


func test_medicine_one_dresses_one_hurt_member_a_layer() -> void:
	var ctx := _ctx([_member("a", {"medicine": 1}), _member("b"), _member("c"), _member("d")])
	var state := _state(ctx, {"b": Outcome.FATE_HURT, "c": Outcome.FATE_HURT, "d": Outcome.FATE_BADLY_HURT})
	var treated := _treat(ctx, state)
	assert_eq(treated.size(), 1)
	assert_eq(treated[0], {"layer": LayerFit.MAIN, "by": "a", "item": Medicine.FIELD, "on": "b",
		"from": Outcome.FATE_HURT, "to": Outcome.FATE_HURT, "did": Medicine.DRESS, "shared": false})
	assert_eq(state["dressed"], {"b": true}, "only the lightest injuries: the badly hurt are not dressed")
	_treat(ctx, state, LayerFit.RETURN)
	assert_eq(state["dressed"], {"b": true, "c": true}, "the next layer, the next hurt member")
	assert_eq(state["fates"]["d"], Outcome.FATE_BADLY_HURT)


func test_medicine_two_eases_the_worst_hurt_or_heals_a_hurt_member() -> void:
	var ctx := _ctx([_member("a", {"medicine": 2}), _member("b"), _member("c")])
	var state := _state(ctx, {"b": Outcome.FATE_HURT, "c": Outcome.FATE_BADLY_HURT})
	var treated := _treat(ctx, state)
	assert_eq(treated.size(), 1, "one member")
	assert_eq(str(treated[0]["on"]), "c", "the worst hurt first")
	assert_eq(str(treated[0]["did"]), Medicine.EASE_BADLY)
	assert_eq_deep(state["fates"], {"a": "none", "b": "hurt", "c": "hurt"})
	_treat(ctx, state)
	assert_eq(state["fates"], {"a": "none", "b": "none", "c": "hurt"}, "with nobody badly hurt, a hurt member healed")


func test_medicine_three_treats_two_members() -> void:
	var ctx := _ctx([_member("a", {"medicine": 3}), _member("b"), _member("c"), _member("d")])
	var state := _state(ctx, {"b": Outcome.FATE_BADLY_HURT, "c": Outcome.FATE_BADLY_HURT, "d": Outcome.FATE_HURT})
	var treated := _treat(ctx, state)
	assert_eq(treated.size(), 2)
	assert_eq_deep(state["fates"], {"a": "none", "b": "hurt", "c": "hurt", "d": "hurt"})


func test_medicine_three_may_save_one_life_once_a_quest() -> void:
	var ctx := _ctx([_member("a", {"medicine": 3}), _member("b"), _member("c")])
	_tune({"medicine.save_life_percent": 100})
	var state := _state(ctx)
	var saved := Medicine.save(ctx, state, "b", 3, LayerFit.MAIN)
	assert_eq(str(saved["did"]), Medicine.SAVE_LIFE)
	assert_eq(str(saved["to"]), Outcome.FATE_BADLY_HURT)
	assert_eq(str(saved["item"]), Medicine.FIELD, "by Medicine, not by an item")
	assert_true(Medicine.save(ctx, state, "c", 3, LayerFit.MAIN).is_empty(), "once a quest")
	assert_true(Medicine.save(ctx, _state(ctx), "b", 2, LayerFit.MAIN).is_empty(), "Medicine 2 saves nobody")
	_tune({"medicine.save_life_percent": 0})
	assert_true(Medicine.save(ctx, _state(ctx), "b", 3, LayerFit.MAIN).is_empty())


func test_nobody_on_their_feet_means_no_field_treatment() -> void:
	var ctx := _ctx([_member("a", {"medicine": 3}), _member("b")])
	var state := _state(ctx, {"a": Outcome.FATE_BADLY_HURT, "b": Outcome.FATE_BADLY_HURT})
	assert_eq(_treat(ctx, state).size(), 0)
	assert_eq_deep(state["fates"], {"a": "badly_hurt", "b": "badly_hurt"})


# --- Items (MED-1, MED-4) ------------------------------------------------------------------


func test_each_item_without_medicine() -> void:
	var cases := [
		["field_dressings", Outcome.FATE_HURT, Outcome.FATE_HURT, Medicine.DRESS],
		["splints_and_salve", Outcome.FATE_HURT, Outcome.FATE_NONE, Medicine.HEAL_HURT],
		["healing_draught", Outcome.FATE_BADLY_HURT, Outcome.FATE_HURT, Medicine.EASE_BADLY],
	]
	for case: Array in cases:
		var ctx := _ctx([_member("a"), _member("b")])
		var state := _state(ctx, {"b": case[1]}, {"a": case[0]})
		var treated := _treat(ctx, state)
		assert_eq(treated.size(), 1, case[0])
		assert_eq(str(treated[0]["did"]), case[3], case[0])
		assert_eq(str(treated[0]["item"]), case[0])
		assert_eq(str(state["fates"]["b"]), case[2], case[0])
		assert_true((state["spent"] as Dictionary).has("a"), "%s is used up" % case[0])
		assert_eq_deep(state["used"], [case[0]])
	var ctx := _ctx([_member("a"), _member("b")])
	var state := _state(ctx, {"b": Outcome.FATE_HURT})
	state["herbs"] = 1
	assert_eq(str(_treat(ctx, state)[0]["did"]), Medicine.DRESS, "herbs are as field dressings")
	assert_eq(int(state["herbs"]), 0)
	assert_eq(state["used"], [], "herbs are not the armoury's")


func test_each_item_with_medicine_does_its_stronger_work() -> void:
	var cases := [
		["field_dressings", Outcome.FATE_HURT, Medicine.HEAL_HURT],
		["splints_and_salve", Outcome.FATE_BADLY_HURT, Medicine.HEAL_BADLY],
		["healing_draught", Outcome.FATE_BADLY_HURT, Medicine.HEAL_BADLY],
	]
	for case: Array in cases:
		var ctx := _ctx([_member("a", {"medicine": 1}), _member("b")])
		var state := _state(ctx, {"b": case[1]}, {"a": case[0]})
		var treated := _treat(ctx, state)
		assert_eq(str(treated[treated.size() - 1]["did"]), case[2], case[0])
		assert_eq(str(state["fates"]["b"]), Outcome.FATE_NONE, "%s heals b" % case[0])
	var ctx := _ctx([_member("a", {"medicine": 1}), _member("b")])
	var state := _state(ctx, {"b": Outcome.FATE_HURT})
	state["herbs"] = 1
	_treat(ctx, state)
	assert_eq(str(state["fates"]["b"]), Outcome.FATE_NONE, "herbs as field dressings, doubled")


func test_tea_takes_hard_goings_fatigue_off_one_member_or_two_with_medicine() -> void:
	var hard := _data.tuning.get_int("fatigue.hard_going")
	for rating: int in [0, 1]:
		var ctx := _ctx([_member("a", {"medicine": rating}), _member("b"), _member("c")])
		var state := _state(ctx, {}, {"a": "restorative_tea"})
		state["fatigue"] = {"b": hard, "c": hard + 5}
		var treated := _treat(ctx, state)
		if rating == 0:
			assert_eq(treated.size(), 1)
			assert_eq(state["fatigue"], {"b": hard, "c": 5}, "the most tired first")
		else:
			assert_eq(treated.size(), 2, "shared between two")
			assert_true(bool(treated[1]["shared"]))
			assert_eq_deep(state["fatigue"], {"c": 5})
		assert_eq_deep(state["used"], ["restorative_tea"])


func test_tea_waits_while_anything_else_helps_someone_hurt() -> void:
	var ctx := _ctx([_member("a"), _member("b"), _member("c")])
	var state := _state(ctx, {"c": Outcome.FATE_HURT}, {"a": "restorative_tea", "b": "field_dressings"})
	state["fatigue"] = {"b": 10}
	var treated := _treat(ctx, state)
	assert_eq(str(treated[0]["item"]), "field_dressings")
	assert_false((state["spent"] as Dictionary).has("a"))


func test_the_worst_hurt_first_with_what_does_most_and_the_cheapest_of_those() -> void:
	var ctx := _ctx([_member("a"), _member("b"), _member("c"), _member("d")])
	var state := _state(ctx, {"c": Outcome.FATE_HURT, "d": Outcome.FATE_BADLY_HURT},
		{"a": "field_dressings", "b": "splints_and_salve"})
	var treated := _treat(ctx, state)
	assert_eq(str(treated[0]["on"]), "c", "nothing carried helps d without Medicine, so the next worst")
	assert_eq(str(treated[0]["item"]), "splints_and_salve", "healing beats dressing")
	var tie := _state(ctx, {"c": Outcome.FATE_HURT}, {"a": "field_dressings"})
	tie["herbs"] = 1
	assert_eq(str(_treat(ctx, tie)[0]["item"]), "gathered_herbs", "the cheapest of two that do as much: herbs are free")


func test_one_item_a_layer_unless_tuned() -> void:
	var ctx := _ctx([_member("a"), _member("b"), _member("c"), _member("d")])
	var fates := {"c": Outcome.FATE_BADLY_HURT, "d": Outcome.FATE_BADLY_HURT}
	var carried := {"a": "healing_draught", "b": "healing_draught"}
	var state := _state(ctx, fates, carried)
	assert_eq(_treat(ctx, state).size(), 1)
	assert_eq_deep(state["used"], ["healing_draught"])
	_tune({"kit.uses_per_layer": 2})
	var both := _state(ctx, fates, carried)
	assert_eq(_treat(ctx, both).size(), 2)
	assert_eq_deep(both["fates"], {"a": "none", "b": "none", "c": "hurt", "d": "hurt"})


func test_who_chooses_is_the_best_medicine_or_else_the_most_hurt() -> void:
	var ctx := _ctx([_member("a"), _member("b", {"medicine": 1}), _member("c", {"medicine": 2})])
	assert_eq(Medicine.chooser(ctx, _state(ctx)), "c")
	assert_eq(Medicine.chooser(ctx, _state(ctx, {"c": Outcome.FATE_BADLY_HURT})), "b", "the badly hurt have no say")
	var plain := _ctx([_member("a"), _member("b"), _member("c")])
	assert_eq(Medicine.chooser(plain, _state(plain, {"b": Outcome.FATE_HURT, "c": Outcome.FATE_BADLY_HURT})), "c")
	var state := _state(plain, {"b": Outcome.FATE_BADLY_HURT}, {"a": "healing_draught"})
	assert_eq(str(_treat(plain, state)[0]["by"]), "b")


func test_nothing_carried_by_the_dead_or_those_held_back_is_used() -> void:
	var ctx := _ctx([_member("a"), _member("b"), _member("c")])
	var state := _state(ctx, {"a": Outcome.FATE_DEAD, "c": Outcome.FATE_BADLY_HURT}, {"a": "healing_draught"})
	assert_eq(_treat(ctx, state).size(), 0)
	state = _state(ctx, {"c": Outcome.FATE_BADLY_HURT}, {"a": "healing_draught"})
	state["held_back"] = {"a": LayerFit.TRAVEL}
	assert_eq(_treat(ctx, state).size(), 0)


# --- The blessing (MED-6) ------------------------------------------------------------------


func test_the_blessing_is_never_chosen_and_works_when_someone_would_die() -> void:
	var ctx := _ctx([_member("a"), _member("b"), _member("c")])
	var state := _state(ctx, {"c": Outcome.FATE_BADLY_HURT}, {"a": "temple_blessing"})
	state["harm_layer"] = {}
	state["stack"] = RandomNumberGenerator.new()
	assert_eq(_treat(ctx, state).size(), 0, "nobody chooses it")
	var layer := {"layer": LayerFit.MAIN, "tier": {"returns": true}, "treated": []}
	Resolver._stack(state, {"b": Outcome.FATE_DEAD}, ctx, layer, ["heavy_combat"])
	assert_eq(str(state["fates"]["b"]), Outcome.FATE_BADLY_HURT)
	assert_eq(str(layer["treated"][0]["did"]), Medicine.SAVE_LIFE)
	assert_eq(str(layer["treated"][0]["by"]), "a")
	assert_eq_deep(state["used"], ["temple_blessing"])
	Resolver._stack(state, {"c": Outcome.FATE_DEAD}, ctx, layer, ["heavy_combat"])
	assert_eq(str(state["fates"]["c"]), Outcome.FATE_DEAD, "once")


func test_the_blessing_saves_its_own_carrier_but_not_a_party_that_never_comes_home() -> void:
	var ctx := _ctx([_member("a"), _member("b")])
	var state := _state(ctx, {}, {"a": "temple_blessing"})
	state["harm_layer"] = {}
	state["stack"] = RandomNumberGenerator.new()
	Resolver._stack(state, {"a": Outcome.FATE_DEAD}, ctx, {"layer": LayerFit.MAIN, "tier": {"returns": false},
		"treated": []}, [])
	assert_eq(str(state["fates"]["a"]), Outcome.FATE_DEAD, "nobody comes home to be saved")
	state = _state(ctx, {}, {"a": "temple_blessing"})
	state["harm_layer"] = {}
	state["stack"] = RandomNumberGenerator.new()
	Resolver._stack(state, {"a": Outcome.FATE_DEAD}, ctx, {"layer": LayerFit.MAIN, "tier": {"returns": true},
		"treated": []}, [])
	assert_eq(str(state["fates"]["a"]), Outcome.FATE_BADLY_HURT)


# --- Herbs (MED-5) --------------------------------------------------------------------------


func test_herbs_are_found_on_a_wilderness_road_by_a_party_pooling_survival_two() -> void:
	for case: Array in [[2, ["wilderness"], 1], [1, ["wilderness"], 0], [3, [], 0]]:
		var state := {"herbs": 0}
		var layer := {"layer": LayerFit.TRAVEL, "fit": {"pools": {"survival": case[0]}}, "found": []}
		Medicine.gather(layer, case[1], _data, state)
		assert_eq(int(state["herbs"]), case[2], str(case))
		assert_eq((layer["found"] as Array).size(), case[2])


func test_herbs_found_on_both_roads_come_home_when_nobody_needs_them() -> void:
	var job := {"visible_tags": ["wilderness"], "distance_days": 2, "road": "fenn_road"}
	var ctx := _ctx([_member("a", {"survival": 2}), _member("b")], job,
		{"travel": 1, "main": 1, "return": 1, "encounter": false})
	var result := Resolver.resolve(ctx)
	assert_eq(int(result["medicine"]["herbs"]), 2, "one bundle a road layer")
	assert_eq(str(result["layers"][0]["found"][0]["item"]), "gathered_herbs")


func test_herbs_carried_home_spoil_after_a_week() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], MEDICINE_ON)
	var party := Party.new()
	party.id = 99
	party.medicine = {"herbs": 1, "used": []}
	Medicine.settle_kit(sim, party)
	var entry: Dictionary = sim.armoury.back()
	assert_eq(str(entry["item"]), "gathered_herbs")
	assert_eq(str(entry["room"]), "counter")
	assert_eq(int(entry["spoils_day"]), sim.calendar.day + 7)
	H.end_days(sim, 6)
	assert_ne(H.stored_uid(sim, "gathered_herbs"), -1, "still good on day six")
	H.end_days(sim, 1)
	assert_eq(H.stored_uid(sim, "gathered_herbs"), -1, "gone on day seven")


# --- Healing leaves soak (B16) ----------------------------------------------------------


func test_the_draught_no_longer_soaks_with_medicine_on() -> void:
	_every_tier("one_hurt")
	var here := {"visible_tags": ["heavy_combat"], "distance_days": 0}
	var on := Resolver.resolve(_ctx([_member("a")], here, {"main": 5}, ["healing_draught"]))
	assert_eq(int(on["soaked"]), 0)
	assert_eq(str(on["fates"]["a"]), Outcome.FATE_HURT, "a draught eases the badly hurt; a hurt member keeps it")
	assert_eq_deep(on["medicine"]["used"], [])
	_tune({"resolution.medicine": false})
	var off := Resolver.resolve(_ctx([_member("a")], here, {"main": 5}, ["healing_draught"]))
	assert_eq(int(off["soaked"]), 1, "with medicine off it soaks, as before")
	assert_false(off.has("medicine"))


# --- By hand: the done when (11.6) ------------------------------------------------------


func test_a_medic_and_two_draughts_bring_fewer_home_badly_hurt_from_a_bad_job() -> void:
	# The work goes badly (every tier at Retreat and below hurts everyone
	# badly); the road home goes well.
	var overrides := {"harm.stacked_death_percent": 0}
	var tiers := _data.tuning.tiers()
	for index: int in range(tiers.size()):
		var floor_margin: Variant = tiers[index].get("min_margin")
		var bad := floor_margin == null or int(floor_margin) < 0
		overrides["tiers.%d.harm" % index] = "all_badly_hurt" if bad else "none"
		overrides["tiers.%d.returns" % index] = true
		overrides["tiers.%d.death_chance_percent" % index] = 0
	_tune(overrides)
	var rolls := {"travel": 1, "main": 100, "return": 1, "encounter": false}
	var without := Resolver.resolve(_ctx([_member("a"), _member("b"), _member("c"), _member("d")], JOB, rolls))
	var ctx := _ctx([_member("a", {"medicine": 2}), _member("b"), _member("c"), _member("d")], JOB, rolls,
		["healing_draught", "healing_draught"])
	ctx["carried"] = {"b": "healing_draught", "c": "healing_draught"}
	var with_kit := Resolver.resolve(ctx)
	assert_eq(_count(without["fates"], Outcome.FATE_BADLY_HURT), 4, "without, all four come home badly hurt")
	assert_lt(_count(with_kit["fates"], Outcome.FATE_BADLY_HURT), 2, "with, fewer than two")
	assert_eq(with_kit["medicine"]["used"], ["healing_draught", "healing_draught"], "both draughts used")
	var treated: Array = with_kit["medicine"]["treated"]
	assert_true(treated.any(func(entry: Dictionary) -> bool: return str(entry["item"]) == Medicine.FIELD),
		"and the medic treated someone on the road home")


# --- In the guild: the kit lent and what comes back (MED-6, MED-9) --------------------


func _sim(quest_fields: Dictionary = JOB, members: Array = ["a1"]) -> Simulation:
	var list: Array = []
	for member_id: Variant in members:
		list.append(H.adventurer(str(member_id), "Fighter", "D", {"field_skills": NONE.duplicate()}))
	var settings := MEDICINE_ON.duplicate()
	settings["harm.stacked_death_percent"] = 0
	return H.quiet_sim(quest_fields, list, settings)


func _send(sim: Simulation, members: Array, margins: Dictionary, kit: Array) -> Party:
	H.post(sim, "q1", "D", members.size())
	H.force_margins(sim, "q1", members, margins, kit)
	H.force_encounter(sim, false)
	var sent := H.send(sim, "q1", members, kit)
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	return sim.find_party(int(sent.get("party_id", 0)))


func test_a_healing_item_is_one_members_one_thing_and_is_lent() -> void:
	var sim := _sim()
	var draught := H.stock(sim, "healing_draught")
	var dressings := H.stock(sim, "field_dressings")
	H.post(sim, "q1", "D", 1)
	var refused := sim.dispatch("q1", ["a1"], [draught, dressings])
	assert_false(bool(refused["ok"]), "one thing each, healing items included")
	sim = _sim()
	draught = H.stock(sim, "healing_draught")
	var party := _send(sim, ["a1"], {"travel": 20, "main": 20, "return": 20}, [draught])
	assert_eq(int(sim.find_stored(draught)["lent"]), party.id, "lent, as gear is")
	H.end_days_until(sim, party.return_day)
	var back := sim.find_stored(draught)
	assert_false(back.is_empty(), "unused, it comes back")
	assert_eq(int(back["lent"]), 0)
	assert_eq(str(back["room"]), "counter")


func test_what_was_used_is_gone_from_the_armoury_and_on_the_dispatch_record() -> void:
	var sim := _sim()
	var dressings := H.stock(sim, "field_dressings")
	var party := _send(sim, ["a1"], {"travel": 20, "main": 5, "return": 20}, [dressings])
	assert_eq(str(party.fates["a1"]), Outcome.FATE_HURT)
	assert_eq_deep(party.medicine["used"], ["field_dressings"])
	assert_eq_deep(party.medicine["dressed"], ["a1"])
	assert_eq(str(party.medicine["treated"][0]["did"]), Medicine.DRESS)
	H.end_days_until(sim, party.return_day)
	assert_true(sim.find_stored(dressings).is_empty(), "used up")


func test_a_dressed_member_heals_in_half_the_time() -> void:
	var lefts: Array[int] = []
	for carry: bool in [false, true]:
		var sim := _sim()
		var kit: Array = [H.stock(sim, "field_dressings")] if carry else []
		var party := _send(sim, ["a1"], {"travel": 20, "main": 5, "return": 20}, kit)
		H.end_days_until(sim, party.return_day)
		var total := 0
		for cond: Dictionary in sim.find_adventurer("a1").conditions:
			if Conditions.heals(cond):
				total += int(cond["heal_left"])
		lefts.append(total)
	assert_gt(lefts[0], 1, "the wound takes a while undressed")
	assert_eq(lefts[1], maxi(1, (lefts[0] + 1) / 2), "dressed, half")


func test_with_medicine_on_a_medic_no_longer_takes_a_day_off_at_home() -> void:
	# Everyone comes back badly hurt from the work, so nobody is on their feet
	# to treat anyone on the road: only the day off at home differs.
	var totals: Array[int] = []
	for switch: bool in [false, true]:
		var list := [H.adventurer("a1", "Fighter", "D", {"field_skills": NONE.duplicate()}),
			H.adventurer("a2", "Cleric", "D", {"field_skills": NONE.merged({"medicine": 3}, true)})]
		var settings := MEDICINE_ON.duplicate()
		settings["resolution.medicine"] = switch
		settings["harm.stacked_death_percent"] = 0
		settings["field_skills.expert_at"] = 3
		for index: int in range(_data.tuning.tiers().size()):
			settings["tiers.%d.harm" % index] = "all_badly_hurt"
			settings["tiers.%d.returns" % index] = true
			settings["tiers.%d.death_chance_percent" % index] = 0
		var sim := H.quiet_sim({"visible_tags": ["heavy_combat"], "distance_days": 0}, list, settings)
		var party := _send(sim, ["a1", "a2"], {"main": 5}, [])
		assert_eq(_count(party.fates, Outcome.FATE_BADLY_HURT), 2)
		H.end_days_until(sim, party.return_day)
		var total := 0
		for member_id: String in ["a1", "a2"]:
			for cond: Dictionary in sim.find_adventurer(member_id).conditions:
				if Conditions.heals(cond):
					total += int(cond["heal_left"])
		totals.append(total)
	assert_gt(totals[1], totals[0], "field treatment on the road replaces the medic's day off at home (MED-2)")


func test_an_antidote_halves_a_sickness_or_with_medicine_takes_it_away() -> void:
	for did: String in [Medicine.PURGE_HALF, Medicine.PURGE]:
		var sim := _sim()
		var adventurer := sim.find_adventurer("a1")
		var party := Party.new()
		party.id = 99
		party.fates = {"a1": Outcome.FATE_HURT}
		party.medicine = {"treated": [], "used": [], "dressed": [], "herbs": 0,
			"on_arrival": [{"item": "purging_salts", "did": did, "by": "a1"}]}
		var wound := adventurer.add_condition(_data.condition_def("deep_cut"), "body", 1, "quest:99")
		var sick := adventurer.add_condition(_data.condition_def("poisoning"), "body", 1, "quest:99")
		var gained: Array[Dictionary] = [wound, sick]
		var wound_left := int(wound["heal_left"])
		Medicine.after_trip(sim, party, adventurer, gained)
		if did == Medicine.PURGE_HALF:
			assert_eq(int(sick["heal_left"]), 3, "five days, halved and rounded up")
		else:
			assert_true(adventurer.find_condition(int(sick["uid"])).is_empty(), "not gained at all")
		assert_eq(int(wound["heal_left"]), wound_left, "a wound is not the antidote's")
		assert_eq_deep(party.medicine["used"], ["purging_salts"])
		assert_eq(str(party.medicine["treated"][0]["layer"]), Medicine.AT_HOME)
		assert_eq(str(party.medicine["treated"][0]["condition"]), "poisoning")


func test_an_unused_antidote_comes_back() -> void:
	var sim := _sim()
	var salts := H.stock(sim, "purging_salts")
	var party := _send(sim, ["a1"], {"travel": 20, "main": 20, "return": 20}, [salts])
	assert_eq(party.medicine["on_arrival"], [{"item": "purging_salts", "did": Medicine.PURGE_HALF, "by": "a1"}],
		"waiting for the conditions")
	H.end_days_until(sim, party.return_day)
	assert_eq(int(sim.find_stored(salts)["lent"]), 0, "nobody sick: back on the counter")


# --- Stock, traders and the switch --------------------------------------------------------


func test_the_starting_armoury_gains_cheap_healing_items_with_medicine_on() -> void:
	var on := _sim()
	assert_ne(H.stored_uid(on, "field_dressings"), -1)
	assert_ne(H.stored_uid(on, "restorative_tea"), -1)
	var off := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
	assert_eq(H.stored_uid(off, "field_dressings"), -1, "with it off, the armoury as before")


func test_the_draught_is_worth_forty_with_medicine_on_and_twenty_five_off() -> void:
	var draught := _data.item_def("healing_draught")
	assert_eq(Market.value_of(draught, _data.tuning), 40.0, "MED-4")
	assert_eq(Market.value_of(_data.item_def("field_dressings"), _data.tuning), 2.0, "the rest have one value")
	_tune({"items.alchemy": true, "items.reading": true, "items.enchant": true})
	assert_eq(Market.value_of(draught, _data.tuning), 69.0, "with the bench, what goes into it and a quarter (K-67)")
	assert_eq(Market.value_of(_data.item_def("field_dressings"), _data.tuning), 25.0, "and the dressings too")
	_tune({"resolution.medicine": false})
	assert_eq(Market.value_of(draught, _data.tuning), 25.0, "with it off, as before")


func test_the_apothecary_sells_the_new_items_only_with_medicine_on() -> void:
	for switch: bool in [true, false]:
		var settings := MEDICINE_ON.duplicate()
		settings["resolution.medicine"] = switch
		var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], settings)
		var trader: Market.Trader = null
		for each: Market.Trader in sim.traders:
			if each.id == "t_apothecary":
				trader = each
		var draw := RandomNumberGenerator.new()
		draw.seed = 7
		DeskVisits.open_trader_visit(sim, trader, draw)
		var goods: Array = trader.stock.map(func(entry: Dictionary) -> String: return str(entry["item"]))
		assert_eq(goods.has("field_dressings"), switch, "dressings on the shelf: %s" % switch)
		assert_true(goods.has("healing_draught"), "the draught either way")


func test_with_the_switch_off_nobody_is_treated() -> void:
	_tune({"resolution.medicine": false})
	_every_tier("one_badly_hurt")
	var here := {"visible_tags": ["heavy_combat"], "distance_days": 0}
	var result := Resolver.resolve(_ctx([_member("a", {"medicine": 3}), _member("b")], here, {"main": 5}))
	assert_eq((result["layers"][0]["treated"] as Array).size(), 0)
	assert_eq(_count(result["fates"], Outcome.FATE_BADLY_HURT), 1)


# --- The debrief (MED-9) ------------------------------------------------------------------


func test_the_debrief_tells_each_item_used() -> void:
	var party := Party.new()
	party.carried = {"a": "healing_draught", "b": "healing_draught", "c": "restorative_tea"}
	party.medicine = {"treated": [
		{"layer": LayerFit.MAIN, "by": "a", "item": Medicine.FIELD, "on": "b", "did": Medicine.DRESS, "shared": false},
		{"layer": LayerFit.MAIN, "by": "a", "item": "healing_draught", "on": "b", "did": Medicine.EASE_BADLY, "shared": false},
		{"layer": LayerFit.RETURN, "by": "a", "item": "healing_draught", "on": "c", "did": Medicine.EASE_BADLY, "shared": false},
		{"layer": LayerFit.TRAVEL, "by": "a", "item": "restorative_tea", "on": "a", "did": Medicine.REST_TWO, "shared": false},
		{"layer": LayerFit.TRAVEL, "by": "a", "item": "restorative_tea", "on": "b", "did": Medicine.REST_TWO, "shared": true},
	]}
	var names := {"a": "Tamsin", "b": "Bram", "c": "Hob"}
	var lines := Medicine.used_lines(party, _data, func(member_id: String) -> String: return str(names[member_id]))
	assert_eq(lines, [
		"We used a draught on Bram at the job.",
		"We used the last draught on Hob on the way home.",
		"Tamsin and Bram had the tea on the road out, and kept walking.",
	])
	var talk := DebriefTalk.new(_data, party, Quest.new(), [], null)
	assert_true(talk.pred_used_kit(true))
	party.medicine = {}
	assert_true(talk.pred_used_kit(false))


# --- Data -------------------------------------------------------------------------------------


func test_the_healing_items_are_valid_and_their_problems_are_named() -> void:
	assert_eq_deep(Medicine.validate(_data), [])
	var items: Dictionary = _data.items.duplicate(true)
	items["healing_draught"]["heals"] = "fly"
	items["field_dressings"]["used_line"] = "We used {what} on {on}."
	items["surgeons_kit"]["medicine_bonus"] = -1
	items["boar_spear"]["heals"] = Medicine.DRESS
	_data.items = items
	var problems := Medicine.validate(_data)
	for expected: String in ["healing_draught's heals", "{what}", "medicine_bonus -1", "boar_spear heals, but"]:
		assert_true(problems.any(func(problem: String) -> bool: return problem.contains(expected)), expected)


func test_traders_may_only_hold_goods_back_for_a_resolution_switch() -> void:
	assert_eq_deep(_data._validate_traders(), [])
	_data.traders[1]["sells"].append({"item": "field_dressings", "min_standing": 0, "needs": "fit.bogus"})
	_data.traders[1]["sells"].append({"item": "gathered_herbs", "min_standing": 0})
	var problems := _data._validate_traders()
	assert_eq(problems.size(), 2, str(problems))
