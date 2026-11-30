extends GutTest
## The fit score examples from the brief.

const H := preload("res://tests/helpers.gd")

var data: GameData


func before_all() -> void:
	data = H.content_data()


func _member(cls: String, rank: String, hurt: bool = false) -> Dictionary:
	return {"class": cls, "rank": data.rank_value(rank), "hurt": hurt}


func _quest(true_rank: String, party_size: int, tags: Array, hazards: Array) -> Dictionary:
	return {
		"true_rank": data.rank_value(true_rank),
		"party_size": party_size,
		"visible_tags": tags,
		"hidden_hazards": hazards,
	}


func test_case_a_cleric_d_and_rogue_d_score_75() -> void:
	var members: Array[Dictionary] = [_member("Cleric", "D"), _member("Rogue", "D")]
	var result := Fit.breakdown(members, _quest("D", 2, ["undead", "traps"], []), data)
	assert_eq(result["fit"], 75)


func test_case_b_fighter_d_and_barbarian_e_round_half_up_to_13() -> void:
	var members: Array[Dictionary] = [_member("Fighter", "D"), _member("Barbarian", "E")]
	var result := Fit.breakdown(members, _quest("C", 2, ["undead", "traps"], ["arcane"]), data)
	assert_almost_eq(float(result["raw"]), 12.5, 0.0001, "raw score before rounding")
	assert_eq(result["fit"], 13)


func test_case_c_ranger_d_alone_scores_85_with_nothing_lost_for_going_alone() -> void:
	var members: Array[Dictionary] = [_member("Ranger", "D")]
	var result := Fit.breakdown(members, _quest("E", 2, ["wilderness"], []), data)
	assert_eq(result["fit"], 85)
	assert_eq(result["size"], 0.0, "party size has no effect")


func test_case_d_s_rank_ranger_on_an_f_quest_is_clamped_to_95() -> void:
	var members: Array[Dictionary] = [_member("Ranger", "S")]
	var result := Fit.breakdown(members, _quest("F", 1, ["wilderness"], []), data)
	assert_gt(float(result["raw"]), 95.0, "raw score is above the cap")
	assert_eq(result["fit"], 95)


func test_case_e_hurt_fighter_f_is_clamped_to_5() -> void:
	var members: Array[Dictionary] = [_member("Fighter", "F", true)]
	var result := Fit.breakdown(members, _quest("C", 2, ["undead", "traps"], ["arcane"]), data)
	assert_lt(float(result["raw"]), 5.0, "raw score is below the floor")
	assert_eq(result["fit"], 5)


func test_extra_members_beyond_the_slip_size_change_nothing() -> void:
	var members: Array[Dictionary] = [_member("Cleric", "D"), _member("Rogue", "D"), _member("Wizard", "D")]
	var result := Fit.breakdown(members, _quest("D", 1, ["undead"], []), data)
	assert_eq(result["size"], 0.0)
	assert_eq(result["fit"], 70)


func test_each_covered_tag_counts_once_however_many_members_cover_it() -> void:
	var members: Array[Dictionary] = [_member("Cleric", "D"), _member("Paladin", "D")]
	var result := Fit.breakdown(members, _quest("D", 2, ["undead"], []), data)
	assert_eq(result["coverage"], 5.0)
