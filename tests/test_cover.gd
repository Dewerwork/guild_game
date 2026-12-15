extends GutTest
## A party's cover of a slip's lines, stage K1 (docs/design/dispatch-puzzle-build-brief.md,
## 6.1): each counting rule, gaps, the badly hurt, what the clerk can see
## (unproven claims and blank lines), the gauge, and kit adding nothing
## until K2.

const H := preload("res://tests/helpers.gd")

var _data: GameData


func before_all() -> void:
	_data = H.content_data()


## Someone made for a test with these true levels; fields may add a claim
## (skills_claimed) or what the guild has seen (skills_proven).
func _made(id: String, levels: Dictionary, fields: Dictionary = {}) -> Adventurer:
	var sheet := {"skill_levels": levels}
	sheet.merge(fields, true)
	return Adventurer.from_def(GameData._complete_sheet(H.adventurer(id, "Fighter", "D", sheet), _data.classes), _data)


func _line(tag: String, level: int, rule: String = Cover.BEST, shown: String = "full") -> Dictionary:
	return Puzzle.line(tag, level, rule, "job", "main", shown)


func _cover(line: Dictionary, members: Array[Adventurer], known: bool = false, down: Array = []) -> Dictionary:
	return Cover.line_cover(line, members, _data, known, down)


# --- The rules ------------------------------------------------------------------------


func test_best_counts_the_best_member_by_their_best_skill_for_the_tag() -> void:
	var a := _made("a", {"weapons": 1, "tactics": 3})
	var b := _made("b", {"shield_work": 2})
	var covered := _cover(_line("heavy_combat", 3), [a, b])
	assert_eq(int(covered["reached"]), 3, "Tactics counts for heavy combat as Weapons does")
	assert_eq(int(covered["short"]), 0)
	assert_false(bool(covered["gap"]))
	assert_eq(covered["by"], ["a"] as Array[String])


func test_best_one_short_is_short_by_one() -> void:
	var covered := _cover(_line("heavy_combat", 3), [_made("a", {"weapons": 2}), _made("b", {"weapons": 1})])
	assert_eq(int(covered["reached"]), 2)
	assert_eq(int(covered["short"]), 1)


func test_sum_adds_every_member() -> void:
	var members: Array[Adventurer] = [_made("a", {"survival": 2}), _made("b", {"climbing": 1}), _made("c", {})]
	var covered := _cover(_line("wilderness", 4, Cover.SUM), members)
	assert_eq(int(covered["reached"]), 3)
	assert_eq(int(covered["short"]), 1)
	assert_eq(covered["by"], ["a", "b"] as Array[String], "only those who add something are counted")


func test_everyone_counts_the_lowest_member() -> void:
	var members: Array[Adventurer] = [_made("a", {"survival": 3}), _made("b", {"climbing": 1})]
	var covered := _cover(_line("wilderness", 2, Cover.EVERYONE), members)
	assert_eq(int(covered["reached"]), 1)
	assert_eq(int(covered["short"]), 1)
	var all_there := _cover(_line("wilderness", 1, Cover.EVERYONE), members)
	assert_eq(int(all_there["short"]), 0)


func test_more_than_enough_is_not_less_than_short() -> void:
	var covered := _cover(_line("arcane", 1), [_made("a", {"spellcraft": 5})])
	assert_eq(int(covered["short"]), 0)


# --- Gaps and the badly hurt -------------------------------------------------------------


func test_a_tag_nobody_has_a_skill_for_is_a_gap_counted_as_three_short() -> void:
	var covered := _cover(_line("flying", 1), [_made("a", {"weapons": 4})])
	assert_true(bool(covered["gap"]))
	assert_eq(int(covered["short"]), H.brief_tuning().get_int("shortfall.gap_levels"))
	assert_eq(int(covered["short"]), 3, "a gap at level 1 is still three short")


func test_a_line_asking_nothing_is_no_gap() -> void:
	var covered := _cover(_line("flying", 0), [_made("a", {"weapons": 4})])
	assert_false(bool(covered["gap"]))
	assert_eq(int(covered["short"]), 0)


