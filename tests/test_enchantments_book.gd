extends GutTest
## The book of enchantments, desk stage DS7 (docs/design/desk-build-brief.md,
## 11; docs/design/enchantments-book-requirements.md, 6): it prints nothing
## the rules contradict; every number in it is filled in from tuning or the
## data; a spare cell stays blank until a piece on it is called right; a
## maker's line appears only after a right call; what the clerk wrote in is
## saved; every link turns to a block the book has; and nothing at all with
## reading off. The links from the rune sheet are tests/test_ui_enchantments_book.gd's.

const H := preload("res://tests/helpers.gd")
const ON := {"resolution.puzzle": true, "items.enchant": true, "items.reading": true}
## Fire and Fire, a spare cell, +3, no mark.
const EMBER := "dragons_ember"
## Tactics, grants 1, +1, a maker's mark.
const BATON := "drillmasters_baton"


func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim({}, [H.adventurer("a1", "Cleric", "D")], all)


func _opened(sim: Simulation, item_id: String) -> int:
	var uid := H.stock(sim, item_id)
	assert_true(bool(sim.read_item(uid, "open", [])["ok"]))
	return uid


## The guess that names the piece's whole card.
func _truth(sim: Simulation, item_id: String) -> Dictionary:
	var enchant := Enchant.of_item(sim.data.item_def(item_id))
	return {"skill": Enchant.skill_of(enchant, sim.data), "boost": int(enchant.get(Enchant.BOOST, 0)),
		"grants": int(enchant.get("grants", 0)), "mark": Enchant.mark_kind(enchant), "level": Enchant.mark_level(enchant)}


func _book(sim: Simulation) -> Dictionary:
	return sim.enchantments_view()


func _section(book: Dictionary, id: String) -> Dictionary:
	for section: Dictionary in book["sections"]:
		if section["id"] == id:
			return section
	return {}


## Every block the book can turn to, by its id: rows, and table rows.
func _blocks(book: Dictionary) -> Dictionary:
	var out := {}
	for section: Dictionary in book["sections"]:
		for row: Dictionary in section["rows"]:
			if row.has("id"):
				out[row["id"]] = row
			if row["kind"] == "table":
				for line: Dictionary in row["rows"]:
					if line.has("id"):
						out[line["id"]] = line
	return out


## Every piece of text the book prints, as one list.
func _texts(book: Dictionary) -> Array[String]:
	var out: Array[String] = [str(book["title"]), str(book["subtitle"])]
	for section: Dictionary in book["sections"]:
		out.append_array([str(section["name"]), str(section["intro"])])
		for row: Dictionary in section["rows"]:
			if row["kind"] == "table":
				out.append_array(row["columns"])
				for line: Dictionary in row["rows"]:
					for cell: Dictionary in line["cells"]:
						out.append(str(cell["text"]))
			else:
				out.append_array([str(row.get("name", "")), str(row["text"])])
	return out


func _all_text(book: Dictionary) -> String:
	return "\n".join(PackedStringArray(_texts(book)))


# --- The switch and the shape ---------------------------------------------------------


func test_off_there_is_no_book() -> void:
	assert_eq(_sim({"items.reading": false}).enchantments_view(), {})


func test_the_sections_are_the_requirements_in_reading_order() -> void:
	var book := _book(_sim())
	var ids: Array[String] = []
	for section: Dictionary in book["sections"]:
		ids.append(str(section["id"]))
		assert_false(str(section["name"]).is_empty(), "%s has a name" % section["id"])
		assert_false(str(section["intro"]).is_empty(), "%s has an opening paragraph" % section["id"])
	assert_eq(ids, EnchantmentsBook.SECTIONS)
	assert_false(ids.has("alchemy"), "the alchemy section waits for the bench")
	assert_eq(book["indexes"].size(), 2, "the names and the makers' marks; no materials index yet")


func test_the_view_is_not_part_of_the_simulations_view() -> void:
	var sim := _sim()
	assert_false(sim.view().has("enchantments"), "the golden traces hash view(): the book is its own screen view")
	assert_true(Simulation.SCREEN_VIEWS.has("enchantments_view"))


# --- Nothing the rules contradict -----------------------------------------------------


func test_every_skills_pair_is_the_one_in_skills_json() -> void:
	var sim := _sim()
	var blocks := _blocks(_book(sim))
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skills.json"))
	var order: Array = sim.data.aspects.keys()
	for record: Variant in doc["skills"]:
		var skill := str(record["id"])
		var pair: Array = (record["aspects"] as Array).duplicate()
		pair.sort_custom(func(a: Variant, b: Variant) -> bool: return order.find(a) < order.find(b))
		assert_true(blocks.has("skill_" + skill), "%s has a cell in the grid" % skill)
		var cells: Array = blocks["skill_" + skill]["cells"]
		assert_eq(cells[0]["runes"], pair, "%s's pair" % skill)
		assert_eq(str(cells[1]["text"]), str(record["name"]))


