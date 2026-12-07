extends GutTest
## Pooling (quest resolution POL-1 to POL-4): the party's rating in a field
## skill or an attribute is the highest member's plus half of everyone
## else's, rounded toward zero and held between a floor and a ceiling. A
## member's own rating falls with their conditions, and the pool follows.

const H := preload("res://tests/helpers.gd")
const POOLING := {"resolution.layers": true, "roll.max_drops_tier": true, "resolution.pooling": true,
	"sheet.field_min": -3}

var _data: GameData


func before_each() -> void:
	_data = H.content_data(POOLING)


func _pool(values: Array) -> int:
	var typed: Array[int] = []
	typed.assign(values)
	return Pooling.pool(typed, _data.tuning.get_int("pool.min"), _data.tuning.get_int("pool.max"))


func _member(id: String, fields: Dictionary = {}) -> Adventurer:
	return Adventurer.from_def(GameData._complete_sheet(H.adventurer(id, "Fighter", "D", fields), _data.classes), _data)


func test_the_table_in_pol_3_row_by_row() -> void:
	assert_eq(_pool([3]), 3)
	assert_eq(_pool([3, 2]), 3)
	assert_eq(_pool([2, 2, 1]), 3)
	assert_eq(_pool([1, 1, 1]), 2)
	assert_eq(_pool([3, -2]), 2, "Dunmore's -2 beside an expert")
	assert_eq(_pool([1, -2]), 0)
	assert_eq(_pool([-2]), -2, "Dunmore alone")


func test_the_pool_is_held_at_three_either_way() -> void:
	assert_eq(_pool([3, 3, 3, 3]), 3)
	assert_eq(_pool([-3, -3]), -3)
	assert_eq(_pool([]), 0, "nobody pools nothing")


func test_the_whole_sum_is_rounded_toward_zero() -> void:
	assert_eq(_pool([3, -3]), 1, "3 less a half of 3 is 1.5")
	assert_eq(_pool([-1, -2]), -2, "-1 less a half of 2")
	assert_eq(_pool([0, -1]), 0, "a half below zero rounds up to it")
	assert_eq(_pool([2, 1]), 2)


func test_one_expert_counts_for_more_than_one_helper_but_helpers_count() -> void:
	assert_gt(_pool([3, 0]), _pool([2, 1]))
	assert_gt(_pool([2, 2]), _pool([2, 0]))


func test_a_members_own_rating_falls_with_their_conditions() -> void:
	var walker := _member("a1", {"field_skills": {"athletics": 2, "lore": 2}})
	assert_eq(FieldSkills.for_quest(walker, "athletics", _data), 2)
	walker.add_condition(_data.condition_def("broken_leg"), "leg", 1, "quest")
	assert_eq(FieldSkills.for_quest(walker, "athletics", _data), 1, "a broken leg's Dexterity -3 takes a point off Athletics")
	assert_eq(FieldSkills.for_quest(walker, "lore", _data), 2, "and nothing off Lore")
	assert_eq(FieldSkills.rating(walker, "athletics"), 2, "the sheet's rating, which the rest of the game reads, is as it was")


func test_a_small_hurt_takes_nothing_off() -> void:
	var walker := _member("a1", {"field_skills": {"athletics": 2}})
	walker.add_condition(_data.condition_def("sprained_ankle"), "leg", 1, "quest")
	assert_eq(FieldSkills.for_quest(walker, "athletics", _data), 2, "Dexterity -1 is half a point, rounded to none")


func test_conditions_can_take_a_rating_below_zero_down_to_the_floor() -> void:
	var walker := _member("a1", {"field_skills": {"athletics": 0}})
	walker.add_condition(_data.condition_def("lost_leg"), "leg", 1, "quest")
	walker.add_condition(_data.condition_def("broken_arm"), "arm", 1, "quest")
	assert_eq(FieldSkills.for_quest(walker, "athletics", _data), -3, "-2 and -1, held at sheet.field_min")
	var fixture := H.content_data()
	assert_eq(FieldSkills.for_quest(walker, "athletics", fixture), 0, "the tests' own floor is 0")


func test_the_pool_follows_a_members_conditions() -> void:
	var a1 := _member("a1", {"field_skills": {"athletics": 2}})
	var a2 := _member("a2", {"field_skills": {"athletics": 1}})
	var party: Array[Adventurer] = [a1, a2]
	assert_eq(Pooling.field(party, "athletics", _data), 2)
	a1.add_condition(_data.condition_def("broken_leg"), "leg", 1, "quest")
	assert_eq(Pooling.field(party, "athletics", _data), 1, "1 and a half of 1")
	assert_eq(FieldSkills.pools(party, _data)["athletics"], 1)


func test_a_badly_hurt_member_is_carried_and_pools_nothing() -> void:
	var expert := _member("a1", {"field_skills": {"survival": 3}})
	var helper := _member("a2", {"field_skills": {"survival": 1}})
	var quest := Quest.from_def(H.quest("q1", {"distance_days": 2, "road": "fenn_road"}), _data, 1)
	var members: Array[Adventurer] = [expert, helper]
	var ctx := {"quest": quest, "members": members, "talents": Talents.combine(members, _data), "extras": {}, "data": _data}
	var road := Roads.for_quest(quest, _data)
	assert_eq(LayerFit.breakdown(LayerFit.RETURN, ctx, road)["pools"]["survival"], 3)
	var carried := LayerFit.breakdown(LayerFit.RETURN, ctx, road, {"fates": {"a1": Outcome.FATE_BADLY_HURT}})
	assert_eq(carried["pools"]["survival"], 1, "B38: only the helper walks")


func test_an_attribute_pools_its_modifiers_held_at_the_term_cap() -> void:
	var party: Array[Adventurer] = [_member("a1", {"attributes": {"constitution": 16}}),
		_member("a2", {"attributes": {"constitution": 14}}), _member("a3", {"attributes": {"constitution": 8}})]
	var con := func(_adventurer: Adventurer) -> String: return "constitution"
	assert_eq(Pooling.attribute(party, con, _data.tuning), 3, "+3, and half of +2 and -1")
	var strong: Array[Adventurer] = [_member("b1", {"attributes": {"constitution": 18}}),
		_member("b2", {"attributes": {"constitution": 18}})]
	assert_eq(Pooling.attribute(strong, con, _data.tuning), _data.tuning.get_int("attributes.term_cap"), "4 and 2, held at 4")


func test_pooling_needs_the_layers() -> void:
	assert_true(Pooling.on(_data.tuning))
	assert_false(Pooling.on(_data.tuning.with_overrides({"resolution.layers": false})))
	assert_false(Pooling.on(H.brief_tuning()), "the tests' tuning has it off")
