extends GutTest
## Reading at the desk, stage K3 (docs/design/dispatch-puzzle-build-brief.md,
## 8; redesign 8 and 16): a found piece comes home unread; the glass's
## placeholders say nothing of the runes; each reagent lights, flares or does
## nothing, with its stress; a segment's end burns out the rune under test,
## and what that does to the enchantment; the mark hidden until last; the
## call; Arcane on the road; what the desk sees of an unread piece; and
## nothing at all with the switch off.

const H := preload("res://tests/helpers.gd")
const ON := {"resolution.puzzle": true, "items.enchant": true, "items.reading": true}
## Weapons, Fire and Body, +1: three runes.
const FALCHION := "ashford_falchion"
## Locks and devices, Mind and Body, +2, Tithe: four runes and the mark.
const LOCKPICKS := "fenn_lockpicks"
## Pathfinding, Earth and Mind, +2, Dawdle 2: four runes and two of the mark.
const LODESTONE := "long_road_lodestone"


func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], all)


## A piece in store, opened under the glass for the day.
func _opened(sim: Simulation, item_id: String) -> int:
	var uid := H.stock(sim, item_id)
	var opened := sim.read_item(uid, "open", [])
	assert_true(bool(opened["ok"]), str(opened.get("error", "")))
	return uid


## The rune at each place on the glass's strip.
func _strip(sim: Simulation, uid: int) -> Array[String]:
	var entry := sim.find_stored(uid)
	var all := Enchant.runes(Enchant.of_item(sim.data.item_def(str(entry["item"]))), sim.data)
	var out: Array[String] = []
	for index: int in Reading.slots(entry, sim.data):
		out.append(all[index])
	return out


## Tests the first rune of this kind still on the piece with the reagent.
func _test(sim: Simulation, uid: int, rune: String, aspect: String) -> Dictionary:
	var strip := _strip(sim, uid)
	var entry := sim.find_stored(uid)
	var order := Reading.slots(entry, sim.data)
	var kept := Enchant.present(entry, sim.data)
	var place := -1
	for i: int in strip.size():
		if strip[i] == rune and kept.has(order[i]):
			place = i
			break
	assert_true(place >= 0, "the strip has %s" % rune)
	return sim.read_item(uid, "test", [place, aspect])


## Lights every rune but the mark's: each domain rune with its own reagent,
## then the rest with any.
func _light_all(sim: Simulation, uid: int) -> void:
	var strip := _strip(sim, uid)
	var order: Array[int] = []
	for i: int in strip.size():
		if sim.data.aspects.has(strip[i]):
			order.push_front(i)
		elif not Enchant.CURSES.has(strip[i]) and strip[i] != Enchant.MAKER:
			order.append(i)
	for place: int in order:
		var aspect := strip[place] if sim.data.aspects.has(strip[place]) else "fire"
		H.stock(sim, str(Reading.reagent(sim.data, aspect).get("id", "")) if aspect != "soul" else "ectoplasm")
		var result := sim.read_item(uid, "test", [place, aspect])
		assert_eq(str(result.get("result", "")), Reading.LIT, "rune %d lights" % place)


## Tests the rune with the reagent until a segment's end burns it out, with
## a fresh measure each time; the last result.
func _burn(sim: Simulation, uid: int, rune: String, aspect: String) -> Dictionary:
	var result := {}
	for i: int in range(12):
		H.stock(sim, str(Reading.reagent(sim.data, aspect)["id"]))
		result = _test(sim, uid, rune, aspect)
		if not bool(result.get("ok", false)) or bool(result.get("burnt", false)) or bool(result.get("broke", false)):
			break
	assert_true(bool(result.get("burnt", false)), "%s burnt out" % rune)
	return result


func _measures(sim: Simulation, aspect: String) -> int:
	return Reading.measures(sim, aspect).size()


func _row(sim: Simulation, uid: int) -> Dictionary:
	for row: Dictionary in sim.view()["armoury"]:
		if int(row["uid"]) == uid:
			return row
	return {}


