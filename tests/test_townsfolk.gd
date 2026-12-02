extends GutTest
## Townsfolk (TWN-1, TWN-2): one record per file in data/townsfolk/, checked by
## Townsfolk.validate with a plain message for each kind of mistake. Everyone
## is tied to someone the game knows.

const H := preload("res://tests/helpers.gd")

const TOWN := {"id": "town", "name": "Town", "kind": "town", "in": "", "home": true, "about": "The town."}


func _person(id: String, fields: Dictionary = {}) -> Dictionary:
	var out := {"id": id, "name": id.capitalize(), "people": "Human", "age": 40, "work": "goatherd",
		"lives_at": "", "works_at": "", "ties": [{"to": "a1", "kind": "kin", "words": "her nephew"}],
		"temperament": {"courage": 50, "honesty": 50, "ambition": 50, "discipline": 50, "empathy": 50, "sociability": 50},
		"about": "Someone."}
	out.merge(fields, true)
	return out


func _problems(people: Array) -> Array[String]:
	var data := H.custom_data([H.quest("q1")], [H.adventurer("a1", "Fighter", "D")], {},
		{"places": [TOWN], "townsfolk": people})
	return Townsfolk.validate(data)


func test_the_real_townsfolk_are_valid() -> void:
	assert_eq(Townsfolk.validate(GameData.load_default()), [] as Array[String])


func test_a_good_townsperson_passes_with_ties_to_anyone_the_game_knows() -> void:
	var ties := [{"to": "a1", "kind": "kin", "words": "her nephew"}, {"to": "q1", "kind": "client", "words": "posted the job"},
		{"to": "b", "kind": "friend", "words": "drinks with him"}]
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
