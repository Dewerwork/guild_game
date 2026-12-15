extends GutTest
## The two books, stage K5a (docs/design/dispatch-puzzle-build-brief.md,
## 10; bestiary-requirements.md, perils-book-requirements.md): the checks on
## both books' records and signs, what a count and a peril's run add, what a
## new copy prints for each rarity, and the clerk learning the rest: written
## in once, with the day and where from, saved with the game. With
## books.learning off every entry is printed in full and nothing is learned.

const H := preload("res://tests/helpers.gd")
const BOOKS := preload("res://tests/book_fixtures.gd")
const ON := {"resolution.puzzle": true, "interview.facts": true}
const LEARNING := {"resolution.puzzle": true, "interview.facts": true, "books.learning": true}


func _data(bestiary: Array = BOOKS.BESTIARY, perils: Array = BOOKS.PERILS, overrides: Dictionary = ON) -> GameData:
	return H.custom_data([], [], overrides, BOOKS.extras(bestiary, perils))


func _sim(overrides: Dictionary = LEARNING) -> Simulation:
	return H.quiet_sim({}, [], overrides, BOOKS.extras())


## A copy of a fixture book with one entry's fields changed.
func _with(book: Array, id: String, fields: Dictionary) -> Array:
	var out: Array = book.duplicate(true)
	for def: Dictionary in out:
		if def["id"] == id:
			def.merge(fields, true)
	return out


func _problems_naming(problems: Array[String], words: String) -> Array[String]:
	return problems.filter(func(problem: String) -> bool: return problem.contains(words))


# --- The records ---------------------------------------------------------------------------


func test_the_fixture_books_hold_together() -> void:
	assert_eq_deep(Books.validate(_data()), [] as Array[String])


func test_the_games_own_books_hold_together() -> void:
	var data := H.content_data(ON)
	assert_eq_deep(Books.validate(data), [] as Array[String])
	assert_true(data.bestiary.size() >= 60, "the bestiary has its creatures")
	for def: Dictionary in data.bestiary:
		assert_true(Books.CREATURE_NEEDED.all(func(field: String) -> bool: return def.has(field)),
			"%s has every field a creature needs" % def["id"])


func test_the_checks_find_a_broken_creature() -> void:
	var broken := _with(BOOKS.BESTIARY, "rat", {"colour": "brown", "kind": "vermin", "rarity": "often",
		"signs": ["sacks_chewed", "no_such_sign"], "lives_in": ["town", "the_moon"],
		"calls_for": {"by_force": [{"tag": "beasts", "level": 9, "count": "some", "stake": "pride"},
			{"tag": "beasts", "level": 1, "count": "best", "stake": "time"}, {"tag": "juggling", "level": 1}],
			"by_charm": [{"tag": "negotiation", "level": 1, "count": "best", "stake": "time"}]},
		"group": {"usual": "horde"}, "look_alikes": ["rat", "nobody"],
		"parts": [{"id": "rat_tail", "aspect": "cheese", "form": "boiled"}]})
	var problems := Books.validate(_data(broken))
	for words: String in ["unknown field, colour", "of kind vermin", "rarity often", "no_such_sign", "the_moon",
			"beasts at level 9", "counts beasts as some", "stakes beasts on pride", "beasts twice", "unknown tag",
			"by_charm", "needs group", "look-alike, rat", "look-alike, nobody", "aspect cheese", "form boiled",
			"is no item, so it needs a name", "a_cat_gone, which no entry gives"]:
		assert_eq(_problems_naming(problems, words).size(), 1, "a problem names %s: %s" % [words, problems])


func test_the_checks_find_a_broken_peril() -> void:
	var broken := _with(BOOKS.PERILS, "bog", {"runs": "far", "found_in": [], "calls_for": [], "group": {"usual": "one"}})
	broken[0].erase("salvage")
	var problems := Books.validate(_data(BOOKS.BESTIARY, broken))
	for words: String in ["needs runs", "needs found_in", "at least one line", "unknown field, group",
			"tomb_traps has no salvage"]:
		assert_eq(_problems_naming(problems, words).size(), 1, "a problem names %s: %s" % [words, problems])


