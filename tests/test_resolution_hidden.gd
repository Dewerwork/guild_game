extends GutTest
## The guard test (quest resolution brief 14.6). With every rule on, nothing
## the screen reads holds a fit, a roll, a margin, a road layer's tier, a
## road's danger or a hazard the clerk has not heard of. The main tier's name
## shows as it always has; a trip that ended on the road shows its road
## tier's name (B47); the road tiers of a trip that reached the work are only
## ever told in words. Extended at each stage that adds something to hide;
## at Q9, the debrief's parts and its two new questions: no number, no rank
## and no hazard of the job the teller kept quiet; at K5, no creature on a
## slip the clerk has not written; at K6, no skill level or attribute on a
## file that nothing has proven or read; at K8, no level on the choice of
## what to train and nobody offered the temple for a hurt not on file; at
## K9, nothing of what a scene on their mind would do before the clerk
## answers it.

const H := preload("res://tests/helpers.gd")
const Golden := preload("res://tools/golden.gd")
const RandomPlayer := preload("res://tools/random_player.gd")
const LAYERS := {"resolution.layers": true, "roll.max_drops_tier": true, "resolution.pooling": true,
	"resolution.hazards": true, "resolution.return": true, "resolution.medicine": true, "resolution.misfiled": true,
	"sheet.field_min": -3,
	"tiers.4.death_chance_percent": 0,
	"harm.stacked_death_percent": 0}
## Keys no view may hold, at any depth.
const NEVER_SHOWN: Array[String] = ["fit", "raw", "roll", "margin", "tier", "layers", "danger_rank", "reached_work",
	"loot_lost", "word_day", "harm_tags", "road_fatigue", "gear_used", "road_hazards", "tags_out", "tags_back",
	"encounters", "pools", "skill_notes", "lore_morale", "field_bonus", "softened", "discovered", "pushed_by",
	"held_back", "hazard_turned_back", "encounter", "encounter_chance",
	"encounter_carrying", "dressed", "on_arrival", "seen_by", "decided",
	# Dispatch puzzle K0: a member's true skill levels; the clerk's view is skill_knowledge.
	"skill_levels",
	# K1: the slip's lines as the truth covered and rolled them (each layer's
	# cost is under "layers").
	"rolled",
	# K2: the kit's curses as the resolver counted them (a cut in the loot is
	# under "tier"). The cards themselves are shown, until K3 hides them.
	"enchants", "unlucky", "dawdle_days", "loot_factor"]
const DAYS := 28
## K9: what a scene on their mind is made of and would do: its weight, its
## event, the promise, skill or sighting an answer would land.
const MIND_NEVER_SHOWN: Array[String] = ["weight", "event", "kind", "scene", "outcome", "answers", "lands",
	"promise", "arg", "confessed", "lead", "due"]


## Every key in value, at any depth, that no view may hold.
func _hidden_keys(value: Variant, path: String, out: Array[String]) -> void:
	if value is Dictionary:
		for key: Variant in value:
			if NEVER_SHOWN.has(str(key)):
				out.append("%s.%s" % [path, key])
			_hidden_keys(value[key], "%s.%s" % [path, key], out)
	elif value is Array:
		for item: Variant in value:
			_hidden_keys(item, path + "[]", out)


## Every string in value, at any depth.
func _strings(value: Variant, out: Array[String]) -> void:
	if value is Dictionary:
		for key: Variant in value:
			_strings(value[key], out)
	elif value is Array:
		for item: Variant in value:
			_strings(item, out)
	elif value is String:
		out.append(value)


## The names of a party's road tiers the screen must not show: every road
## tier of a trip that reached the work, unless it is also the main tier's.
func _unshown_names(party: Party) -> Array[String]:
	var out: Array[String] = []
	if not party.reached_work:
		return out
	for layer: Dictionary in party.layers:
		var name := str((layer["tier"] as Dictionary).get("name", ""))
		if str(layer["layer"]) != LayerFit.MAIN and name != str(party.tier.get("name", "")):
			out.append(name)
	return out


