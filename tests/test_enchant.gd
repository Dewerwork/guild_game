extends GutTest
## Items that grant and improve, stage K2 (docs/design/dispatch-puzzle-build-brief.md,
## 7; redesign 7, 10 and 11): an enchantment's runes, mirror and card; the
## kit on a line (grants to whoever it helps most, the boost after, one item
## a skill, the badly hurt helped by none); each curse in play (Tithe,
## Unlucky, Hunger, Dawdle); the temple's lift; and nothing at all with the
## switch off.

const H := preload("res://tests/helpers.gd")
const ON := {"resolution.puzzle": true, "items.enchant": true}

var _data: GameData


func before_all() -> void:
	_data = H.content_data(ON)


## An enchantment made for a test, named as a kit carries it.
func _enchant(fields: Dictionary, item_id: String = "test_item") -> Dictionary:
	var out := {"skill": "weapons", "grants": 0, "boost": 0, "mark": null, "item": item_id, "uid": 0}
	out.merge(fields, true)
	return out


func _kit(enchants: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(enchants)
	return out


func _made(id: String, levels: Dictionary) -> Adventurer:
	return Adventurer.from_def(GameData._complete_sheet(H.adventurer(id, "Fighter", "D", {"skill_levels": levels}),
		_data.classes), _data)


func _cover(tag: String, level: int, rule: String, members: Array[Adventurer], kit: Array, down: Array = []) -> Dictionary:
	return Cover.line_cover(Puzzle.line(tag, level, rule, "job", "main", "full"), members, _data, false, down, _kit(kit))


## A lendable found thing with this enchantment, put in the data a sim reads.
func _add_item(data: GameData, item_id: String, enchant: Dictionary) -> void:
	data.items[item_id] = {"id": item_id, "name": "Test " + item_id.replace("_", " "), "kind": "loot",
		"category": "relics", "value": 50, "helps": [], "bonus": 0, "soak": 0, "magical": true,
		"description": "Made for a test.", "enchant": enchant}


# --- The switch ------------------------------------------------------------------------


func test_off_a_kit_is_empty_and_the_temple_lifts_nothing() -> void:
	var off := H.content_data({"resolution.puzzle": true})
	assert_false(Enchant.on(off.tuning))
	assert_true(Enchant.kit_of_items(["guild_shield"], off).is_empty(), "items.enchant off")
	var no_puzzle := H.content_data({"items.enchant": true})
	assert_false(Enchant.on(no_puzzle.tuning), "needs the puzzle too")
	assert_true(Enchant.kit_of_items(["guild_shield"], no_puzzle).is_empty())
	assert_false(Enchant.kit_of_items(["guild_shield"], _data).is_empty())
	var sim := _sim({"items.enchant": false})
	var uid := H.stock(sim, "guild_shield")
	assert_true(Enchant.kit_of_uids(sim, [uid]).is_empty())
	assert_true(Enchant.row(sim, sim.find_stored(uid)).is_empty())
	assert_false(sim.lift_curse(uid)["ok"])


func test_the_items_data_checks_clean() -> void:
	assert_eq(Enchant.validate(_data), [] as Array[String])


func test_a_bad_enchantment_is_named() -> void:
	var data := H.content_data(ON)
	_add_item(data, "bad_skill", {"skill": "juggling", "grants": 1})
	_add_item(data, "bad_boost", {"skill": "weapons", "boost": 4})
	_add_item(data, "does_nothing", {"skill": "weapons"})
	_add_item(data, "bad_level", {"skill": "weapons", "boost": 1, "mark": {"kind": "dawdle", "level": 4}})
	_add_item(data, "bad_cell", {"aspects": ["fire", "body"], "boost": 1})
	_add_item(data, "blank_maker", {"skill": "weapons", "boost": 1, "mark": {"kind": "maker"}})
	var problems := "\n".join(PackedStringArray(Enchant.validate(data)))
	for item_id: String in ["bad_skill", "bad_boost", "does_nothing", "bad_level", "bad_cell", "blank_maker"]:
		assert_string_contains(problems, item_id)


# --- An enchantment --------------------------------------------------------------------


func test_runes_are_the_domain_then_boost_grant_and_the_mark() -> void:
	var enchant := _enchant({"grants": 1, "boost": 2, "mark": {"kind": "dawdle", "level": 2}})
	assert_eq(Enchant.runes(enchant, _data),
		["fire", "body", "boost", "boost", "grant", "dawdle", "dawdle"] as Array[String])
	assert_eq(Enchant.glass_count(enchant, _data), 5, "the glass does not count the mark")
	var maker := _enchant({"boost": 1, "mark": {"kind": "maker", "text": "Made well."}})
	assert_eq(Enchant.mark_runes(maker), ["maker"] as Array[String])
	assert_eq(Enchant.mark_level(_enchant({"boost": 1})), 0)


func test_the_mirror_takes_each_aspect_to_its_opposite() -> void:
	assert_eq(Enchant.mirror(_enchant({}), _data), "insight", "fire and body mirror to water and mind")
	assert_eq(Enchant.mirror(_enchant({"skill": "climbing"}), _data), "ritual_lore", "body body to mind mind")
	assert_eq(Enchant.mirror(_enchant({"skill": "grave_lore"}), _data), "persuasion", "soul is its own opposite")


func test_the_mirror_takes_nothing_at_home_or_on_a_spare_cell() -> void:
	assert_eq(Enchant.mirror(_enchant({"skill": "holy_rites"}), _data), "", "soul and soul mirror to themselves")
	var spare := {"aspects": ["fire", "fire"], "boost": 1}
	assert_eq(Enchant.skill_of(spare, _data), "", "a spare cell helps no skill")
	assert_eq(Enchant.mirror(spare, _data), "", "fire and fire mirror to water and water, also spare")
	assert_eq(Enchant.mirror({"aspects": ["water", "soul"], "boost": 1}, _data), "warding")


func test_the_card_reads_plainly() -> void:
	assert_eq(Enchant.card(_enchant({"grants": 1, "boost": 2}), _data), "Weapons. Grants 1. +2.")
	var tithe := Enchant.card(_enchant({"boost": 1, "mark": {"kind": "tithe"}}), _data)
	assert_string_contains(tithe, "Insight", "the card names what the tithe takes")
	var unlucky := Enchant.card(_enchant({"boost": 1, "mark": {"kind": "unlucky", "level": 2}}), _data)
	assert_string_contains(unlucky, "2")
	assert_string_contains(Enchant.card({"aspects": ["fire", "fire"], "boost": 3}, _data),
		str(Enchant.words_of(_data)["no_skill"]))


func test_a_stored_item_is_as_hunger_and_the_temple_left_it() -> void:
	var data := H.content_data(ON)
	_add_item(data, "hungry", {"skill": "insight", "boost": 2, "mark": {"kind": "hunger"}})
	_add_item(data, "hungry_grant", {"skill": "insight", "grants": 2, "mark": {"kind": "hunger"}})
	assert_eq(int(Enchant.of_entry({"item": "hungry", "uid": 3}, data)["boost"]), 2, "full to begin with")
	assert_eq(int(Enchant.of_entry({"item": "hungry", "uid": 3, "hunger_left": 1}, data)["boost"]), 1)
	assert_eq(int(Enchant.of_entry({"item": "hungry_grant", "uid": 4, "hunger_left": 1}, data)["grants"]), 1,
		"a grant-only item's hunger eats its grants")
	var lifted := Enchant.of_entry({"item": "hungry", "uid": 3, "hunger_left": 1, "lifted": true}, data)
	assert_false(Enchant.is_cursed(lifted))
	assert_eq(int(lifted["boost"]), 2, "once lifted, nothing eats at it")


# --- The kit on a line -----------------------------------------------------------------


func test_a_grant_fills_a_gap() -> void:
	var members: Array[Adventurer] = [_made("a", {})]
	var bare := _cover("heavy_combat", 1, Cover.BEST, members, [])
	assert_true(bool(bare["gap"]))
	var covered := _cover("heavy_combat", 1, Cover.BEST, members, [_enchant({"grants": 1})])
	assert_false(bool(covered["gap"]))
	assert_eq(int(covered["short"]), 0)
	assert_eq(covered["items"], ["test_item"])
	assert_false(bool(covered["unproven"]), "the item gives the level: it is proven")


func test_a_grant_goes_to_whoever_it_helps_most() -> void:
	var members: Array[Adventurer] = [_made("a", {"tactics": 2}), _made("b", {})]
	var covered := _cover("heavy_combat", 3, Cover.SUM, members, [_enchant({"grants": 1})])
	assert_eq(int(covered["reached"]), 3, "to the one with nothing for the tag, not the tactician")


func test_the_boost_comes_after_the_grant_and_reaches_everyone_with_the_skill() -> void:
	var alone: Array[Adventurer] = [_made("a", {})]
	assert_eq(int(_cover("heavy_combat", 3, Cover.BEST, alone, [_enchant({"grants": 1, "boost": 2})])["reached"]), 3)
	var both: Array[Adventurer] = [_made("a", {"weapons": 1}), _made("b", {"weapons": 1})]
	var covered := _cover("heavy_combat", 2, Cover.EVERYONE, both, [_enchant({"boost": 1})])
	assert_eq(int(covered["reached"]), 2, "the lowest member was raised too")


func test_items_never_stack_on_one_skill_but_each_skill_has_its_own() -> void:
	var one: Array[Adventurer] = [_made("a", {"weapons": 1})]
	var stacked := _cover("heavy_combat", 4, Cover.BEST, one,
		[_enchant({"boost": 1}, "first"), _enchant({"boost": 2}, "second")])
	assert_eq(int(stacked["reached"]), 3, "only the better one counts")
	assert_eq(stacked["items"], ["second"])
	var two: Array[Adventurer] = [_made("a", {"weapons": 1}), _made("b", {"tactics": 1})]
	var both := _cover("heavy_combat", 4, Cover.SUM, two,
		[_enchant({"boost": 1}, "blade"), _enchant({"skill": "tactics", "boost": 1}, "baton")])
	assert_eq(int(both["reached"]), 4, "one item for each skill of the tag")
	assert_eq((both["items"] as Array).size(), 2)


func test_an_item_for_another_tag_does_nothing_and_is_not_named() -> void:
	var members: Array[Adventurer] = [_made("a", {"weapons": 2})]
	var covered := _cover("heavy_combat", 3, Cover.BEST, members, [_enchant({"skill": "insight", "boost": 3})])
	assert_eq(int(covered["reached"]), 2)
	assert_false(covered.has("items"))


func test_the_badly_hurt_are_helped_by_no_item() -> void:
	var members: Array[Adventurer] = [_made("a", {"weapons": 1})]
	var covered := _cover("heavy_combat", 1, Cover.BEST, members, [_enchant({"grants": 1, "boost": 2})], ["a"])
	assert_eq(int(covered["reached"]), 0)


# --- Curses ----------------------------------------------------------------------------


func test_tithe_takes_its_boost_off_the_mirrored_skill_whether_it_is_used_or_not() -> void:
	var members: Array[Adventurer] = [_made("a", {"insight": 2})]
	var tithe := _enchant({"boost": 1, "mark": {"kind": "tithe"}})
	assert_eq(int(_cover("negotiation", 2, Cover.BEST, members, [tithe])["reached"]), 1)
	var floor := _enchant({"boost": 3, "mark": {"kind": "tithe"}})
	assert_eq(int(_cover("negotiation", 1, Cover.BEST, members, [floor])["reached"]), 0, "never below nothing")


func test_tithe_takes_a_level_for_each_grant_from_those_with_the_most() -> void:
	var members: Array[Adventurer] = [_made("a", {"insight": 2}), _made("b", {"insight": 3})]
	var tithe := _enchant({"grants": 1, "mark": {"kind": "tithe"}})
	assert_eq(int(_cover("negotiation", 3, Cover.BEST, members, [tithe])["reached"]), 2, "the best of them lost one")
	assert_eq(int(_cover("negotiation", 5, Cover.SUM, members, [tithe])["reached"]), 4, "and only them")


func test_unlucky_raises_a_short_line_under_the_cap() -> void:
	var tuning := _data.tuning
	var table: Dictionary = tuning.value("items.unlucky")
	var short := {"short": 1, "gap": false}
	var base := Shortfall.chance(short, tuning)
	assert_eq(Shortfall.chance(short, tuning, 1), base + float(table["1"]["per_level"]))
	assert_eq(Shortfall.chance(short, tuning, 3), base + float(table["3"]["per_level"]))
	assert_eq(Shortfall.chance({"short": 0, "gap": false}, tuning, 3), 0.0, "a covered line still passes")
	var cap := tuning.get_float("shortfall.cap_percent")
	assert_eq(Shortfall.chance({"short": 3, "gap": true}, tuning, 3), cap, "a gap is at the cap already")
	assert_eq(Shortfall.chance({"short": 40, "gap": false}, tuning, 3), cap)


func test_the_highest_levelled_curse_in_the_kit_counts() -> void:
	var kit := _kit([_enchant({"boost": 1, "mark": {"kind": "dawdle", "level": 1}}),
		_enchant({"boost": 1, "mark": {"kind": "dawdle", "level": 3}}), _enchant({"boost": 1})])
	assert_eq(Enchant.curse_level(kit, Enchant.DAWDLE), 3)
	assert_eq(Enchant.curse_level(kit, Enchant.UNLUCKY), 0)
	assert_eq(Enchant.dawdle_days(kit, _data.tuning), 3 * _data.tuning.get_int("items.dawdle_days"))


# --- In play ---------------------------------------------------------------------------


## Two who cover anything a D job asks, sent on a day's road to a job with
## a Flying line, which the test items' Falconry helps.
func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	var levels := {}
	for skill_id: String in _data.skill_order:
		levels[skill_id] = 5
	var sim := H.quiet_sim({"visible_tags": ["beasts", "flying"], "distance_days": 1},
		[H.adventurer("a1", "Fighter", "B", {"skill_levels": levels}),
		H.adventurer("a2", "Ranger", "B", {"skill_levels": levels})], all)
	_add_item(sim.data, "hungry", {"skill": "falconry", "boost": 2, "mark": {"kind": "hunger"}})
	_add_item(sim.data, "slow", {"skill": "falconry", "boost": 1, "mark": {"kind": "dawdle", "level": 2}})
	_add_item(sim.data, "jinxed", {"skill": "falconry", "boost": 1, "mark": {"kind": "unlucky", "level": 1}})
	_add_item(sim.data, "plain", {"skill": "falconry", "boost": 1})
	return sim


func _send(sim: Simulation, uids: Array) -> Party:
	H.post(sim, "q1", "D", 2)
	var sent := H.send(sim, "q1", ["a1", "a2"], uids)
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	return sim.find_party(int(sent.get("party_id", 0)))


func test_dawdle_adds_its_days_to_each_leg_and_the_desk_expects_them() -> void:
	var plain := _sim()
	var slow := _sim()
	var quick := _send(plain, [H.stock(plain, "plain")])
	var late := _send(slow, [H.stock(slow, "slow")])
	var days := 2 * 2 * slow.tuning.get_int("items.dawdle_days")
	assert_eq(late.return_day - quick.return_day, days, "two levels, there and back")
	assert_eq(late.expected_return_day - quick.expected_return_day, days, "the desk is told")


func test_unlucky_cuts_the_loot() -> void:
	var plain := _send(_sim(), [])
	assert_false(plain.tier.has("loot_factor"))
	var sim := _sim()
	var jinxed := _send(sim, [H.stock(sim, "jinxed")])
	assert_eq(float(jinxed.tier["loot_factor"]), sim.tuning.get_float("items.unlucky_loot_factor"))


func test_hunger_eats_a_boost_each_job_and_breaks_the_item_at_nothing() -> void:
	var sim := _sim()
	var uid := H.stock(sim, "hungry")
	var party := _send(sim, [uid])
	H.end_days_until(sim, party.return_day + 1)
	var entry := sim.find_stored(uid)
	assert_false(entry.is_empty(), "still there with one left")
	assert_eq(int(entry["hunger_left"]), 1)
	assert_eq(int(Enchant.of_entry(entry, sim.data)["boost"]), 1)
	entry["hunger_left"] = 1
	var log_size := sim.day_log.size()
	Enchant.after_job(sim, _lent_to(sim, uid))
	assert_true(sim.find_stored(uid).is_empty(), "eaten to nothing, it breaks")
	assert_string_contains(str(sim.day_log.slice(log_size)), "spent")


## A party the item is out with, for after_job: the entry is marked as lent.
func _lent_to(sim: Simulation, uid: int) -> Party:
	var party := Party.new()
	party.id = 999
	sim.find_stored(uid)["lent"] = party.id
	return party


func test_the_kit_is_read_from_the_armoury_as_it_is_now() -> void:
	var sim := _sim()
	var uid := H.stock(sim, "hungry")
	sim.find_stored(uid)["hunger_left"] = 1
	var kit := Enchant.kit_of_uids(sim, [uid, H.stock(sim, "healing_draught")])
	assert_eq(kit.size(), 1, "only enchanted things")
	assert_eq(int(kit[0]["boost"]), 1)
	assert_eq(int(kit[0]["uid"]), uid)


func test_the_old_carriers_curse_is_not_laid_with_enchantments_on() -> void:
	var sim := _sim({"magic.enabled": true})
	var uid := H.stock(sim, "wight_ring")
	_send(sim, [uid])
	for member_id: String in ["a1", "a2"]:
		var curses := sim.find_adventurer(member_id).conditions.filter(
			func(cond: Dictionary) -> bool: return cond["id"] == "curse")
		assert_eq(curses.size(), 0, "a curse is the item's mark now")


# --- The temple ------------------------------------------------------------------------


func test_the_temple_lifts_a_curse_for_its_price_and_the_rest_stays() -> void:
	var sim := _sim()
	var uid := H.stock(sim, "jinxed")
	var row := Enchant.row(sim, sim.find_stored(uid))
	assert_true(bool(row["cursed"]))
	assert_eq(int(row["lift_cost"]), sim.tuning.get_int("money.temple_curse"))
	var budget := sim.money.desk_budget
	var slots := sim.calendar.slots_left
	var out := sim.lift_curse(uid)
	assert_true(bool(out["ok"]), str(out))
	assert_eq(sim.money.desk_budget, budget - sim.tuning.get_int("money.temple_curse"))
	assert_eq(sim.calendar.slots_left, slots, "it takes none of the day")
	var now := Enchant.of_entry(sim.find_stored(uid), sim.data)
	assert_false(Enchant.is_cursed(now))
	assert_eq(int(now["boost"]), 1)
	assert_false(bool(Enchant.row(sim, sim.find_stored(uid))["cursed"]))
	assert_false(sim.lift_curse(uid)["ok"], "nothing left to lift")


func test_the_temple_refuses_a_clean_thing_or_one_that_is_out() -> void:
	var sim := _sim()
	assert_false(sim.lift_curse(H.stock(sim, "plain"))["ok"])
	var uid := H.stock(sim, "jinxed")
	sim.find_stored(uid)["lent"] = 7
	assert_false(sim.lift_curse(uid)["ok"])
	assert_false(sim.lift_curse(12345)["ok"])


func test_a_lifted_curse_is_saved() -> void:
	var sim := _sim()
	var uid := H.stock(sim, "jinxed")
	sim.lift_curse(uid)
	var hungry := H.stock(sim, "hungry")
	sim.find_stored(hungry)["hunger_left"] = 1
	var loaded := Simulation.from_save(sim.data, bytes_to_var(var_to_bytes(sim.snapshot())))
	assert_true(bool(loaded.find_stored(uid)["lifted"]))
	assert_eq(int(loaded.find_stored(hungry)["hunger_left"]), 1)


# --- What the clerk sees ---------------------------------------------------------------


func test_the_counter_gauge_counts_the_kit_and_names_it() -> void:
	var sim := _sim()
	var uid := H.stock(sim, "plain")
	H.post(sim, "q1", "D", 2)
	var view := sim.cover_view("q1", ["a1", "a2"], [uid])
	var named := false
	for row: Dictionary in view.get("lines", []):
		if row.has("items"):
			named = true
	assert_true(named, "a line the item helped names it")


func test_an_armoury_row_shows_the_card_and_the_set_price() -> void:
	var sim := _sim()
	var uid := H.stock(sim, "jinxed")
	var row := Enchant.row(sim, sim.find_stored(uid))
	assert_eq(str(row["card"]), Enchant.card(Enchant.of_item(sim.data.item_def("jinxed")), sim.data))
	assert_eq(str(row["does"]), str(row["card"]))
	assert_eq(int(row["price"]), Enchant.price(sim.data.item_def("jinxed"), "sound", sim.tuning))
	var plain := H.stock(sim, "healing_draught")
	assert_true(Enchant.row(sim, sim.find_stored(plain)).is_empty(), "nothing to say of a plain thing")