func test_the_checks_find_bad_tuning() -> void:
	var data := _data(BOOKS.BESTIARY, BOOKS.PERILS, {"books.learning": "yes", "books.pack_adds": -1,
		"books.whole_rule": "most", "books.known_at_start": {"common": ["all"]}})
	var problems := Books.validate(data)
	for words: String in ["books.learning", "books.pack_adds", "books.whole_rule", "list for uncommon", "list for rare"]:
		assert_eq(_problems_naming(problems, words).size(), 1, "a problem names %s: %s" % [words, problems])


func test_sign_pairs_lists_entries_that_share_signs() -> void:
	var data := _data()
	assert_eq_deep(Books.sign_pairs(data, Books.BESTIARY, 1), [["lizard", "bird", ["stone_sheep"]]])
	assert_eq_deep(Books.sign_pairs(data, Books.BESTIARY), [])
	assert_eq_deep(Books.sign_pairs(data, Books.PERILS, 1), [["tomb_traps", "clasp", ["sealed_long"]]])


# --- The rules -----------------------------------------------------------------------------


func test_a_count_adds_less_what_the_usual_group_already_adds() -> void:
	var data := _data()
	var adds := func(id: String, count: String) -> int:
		return Books.count_adds(data.creature_def(id), count, data.tuning)
	# The rat is usually a few: a pack adds one, many two.
	assert_eq([adds.call("rat", "one"), adds.call("rat", "few"), adds.call("rat", "pack"), adds.call("rat", "many")], [0, 0, 1, 2])
	# Goblins come in packs already: only many adds, and one less.
	assert_eq([adds.call("goblin", "pack"), adds.call("goblin", "many")], [0, 1])
	# A swarm adds nothing more.
	assert_eq(adds.call("wasp", "many"), 0)
	# The hydra's own figure for a pack.
	assert_eq(adds.call("hydra", "pack"), 2)


func test_how_far_a_peril_runs_adds_and_whole_is_the_tuned_rule() -> void:
	var data := _data()
	assert_eq([Books.runs_adds("spot", data.tuning), Books.runs_adds("through", data.tuning),
		Books.runs_adds("everywhere", data.tuning)], [0, 1, 2])
	assert_eq(Books.rule_of("whole", data.tuning), "everyone")
	assert_eq(Books.rule_of("best", data.tuning), "best")


func test_a_creature_is_dealt_with_by_force_unless_it_takes_a_bargain() -> void:
	var data := _data()
	var goblin := data.creature_def("goblin")
	assert_eq((Books.calls(goblin, Books.BESTIARY, "by_bargain")[0] as Dictionary)["tag"], "negotiation")
	assert_eq(Books.calls(goblin, Books.BESTIARY).size(), 2)
	# The rat takes no bargain: asked for one, it is by force.
	assert_eq((Books.calls(data.creature_def("rat"), Books.BESTIARY, "by_bargain")[0] as Dictionary)["tag"], "beasts")
	assert_eq(Books.calls(data.peril_def("clasp"), Books.PERILS).size(), 2)


# --- What a copy prints --------------------------------------------------------------------


func test_a_new_copy_prints_by_rarity() -> void:
	var data := _data()
	var tuning := data.tuning
	var rat := data.creature_def("rat")
	assert_eq_deep(Books.printed(rat, Books.BESTIARY, tuning), Books.all_keys(rat, Books.BESTIARY))
	assert_eq_deep(Books.printed(data.creature_def("spirit"), Books.BESTIARY, tuning),
		["name", "kind", "lives_in", "sign:wet_prints", "sign:rattling_chains", "sign:a_bell_under_water", "tags"] as Array[String])
	assert_eq_deep(Books.printed(data.creature_def("hydra"), Books.BESTIARY, tuning), ["name", "hearsay"] as Array[String])
	# An entry's own known_at_start wins over its rarity's.
	var own := data.peril_def("clasp").duplicate(true)
	own["known_at_start"] = ["found_in", "runs", "salvage"]
	assert_eq_deep(Books.printed(own, Books.PERILS, tuning), ["name", "lives_in", "group"] as Array[String])


func test_every_key_of_an_entry_has_a_sign_and_a_part_each_its_own() -> void:
	var data := _data()
	assert_eq_deep(Books.all_keys(data.creature_def("rat"), Books.BESTIARY),
		["name", "kind", "folk_names", "sign:sacks_chewed", "sign:a_cat_gone", "lives_in", "tags", "calls_for", "group",
		"look_alikes", "part:rat_tail", "lore"] as Array[String])
	assert_true(Books.all_keys(data.creature_def("hydra"), Books.BESTIARY).has("hearsay"))
	assert_true(Books.all_keys(data.peril_def("tomb_traps"), Books.PERILS).has("part:trap_spring"))