## What the screen shows of a party: its tracking row, its debrief, and the
## history its members keep of it (the entry for this trip, by its day: a
## quest back on the board can go out again with the same people).
func _party_views(sim: Simulation, party: Party, screen: Dictionary) -> Array:
	var out: Array = [sim.conversation_view(Simulation.debrief_key(party.id)), party.report]
	for row: Dictionary in screen["tracking"]:
		if int(row["id"]) == party.id:
			out.append(row)
	var title := (sim.quests[party.quest_id] as Quest).title
	for member_id: String in party.member_ids:
		var file := sim.file_view(member_id)
		for entry: Variant in file.get("history", []):
			if entry is Dictionary and str((entry as Dictionary).get("quest", "")) == title \
					and int((entry as Dictionary).get("day", -1)) == party.return_day:
				out.append(entry)
	return out


func _check(sim: Simulation) -> void:
	var screen := sim.view()
	var leaks: Array[String] = []
	_hidden_keys(screen, "view", leaks)
	for adventurer: Adventurer in sim.adventurers:
		_hidden_keys(sim.file_view(adventurer.id), "file_view(%s)" % adventurer.id, leaks)
	for party: Party in sim.parties:
		if party.is_search():
			continue
		_hidden_keys(sim.conversation_view(Simulation.debrief_key(party.id)), "debrief(%d)" % party.id, leaks)
		if party.state == Party.State.WAITING_DEBRIEF:
			_hidden_keys(sim.debrief_view(party), "debrief_view(%d)" % party.id, leaks)
		var unshown := _unshown_names(party)
		if unshown.is_empty():
			continue
		var words: Array[String] = []
		_strings(_party_views(sim, party, screen), words)
		for name: String in unshown:
			assert_false(words.has(name), "party %d's road tier %s is named on day %d" % [party.id, name, sim.calendar.day])
	assert_eq(leaks, [] as Array[String], "day %d" % sim.calendar.day)
	for party: Party in sim.parties:
		_check_parts(sim, party)
	for slip: Dictionary in screen["board"] + screen["desk_slips"]:
		var quest: Quest = sim.quests[str(slip["id"])]
		assert_true(slip.get("road", "") is String, "the road is a name, nothing more")
		if quest.told.has("hazards"):
			continue
		var tags: Array[String] = []
		var shown := slip.duplicate(true)
		# The choice of what to write on an empty line (K5) lists every tag.
		(shown.get("puzzle", {}) as Dictionary).erase("write")
		_strings(shown, tags)
		for entry: Dictionary in quest.road_hazards:
			if not quest.visible_tags.has(str(entry["tag"])):
				assert_false(tags.has(str(entry["tag"])), "%s's road hazard is on its slip" % quest.title)


func test_a_campaign_with_every_rule_on_shows_nothing_it_should_not() -> void:
	var sim := Simulation.new(Golden.data(), 41)
	assert_true(Resolver.layers_on(sim.tuning))
	var player := RandomPlayer.new(41)
	var layered := 0
	while not sim.campaign_over and sim.calendar.day <= DAYS:
		_check(sim)
		player.play_day(sim)
	for party: Party in sim.parties:
		if not party.layers.is_empty():
			layered += 1
	assert_gt(layered, 0, "parties went out in layers")


## K5: with the facts on, no slip names the creature behind its empty lines,
## among its tags or on a line, nor the tags of the one a client wrongly
## named, until the clerk writes the line or a debrief tells it; an empty
## line holds no tag and no level.
func test_with_the_facts_on_no_slip_names_a_creature_the_clerk_has_not_written() -> void:
	var data := Golden.data()
	data.tuning = data.tuning.with_overrides({"interview.facts": true})
	var sim := Simulation.new(data, 41)
	var player := RandomPlayer.new(41)
	var checked := 0
	while not sim.campaign_over and sim.calendar.day <= DAYS:
		_check(sim)
		checked += _check_facts(sim)
		player.play_day(sim)
	assert_gt(checked, 0, "slips with facts were seen")


