extends GutTest
## Event types are data (architecture 2.3): one record per type in
## data/events/, holding everything that used to be spread over tables in
## code and three data files. These check the records are what the game's
## tables are filled from, and that each mistake in a record has its own
## plain message.

const H := preload("res://tests/helpers.gd")


func _records() -> Array:
	var out: Array = []
	for record: Dictionary in GameData.read_records(EventLog.DIR):
		out.append(record.duplicate(true))
	return out


## The problems once one type's record is changed.
func _problems(type: String, change: Callable) -> Array[String]:
	var records := _records()
	for record: Dictionary in records:
		if record["id"] == type:
			change.call(record)
	return EventLog.validate(records)


func test_the_real_records_are_valid_and_fill_the_tables() -> void:
	var files: Array = []
	var records := GameData.read_records(EventLog.DIR, files)
	assert_eq(EventLog.validate(records, files), [] as Array[String])
	assert_eq(records.size(), 94)
	assert_eq(EventLog.TYPES.size(), 94)
	assert_eq(EventLog.TYPES["took_the_blow"], ["shielded", "spared"])
	assert_has(EventLog.CLERK_PARTS, "debriefed")
	var unremembered := EventLog.UNREMEMBERED_PARTS.duplicate()
	unremembered.sort()
	assert_eq(unremembered, ["denied", "died", "not_seen_since", "villain"] as Array[String])
	assert_eq(EventLog.INCIDENTS.size(), 7)
	assert_eq(str(EventLog.MAIN_PART["married"]), "spouse")
	assert_eq(str(EventLog.OTHER_PART["jealous"]["with"]), "jealous")
	assert_true(EventLog.is_reported("hurt"))
	assert_false(EventLog.is_reported("signed_on"))
	assert_false(EventLog.can_open("turned_away", "walked_out"))
	assert_false(EventLog.can_open("left_guild", "left"))
	assert_true(EventLog.can_open("left_guild", "in_hall"))
	assert_eq(str(EventLog.file_of("rescued")["other"]), "rescuer")
	assert_true(EventLog.file_of("courting").is_empty(), "the clerk is never told of a courtship")


func test_game_data_takes_feelings_tastes_and_relations_from_the_records() -> void:
	var data := H.content_data()
	assert_eq(int(data.appraisal["base"]["signed_on"]["signed"]["valence"]), 30)
	assert_eq(data.appraisal["tastes"]["events"], {"sent_out": "visible", "quest_returned": "all"})
	assert_true((data.appraisal["tastes"] as Dictionary).has("dread"), "the rest of the tastes are still appraisal.json's")
	var of_blow: Array = data.relations_rules.filter(func(rule: Dictionary) -> bool: return rule["event"] == "took_the_blow")
	assert_eq(of_blow.size(), 2)
	assert_eq(str(of_blow[0]["from"]), "spared", "in the order the record lists them")
	assert_eq(data.validate(), [] as Array[String])


func test_the_clerks_file_wording_comes_from_the_record_by_place() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	var who := sim.adventurers[0]
	var on_road := {"id": 1, "day": 1, "type": "died", "people": {who.id: "died"}, "facts": {"condition": "Fever"}, "quest": "",
		"witnesses": []}
	var in_bed := on_road.duplicate(true)
	in_bed["facts"]["where"] = "infirmary"
	var elsewhere := on_road.duplicate(true)
	elsewhere["facts"]["where"] = "nowhere_known"
	var say := func(event: Dictionary) -> String:
		return ClerkKnowledge.describe(event, sim.data.lines_generic, sim._name_map(), sim._quest_titles(), sim.data)
	assert_eq(say.call(on_road), "%s died on \"a job\"." % who.name)
	assert_eq(say.call(in_bed), "%s died in the infirmary, of fever." % who.name)
	assert_eq(say.call(elsewhere), say.call(on_road), "a place with no wording of its own reads the plain one")
	var exam := {"id": 2, "day": 1, "type": "sat_exam", "people": {who.id: "sat"}, "facts": {"rank": "D", "result": "passed"},
		"quest": "", "witnesses": []}
	assert_eq(say.call(exam), "%s sat the D exam: passed." % who.name, "every blank in the wording is filled")