# --- The switch, and what comes home unread ----------------------------------------


func test_off_a_found_piece_shows_its_card_and_nobody_reads() -> void:
	var sim := _sim({"items.reading": false})
	var uid := H.stock(sim, FALCHION)
	assert_false(Reading.is_unread(sim.find_stored(uid), sim.data))
	assert_eq(str(_row(sim, uid)["card"]), Enchant.card(Enchant.of_item(sim.data.item_def(FALCHION)), sim.data))
	assert_false(bool(sim.read_item(uid, "open", [])["ok"]))
	assert_eq(_measures(sim, "fire"), 0, "no reagents in store")


func test_a_found_piece_comes_home_unread_and_bought_gear_known() -> void:
	var sim := _sim()
	assert_true(Reading.is_unread(sim.find_stored(H.stock(sim, FALCHION)), sim.data))
	assert_false(Reading.is_unread(sim.find_stored(H.stock(sim, "silvered_blade")), sim.data), "the seller said what it does")
	assert_false(Reading.is_unread(sim.find_stored(H.stock(sim, "rare_herbs")), sim.data), "plain things need no reading")


func test_the_stores_start_with_the_measures_reagents_json_names() -> void:
	var sim := _sim()
	var starting: Dictionary = sim.data.reagents_doc["starting"]
	for aspect: Variant in starting:
		assert_eq(_measures(sim, str(aspect)), int(starting[aspect]), str(aspect))


func test_an_unread_piece_shows_only_what_the_glass_does() -> void:
	var sim := _sim()
	var uid := H.stock(sim, LOCKPICKS)
	var row := _row(sim, uid)
	assert_eq(str(row["card"]), "Unread. The glass shows 4 runes.", "the mark is not counted")
	assert_eq(str(row["does"]), str(row["card"]))
	assert_false(bool(row["cursed"]), "its curse is not shown")
	assert_false(row.has("lift_cost"))
	assert_eq(int(row["price"]), Enchant.value({"boost": 2}, sim.tuning), "priced by its runes as Boosts, no curse")
	assert_false(row.has("reading"), "the glass is only laid out once it is opened")
	assert_false(bool(sim.lift_curse(uid)["ok"]), "the temple lifts no curse the desk cannot see")


func test_an_unread_piece_works_but_the_desk_sees_nothing_of_it() -> void:
	var sim := _sim()
	var uid := H.stock(sim, FALCHION)
	var kit := Enchant.kit_of_uids(sim, [uid])
	assert_eq(kit.size(), 1, "it works in the field")
	assert_true(bool(kit[0]["unread"]))
	assert_true(Enchant.known_only(kit).is_empty(), "the counter's views leave it out")


func test_a_found_piece_at_the_debrief_shows_the_glass_and_is_priced_so() -> void:
	var sim := _sim()
	var rows: Array[Dictionary] = [{"item": LOCKPICKS}]
	Enchant.add_cards(rows, sim.data)
	assert_eq(str(rows[0]["card"]), "Unread. The glass shows 4 runes.")
	assert_false(bool(rows[0]["cursed"]))
	assert_eq(Enchant.found_price(sim.data.item_def(LOCKPICKS), "sound", sim.tuning, sim.data),
		Enchant.value({"boost": 2}, sim.tuning))


# --- The glass ---------------------------------------------------------------------


func test_the_placeholders_say_nothing_of_the_runes() -> void:
	var sim := _sim()
	var one := {"uid": 77, "item": FALCHION}
	var other := {"uid": 77, "item": "rowan_wand"}
	for place: int in range(3):
		assert_eq(Reading.shape(one, place), Reading.shape(other, place), "a shape is drawn on the piece and the place alone")
	assert_eq(Reading.slots(one, sim.data), Reading.slots({"uid": 77, "item": "sextons_keys"}, sim.data),
		"the order is the piece's own, whatever its runes")
	var uid := _opened(sim, FALCHION)
	for slot: Dictionary in _row(sim, uid)["reading"]["slots"]:
		assert_eq(str(slot["rune"]), "", "an unlit slot names nothing")


