extends GutTest
## The two books as the clerk's copy shows them, stage K5a (BookViews;
## brief 10.5): entries in order of name, what is printed in print and what
## was learned in the clerk's hand with the day and where from, a blank
## for each field the copy does not show yet, the indexes, and above all
## that nothing in the view is a field the clerk has not been printed or
## learned. With the facts off there are no books.

const H := preload("res://tests/helpers.gd")
const BOOKS := preload("res://tests/book_fixtures.gd")
const ON := {"resolution.puzzle": true, "interview.facts": true}
const LEARNING := {"resolution.puzzle": true, "interview.facts": true, "books.learning": true}


func _sim(overrides: Dictionary = LEARNING) -> Simulation:
	return H.quiet_sim({}, [], overrides, BOOKS.extras())


func _entry(sim: Simulation, book: String, id: String) -> Dictionary:
	for entry: Dictionary in BookViews.view(sim)["books"][book]["entries"]:
		if entry["id"] == id:
			return entry
	return {}


func _row(entry: Dictionary, key: String) -> Dictionary:
	for row: Dictionary in entry["rows"]:
		if row["key"] == key:
			return row
	return {}


## Every word of a book's view, to look for what must not be there.
func _all_words(sim: Simulation, book: String) -> String:
	return JSON.stringify(BookViews.view(sim)["books"][book])


func test_with_the_facts_off_there_are_no_books() -> void:
	assert_eq_deep(BookViews.view(_sim({})), {})
	assert_false(_sim({}).view().has("books"))
	assert_true(_sim(ON).view().has("books"))


func test_entries_are_in_order_of_name_with_their_letter() -> void:
	var shown: Dictionary = BookViews.view(_sim())["books"]
	var names: Array = (shown[Books.BESTIARY]["entries"] as Array).map(func(entry: Dictionary) -> String: return entry["name"])
	assert_eq(names, ["Bird", "Goblin", "Hydra", "Lizard", "Rat", "Spirit", "Wasp"])
	assert_eq(str(shown[Books.PERILS]["entries"][0]["letter"]), "C")
	assert_eq(str(shown[Books.BESTIARY]["heading"]), "Bestiary")
	assert_false((shown[Books.BESTIARY]["rules"] as Array).is_empty(), "the bestiary carries the rules")
	assert_true((shown[Books.PERILS]["rules"] as Array).is_empty())


func test_with_learning_off_every_field_is_printed() -> void:
	var sim := _sim(ON)
	for book: String in Books.BOOKS:
		for entry: Dictionary in BookViews.view(sim)["books"][book]["entries"]:
			for row: Dictionary in entry["rows"]:
				assert_false(bool(row.get("blank", false)), "%s %s is printed" % [entry["id"], row["key"]])
				assert_false(bool(row["hand"]))
	var spirit := _entry(sim, Books.BESTIARY, "spirit")
	assert_eq(str(_row(spirit, "calls_for")["text"]), "Calls for: Undead 3, the best of them, for blood.")
	assert_eq(str(_row(spirit, "sign:a_voice_below")["text"]), "a voice under the floor")


func test_a_common_entry_is_printed_whole() -> void:
	var rat := _entry(_sim(), Books.BESTIARY, "rat")
	assert_eq(str(_row(rat, "kind")["text"]), "Beast of field and wood")
	assert_eq(str(_row(rat, "folk_names")["text"]), "Also called cellar dog.")
	assert_eq(str(_row(rat, "lives_in")["text"]), "Lives in towns.")
	assert_eq(str(_row(rat, "calls_for")["text"]), "Calls for: Beasts 1, the whole party, for the fee.")
	assert_eq(str(_row(rat, "group")["text"]), "Usually two or three. A pack: each line 1 more. Many: each line 2 more.")
	assert_eq(str(_row(rat, "part:rat_tail")["text"]), "Rat's tail (Body)")
	assert_true(rat["rows"].all(func(row: Dictionary) -> bool: return not bool(row["hand"]) and str(row["note"]).is_empty()))


func test_a_creature_with_two_ways_shows_both() -> void:
	var goblin := _entry(_sim(), Books.BESTIARY, "goblin")
	var calls: Array = goblin["rows"].filter(func(row: Dictionary) -> bool: return row["key"] == "calls_for")
	assert_eq(calls.size(), 2)
	assert_true(str(calls[0]["text"]).begins_with("By force: "))
	assert_true(str(calls[1]["text"]).begins_with("By bargain: Negotiation 1"))


func test_an_uncommon_entry_shows_its_tags_without_levels_and_blanks_the_rest() -> void:
	var sim := _sim()
	var spirit := _entry(sim, Books.BESTIARY, "spirit")
	assert_eq(str(_row(spirit, "tags")["text"]), "Calls for: Undead ?.")
	assert_true(_row(spirit, "calls_for").is_empty())
	assert_true(bool(_row(spirit, "folk_names")["blank"]))
	assert_eq(str(_row(spirit, "folk_names")["label"]), "Also called")
	assert_true(_row(spirit, "sign:cold_floor").is_empty(), "an unknown sign has no row")
	assert_true(bool(_row(spirit, "look_alikes")["blank"]))
	assert_false(_row(spirit, "look_alikes").has("links"))


func test_a_rare_entry_shows_its_name_and_hearsay() -> void:
	var hydra := _entry(_sim(), Books.BESTIARY, "hydra")
	assert_eq(str(hydra["name"]), "Hydra")
	assert_eq(str(_row(hydra, "hearsay")["text"]), "Hearsay: \"Cut one, two grow.\"")
	assert_true(bool(_row(hydra, "calls_for")["blank"]))
	assert_true(bool(_row(hydra, "lives_in")["blank"]))


