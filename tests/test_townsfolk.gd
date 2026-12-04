extends GutTest
## Townsfolk (TWN-1, TWN-2): one record per file in data/townsfolk/, checked by
## Townsfolk.validate with a plain message for each kind of mistake. Everyone
## is tied to someone the game knows, by a kind of tie the game knows. Roles,
## reach and the trader a tradesperson is are checked, and no two people who
## can be a rumour's source share a first name (town-build-brief 7.3).

const H := preload("res://tests/helpers.gd")

const TOWN := {"id": "town", "name": "Town", "kind": "town", "in": "", "home": true, "meets": 3, "about": "The town."}
const FARM := {"id": "farm", "name": "Farm", "kind": "wild", "in": "", "home": false, "meets": 2, "about": "Out of town."}
const SQUARE := {"id": "square", "name": "Square", "kind": "district", "in": "town", "home": false, "meets": 4, "about": "In town."}


func _person(id: String, fields: Dictionary = {}) -> Dictionary:
	var out := {"id": id, "name": id.capitalize(), "people": "Human", "age": 40, "work": "goatherd",
		"lives_at": "", "works_at": "", "ties": [{"to": "a1", "kind": "kin", "words": "her nephew"}],
		"temperament": {"courage": 50, "honesty": 50, "ambition": 50, "discipline": 50, "empathy": 50, "sociability": 50},
		"roles": ["family"], "reach": "town", "about": "Someone."}
	out.merge(fields, true)
	return out


func _problems(people: Array) -> Array[String]:
	var data := H.custom_data([H.quest("q1")], [H.adventurer("a1", "Fighter", "D")], {},
		{"places": [TOWN, FARM, SQUARE], "townsfolk": people, "traders": {"traders": [H.TEST_TRADER]}})
	return Townsfolk.validate(data)


func test_the_real_townsfolk_are_valid() -> void:
	assert_eq(Townsfolk.validate(GameData.load_default()), [] as Array[String])


func test_a_good_townsperson_passes_with_ties_to_anyone_the_game_knows() -> void:
	var ties := [{"to": "a1", "kind": "kin", "words": "her nephew"}, {"to": "q1", "kind": "employer", "words": "posted the job"},
		{"to": "b", "kind": "friend", "words": "drinks with him"}, {"to": "t1", "kind": "creditor", "words": "owes her for a blade"}]
	assert_eq(_problems([_person("a", {"ties": ties, "lives_at": "town", "gender": "woman", "drawn_to": ["men"]}),
		_person("b")]), [] as Array[String])


func test_each_mistake_has_its_own_message() -> void:
	var missing := _person("bare")
	missing.erase("work")
	assert_has(_problems([missing]), "Townsperson bare is missing work.")
	assert_has(_problems([_person("odd", {"hat": "tall"})]), "Townsperson odd has an unknown field, hat.")
	assert_has(_problems([_person("twin"), _person("twin")]), "Townsperson id twin is used twice.")
	assert_has(_problems([_person("a1")]), "Townsperson a1 has the id of an adventurer or a member of staff.")
	assert_has(_problems([_person("blank", {"name": ""})]), "Townsperson blank needs a name.")
	assert_has(_problems([_person("young", {"age": "old"})]), "Townsperson young: age must be a number of years.")
	assert_has(_problems([_person("drifter", {"lives_at": "moon"})]), "Townsperson drifter lives at moon, which is not a place.")
	assert_has(_problems([_person("idle", {"works_at": "moon"})]), "Townsperson idle works at moon, which is not a place.")
	assert_has(_problems([_person("blunt", {"gender": ""})]), "Townsperson blunt: gender, if given, must not be empty.")
	assert_has(_problems([_person("vague", {"drawn_to": "men"})]), "Townsperson vague: drawn_to must be a list.")


func test_everyone_is_tied_to_someone_the_game_knows() -> void:
	assert_has(_problems([_person("loner", {"ties": []})]),
		"Townsperson loner needs at least one tie to an adventurer, a member of staff, a trader, a client or another townsperson (TWN-2).")
	assert_has(_problems([_person("ghost", {"ties": [{"to": "nobody", "kind": "kin", "words": "a cousin"}]})]),
		"Townsperson ghost is tied to nobody, who is nobody the game knows.")
	assert_has(_problems([_person("self", {"ties": [{"to": "self", "kind": "kin", "words": "themselves"}]})]),
		"Townsperson self is tied to themselves.")
	assert_has(_problems([_person("terse", {"ties": [{"to": "a1", "kind": "kin"}]})]), "Townsperson terse has a tie without words.")
	assert_has(_problems([_person("odd", {"ties": ["a1"]})]), "Townsperson odd has a tie that is not an object.")


func test_temperament_has_the_six_traits_from_0_to_100() -> void:
	var scores := {"courage": 150, "honesty": 50, "ambition": 50, "discipline": 50, "empathy": 50, "sociability": 50, "luck": 5}
	var problems := _problems([_person("wild", {"temperament": scores})])
	assert_has(problems, "Townsperson wild needs a courage score from 0 to 100.")
	assert_has(problems, "Townsperson wild has an unknown temperament trait, luck.")
	var short := {"courage": 50}
	assert_has(_problems([_person("thin", {"temperament": short})]), "Townsperson thin needs a honesty score from 0 to 100.")