func test_the_order_on_the_glass_is_not_the_rune_order_for_every_piece() -> void:
	var sim := _sim()
	var shuffled := 0
	for uid: int in range(1, 41):
		if Reading.slots({"uid": uid, "item": FALCHION}, sim.data) != [0, 1, 2]:
			shuffled += 1
	assert_gt(shuffled, 20, "most pieces show their runes out of order")


func test_opening_takes_a_segment_once_a_day_and_one_piece_at_a_time() -> void:
	var sim := _sim({"calendar.segments": true, "calendar.slots_per_day": 3, "slot_costs.read_item": 0})
	var first := H.stock(sim, FALCHION)
	var second := H.stock(sim, "rowan_wand")
	var left := sim.calendar.slots_left
	assert_true(bool(sim.read_item(first, "open", [])["ok"]))
	assert_eq(sim.calendar.slots_left, left - 1)
	assert_true(bool(sim.read_item(first, "open", [])["ok"]))
	assert_eq(sim.calendar.slots_left, left - 1, "back under the glass the same day costs nothing")
	assert_true(bool(sim.read_item(second, "open", [])["ok"]))
	assert_false(Reading.is_open(sim.find_stored(first), sim), "one piece at a time")
	assert_false(bool(sim.read_item(first, "test", [0, "fire"])["ok"]), "a test needs the piece under the glass")
	H.end_days(sim, 1)
	assert_false(Reading.is_open(sim.find_stored(second), sim), "a reading ends with the day")


func test_a_test_needs_a_measure_and_uses_one_up() -> void:
	var sim := _sim()
	var uid := _opened(sim, FALCHION)
	var before := _measures(sim, "fire")
	_test(sim, uid, "fire", "fire")
	assert_eq(_measures(sim, "fire"), before - 1)
	for measure: Dictionary in Reading.measures(sim, "earth"):
		sim.armoury.remove_at(sim._stored_index(int(measure["uid"])))
	assert_false(bool(_test(sim, uid, "body", "earth")["ok"]), "none left in store")


func test_a_part_serves_for_its_reagent() -> void:
	var sim := _sim()
	var uid := _opened(sim, "rowan_wand")
	var part := H.stock(sim, "ectoplasm")
	assert_eq(_measures(sim, "soul"), 1)
	assert_eq(str(_test(sim, uid, "soul", "soul")["result"]), Reading.LIT)
	assert_true(sim.find_stored(part).is_empty(), "the ectoplasm went on it")


# --- What a reagent does -------------------------------------------------------------


func test_each_reagent_lights_flares_or_does_nothing_with_its_stress() -> void:
	var sim := _sim()
	var uid := _opened(sim, FALCHION)
	var stress: Dictionary = sim.tuning.value("reading.stress")
	var most := Reading.most(sim.find_stored(uid), sim.data)
	var nothing := _test(sim, uid, "fire", "mind")
	assert_eq(str(nothing["result"]), Reading.NEUTRAL, "Mind is neither Fire nor opposed to it")
	assert_eq(int(nothing["condition"]), most - int(stress["neutral"]))
	var flare := _test(sim, uid, "fire", "water")
	assert_eq(str(flare["result"]), Reading.FLARE, "Water is opposed to Fire")
	assert_eq(int(flare["condition"]), most - int(stress["neutral"]) - int(stress["opposed"]))
	var lit := _test(sim, uid, "fire", "fire")
	assert_eq(str(lit["result"]), Reading.LIT)
	assert_eq(int(lit["condition"]), most - int(stress["neutral"]) - int(stress["opposed"]) - int(stress["aligned"]))
	var notes: Array = _row(sim, uid)["reading"]["slots"].filter(func(slot: Dictionary) -> bool: return bool(slot["lit"]))
	assert_eq(str(notes[0]["rune"]), "fire", "it shows its shape")