## K6: with what the clerk knows on, every file shows a skill's level only as
## the clerk's view has it (proven or claimed; -1 for a blank one) and an
## attribute only as a stone read it (-1 if none has; no number for an odd
## reading). The bout, the stones and trials all happen in the month.
func test_with_the_knowledge_on_a_file_shows_only_what_was_proven_or_read() -> void:
	var data := Golden.data()
	data.tuning = data.tuning.with_overrides({"sheet.knowledge": true})
	var sim := Simulation.new(data, 41)
	var player := RandomPlayer.new(41)
	var ways := {}
	var sent := false
	while not sim.campaign_over and sim.calendar.day <= DAYS:
		_check(sim)
		_check_files(sim)
		# The random player sends someone to a trial only when the desk can
		# spare it on the right day, which a month may never bring: the
		# test sends one itself, the first day someone will go, so a trial
		# is seen.
		if not sent:
			sent = _send_a_trial(sim)
		player.play_day(sim)
	for adventurer: Adventurer in sim.adventurers:
		for entry: Dictionary in adventurer.skill_knowledge.values():
			ways[str(entry["by"])] = true
	for way: String in ["bout", "trial"]:
		assert_true(ways.has(way), "something was proven by %s in the month" % way)


## Sends the first one in the hall who will go to a trial of their first
## skill not yet proven. Whether someone went.
func _send_a_trial(sim: Simulation) -> bool:
	for row: Dictionary in sim.view()["hall"]:
		var options := sim.trial_options(str(row["id"]))
		if not row["available"] or options.is_empty():
			continue
		if sim.send_to_room(str(row["id"]), str(options[0]["room"]), "trial", str(options[0]["skill"]))["ok"]:
			return true
	return false


func _check_files(sim: Simulation) -> void:
	for adventurer: Adventurer in sim.adventurers:
		if not adventurer.on_roster:
			continue
		var file := sim.adventurer_view(adventurer)
		for row: Dictionary in file.get("attribute_rows", []):
			var known: Variant = adventurer.attribute_knowledge.get(str(row["id"]))
			var shown := int(row["score"])
			if not known is Dictionary or (known as Dictionary).has("odd"):
				assert_eq(shown, -1, "%s's %s shows %d on day %d with no number on file" % [adventurer.name, row["id"], shown,
					sim.calendar.day])
			else:
				assert_eq(shown, int(known["score"]), "%s's %s" % [adventurer.name, row["id"]])
		for tag_row: Dictionary in file.get("skills", []):
			for row: Dictionary in tag_row["skills"]:
				var skill_id := ""
				for id: String in sim.data.skill_order:
					if str(Skills.def_of(sim.data, id)["name"]) == str(row["name"]):
						skill_id = id
				var known: Variant = adventurer.skill_knowledge.get(skill_id)
				assert_eq(int(row["level"]), int(known["level"]) if known is Dictionary else -1,
					"%s's %s on day %d" % [adventurer.name, row["name"], sim.calendar.day])


## K8: with the rooms running themselves, the choice of what to train shows a
## skill's level only as the file has it, and the temple is offered only for
## someone with a hurt on file. Training and the temple happen in the month.
func test_with_the_rooms_running_themselves_nothing_shows_what_the_file_does_not() -> void:
	var data := Golden.data()
	data.tuning = data.tuning.with_overrides({"sheet.knowledge": true, "rooms.automatic": true})
	var sim := Simulation.new(data, 43)
	var player := RandomPlayer.new(43)
	while not sim.campaign_over and sim.calendar.day <= DAYS:
		_check(sim)
		_check_files(sim)
		_check_training(sim)
		player.play_day(sim)
	var trained := sim.adventurers.any(func(adventurer: Adventurer) -> bool:
		return adventurer.skill_knowledge.values().any(func(entry: Dictionary) -> bool: return entry["by"] == "training"))
	assert_true(trained, "someone finished a training in the month")