func test_with_learning_off_the_copy_shows_everything_and_learns_nothing() -> void:
	var sim := _sim(ON)
	for key: String in Books.all_keys(sim.data.creature_def("hydra"), Books.BESTIARY):
		assert_true(Books.knows(sim, Books.BESTIARY, "hydra", key), key)
	assert_eq_deep(Books.learn(sim, Books.BESTIARY, "hydra", ["lore"], "debrief"), [] as Array[String])
	assert_eq_deep(sim.books_known, {})
	assert_true(Books.complete(sim, Books.BESTIARY, "hydra"))


# --- Learning ------------------------------------------------------------------------------


func test_the_clerk_learns_what_the_copy_does_not_show_once() -> void:
	var sim := _sim()
	assert_false(Books.knows(sim, Books.BESTIARY, "spirit", "calls_for"))
	assert_true(Books.knows(sim, Books.BESTIARY, "spirit", "tags"))
	var written := Books.learn(sim, Books.BESTIARY, "spirit", ["calls_for", "tags", "sign:cold_floor", "no_such_key",
		"calls_for"], "debrief", "Brannoc")
	# Only what the copy did not show, and only keys the entry has, once.
	assert_eq_deep(written, ["calls_for", "sign:cold_floor"] as Array[String])
	assert_eq_deep(Books.learned(sim, Books.BESTIARY, "spirit", "calls_for"),
		{"day": sim.calendar.day, "source": "debrief", "from": "Brannoc"})
	assert_true(Books.knows(sim, Books.BESTIARY, "spirit", "calls_for"))
	# Learned again later, it keeps the first day and source.
	assert_eq_deep(Books.learn(sim, Books.BESTIARY, "spirit", ["calls_for"], "collegium"), [] as Array[String])
	assert_eq(str(Books.learned(sim, Books.BESTIARY, "spirit", "calls_for")["source"]), "debrief")
	# A printed key is not "learned".
	assert_eq_deep(Books.learned(sim, Books.BESTIARY, "spirit", "name"), {})
	# Nothing for an entry the book does not have.
	assert_eq_deep(Books.learn(sim, Books.BESTIARY, "nobody", ["name"], "debrief"), [] as Array[String])


func test_an_entry_is_complete_once_every_key_is_shown() -> void:
	var sim := _sim()
	assert_true(Books.complete(sim, Books.BESTIARY, "rat"), "a common entry is printed whole")
	assert_false(Books.complete(sim, Books.BESTIARY, "hydra"))
	var missing := Books.unknown(sim, Books.BESTIARY, "hydra")
	assert_false(missing.has("name"))
	assert_true(missing.has("calls_for") and missing.has("sign:many_heads"))
	Books.learn(sim, Books.BESTIARY, "hydra", missing, "collegium")
	assert_true(Books.complete(sim, Books.BESTIARY, "hydra"))
	assert_eq_deep(Books.unknown(sim, Books.BESTIARY, "hydra"), [] as Array[String])


func test_what_was_learned_is_saved_with_the_game() -> void:
	var sim := _sim()
	assert_true(Books.saved(sim).is_empty(), "nothing saved before anything is learned")
	Books.learn(sim, Books.PERILS, "clasp", ["calls_for", "sign:a_ring_of_frost"], "trader", "Quell")
	var loaded := Simulation.from_save(sim.data, bytes_to_var(var_to_bytes(sim.snapshot())))
	assert_eq_deep(loaded.books_known, sim.books_known)
	assert_true(Books.knows(loaded, Books.PERILS, "clasp", "sign:a_ring_of_frost"))
	assert_false(Books.knows(loaded, Books.PERILS, "clasp", "folk_names"), "what was not learned stays unknown")


# --- Filling in ----------------------------------------------------------------------------