func test_a_badly_hurt_member_counts_nothing() -> void:
	var hurt := _made("a", {"holy_rites": 4})
	hurt.injure(Adventurer.Condition.BADLY_HURT, _data.tuning)
	assert_eq(hurt.condition, Adventurer.Condition.BADLY_HURT)
	var covered := _cover(_line("undead", 2), [hurt, _made("b", {"medicine": 1})])
	assert_eq(int(covered["reached"]), 1)
	assert_eq(covered["by"], ["b"] as Array[String])
	var alone := _cover(_line("undead", 2), [hurt])
	assert_true(bool(alone["gap"]), "the badly hurt alone leave a gap")


func test_someone_badly_hurt_on_the_way_counts_nothing_at_the_work() -> void:
	var covered := _cover(_line("undead", 2), [_made("a", {"holy_rites": 4}), _made("b", {"medicine": 1})], false, ["a"])
	assert_eq(int(covered["reached"]), 1)


# --- What the clerk knows -----------------------------------------------------------------


func test_the_clerk_counts_a_claim_at_its_claimed_level_and_marks_it_unproven() -> void:
	var boaster := _made("a", {"weapons": 1}, {"skills_claimed": {"weapons": 3}})
	var seen := _cover(_line("heavy_combat", 3), [boaster], true)
	assert_eq(int(seen["reached"]), 3)
	assert_eq(int(seen["short"]), 0)
	assert_true(bool(seen["unproven"]))
	var truth := _cover(_line("heavy_combat", 3), [boaster])
	assert_eq(int(truth["short"]), 2, "the truth counts the level they have")
	assert_false(bool(truth["unproven"]))


func test_a_proven_skill_is_counted_proven() -> void:
	var tested := _made("a", {"weapons": 3}, {"skills_proven": {"weapons": "bout"}})
	var seen := _cover(_line("heavy_combat", 3), [tested], true)
	assert_eq(int(seen["reached"]), 3)
	assert_false(bool(seen["unproven"]))


func test_a_proven_skill_wins_a_tie_with_a_claim() -> void:
	var claims := _made("a", {"weapons": 2})
	var proven := _made("b", {"weapons": 2}, {"skills_proven": {"weapons": "card"}})
	var seen := _cover(_line("heavy_combat", 2), [claims, proven], true)
	assert_eq(seen["by"], ["b"] as Array[String])
	assert_false(bool(seen["unproven"]))


func test_a_skill_the_clerk_has_never_heard_of_counts_nothing_on_the_form() -> void:
	# Claims only weapons; their tactics is blank on the clerk's sheet.
	var quiet := _made("a", {"tactics": 3, "weapons": 1}, {"skills_claimed": {"weapons": 1}})
	var seen := _cover(_line("heavy_combat", 3), [quiet], true)
	assert_eq(int(seen["reached"]), 1)
	assert_eq(int(_cover(_line("heavy_combat", 3), [quiet])["reached"]), 3, "the truth knows their tactics")


# --- The gauge ---------------------------------------------------------------------------


func test_the_gauge_adds_levels_short_counts_gaps_as_three_and_counts_unproven_lines() -> void:
	var boaster := _made("a", {"weapons": 1}, {"skills_claimed": {"weapons": 3}})
	var lines := [_line("heavy_combat", 3), _line("undead", 2), _line("traps", 1), _line("flying", 2, Cover.BEST, "blank")]
	var covered := Cover.of(lines, [boaster, _made("b", {"perception": 1}, {"skills_proven": {"perception": "card"}})],
		_data, true)
	var gauge := Cover.gauge(covered)
	assert_eq(int(gauge["short"]), 3, "heavy combat covered on the claim, undead a gap, traps covered")
	assert_eq(int(gauge["unproven"]), 1)
	assert_eq(int(gauge["missing"]), 1, "the blank line is missing, and its gap is not counted")


func test_kit_adds_nothing_to_cover_before_items_grant_skills() -> void:
	# K2 adds enchanted items; until then cover is the members' alone, whatever
	# they carry.
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D", {"skill_levels": {"weapons": 2}})])
	var member := sim.find_adventurer("a1")
	var before := Cover.line_cover(_line("heavy_combat", 3), [member], sim.data, false)
	var uid := H.stock(sim, "silvered_blade")
	assert_gt(uid, 0)
	var after := Cover.line_cover(_line("heavy_combat", 3), [member], sim.data, false)
	assert_eq(int(after["reached"]), int(before["reached"]))