func _check_training(sim: Simulation) -> void:
	for adventurer: Adventurer in sim.adventurers:
		for option: Dictionary in sim.train_options(adventurer.id):
			var known: Variant = adventurer.skill_knowledge.get(str(option["skill"]))
			assert_eq(int(option["level"]), int((known as Dictionary)["level"]) if known is Dictionary else -1,
				"%s's %s to train on day %d" % [adventurer.name, option["name"], sim.calendar.day])
	var temple: Dictionary = sim.infirmary_view().get("temple_heal", {})
	for id: Variant in temple.get("people", {}):
		assert_false(sim.find_adventurer(str(id)).known_conditions(sim.knowledge).is_empty(),
			"the temple is offered for %s with nothing on file on day %d" % [id, sim.calendar.day])


## The slips at the desk and on the board whose clients gave facts, checked
## as above. Returns how many there were.
func _check_facts(sim: Simulation) -> int:
	var screen := sim.view()
	var seen := 0
	for slip: Dictionary in screen["board"] + screen["desk_slips"]:
		var quest: Quest = sim.quests[str(slip["id"])]
		var facts := FactsToTags.of(quest, sim.data)
		if facts.is_empty() or Beats.found(quest, sim.data):
			continue
		seen += 1
		var hidden: Array[String] = []
		for creature: String in [str(facts.get("creature", "")), str(facts.get("wrong_creature", ""))]:
			for entry: Dictionary in FactsToTags.creature_lines(creature, "one", sim.data):
				hidden.append(sim.data.tag_label(str(entry["tag"])))
		var views: Array[Dictionary] = [slip]
		if quest.form_open:
			views.append(sim.form_view(quest))
		for view: Dictionary in views:
			for label: Variant in view.get("visible_tags", []):
				assert_false(hidden.has(str(label)), "%s lists %s among its tags on day %d" % [quest.title, label, sim.calendar.day])
		for line: Dictionary in (slip.get("puzzle", {}) as Dictionary).get("lines", []):
			if bool(line.get("empty", false)):
				assert_eq([str(line["tag"]), int(line["level"])], ["", -1], "%s's empty line holds nothing" % quest.title)
			elif not bool(line.get("written", false)):
				assert_false(hidden.has(str(line["tag"])), "%s shows a line of %s on day %d" % [quest.title, line["tag"],
					sim.calendar.day])
	return seen


## The debrief's parts (Q9) name no number and no rank, and tell a hidden
## hazard of the job only where the clerk has been told of it.
func _check_parts(sim: Simulation, party: Party) -> void:
	var quest: Quest = sim.quests.get(party.quest_id)
	var number := RegEx.create_from_string("[0-9]|\\b[FEDCBAS]-rank")
	for part: Variant in party.report.get("parts", []):
		for line: Dictionary in (part as Dictionary)["lines"]:
			var text := str(line["text"])
			assert_null(number.search(text), "party %d's debrief says: %s" % [party.id, text])
			if quest == null or quest.hazards_reported or quest.told.has("hazards"):
				continue
			for tag: String in quest.hidden_hazards:
				assert_ne(text, str(sim.data.hazard_lines.get(tag, "")), "party %d told %s untold" % [party.id, tag])


