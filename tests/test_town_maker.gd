extends GutTest
## The town (town-build-brief 7.4, 7.5): TownMaker makes it once, when a
## campaign starts, from the content and the seed. The same seed gives the same
## town; a save and a load give the same town, made people included, even if
## the templates change; it holds town.size people; every adventurer has
## someone in town who would come to the desk for them; each tie gives both
## sides a starting liking that does not drift; and no made name breaks rule 6.

const H := preload("res://tests/helpers.gd")


## Each townsperson as plain data: who they are, and their feelings.
func _town(sim: Simulation) -> Array:
	var out: Array = []
	for person: Townsperson in sim.town.values():
		out.append([person.id, person.name, person.people, person.age, person.work, person.lives_at, person.works_at,
			person.ties, person.roles, person.made, person.relations, person.liking_start, person.sheet.get("temperament")])
	return out


func test_the_same_seed_gives_the_same_town() -> void:
	var data := H.content_data()
	assert_eq(_town(Simulation.new(data, 1234)), _town(Simulation.new(data, 1234)))
	assert_ne(_town(Simulation.new(data, 1234)), _town(Simulation.new(data, 99)), "and another seed another")


func test_the_town_holds_town_size_people_written_first() -> void:
	var data := H.content_data()
	var sim := Simulation.new(data, 1234)
	var in_town := sim.town.values().filter(func(person: Townsperson) -> bool: return person.reach == "town")
	assert_eq(in_town.size(), sim.tuning.get_int("town.size"), "town.size counts those who live in town")
	assert_eq(sim.town.size() - in_town.size(), 37, "and the clients in the country are in the list besides")
	var ids: Array = sim.town.keys()
	for i: int in range(data.townsfolk.size()):
		assert_eq(ids[i], data.townsfolk[i]["id"], "the written people first, in order")
		assert_true((sim.town[ids[i]] as Townsperson).made.is_empty(), "with no made record")
	for id: String in ids.slice(data.townsfolk.size()):
		var person: Townsperson = sim.town[id]
		assert_false(person.made.is_empty(), "%s was made" % id)
		assert_eq(person.sheet, person.made, "and their record is their sheet")
		assert_eq(person.ties.size(), 1, "%s is tied to the one they were made round" % id)
		assert_not_null(People.find(sim, str(person.ties[0]["to"])), "who is someone")
		for trait_name: String in GameData.TEMPERAMENT:
			assert_almost_eq(person.temperament(trait_name, sim.tuning), sim.tuning.get_int("temperament.default"),
				sim.tuning.get_int("town.temperament_spread"), "%s's %s is drawn about the default" % [id, trait_name])


## Nobody is made round a client in the country: they are no anchor.
func test_everyone_in_town_has_a_tie_and_every_adventurer_someone_in_town() -> void:
	var sim := Simulation.new(H.content_data(), 1234)
	var close := {}
	for person: Townsperson in sim.town.values():
		if person.reach == "country":
			continue
		assert_false(person.ties.is_empty(), "%s has a tie" % person.id)
		for tie: Dictionary in person.ties:
			if TownMaker.CLOSE.has(str(tie["kind"])):
				close[str(tie["to"])] = true
	for adventurer: Adventurer in sim.adventurers:
		assert_true(close.has(adventurer.id), "%s has someone in town who would come to the desk for them" % adventurer.id)


func test_the_people_the_quests_mention_live_in_town() -> void:
	var sim := Simulation.new(H.content_data(), 1234)
	var made_as := {}
	for person: Townsperson in sim.town.values():
		if not person.made.is_empty():
			var key := "%s %s" % [person.made["about"], person.ties[0]["to"]]
			made_as[key] = int(made_as.get(key, 0)) + 1
	assert_eq(made_as.get("the cooper cedric_vane", 0), 1, "the cooper who owes the wine merchant (q012)")
	assert_eq(made_as.get("the grandmother tilly_brook", 0), 1, "Tilly Brook's grandmother (q007)")
	assert_eq(made_as.get("the sexton brother_cuthbert", 0), 1, "the sexton of St Bride's (q009)")
	assert_eq(made_as.get("the son elspeth_pike", 0), 1, "the son who saw the feathers (q035)")
	var sons := 0
	for person: Townsperson in sim.town.values():
		if str(person.made.get("about", "")) == "the cooper's son":
			sons += 1
			assert_eq(person.name.get_slice(" ", 1), People.find(sim, str(person.ties[0]["to"])).name.get_slice(" ", 1),
				"a son has his father's name")
	assert_eq(sons, 3, "and his three large sons")