func test_the_grid_has_all_28_pairs_and_the_spare_cells_are_the_unskilled_ones() -> void:
	var sim := _sim()
	var grid: Dictionary = {}
	for row: Dictionary in _section(_book(sim), "skills")["rows"]:
		if row["kind"] == "table":
			grid = row
			break
	var n := sim.data.aspects.size()
	assert_eq(grid["rows"].size(), n * (n + 1) / 2)
	var spare := 0
	for line: Dictionary in grid["rows"]:
		var pair: Array = line["cells"][0]["runes"]
		if Enchant.skill_at(pair, sim.data).is_empty():
			spare += 1
			assert_eq(str(line["id"]), EnchantmentsBook.cell_id(pair))
		else:
			assert_eq(str(line["id"]), "skill_" + Enchant.skill_at(pair, sim.data))
	assert_eq(spare, n * (n + 1) / 2 - sim.data.skill_order.size())


func test_every_reagents_opposed_aspects_are_the_ones_in_reagents_json() -> void:
	var sim := _sim()
	var blocks := _blocks(_book(sim))
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/reagents.json"))
	for record: Variant in doc["reagents"]:
		var row: Dictionary = blocks["reagent_" + str(record["id"])]
		var names := PackedStringArray()
		for aspect: Variant in record["opposed"]:
			names.append(EnchantmentsBook.aspect_name(sim.data, str(aspect)))
		assert_eq(str(row["cells"][0]["text"]), str(record["name"]))
		assert_eq(row["cells"][1]["runes"], [str(record["aspect"])])
		assert_eq(str(row["cells"][2]["text"]), ", ".join(names), "%s flares" % record["id"])


func test_every_aspects_opposite_is_the_one_in_aspects_json() -> void:
	var sim := _sim()
	var blocks := _blocks(_book(sim))
	for aspect: String in sim.data.aspects:
		var opposite := str(sim.data.aspects[aspect]["opposite"])
		assert_eq(str(blocks["aspect_" + aspect]["cells"][2]["link"]), "aspect_" + opposite)


func test_the_mirror_table_is_tithes() -> void:
	var sim := _sim()
	var text := _all_text(_book(sim))
	for skill: String in sim.data.skill_order:
		var mirrored := Enchant.mirror({"skill": skill}, sim.data)
		if not mirrored.is_empty():
			assert_string_contains(text, str(Skills.def_of(sim.data, mirrored)["name"]))


func test_every_rune_and_curse_has_its_block() -> void:
	var blocks := _blocks(_book(_sim()))
	var sim := _sim()
	for rune: String in sim.data.aspects.keys() + [Enchant.BOOST, Enchant.GRANT, Enchant.MAKER] + Enchant.CURSES:
		assert_true(blocks.has("rune_" + rune), "rune_" + rune)
	for kind: String in [Enchant.MAKER] + Enchant.CURSES:
		assert_true(blocks.has("curse_" + kind), "curse_" + kind)
	for anchor: String in ["grid", "domain", "impact", "mark", "does_grant", "does_boost"]:
		assert_true(blocks.has(anchor), anchor)


func test_every_link_turns_to_a_block_the_book_has() -> void:
	var book := _book(_sim())
	var blocks := _blocks(book)
	var links: Array[String] = []
	for section: Dictionary in book["sections"]:
		for row: Dictionary in section["rows"]:
			for link: Dictionary in row.get("links", []):
				links.append(str(link["id"]))
			if row["kind"] == "table":
				for line: Dictionary in row["rows"]:
					for cell: Dictionary in line["cells"]:
						if not str(cell.get("link", "")).is_empty():
							links.append(str(cell["link"]))
	for index: Dictionary in book["indexes"]:
		for line: Dictionary in index["lines"]:
			for link: Dictionary in line["links"]:
				links.append(str(link["id"]))
	assert_gt(links.size(), 50)
	for id: String in links:
		assert_true(blocks.has(id), "a link to %s" % id)


# --- Every number from tuning or the data ---------------------------------------------


func test_the_words_hold_no_number() -> void:
	var doc: Dictionary = H.content_data(ON).reports["enchantments_book"].duplicate(true)
	doc.erase("about")
	var digit := RegEx.create_from_string("[0-9]")
	assert_null(digit.search(JSON.stringify(doc)), "every number is filled in from tuning or the data")