func test_the_ring_of_opposites_is_redesign_16s() -> void:
	var data := H.content_data(ON)
	var ring := {"fire": ["water", "wind"], "wind": ["earth", "water"], "water": ["fire", "earth"], "earth": ["wind", "fire"],
		"mind": ["body", "soul"], "body": ["mind", "soul"], "soul": ["mind", "body"]}
	for aspect: String in ring:
		var opposed: Array = Reading.reagent(data, aspect)["opposed"]
		opposed.sort()
		var expected: Array = ring[aspect].duplicate()
		expected.sort()
		assert_eq(opposed, expected, aspect)


func test_a_boost_lights_to_any_reagent_only_once_the_domain_runes_are_lit() -> void:
	var sim := _sim()
	var uid := _opened(sim, FALCHION)
	assert_eq(str(_test(sim, uid, Enchant.BOOST, "fire")["result"]), Reading.NEUTRAL, "not before")
	_test(sim, uid, "fire", "fire")
	_test(sim, uid, "body", "body")
	assert_eq(str(_test(sim, uid, Enchant.BOOST, "wind")["result"]), Reading.LIT, "any reagent after (K-9)")


func test_a_careful_reading_burns_nothing() -> void:
	var sim := _sim()
	var uid := _opened(sim, LOCKPICKS)
	_light_all(sim, uid)
	var entry := sim.find_stored(uid)
	assert_true((entry.get("gone", []) as Array).is_empty(), "a rune is never burnt by the test that first lights it")
	assert_eq(Reading.lit_count(entry, sim.data), 4)


# --- Segments, and burning out --------------------------------------------------------


func test_working_a_lit_boost_past_a_segment_burns_it_out() -> void:
	var sim := _sim()
	var uid := _opened(sim, FALCHION)
	_light_all(sim, uid)
	_burn(sim, uid, Enchant.BOOST, "fire")
	var now := Enchant.of_entry(sim.find_stored(uid), sim.data)
	assert_eq(int(now["boost"]), 0, "the boost is gone")
	assert_eq(str(now["skill"]), "weapons", "the rest stays")


func test_a_domain_rune_burnt_out_leaves_the_others_double() -> void:
	var sim := _sim()
	var uid := _opened(sim, FALCHION)
	_burn(sim, uid, "fire", "water")
	var now := Enchant.of_entry(sim.find_stored(uid), sim.data)
	assert_eq(str(now["skill"]), Enchant.skill_at(["body", "body"], sim.data), "Body's double (K-10)")
	assert_true(Reading.is_unread(sim.find_stored(uid), sim.data))


func test_a_domain_rune_burnt_to_a_spare_cell_leaves_plain_gear() -> void:
	var sim := _sim()
	var uid := _opened(sim, FALCHION)
	assert_eq(Enchant.skill_at(["fire", "fire"], sim.data), "", "Fire's double is a spare cell")
	var burnt := _burn(sim, uid, "body", "mind")
	assert_true(bool(burnt.get("plain", false)))
	var entry := sim.find_stored(uid)
	assert_true(Enchant.of_entry(entry, sim.data).is_empty(), "no skill, no enchantment")
	assert_false(Reading.is_unread(entry, sim.data), "nothing left to read")
	assert_eq(str(_row(sim, uid)["card"]), str(Reading.words_of(sim.data)["plain_card"]))


func test_burning_the_mark_takes_a_level_off_and_then_the_curse() -> void:
	var sim := _sim()
	var uid := _opened(sim, LODESTONE)
	_light_all(sim, uid)
	_burn(sim, uid, Enchant.DAWDLE, "fire")
	assert_eq(Enchant.mark_level(Enchant.of_entry(sim.find_stored(uid), sim.data)), 1, "a level off")
	assert_true(Enchant.is_cursed(Enchant.of_entry(sim.find_stored(uid), sim.data)))
	_burn(sim, uid, Enchant.DAWDLE, "fire")
	assert_false(Enchant.is_cursed(Enchant.of_entry(sim.find_stored(uid), sim.data)), "the curse is burnt off")