func test_each_mistake_in_a_record_has_its_own_message() -> void:
	var where := "Event type hurt"
	assert_has(EventLog.validate(_records(), [["hurt", "hurt"], ["wounded", "hurt"]]),
		"data/events/wounded.json holds the event type \"hurt\"; the file is named by its id.")
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["id"] = "died"), "Event type died is written twice.")
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["id"] = ""), "An event type has no id.")
	var unknown := _problems("hurt", func(r: Dictionary) -> void: r["colour"] = "red")
	assert_eq(unknown.size(), 1)
	assert_string_starts_with(unknown[0], "%s has an unknown field, colour; the fields are id, " % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["parts"] = []),
		"%s needs parts, the list of parts people play in it." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["clerk_parts"] = ["nursed"]),
		"%s lists nursed in clerk_parts, which is not one of its parts." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["cannot_open"] = "hurt"), "%s: cannot_open must be a list of parts." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["witness_subject"] = "nobody"),
		"%s: witness_subject nobody is not one of its parts." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["other_side"] = {"hurt": "healer"}),
		"%s: other_side pairs hurt with healer, and both must be its parts." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["tastes"] = "some"), "%s: tastes must be \"visible\" or \"all\"." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["clerk_parts"] = ["saw"]),
		"The part saw is the clerk's in hurt but not in died, hall_exchange, overrule_went_badly, road_seen, sat_with, town_brawl; a part's name means the same in every event type.")


func test_each_mistake_in_an_appraisal_has_its_own_message() -> void:
	var where := "Event type hurt"
	assert_has(_problems("hurt", func(r: Dictionary) -> void: (r["appraisal"] as Dictionary).erase("saw")),
		"%s has no appraisal for the part saw: how someone feels about it, as valence and strength." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: (r["appraisal"]["hurt"] as Dictionary).erase("default")),
		"%s: the appraisal for hurt splits by condition but has no default." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["appraisal"]["nurse"] = {"valence": 1, "strength": 1}),
		"%s has an appraisal for nurse, which is not one of its parts." % where)
	assert_has(_problems("died", func(r: Dictionary) -> void: r["appraisal"]["died"] = {"valence": 1, "strength": 1}),
		"Event type died has an appraisal for died, a part nobody forms a memory of.")
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["appraisal"] = []),
		"%s: appraisal must be an object of part -> how it feels." % where)


func test_each_mistake_in_the_file_wording_has_its_own_message() -> void:
	var where := "Event type rescued"
	assert_has(_problems("rescued", func(r: Dictionary) -> void: r["file"]["page"] = 3), "%s's file has an unknown field, page." % where)
	assert_has(_problems("rescued", func(r: Dictionary) -> void: r["file"]["subject"] = "nobody"),
		"%s's file names nobody as its subject, which is not one of its parts." % where)
	assert_has(_problems("rescued", func(r: Dictionary) -> void: (r["file"] as Dictionary).erase("wording")), "%s's file has no wording." % where)
	assert_has(_problems("rescued", func(r: Dictionary) -> void: (r["file"] as Dictionary).erase("other")),
		"%s's file wording uses {other}, but the file names no other." % where)
	assert_has(_problems("rescued", func(r: Dictionary) -> void: (r["file"] as Dictionary).erase("subject")),
		"%s's file wording uses {people}, but the file names no subject." % where)
	assert_has(_problems("rescued", func(r: Dictionary) -> void: r["file"]["wording_by_place"] = {"town": 4}),
		"%s's file has wording that is not text." % where)
	var unfilled := _problems("rescued", func(r: Dictionary) -> void: r["file"]["wording"] = "{people}, by {other}, in {weather}.")
	assert_eq(unfilled.size(), 1)
	assert_string_starts_with(unfilled[0], "%s's file wording has the blank {weather}, which the game does not fill; the blanks are people, " % where)
	assert_has(_problems("rescued", func(r: Dictionary) -> void: r["file"] = "words"), "%s: file must be an object." % where)


func test_each_mistake_in_a_relations_rule_has_its_own_message() -> void:
	var where := "Event type hurt's relations rule 1"
	var with_rule := func(rule: Variant) -> Array[String]:
		return _problems("hurt", func(r: Dictionary) -> void: r["relations"] = [rule])
	assert_has(with_rule.call({"from": "saw", "to": "nurse", "liking": 1}), "%s: nurse is not a part anyone plays in hurt." % where)
	assert_has(with_rule.call({"from": "saw", "to": "hurt"}), "%s moves nothing." % where)
	assert_has(with_rule.call({"from": "saw", "to": "hurt", "liking": 1, "event": "hurt"}), "%s has unknown key event." % where)
	assert_has(with_rule.call({"from": "saw", "to": "hurt", "liking": 1, "tier": ["splendid"]}), "%s names unknown tier splendid." % where)
	assert_has(with_rule.call("kindly"), "%s is not an object." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["relations"] = {}), "Event type hurt: relations must be a list of rules.")


func test_a_line_asking_for_an_event_type_the_game_lacks_is_caught() -> void:
	var data := H.content_data()
	var lines: Array = (data.lines_generic["lines"] as Array).duplicate(true)
	lines.append({"id": "made_up.1", "kind": "opener", "when": [{"event_type": ["hurt", "sneezed"]}], "text": ["Bless you."]})
	data.lines_generic = {"lines": lines}
	assert_has(LineBank.new(data).validate(data),
		"Line made_up.1 asks for the event type sneezed, which the game does not have (see data/events/).")