func test_a_tie_gives_both_sides_a_liking_by_its_kind_that_does_not_drift() -> void:
	var sim := Simulation.new(H.content_data(), 1234)
	var hal := sim.find_adventurer("hal_dray")
	var mags: Townsperson = sim.town["mags_dray"]
	var kin := sim.tuning.get_int("town.tie_liking.kin")
	assert_eq(int(mags.relations[hal.id]["liking"]), kin, "the townsperson's side")
	assert_eq(int(hal.relations[mags.id]["liking"]), kin, "and the adventurer's, where gossip's checks see it")
	assert_eq(int(hal.liking_start[mags.id]), kin)
	var rival := sim.tuning.get_int("town.tie_liking.rival")
	assert_eq(int(sim.find_adventurer("isaura_vell").relations["master_ambrel"]["liking"]), rival)
	assert_eq(int((sim.town["brother_anselm"] as Townsperson).relations["margery_thole"]["liking"]),
		sim.tuning.get_int("town.tie_liking.friend"), "a tie to staff gives feelings too")
	assert_true(sim.relations.pair_of(hal.id, mags.id).is_empty(), "no pair record with a townsperson")
	H.end_days(sim, 15)
	assert_eq(int(hal.relations[mags.id]["liking"]), kin, "two weeks on, it has not drifted")
	assert_eq(int(hal.relations[mags.id]["trust"]), sim.tuning.get_int("relations.trust_start"))


## A client in the country is nobody's source until the region (design 1.2).
func test_no_two_possible_sources_share_a_first_name() -> void:
	var sim := Simulation.new(H.content_data(), 1234)
	var seen := {}
	var names: Array[String] = []
	for person: Person in People.everyone(sim):
		if not (person is Townsperson and (person as Townsperson).reach == "country"):
			names.append(person.name)
	for full: String in names:
		var first := Townsfolk.first_name(full)
		assert_false(seen.has(first), "%s and %s share the first name %s" % [seen.get(first, ""), full, first])
		seen[first] = full


func test_a_save_and_a_load_give_the_same_town_even_on_new_templates() -> void:
	var sim := Simulation.new(H.content_data(), 1234)
	H.end_days(sim, 3)
	var saved := sim.snapshot()
	assert_eq((saved["town"] as Dictionary).size(), sim.town.size())
	for id: String in saved["town"]:
		var written := ((saved["town"][id] as Dictionary).get("made", {}) as Dictionary).is_empty()
		assert_eq(written, sim.data.townsperson_def(id).size() > 0, "%s: only a made person's record is saved" % id)
	var back := Simulation.from_save(H.content_data(), saved)
	assert_eq(_town(back), _town(sim))
	assert_eq(back.snapshot(), saved, "and saves the same again")
	var other := H.content_data()
	other.town_names = {"peoples": {"Human": {"man": ["Zed"], "woman": ["Zara"], "family": ["Zoller"]}}}
	other.town_households = {}
	assert_eq(_town(Simulation.from_save(other, saved)), _town(sim), "the made people are as saved, whatever the templates say now")
	assert_ne(_town(Simulation.new(other, 1234)), _town(sim), "though a new campaign on them differs")


func test_a_save_from_before_the_town_gains_the_town_its_seed_makes() -> void:
	var sim := Simulation.new(H.content_data(), 1234)
	var saved := sim.snapshot()
	saved.erase("town")
	var back := Simulation.from_save(H.content_data(), saved)
	assert_eq(_town(back), _town(sim))
	assert_eq(int(back.find_adventurer("hal_dray").relations["mags_dray"]["liking"]), sim.tuning.get_int("town.tie_liking.kin"))


func test_with_many_adventurers_each_still_gains_someone_and_names_last() -> void:
	var adventurers: Array = []
	for i: int in range(80):
		adventurers.append(H.adventurer("a%d" % i, "Fighter", "D", {"name": "Adventurer %d" % i}))
	var data := H.custom_data([H.quest("q1")], adventurers)
	data.town_names = {"peoples": {"Human": {"man": ["Abel", "Adam"], "woman": ["Alice"], "family": ["Baker"]}}}
	var sim := Simulation.new(data, 7)
	var tied := {}
	for person: Townsperson in sim.town.values():
		for tie: Dictionary in person.ties:
			tied[str(tie["to"])] = true
	for i: int in range(80):
		assert_true(tied.has("a%d" % i), "a%d has someone" % i)
	assert_gt(sim.town.size(), sim.tuning.get_int("town.size"), "the town grows past its size for them")


func test_the_templates_are_checked() -> void:
	var data := H.content_data()
	assert_eq(TownMaker.validate(data), [] as Array[String], "the real templates and names")
	var bad := H.content_data()
	bad.town_households = bad.town_households.duplicate(true)
	var member: Dictionary = bad.town_households["households"][0]["members"][0]
	member["kind"] = "lodger"
	member["lives"] = "moon"
	bad.town_households["for_adventurers"] = [{"as": "x", "gender": "drawn", "age": [20, 30], "kind": "sweetheart",
		"words": "{their} love", "work": "baker"}]
	bad.town_households["named_in_quests"][0]["anchor"] = "nobody"
	var problems := TownMaker.validate(bad)
	assert_has(problems, "Household married: the tie's kind is lodger; a tie is one of %s." % ", ".join(Townsfolk.TIE_KINDS))
	assert_has(problems, "Household married lives at moon, which is not a place.")
	assert_has(problems, "households.json needs a tie for an adventurer that suits anyone, not only a sweetheart.")
	assert_has(problems, "The person quest q012 mentions is made round nobody, who is no townsperson.")
	bad.town_names = {}
	assert_has(TownMaker.validate(bad), "names.json needs Human names for man.")