func test_the_numbers_follow_tuning() -> void:
	var base := _all_text(_book(_sim()))
	var tuned := _all_text(_book(_sim({"reading.wrong_call": 7, "reading.segment": 11, "reading.stress.opposed": 13,
		"reading.stress.aligned": 4, "items.price.maker": 37, "money.temple_curse": 419,
		"items.unlucky_loot_factor": 0.29, "items.dawdle_days": 6,
		"items.unlucky": {"1": {"per_level": 0, "per_gap": 0}, "2": {"per_level": 0, "per_gap": 0}, "3": {"per_level": 17, "per_gap": 23}}})))
	for said: String in ["7 off the condition", "starts at 11", "another 11", "13 when it flares", "4 when the rune lights",
			"37 copper", "419 copper", "29 in a hundred", "6 days", "From level 3", "Unlucky 3: 17", "23 more"]:
		assert_string_contains(tuned, said)
		assert_false(base.contains(said), "%s is tuning's, not the words'" % said)
	assert_false(tuned.contains("Unlucky 2:"), "a level that does nothing to a short line is not printed")
	assert_string_contains(base, "adds a day to each leg")


# --- What the clerk writes in ----------------------------------------------------------


func test_a_spare_cell_stays_blank_until_a_piece_on_it_is_called_right() -> void:
	var sim := _sim()
	var id := EnchantmentsBook.cell_id(["fire", "fire"])
	var words := EnchantmentsBook.words_of(sim.data)
	var blank: Dictionary = _blocks(_book(sim))[id]["cells"][1]
	assert_eq(str(blank["text"]), str(words["not_known"]))
	assert_true(bool(blank.get("faint", false)))
	sim.calendar.day = 4
	var uid := _opened(sim, EMBER)
	var wrong := _truth(sim, EMBER)
	wrong["boost"] = 1
	assert_false(bool(sim.read_item(uid, "call", [wrong])["right"]))
	assert_true(bool(_blocks(_book(sim))[id]["cells"][1].get("faint", false)), "a wrong call writes nothing")
	assert_true(bool(sim.read_item(uid, "call", [_truth(sim, EMBER)])["right"]))
	var written: Dictionary = _blocks(_book(sim))[id]["cells"][1]
	assert_true(bool(written.get("hand", false)), "in the clerk's hand")
	assert_false(written.has("faint"))
	assert_string_contains(str(written["text"]), str(sim.data.item_def(EMBER)["name"]))
	assert_string_contains(str(written["text"]), Enchant.card(Enchant.of_item(sim.data.item_def(EMBER)), sim.data))
	assert_string_contains(str(written["note"]), "day 4")
	for other: Array in [["water", "water"], ["fire", "water"], ["water", "soul"]]:
		assert_true(bool(_blocks(_book(sim))[EnchantmentsBook.cell_id(other)]["cells"][1].get("faint", false)),
			"%s is still blank" % [other])


func test_a_makers_line_appears_only_after_a_right_call() -> void:
	var sim := _sim()
	var makers: Dictionary = _book(sim)["indexes"][1]
	assert_eq(str(makers["id"]), "makers")
	assert_eq(makers["lines"].size(), 0, "nothing until a maker's mark is read")
	var uid := _opened(sim, BATON)
	var wrong := _truth(sim, BATON)
	wrong["mark"] = ""
	assert_false(bool(sim.read_item(uid, "call", [wrong])["right"]))
	assert_eq(_book(sim)["indexes"][1]["lines"].size(), 0, "a wrong call writes nothing")
	assert_true(bool(sim.read_item(uid, "call", [_truth(sim, BATON)])["right"]))
	var lines: Array = _book(sim)["indexes"][1]["lines"]
	assert_eq(lines.size(), 1)
	var mark: Dictionary = sim.data.item_def(BATON)["enchant"]["mark"]
	assert_eq(str(lines[0]["text"]), str(mark["text"]))
	assert_true(bool(lines[0]["hand"]))
	assert_string_contains(str(lines[0]["note"]), str(sim.data.item_def(BATON)["name"]).to_lower())
	assert_eq(EnchantmentsBook.learned(sim, "maker_" + BATON, EnchantmentsBook.MAKER_KEY)["source"], "reading")


func test_a_piece_with_a_skill_and_no_maker_writes_nothing() -> void:
	var sim := _sim()
	var uid := _opened(sim, "ashford_falchion")
	assert_true(bool(sim.read_item(uid, "call", [_truth(sim, "ashford_falchion")])["right"]))
	assert_false(sim.books_known.has(EnchantmentsBook.BOOK), "the book is printed in full; nothing to write in")