func test_hard_and_soft_facts_are_marked_on_the_records() -> void:
	assert_true(EventLog.is_soft("left_guild", "reason"), "why someone left can differ between tellers")
	assert_false(EventLog.is_soft("left_guild", "nothing_listed"))
	assert_false(EventLog.is_soft("promise_made", "until"), "the terms of a promise are hard")
	assert_true(EventLog.is_soft("died", "size"), "how big it was is always soft")
	assert_true(EventLog.is_hidden("quest_returned", "true_rank"))
	assert_false(EventLog.is_hidden("quest_returned", "tier"))
	var where := "Event type quest_returned"
	assert_has(_problems("quest_returned", func(r: Dictionary) -> void: r["soft_facts"] = "tier"),
		"%s: soft_facts must be a list of fact names." % where)
	assert_has(_problems("quest_returned", func(r: Dictionary) -> void: r["hidden_facts"] = [3]),
		"%s: hidden_facts has an entry that is not a fact name." % where)
	assert_has(_problems("quest_returned", func(r: Dictionary) -> void: r["soft_facts"] = ["hidden"]),
		"%s lists hidden as both soft and hidden; a hidden fact is not told, so it cannot drift." % where)
	assert_has(_problems("quest_returned", func(r: Dictionary) -> void: r["hidden_facts"] = ["tier"]),
		"%s's file wording fills {tier}, which is one of its hidden facts." % where)


func test_what_is_tellable_and_how_juicy_is_marked_on_the_records() -> void:
	assert_true(EventLog.is_tellable("died"))
	assert_eq(EventLog.juice("died"), 5)
	assert_eq(EventLog.juice("signed_on"), 1)
	assert_false(EventLog.is_tellable("backstory"), "secrets do not travel yet")
	assert_eq(EventLog.juice("backstory"), 0)
	assert_eq(EventLog.scale_of("hurt", "condition"), ["Hurt", "Badly hurt"])
	assert_eq(EventLog.scale_of("hurt", "blame"), [])
	assert_true(EventLog.is_soft("hurt", "blame"))
	assert_true(EventLog.is_soft("died", "blame"))
	assert_false(EventLog.is_soft("pressed_on", "blame"), "who pressed on is a part, and parts are hard")
	assert_has(EventLog.reasons_of("left_guild"), "grief")
	for type: String in EventLog.TYPES:
		if EventLog.is_tellable(type):
			assert_true(EventLog.MAIN_PART.has(type), "%s names whom news of it is about" % type)


func test_someone_told_of_it_holds_it_as_heard_of() -> void:
	assert_eq(EventLog.via_for(EventLog.HEARD_PART), "heard", "not saw, though it is with the seen parts")
	assert_eq(EventLog.via_for("saw"), "saw")
	assert_eq(EventLog.via_for("hurt"), "lived")
	assert_true(EventLog.can_feel_as("died", EventLog.HEARD_PART))
	assert_false(EventLog.can_feel_as("backstory", EventLog.HEARD_PART))
	assert_false(EventLog.can_feel_as("hurt", "nurse"))
	var event := {"type": "married", "people": {"a": "spouse", "b": "spouse", "c": "in_hall"}}
	assert_eq(EventLog.subjects_of(event), ["a", "b"] as Array[String])
	assert_eq(EventLog.subjects_of({"type": "backstory", "people": {"a": "owner"}}), [] as Array[String])