## Sends a1 and a2 to q1: claimed D, truly B, with a hidden hazard, for three.
func _sent(margins: Dictionary) -> Array:
	var sim := H.quiet_sim({"true_rank": "B", "party_size": 3, "hidden_hazards": ["traps"]},
		[H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")], LAYERS)
	H.post(sim, "q1", "D", 2)
	H.force_margins(sim, "q1", ["a1", "a2"], margins)
	var sent := H.send(sim, "q1", ["a1", "a2"])
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	var party := sim.find_party(int(sent.get("party_id", 0)))
	H.end_days_until(sim, party.return_day)
	return [sim, party]


func test_a_party_turned_back_on_the_road_tells_nothing_of_the_job() -> void:
	var got := _sent({"travel": -12})
	var sim: Simulation = got[0]
	var party: Party = got[1]
	assert_true(bool(sim.debrief(party.id)["ok"]))
	var text := H.ask_everything(sim, party.id)
	H.ask(sim, party.id, ["ask_road", "ask_seen"])
	text = H.said(sim, party.id)
	var quest: Quest = sim.quests["q1"]
	assert_eq(quest.told, [] as Array[String], "no true rank, hazard or party size from a party that never got there")
	assert_eq(str(party.report["outcome"]), "Turned back", "the road tier is named: it is the outcome (B47)")
	assert_false(text.contains("B-rank"), text)
	assert_false(text.contains(str(sim.data.hazard_lines.get("traps", "traps"))), text)
	_check(sim)
	var slip: Dictionary = sim.view()["board"].filter(func(row: Dictionary) -> bool: return row["id"] == "q1")[0]
	for key: String in ["true_rank", "hidden_hazards", "true_party_size"]:
		assert_false(slip.has(key), key)


func test_the_road_tiers_of_a_trip_that_reached_the_work_are_told_only_in_words() -> void:
	var got := _sent({"travel": 50, "main": 20, "return": -12})
	var sim: Simulation = got[0]
	var party: Party = got[1]
	assert_eq(str(party.layers[0]["tier"]["id"]), "swift")
	assert_eq(str(party.layers[2]["tier"]["id"]), "retreat")
	_check(sim)
	assert_true(str(sim.debug_view()).contains("Swift"), "the debug view, read only by F3 and tests, holds the layers")
	assert_true(bool(sim.debrief(party.id)["ok"]))
	H.ask_everything(sim, party.id)
	H.ask(sim, party.id, ["ask_road", "ask_seen"])
	var text := H.said(sim, party.id)
	assert_string_contains(text, "The way home", "told in parts")
	assert_eq(str(party.report["outcome"]), "Clean success")
	for name: String in ["Swift", "Retreat"]:
		assert_false(text.contains(name), "%s is never named: %s" % [name, text])
	_check(sim)


## K9: with what is on their mind on, a scene at the desk shows its row (who
## it is, and that it is on their mind), its lines and its choices, and
## nothing of what it is made of or what an answer would do. The month
## brings some, and the random player answers them.
func test_with_minds_on_a_scene_shows_only_its_lines_and_choices() -> void:
	var data := Golden.data()
	data.tuning = data.tuning.with_overrides({"dialog.minds": true, "sheet.knowledge": true})
	var sim := Simulation.new(data, 41)
	var player := RandomPlayer.new(41)
	var scenes := 0
	while not sim.campaign_over and sim.calendar.day <= DAYS:
		_check(sim)
		scenes += _check_minds(sim)
		player.play_day(sim)
	assert_gt(scenes, 0, "something was on someone's mind in the month")


func _check_minds(sim: Simulation) -> int:
	var found := 0
	for row: Dictionary in sim.view()["stories"]:
		if not bool(row.get(Minds.ROW, false)):
			continue
		found += 1
		assert_eq(row.keys(), ["id", "name", "class", Minds.ROW], "a scene's row on day %d" % sim.calendar.day)
		var leaks: Array[String] = []
		_mind_keys(sim.conversation_view(Simulation.story_key(str(row["id"]))), "scene(%s)" % row["id"], leaks)
		assert_eq(leaks, [] as Array[String], "day %d" % sim.calendar.day)
	return found


## Every key in value, at any depth, that a scene's view may not hold.
func _mind_keys(value: Variant, path: String, out: Array[String]) -> void:
	if value is Dictionary:
		for key: Variant in value:
			if MIND_NEVER_SHOWN.has(str(key)):
				out.append("%s.%s" % [path, key])
			_mind_keys(value[key], "%s.%s" % [path, key], out)
	elif value is Array:
		for item: Variant in value:
			_mind_keys(item, path + "[]", out)