func test_at_nothing_the_piece_breaks() -> void:
	var sim := _sim()
	var uid := _opened(sim, FALCHION)
	sim.find_stored(uid)["condition"] = 2
	var result := _test(sim, uid, "fire", "water")
	assert_true(bool(result["broke"]))
	assert_true(sim.find_stored(uid).is_empty(), "gone from the stores")
	assert_string_contains(str(sim.day_log), "cracked through")


# --- The mark ------------------------------------------------------------------------


func test_the_mark_shows_only_once_every_other_rune_is_lit() -> void:
	var sim := _sim()
	var uid := _opened(sim, LOCKPICKS)
	var strip := _strip(sim, uid)
	var mark := strip.find(Enchant.TITHE)
	assert_eq(mark, 4, "the mark's slot comes last")
	assert_eq((_row(sim, uid)["reading"]["slots"] as Array).size(), 4, "the glass shows four")
	assert_false(bool(sim.read_item(uid, "test", [mark, "fire"])["ok"]), "the glass shows no rune there yet")
	assert_eq((_row(sim, uid)["reading"]["sheet"]["marks"] as Array).size(), 10, "any mark could be on it")
	_light_all(sim, uid)
	assert_eq((_row(sim, uid)["reading"]["slots"] as Array).size(), 5, "the fifth shows after the four")
	var sheet: Dictionary = _row(sim, uid)["reading"]["sheet"]
	assert_eq((sheet["marks"] as Array).map(func(m: Dictionary) -> int: return int(m["level"])), [1, 1, 1, 1, 1],
		"one rune: a maker's mark or a single curse")
	assert_eq(str(sim.read_item(uid, "test", [mark, "wind"])["result"]), Reading.LIT)
	assert_true(bool(_row(sim, uid)["cursed"]), "the curse shows once its rune is lit")
	var lifted := sim.lift_curse(uid)
	assert_ne(str(lifted.get("error", "")), "There is no curse on that to lift.", "the temple will lift a curse the desk has seen")


# --- The sheet, and the call -----------------------------------------------------------


func test_the_sheet_never_crosses_off_the_truth_and_narrows_as_runes_light() -> void:
	var sim := _sim()
	var uid := _opened(sim, LOCKPICKS)
	var sheet: Dictionary = _row(sim, uid)["reading"]["sheet"]
	assert_has(sheet["skills"], "locks_and_devices")
	assert_has(sheet["boost"], 2)
	assert_has(sheet["grants"], 0)
	_test(sim, uid, "mind", "body")  # Body is opposed to Mind: it flares.
	_test(sim, uid, "body", "wind")  # Wind is neither Body nor opposed to it.
	sheet = _row(sim, uid)["reading"]["sheet"]
	assert_has(sheet["skills"], "locks_and_devices", "still there after a flare and a nothing")
	var narrowed := (sheet["skills"] as Array).size()
	_test(sim, uid, "mind", "mind")
	sheet = _row(sim, uid)["reading"]["sheet"]
	assert_lt((sheet["skills"] as Array).size(), narrowed, "a lit Mind rune crosses off every skill without Mind")
	for skill: Variant in sheet["skills"]:
		assert_true(Enchant.aspects_of({"skill": skill}, sim.data).has("mind") or str(skill).is_empty(), str(skill))
	_light_all(sim, uid)
	sheet = _row(sim, uid)["reading"]["sheet"]
	assert_eq(sheet["skills"], ["locks_and_devices"])
	assert_eq(sheet["boost"], [2])
	assert_eq(sheet["grants"], [0])