func test_what_the_clerk_wrote_in_is_saved() -> void:
	var sim := _sim()
	var uid := _opened(sim, EMBER)
	sim.read_item(uid, "call", [_truth(sim, EMBER)])
	var loaded := Simulation.from_save(sim.data, bytes_to_var(var_to_bytes(sim.snapshot())))
	var cell: Dictionary = _blocks(loaded.enchantments_view())[EnchantmentsBook.cell_id(["fire", "fire"])]["cells"][1]
	assert_true(bool(cell.get("hand", false)))


func test_the_view_is_kept_until_the_clerk_writes_something_in() -> void:
	var sim := _sim()
	var first := _book(sim)
	assert_same(_book(sim), first, "kept while nothing changes")
	var uid := _opened(sim, BATON)
	sim.read_item(uid, "call", [_truth(sim, BATON)])
	assert_ne(_book(sim)["indexes"][1]["lines"].size(), first["indexes"][1]["lines"].size())


# --- Alchemy (K10) ---------------------------------------------------------------------


func test_with_the_bench_on_the_alchemy_section_comes_after_the_reagents() -> void:
	var book := _book(_sim({"items.alchemy": true}))
	var ids: Array[String] = []
	for section: Dictionary in book["sections"]:
		ids.append(str(section["id"]))
	var want := EnchantmentsBook.SECTIONS.duplicate()
	want.append(EnchantmentsBook.ALCHEMY)
	assert_eq(ids, want, "the processes and recipes come last, before the index (requirements 3)")
	var alchemy := _section(book, EnchantmentsBook.ALCHEMY)
	assert_false(str(alchemy["name"]).is_empty())
	assert_false(str(alchemy["intro"]).is_empty(), "with its opening paragraph")


func test_the_alchemy_section_prints_each_process_and_recipe_from_the_data() -> void:
	var sim := _sim({"items.alchemy": true})
	var book := _book(sim)
	var blocks := _blocks(book)
	for record: Variant in Alchemy.processes(sim.data):
		var process := record as Dictionary
		var row: Dictionary = blocks.get("process_" + str(process["id"]), {})
		assert_false(row.is_empty(), "a block for %s, for its tool to turn to" % process["id"])
		var text := str(row.get("text", ""))
		for said: String in [str(process["name"]), str(process["tool"]).to_lower(), str(process["form_name"]).to_lower()]:
			assert_string_contains(text, said, "%s's line names %s" % [process["id"], said])
		assert_eq(text.contains(" dry "), bool(process["dry"]), "%s says dry only where it wants it" % process["id"])
	for record: Variant in Alchemy.recipes(sim.data):
		var recipe := record as Dictionary
		var row: Dictionary = blocks.get("recipe_" + str(recipe["id"]), {})
		assert_false(row.is_empty(), "a block for the recipe %s" % recipe["id"])
		var cells: Array = row.get("cells", [])
		assert_eq(str(cells[0]["text"]), sim.data.item_name(str(recipe["makes"])), "the product by name")
		if not Reading.reagents(sim.data).any(func(each: Variant) -> bool: return str((each as Dictionary)["id"]) == str(recipe["makes"])):
			assert_eq(str(cells[0].get("link", "")), "", "%s is no reagent, so links nowhere" % recipe["makes"])
		else:
			assert_true(blocks.has(str(cells[0]["link"])), "the product links to its reagent")
		var needs := str(cells[2]["text"]).to_lower()
		for need: Variant in recipe["needs"]:
			var aspect := Alchemy.need_aspect(sim.data, recipe, need)
			var said := EnchantmentsBook.aspect_name(sim.data, aspect).to_lower() if not aspect.is_empty() else "any"
			assert_string_contains(needs, said, "%s needs %s, the opposite worked out" % [recipe["id"], aspect])
	assert_false(_all_text(book).contains("{"), "every number and name filled in")


func test_the_index_names_the_processes_and_the_recipes_with_the_bench_on() -> void:
	var on := _book(_sim({"items.alchemy": true}))
	var off := _book(_sim())
	var links := []
	for line: Dictionary in on["indexes"][0]["lines"]:
		for link: Dictionary in line["links"]:
			links.append(str(link["id"]))
	var blocks := _blocks(on)
	for id: Variant in links:
		assert_true(blocks.has(str(id)), "%s turns to a block" % id)
	assert_true(links.any(func(id: String) -> bool: return id.begins_with("process_")), "the index names the processes")
	assert_true(links.any(func(id: String) -> bool: return id.begins_with("recipe_")), "and the recipes")
	for line: Dictionary in off["indexes"][0]["lines"]:
		for link: Dictionary in line["links"]:
			assert_false(str(link["id"]).begins_with("process_") or str(link["id"]).begins_with("recipe_"),
				"none with the bench off")