## A quiet guild with one job about the spirit (uncommon), its client naming
## it "the wet lady" and giving one sign the copy does not print.
func _spirit_sim(overrides: Dictionary = LEARNING, facts: Dictionary = {}) -> Simulation:
	var all := overrides.duplicate()
	all["interview.name_creature_until_day"] = 0
	all["debrief.beats"] = true
	all["stake.gap_death_percent"] = 0
	var own := {"creature": "spirit", "count": "one", "signs": ["cold_floor"], "folk_name": "the wet lady",
		"described": "Wet prints on the floor."}
	own.merge(facts, true)
	var sim := H.quiet_sim({"true_rank": "D", "claimed_rank": "D", "visible_tags": ["undead"], "distance_days": 0,
		"client": {"name": "Widow Pell"}, "facts": own}, [
		H.adventurer("a1", "Cleric", "C", {"name": "Bryn Holt", "skill_levels": {"holy_rites": 4}}),
	], all, BOOKS.extras())
	H.post(sim, "q1", "D", 1)
	return sim


## A party as the debrief leaves it, for a job just debriefed.
func _party(sim: Simulation, covered: bool, loot: Array[String] = []) -> Party:
	var party := Party.new()
	party.reached_work = true
	party.lead_id = "a1"
	party.puzzle = {"rolled": [{"tag": "undead", "short": 0 if covered else 1}]}
	party.loot = loot
	return party


func _source(sim: Simulation, book: String, id: String, key: String) -> String:
	return str(Books.learned(sim, book, id, key).get("source", ""))


func test_nothing_is_written_until_the_debrief_confirms_it() -> void:
	var sim := _spirit_sim(LEARNING, {"wrong_creature": "hydra"})
	var sent := H.send(sim, "q1", ["a1"])
	assert_true(bool(sent["ok"]), str(sent))
	var party := sim.find_party(int(sent["party_id"]))
	assert_eq_deep(sim.books_known, {})
	H.end_days_until(sim, party.return_day)
	assert_true(sim.books_known.is_empty(), "not while the party is away or waits to be seen")
	assert_true(bool(sim.debrief(party.id)["ok"]))
	assert_eq(_source(sim, Books.BESTIARY, "spirit", "calls_for"), "debrief")
	assert_eq(str(Books.learned(sim, Books.BESTIARY, "spirit", "calls_for")["from"]), "Bryn Holt's party")
	assert_eq(_source(sim, Books.BESTIARY, "spirit", "folk_names"), "client")
	assert_eq(str(Books.learned(sim, Books.BESTIARY, "spirit", "folk_names")["from"]), "Widow Pell")
	assert_false((sim.books_known[Books.BESTIARY] as Dictionary).has("hydra"), "the creature the client wrongly named learns nothing")


func test_each_source_writes_its_own_keys() -> void:
	var sim := _spirit_sim()
	var quest: Quest = sim.quests["q1"]
	BookLearning.debriefed(sim, _party(sim, false), quest, false)
	# The debrief: the levels and two signs, the client's first.
	assert_eq(_source(sim, Books.BESTIARY, "spirit", "calls_for"), "debrief")
	assert_eq(_source(sim, Books.BESTIARY, "spirit", "sign:cold_floor"), "debrief")
	assert_eq(_source(sim, Books.BESTIARY, "spirit", "sign:a_voice_below"), "debrief")
	assert_true(Books.learned(sim, Books.BESTIARY, "spirit", "tags").is_empty(), "printed already")
	# The client: the folk name they used and how many.
	assert_eq(_source(sim, Books.BESTIARY, "spirit", "folk_names"), "client")
	assert_eq(_source(sim, Books.BESTIARY, "spirit", "group"), "client")
	# Not done well: no look-alikes or parts, and none brought home.
	assert_false(Books.knows(sim, Books.BESTIARY, "spirit", "look_alikes"))
	assert_false(Books.knows(sim, Books.BESTIARY, "spirit", "part:ectoplasm"))
	assert_eq_deep(Books.unknown(sim, Books.BESTIARY, "spirit"), ["look_alikes", "part:ectoplasm", "lore"] as Array[String])


func test_a_job_done_well_writes_the_look_alikes_and_parts() -> void:
	var sim := _spirit_sim()
	BookLearning.debriefed(sim, _party(sim, true), sim.quests["q1"], true)
	assert_eq(_source(sim, Books.BESTIARY, "spirit", "look_alikes"), "job")
	assert_eq(_source(sim, Books.BESTIARY, "spirit", "part:ectoplasm"), "job")
	# Every line covered but the job not done: nothing for doing it well.
	var other := _spirit_sim()
	BookLearning.debriefed(other, _party(other, true), other.quests["q1"], false)
	assert_false(Books.knows(other, Books.BESTIARY, "spirit", "look_alikes"))