func test_a_tie_is_of_a_kind_the_game_knows() -> void:
	for kind: String in Townsfolk.TIE_KINDS:
		assert_eq(_problems([_person("a", {"ties": [{"to": "a1", "kind": kind, "words": "someone"}]})]), [] as Array[String], kind)
	assert_has(_problems([_person("odd", {"ties": [{"to": "a1", "kind": "client", "words": "posted a job"}]})]),
		"Townsperson odd has a tie of kind client; a tie is one of %s." % ", ".join(Townsfolk.TIE_KINDS))


func test_roles_and_reach() -> void:
	assert_has(_problems([_person("odd", {"roles": ["king"]})]),
		"Townsperson odd has an unknown role, king; a role is one of %s." % ", ".join(Townsperson.ROLES))
	assert_has(_problems([_person("loose", {"roles": "family"})]), "Townsperson loose: roles must be a list.")
	assert_eq(_problems([_person("nobody", {"roles": []})]), [] as Array[String], "a person may be nothing to the guild")
	assert_has(_problems([_person("far", {"reach": "abroad"})]), "Townsperson far reaches abroad; reach is town or country.")
	assert_eq(_problems([_person("goatherd", {"reach": "country", "roles": ["client"], "lives_at": "farm"})]), [] as Array[String])
	assert_eq(_problems([_person("drover", {"reach": "country", "roles": ["client"]})]), [] as Array[String], "or nowhere written")
	assert_has(_problems([_person("aunt", {"reach": "country"})]),
		"Townsperson aunt lives in the country, so is a client: give them the role client.")
	assert_has(_problems([_person("liar", {"reach": "country", "roles": ["client"], "lives_at": "square"})]),
		"Townsperson liar lives in the country, but at square, which is in town.")


func test_a_tradesperson_is_one_trader_and_only_a_tradesperson_names_one() -> void:
	assert_eq(_problems([_person("smith", {"roles": ["tradesperson"], "trader": "t1"})]), [] as Array[String])
	assert_has(_problems([_person("smith", {"roles": ["tradesperson"]})]),
		"Townsperson smith is a tradesperson, so names their trader record.")
	assert_has(_problems([_person("smith", {"roles": ["tradesperson"], "trader": "t9"})]),
		"Townsperson smith is the trader t9, who is not in traders.json.")
	assert_has(_problems([_person("smith", {"roles": ["tradesperson"], "trader": "t1"}),
		_person("other", {"roles": ["tradesperson", "client"], "trader": "t1"})]), "Townsperson smith and other are both the trader t1.")
	assert_has(_problems([_person("aunt", {"trader": "t1"})]), "Townsperson aunt names a trader, so has the role tradesperson.")


func test_no_two_possible_sources_share_a_first_name() -> void:
	assert_eq(Townsfolk.first_name("Mags Dray"), "Mags")
	assert_eq(Townsfolk.first_name("Sister Margery Thole"), "Margery")
	assert_eq(Townsfolk.first_name("Magister Ambrose Quell"), "Ambrose")
	assert_eq(Townsfolk.first_name("Brother Teague"), "Teague")
	assert_eq(Townsfolk.first_name("Wren"), "Wren")
	assert_has(_problems([_person("a", {"name": "Adventurer Brook"})]),
		"Adventurer a1 and Adventurer Brook share the first name Adventurer, and a rumour names its source by first name alone.")
	assert_has(_problems([_person("a", {"name": "Mags Dray"}), _person("b", {"name": "Old Mags"})]),
		"Mags Dray and Old Mags share the first name Mags, and a rumour names its source by first name alone.")
	assert_eq(_problems([_person("a", {"name": "Mags Dray"}), _person("b", {"name": "Mags Reedy", "reach": "country", "roles": ["client"]})]),
		[] as Array[String], "someone in the country is nobody's source yet")
	var real := Townsfolk.first_name_problems(GameData.load_default())
	assert_eq(real, [] as Array[String], "the real adventurers, staff and townspeople")


func test_the_real_town_has_its_people() -> void:
	var data := GameData.load_default()
	var by_role := {}
	for person: Dictionary in data.townsfolk:
		for role: Variant in person["roles"]:
			by_role[role] = int(by_role.get(role, 0)) + 1
		assert_false((person["ties"] as Array).is_empty(), "%s has a tie" % person["id"])
	assert_eq(data.townsfolk.size(), 28, "appendix A's ten, thirteen town clients, five tradespeople, one of them a client, and the landlady")
	assert_eq(by_role.get("client", 0), 13)
	assert_eq(by_role.get("tradesperson", 0), 5)
	assert_eq(by_role.get("landlord", 0), 1)
	var traders: Array = []
	for person: Dictionary in data.townsfolk:
		if person.has("trader"):
			traders.append(person["trader"])
	for trader: Dictionary in data.traders:
		assert_has(traders, trader["id"], "the trader %s is a townsperson" % trader["id"])