func test_no_view_shows_a_field_the_clerk_was_not_printed_or_taught() -> void:
	var sim := _sim()
	var bestiary := _all_words(sim, Books.BESTIARY)
	var perils := _all_words(sim, Books.PERILS)
	# The spirit's two unprinted signs, its folk name, its level and its lore.
	for words: String in ["a floor cold to stand on", "a voice under the floor", "the wet lady", "Undead 3",
			"Drowned, and not done with it.", "Ectoplasm"]:
		assert_false(bestiary.contains(words), "the bestiary does not show %s" % words)
	# The hydra's sign, its levels and its lore. (Goblins live in the marsh too.)
	for words: String in ["many heads", "Beasts 5", "Wilderness ?", "Many heads."]:
		assert_false(bestiary.contains(words), "the bestiary does not show %s" % words)
	# The cursed clasp (uncommon): its fourth sign, folk name and lore.
	for words: String in ["a ring of frost round it", "the cold hand", "Do not touch it."]:
		assert_false(perils.contains(words), "the book of perils does not show %s" % words)
	# Every row the view gives is a key the copy shows, or a blank.
	for book: String in Books.BOOKS:
		for entry: Dictionary in BookViews.view(sim)["books"][book]["entries"]:
			for row: Dictionary in entry["rows"]:
				if bool(row.get("blank", false)):
					assert_eq(str(row["text"]), "")
				else:
					assert_true(Books.knows(sim, book, str(entry["id"]), str(row["key"])), "%s %s" % [entry["id"], row["key"]])


func test_what_was_learned_is_in_the_clerks_hand_with_when_and_from_where() -> void:
	var sim := _sim()
	Books.learn(sim, Books.BESTIARY, "spirit", ["calls_for", "sign:cold_floor", "folk_names"], "debrief", "Brannoc")
	var spirit := _entry(sim, Books.BESTIARY, "spirit")
	var calls := _row(spirit, "calls_for")
	assert_eq(str(calls["text"]), "Calls for: Undead 3, the best of them, for blood.")
	assert_true(bool(calls["hand"]))
	assert_eq(str(calls["note"]), "day %d, at a debrief (Brannoc)" % sim.calendar.day)
	assert_true(_row(spirit, "tags").is_empty(), "the full lines take the place of the tags")
	assert_eq(str(_row(spirit, "sign:cold_floor")["text"]), "a floor cold to stand on")
	assert_eq(str(_row(spirit, "folk_names")["text"]), "Also called the wet lady.")
	# What was printed stays in print.
	assert_false(bool(_row(spirit, "kind")["hand"]))
	Books.learn(sim, Books.BESTIARY, "spirit", ["look_alikes"], "collegium")
	var alike := _row(_entry(sim, Books.BESTIARY, "spirit"), "look_alikes")
	assert_eq(str(alike["note"]), "day %d, a page copied at the Collegium" % sim.calendar.day)
	assert_eq_deep(alike["links"], [{"id": "lizard", "name": "Lizard"}] as Array[Dictionary])


func test_the_index_of_names_lists_folk_names_the_copy_shows() -> void:
	var sim := _sim()
	var names: Dictionary = BookViews.view(sim)["books"][Books.BESTIARY]["indexes"][0]
	assert_eq(str(names["id"]), "names")
	var lines: Array = (names["lines"] as Array).map(func(line: Dictionary) -> String: return line["text"])
	assert_true(lines.has("cellar dog, see Rat"))
	assert_false(lines.has("the wet lady, see Spirit"), "not until it is learned")
	assert_true(lines.has("Spirit"))
	var see_rat: Dictionary = (names["lines"] as Array).filter(func(line: Dictionary) -> bool: return line["text"] == "cellar dog, see Rat")[0]
	assert_eq_deep(see_rat["links"], [{"id": "rat", "name": "Rat"}])
	Books.learn(sim, Books.BESTIARY, "spirit", ["folk_names"], "client")
	lines = (BookViews.view(sim)["books"][Books.BESTIARY]["indexes"][0]["lines"] as Array).map(
		func(line: Dictionary) -> String: return line["text"])
	assert_true(lines.has("the wet lady, see Spirit"))


func test_the_index_of_signs_lists_only_signs_the_copy_shows() -> void:
	var sim := _sim()
	var signs: Dictionary = BookViews.view(sim)["books"][Books.BESTIARY]["indexes"][1]
	var lines: Array = (signs["lines"] as Array).map(func(line: Dictionary) -> String: return line["text"])
	assert_true(lines.has("sheep turned to stone: Bird, Lizard"))
	assert_true(lines.has("wet prints on a dry floor: Spirit"))
	assert_false(lines.any(func(line: String) -> bool: return line.contains("many heads") or line.contains("cold to stand")))


func test_the_book_of_perils_has_an_index_of_places() -> void:
	var sim := _sim()
	var indexes: Array = BookViews.view(sim)["books"][Books.PERILS]["indexes"]
	assert_eq((indexes as Array).map(func(index: Dictionary) -> String: return index["id"]), ["names", "signs", "places"])
	var lines: Array = (indexes[2]["lines"] as Array).map(func(line: Dictionary) -> String: return line["text"])
	assert_true(lines.has("Tombs And Barrows: Tomb traps") or lines.has("Tombs and barrows: Tomb traps"), str(lines))
	assert_eq((BookViews.view(sim)["books"][Books.BESTIARY]["indexes"] as Array).size(), 2)
	var clasp := _entry(sim, Books.PERILS, "clasp")
	assert_eq(str(_row(clasp, "lives_in")["label"]), "Found in")
	assert_eq(str(_row(_entry(sim, Books.PERILS, "bog"), "group")["text"]), "Runs through the place: each line 1 more.")