func test_a_part_brought_home_writes_its_line() -> void:
	var sim := _spirit_sim()
	BookLearning.debriefed(sim, _party(sim, false, ["ectoplasm"] as Array[String]), sim.quests["q1"], false)
	assert_eq(_source(sim, Books.BESTIARY, "spirit", "part:ectoplasm"), "part")
	assert_false(Books.knows(sim, Books.BESTIARY, "spirit", "look_alikes"))


func test_a_client_who_used_no_folk_name_writes_none() -> void:
	var sim := _spirit_sim(LEARNING, {"folk_name": ""})
	BookLearning.debriefed(sim, _party(sim, false), sim.quests["q1"], false)
	assert_false(Books.knows(sim, Books.BESTIARY, "spirit", "folk_names"))
	assert_eq(_source(sim, Books.BESTIARY, "spirit", "group"), "client")


func test_a_party_that_never_reached_the_job_writes_nothing() -> void:
	var sim := _spirit_sim()
	var party := _party(sim, true)
	party.reached_work = false
	BookLearning.debriefed(sim, party, sim.quests["q1"], false)
	assert_eq_deep(sim.books_known, {})


func test_with_learning_off_a_debrief_writes_nothing() -> void:
	var sim := _spirit_sim(ON)
	BookLearning.debriefed(sim, _party(sim, true, ["ectoplasm"] as Array[String]), sim.quests["q1"], true)
	assert_eq_deep(sim.books_known, {})


func test_a_rare_entry_is_uncommon_after_one_debrief_and_complete_after_two() -> void:
	var sim := _spirit_sim(LEARNING, {"creature": "hydra", "signs": [], "folk_name": ""})
	BookLearning.debriefed(sim, _party(sim, false), sim.quests["q1"], false)
	for key: String in ["kind", "lives_in", "sign:many_heads", "tags", "calls_for", "group"]:
		assert_true(Books.knows(sim, Books.BESTIARY, "hydra", key), key)
	assert_eq_deep(Books.unknown(sim, Books.BESTIARY, "hydra"), ["folk_names", "look_alikes", "lore"] as Array[String])
	BookLearning.debriefed(sim, _party(sim, false), sim.quests["q1"], false)
	assert_true(Books.complete(sim, Books.BESTIARY, "hydra"))
	assert_eq(int(sim.books_known[Books.BESTIARY]["hydra"][BookLearning.DEBRIEFS]), 2)


func test_a_peril_fills_in_from_its_debrief_too() -> void:
	var sim := _spirit_sim(LEARNING, {"creature": null, "signs": [], "folk_name": "", "peril": "clasp", "runs": "spot"})
	BookLearning.debriefed(sim, _party(sim, true), sim.quests["q1"], true)
	assert_eq(_source(sim, Books.PERILS, "clasp", "calls_for"), "debrief")
	assert_eq(_source(sim, Books.PERILS, "clasp", "sign:a_ring_of_frost"), "debrief")
	assert_eq(_source(sim, Books.PERILS, "clasp", "group"), "client")
	assert_eq(_source(sim, Books.PERILS, "clasp", "look_alikes"), "job")


func test_a_traders_part_fills_its_line_and_a_sign() -> void:
	var sim := _spirit_sim()
	var trader: Market.Trader = sim.traders[0]
	BookLearning.traded(sim, trader, ["ectoplasm", "rope"])
	assert_eq(_source(sim, Books.BESTIARY, "spirit", "part:ectoplasm"), "trader")
	assert_eq(str(Books.learned(sim, Books.BESTIARY, "spirit", "part:ectoplasm")["from"]), trader.name)
	assert_eq(_source(sim, Books.BESTIARY, "spirit", "sign:cold_floor"), "trader", "one sign, the first the copy lacks")
	assert_false(Books.knows(sim, Books.BESTIARY, "spirit", "sign:a_voice_below"))


# --- The Collegium -------------------------------------------------------------------------


## The trader who sells copied pages, at the desk.
func _pages_trader(sim: Simulation) -> Market.Trader:
	for trader: Market.Trader in sim.traders:
		if bool(sim.data.trader_def(trader.id).get("pages", false)):
			trader.visiting = true
			return trader
	return null