func test_a_right_call_writes_up_the_card() -> void:
	var sim := _sim()
	var uid := _opened(sim, LOCKPICKS)
	var right := sim.read_item(uid, "call", [{"skill": "locks_and_devices", "boost": 2, "grants": 0, "mark": Enchant.TITHE, "level": 1}])
	assert_true(bool(right["right"]), "a call can be made before every rune is lit")
	assert_false(Reading.is_unread(sim.find_stored(uid), sim.data))
	var row := _row(sim, uid)
	assert_eq(str(row["card"]), Enchant.card(Enchant.of_item(sim.data.item_def(LOCKPICKS)), sim.data))
	assert_true(bool(row["cursed"]))
	assert_false(bool(sim.read_item(uid, "open", [])["ok"]), "nothing left to read")


func test_a_wrong_call_costs_a_segment_and_burns_nothing() -> void:
	var sim := _sim()
	var uid := _opened(sim, LOCKPICKS)
	var before := Reading.condition(sim.find_stored(uid), sim.data)
	var wrong := sim.read_item(uid, "call", [{"skill": "locks_and_devices", "boost": 2, "grants": 0, "mark": "", "level": 0}])
	assert_false(bool(wrong["right"]))
	assert_eq(int(wrong["condition"]), before - sim.tuning.get_int("reading.wrong_call"))
	assert_false(bool(wrong["burnt"]))
	assert_true(Reading.is_unread(sim.find_stored(uid), sim.data))
	sim.find_stored(uid)["condition"] = 3
	assert_true(bool(sim.read_item(uid, "call", [{"skill": "weapons", "boost": 0, "grants": 0, "mark": "", "level": 0}])["broke"]),
		"a wrong call can break it")


func test_the_call_reads_a_levelled_curses_level() -> void:
	var sim := _sim()
	var uid := _opened(sim, LODESTONE)
	var guess := {"skill": "pathfinding", "boost": 2, "grants": 0, "mark": Enchant.DAWDLE, "level": 1}
	assert_false(bool(sim.read_item(uid, "call", [guess])["right"]))
	guess["level"] = 2
	assert_true(bool(sim.read_item(uid, "call", [guess])["right"]))


# --- On the road ---------------------------------------------------------------------


func _road_sim(level: int) -> Simulation:
	var levels := {}
	for skill_id: String in H.content_data().skill_order:
		levels[skill_id] = 4
	levels["spellcraft"] = level
	levels["warding"] = 0
	levels["ritual_lore"] = 0
	return H.quiet_sim({"visible_tags": ["beasts"], "distance_days": 1},
		[H.adventurer("a1", "Fighter", "B", {"skill_levels": levels})], ON)


func _carried(sim: Simulation, items: Array) -> Array[int]:
	var uids: Array[int] = []
	for item_id: Variant in items:
		uids.append(H.stock(sim, str(item_id)))
	var party := Party.new()
	party.id = 999
	party.member_ids.assign(["a1"])
	for uid: int in uids:
		sim.find_stored(uid)["lent"] = party.id
	Enchant.after_job(sim, party)
	return uids


func test_arcane_on_the_road_reads_by_the_table() -> void:
	for case: Array in [[0, [0, 0]], [1, [1, 0]], [2, [1, 1]], [3, [2, 2]], [6, [2, 2]]]:
		var sim := _road_sim(int(case[0]))
		var uids := _carried(sim, [LOCKPICKS, "huntsmans_tusk", FALCHION])
		var read: Array = []
		for uid: int in uids.slice(0, 2):
			read.append(Reading.lit_count(sim.find_stored(uid), sim.data))
		assert_eq(read, case[1], "level %d" % int(case[0]))
		assert_eq(Reading.lit_count(sim.find_stored(uids[2]), sim.data), 0, "two pieces at most, level %d" % int(case[0]))
		if int(case[0]) > 0:
			assert_string_contains(str(sim.day_log), "on the road")


func test_arcane_on_the_road_puts_no_stress_on_a_piece() -> void:
	var sim := _road_sim(3)
	var uids := _carried(sim, [FALCHION])
	var entry := sim.find_stored(uids[0])
	assert_eq(Reading.condition(entry, sim.data), Reading.most(entry, sim.data))