func test_each_mistake_in_what_is_tellable_has_its_own_message() -> void:
	var where := "Event type hurt"
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r.erase("juice")),
		"%s is tellable and needs a juice from 1 to 5: how likely news of it is passed on." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["juice"] = 6),
		"%s is tellable and needs a juice from 1 to 5: how likely news of it is passed on." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r.erase("witness_subject")),
		"%s is tellable and needs a witness_subject: whom news of it is about." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: (r["appraisal"] as Dictionary).erase("heard_of")),
		"%s is tellable and needs an appraisal for heard_of: how the news lands on someone told of it." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: (r["appraisal"]["heard_of"] as Dictionary).erase("default")),
		"%s: the appraisal for heard_of splits by condition but has no default." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["tellable"] = "yes"), "%s: tellable must be true or false." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["parts"] = ["hurt", "saw", "heard_of"]),
		"%s lists heard_of as a part; it is the part of someone told of it, and nobody plays it in the event." % where)
	assert_has(_problems("backstory", func(r: Dictionary) -> void: r["juice"] = 2),
		"Event type backstory has a juice or a gist but is not tellable.")
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r.erase("gist")),
		"%s is tellable and needs a gist: the news in a few words, for the clerk's choices." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["gist"] = "{people} was {mood}"),
		"%s: the gist uses {mood}; it may use %s." % [where, ", ".join(PackedStringArray(EventLog.GIST_BLANKS))])
	assert_has(_problems("backstory", func(r: Dictionary) -> void: r["appraisal"]["heard_of"] = {"valence": 1, "strength": 1}),
		"Event type backstory has an appraisal for heard_of, which only a tellable type has: how news of it lands second-hand.")
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["scales"] = {"size": ["small", "big"]}),
		"%s has a scale for size, which is not one of its soft facts." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["scales"] = {"condition": ["Hurt"]}),
		"%s: the scale for condition needs two or more steps, each a word." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["scales"] = ["condition"]),
		"%s: scales must be an object of fact -> its steps in order." % where)
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["reasons"] = ["a", "b"]),
		"%s has reasons but its reason is not a soft fact." % where)
	assert_has(_problems("left_guild", func(r: Dictionary) -> void: r.erase("reasons")),
		"Event type left_guild is tellable and its reason is soft, so it needs reasons: what drift may give instead.")
	assert_has(_problems("left_guild", func(r: Dictionary) -> void: r["reasons"] = ["grief"]),
		"Event type left_guild: reasons must be a list of two or more words.")


## What the clerk did counts toward the view (Reputation), by the record.
func test_how_the_clerks_doings_count_is_on_the_records() -> void:
	var counts := func(type: String, facts: Dictionary) -> Array:
		var entry := EventLog.reputation_of(type, facts)
		return [int(entry["own"]), int(entry["others"])] if not entry.is_empty() else []
	assert_eq(counts.call("promise_broken", {}), [-8, -3])
	assert_eq(counts.call("filed", {"direction": "below"}), [-4, -1])
	assert_eq(counts.call("filed", {"direction": "below_explained"}), [-1, 0])
	assert_eq(counts.call("filed", {"direction": "away"}), [0, 0], "the default")
	assert_eq(counts.call("quest_returned", {"losses": "deaths_underrated"}), [-12, -2])
	assert_eq(counts.call("hurt", {}), [], "the clerk had no part in it")
	assert_true(EventLog.reputation_moves("promise_broken"))
	assert_false(EventLog.reputation_moves("clerk_caught"), "being caught out costs what it costs already")


func test_each_mistake_in_a_reputation_entry_has_its_own_message() -> void:
	var where := "Event type promise_broken"
	assert_has(_problems("hurt", func(r: Dictionary) -> void: r["reputation"] = {"own": 1, "others": 1}),
		"Event type hurt has a reputation but the clerk has no part in it.")
	assert_has(_problems("promise_broken", func(r: Dictionary) -> void: r["reputation"] = 3),
		"%s: reputation must be an object: {\"own\": n, \"others\": n}, or split by a fact." % where)
	assert_has(_problems("promise_broken", func(r: Dictionary) -> void: r["reputation"] = {"own": 1}),
		"%s: reputation needs a whole number for others." % where)
	assert_has(_problems("promise_broken", func(r: Dictionary) -> void: r["reputation"] = {"own": 1.5, "others": 0}),
		"%s: reputation needs a whole number for own." % where)
	assert_has(_problems("promise_broken", func(r: Dictionary) -> void: r["reputation"] = {"own": 1, "others": 0, "mine": 2}),
		"%s: reputation has an unknown field, mine; it has own and others." % where)
	assert_has(_problems("promise_broken", func(r: Dictionary) -> void: r["reputation"] = {"own": 1, "others": 0, "moves": "no"}),
		"%s: reputation's moves must be true or false." % where)
	assert_has(_problems("promise_broken", func(r: Dictionary) -> void: r["reputation"] = {"by": "kind", "x": {"own": 1, "others": 0}}),
		"%s: reputation splits by kind but has no default." % where)
	assert_has(_problems("promise_broken", func(r: Dictionary) -> void: r["reputation"] = {"by": "kind", "default": {"own": 1}}),
		"%s: reputation for default needs a whole number for others." % where)


## Every fact a record marks is one the game writes somewhere.
func test_every_marked_fact_is_one_the_code_writes() -> void:
	var code := ""
	for file_name: String in DirAccess.get_files_at("res://sim"):
		if file_name.ends_with(".gd"):
			code += FileAccess.get_file_as_string("res://sim".path_join(file_name))
	for record: Dictionary in _records():
		for key: String in ["soft_facts", "hidden_facts"]:
			for fact: String in record.get(key, []):
				assert_true(code.contains("\"%s\":" % fact), "%s's %s names %s" % [record["id"], key, fact])