func test_the_collegium_sells_a_copied_page() -> void:
	var sim := _spirit_sim()
	var trader := _pages_trader(sim)
	assert_not_null(trader, "a trader sells pages")
	sim.money.desk_budget = 1000
	var budget := sim.money.desk_budget
	var bought := sim.buy_page(trader.id, Books.BESTIARY, "spirit")
	assert_true(bool(bought["ok"]), str(bought))
	assert_eq(sim.money.desk_budget, budget - 60)
	assert_true(Books.complete(sim, Books.BESTIARY, "spirit"))
	assert_eq(_source(sim, Books.BESTIARY, "spirit", "lore"), "collegium")
	assert_eq(str(Books.learned(sim, Books.BESTIARY, "spirit", "lore")["from"]), trader.name)
	assert_false(bool(sim.buy_page(trader.id, Books.BESTIARY, "spirit")["ok"]), "a complete page is not sold twice")


func test_a_page_is_refused_when_it_cannot_be_sold() -> void:
	var sim := _spirit_sim()
	var trader := _pages_trader(sim)
	sim.money.desk_budget = 1000
	assert_false(bool(sim.buy_page(trader.id, Books.BESTIARY, "nobody")["ok"]))
	assert_false(bool(sim.buy_page(trader.id, Books.BESTIARY, "rat")["ok"]), "the rat's page is printed whole")
	var rare := sim.buy_page(trader.id, Books.BESTIARY, "hydra")
	assert_false(bool(rare["ok"]), "a rare page waits for clerk rank")
	sim.clerk_rank = sim.tuning.get_int("books.rare_page_rank")
	assert_true(bool(sim.buy_page(trader.id, Books.BESTIARY, "hydra")["ok"]))
	sim.money.desk_budget = 10
	assert_false(bool(sim.buy_page(trader.id, Books.PERILS, "clasp")["ok"]), "not on the desk budget")
	trader.visiting = false
	sim.money.desk_budget = 1000
	assert_false(bool(sim.buy_page(trader.id, Books.PERILS, "clasp")["ok"]), "only while they are at the desk")
	for other: Market.Trader in sim.traders:
		if other != trader:
			other.visiting = true
			assert_false(bool(sim.buy_page(other.id, Books.PERILS, "clasp")["ok"]), "%s sells no pages" % other.name)
	var off := _spirit_sim(ON)
	assert_false(bool(off.buy_page(_pages_trader(off).id, Books.BESTIARY, "spirit")["ok"]), "nothing to copy with learning off")


# --- Before day 56 -------------------------------------------------------------------------


func test_before_day_56_only_jobs_about_common_creatures_and_perils_are_drawn() -> void:
	var sim := _sim()
	var job := func(facts: Variant) -> Dictionary:
		return H.quest("qx", {"facts": facts} if facts != null else {})
	assert_true(Books.drawable(sim, job.call({"creature": "rat", "count": "few"})))
	assert_false(Books.drawable(sim, job.call({"creature": "spirit", "count": "one"})))
	assert_false(Books.drawable(sim, job.call({"creature": null, "peril": "clasp", "runs": "spot"})))
	assert_true(Books.drawable(sim, job.call({"creature": "rat", "peril": "bog", "runs": "through"})))
	assert_true(Books.drawable(sim, job.call(null)), "a job with no facts")
	sim.calendar.day = sim.tuning.get_int("interview.name_creature_until_day") + 1
	assert_true(Books.drawable(sim, job.call({"creature": "hydra", "count": "one"})), "after the day, any")
	assert_true(Books.drawable(_sim(ON), job.call({"creature": "hydra", "count": "one"})), "with learning off, any")


func test_the_months_pool_leaves_out_an_uncommon_job_before_day_56() -> void:
	var facts := {"creature": "spirit", "count": "one", "signs": ["cold_floor"], "described": "Wet prints."}
	var sim := H.quiet_sim({"facts": facts}, [], LEARNING, BOOKS.extras())
	assert_false(sim.quest_pool.has("q1") or sim.quests.has("q1"))
	var off := H.quiet_sim({"facts": facts}, [], ON, BOOKS.extras())
	assert_true(off.quest_pool.has("q1") or off.quests.has("q1"))