# --- Keeping it --------------------------------------------------------------------------


func test_a_reading_is_saved() -> void:
	var sim := _sim()
	var uid := _opened(sim, FALCHION)
	_test(sim, uid, "fire", "water")
	_test(sim, uid, "fire", "fire")
	var loaded := Simulation.from_save(sim.data, bytes_to_var(var_to_bytes(sim.snapshot())))
	var entry := loaded.find_stored(uid)
	assert_eq(Reading.lit_count(entry, loaded.data), 1)
	assert_eq(Reading.condition(entry, loaded.data), Reading.condition(sim.find_stored(uid), sim.data))
	assert_true(Reading.is_open(entry, loaded), "still under the glass")


func test_reading_is_replayed_from_the_action_log() -> void:
	var sim := _sim()
	var uid := _opened(sim, FALCHION)
	_test(sim, uid, "fire", "fire")
	var log := sim.action_log.duplicate(true)
	var again := _sim()
	H.stock(again, FALCHION)
	for action: Dictionary in log:
		again.apply_action(action)
	assert_eq(Reading.lit_count(again.find_stored(uid), again.data), 1)


## An unread piece is read at the desk, not appraised; anything else is
## appraised in the circle as before, until K8 retires appraisal.
func test_an_unread_piece_is_not_appraised_but_other_things_are() -> void:
	var sim := _sim({"magic.enabled": true})
	var uid := H.stock(sim, FALCHION)
	sim.find_stored(uid)["room"] = "magic_room"
	var refused := sim.appraise(uid)
	assert_false(bool(refused["ok"]))
	assert_string_contains(str(refused.get("error", "")), "under the glass")
	var plain := H.stock(sim, "boar_spear")
	sim.find_stored(plain)["room"] = "magic_room"
	var appraised := sim.appraise(plain)
	assert_true(bool(appraised["ok"]), str(appraised.get("error", "")))
	# Once read, the piece may be laid in the circle like anything else.
	sim.find_stored(uid)["known"] = true
	assert_true(bool(sim.appraise(uid)["ok"]))


func test_the_reagents_and_the_words_check_clean() -> void:
	assert_eq(Reading.validate(H.content_data(ON)), [] as Array[String])


## The command line's --reading-test (ui/main.gd): an unread piece in the
## Armoury for each kind of card, and enough of every reagent, Soul's from a
## part, to read them with.
func test_the_test_shelf_holds_a_piece_of_each_kind_and_reagents_to_read_them() -> void:
	var sim := _sim()
	var pieces := Reading.stock_test_shelf(sim)
	var shapes: Array[String] = []
	for uid: int in pieces:
		var entry := sim.find_stored(uid)
		assert_true(Reading.is_unread(entry, sim.data), str(entry["item"]))
		assert_eq(str(entry["room"]), "armoury")
		shapes.append(Reading.test_shape(Enchant.of_item(sim.data.item_def(str(entry["item"])))))
	for shape: String in ["spare", Enchant.BOOST, Enchant.GRANT, "both", Enchant.MAKER] + Enchant.CURSES:
		assert_true(shapes.has(shape), "a piece that is %s" % shape)
	assert_eq(shapes.size(), pieces.size(), "one piece of each kind")
	for row: Dictionary in Reading.tray(sim):
		assert_true(int(row["count"]) >= Reading.TEST_MEASURES, "measures of %s" % row["aspect"])
	# Run again, it adds pieces but no reagents past the measure.
	var before := Reading.measures(sim, "fire").size()
	Reading.stock_test_shelf(sim)
	assert_eq(Reading.measures(sim, "fire").size(), before)


func test_the_test_shelf_stocks_nothing_with_reading_off() -> void:
	var sim := _sim({"items.reading": false})
	var before := sim.armoury.size()
	assert_eq(Reading.stock_test_shelf(sim), [] as Array[int])
	assert_eq(sim.armoury.size(), before)
