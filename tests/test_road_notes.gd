extends GutTest
## What the desk knows of the roads (quest resolution Q7: RD-4, RD-5, DEB-5,
## RET-5's hook): a debrief writes the road's note from what the party says
## of it; a client asked about the road writes it, and so does a
## tradesperson's talk; the tracking book's Roads page and the dispatch form
## show only what was heard, with the day; a raised_by entry raises a road's
## danger, and brings a threat's own trouble onto its way home; no view holds
## a danger rank; and with the layers off, nothing is heard at all.

const H := preload("res://tests/helpers.gd")
const Paper := preload("res://ui/paper/paper.gd")
const TrackingBook := preload("res://ui/desk/tracking_book.gd")
const DispatchForm := preload("res://ui/desk/dispatch_form.gd")
const LAYERS := {"resolution.layers": true, "roll.max_drops_tier": true}
## A D-rank job two days down the Fenn road (an E road).
const JOB := {"visible_tags": ["heavy_combat"], "distance_days": 2, "road": "fenn_road", "true_rank": "D", "party_size": 2}
## Keys no view may hold, at any depth: a road's danger and what raised it.
const DANGER_KEYS: Array[String] = ["danger_rank", "raised", "raised_by", "threats", "encounters", "tier", "layers"]


func before_all() -> void:
	Paper.quick = true


func after_all() -> void:
	Paper.quick = false


func after_each() -> void:
	await wait_process_frames(2)


func _sim(settings: Dictionary = LAYERS, job: Dictionary = JOB) -> Simulation:
	return H.quiet_sim(job, [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")], settings)


## Posts q1, sends a1 and a2 with these layer margins, brings them home and
## hears them. Returns the party.
func _back(sim: Simulation, margins: Dictionary) -> Party:
	H.post(sim, "q1", "D", 2)
	H.force_margins(sim, "q1", ["a1", "a2"], margins)
	var sent := H.send(sim, "q1", ["a1", "a2"])
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	var party := sim.find_party(int(sent.get("party_id", 0)))
	H.end_days_until(sim, party.return_day)
	assert_true(bool(sim.debrief(party.id)["ok"]))
	return party


func _words(sim: Simulation, part: String, id: String) -> String:
	return str((sim.data.road_notes["debrief"][part] as Dictionary)[id])


## Every key in value, at any depth, that names a road's danger.
func _danger_keys(value: Variant, path: String, out: Array[String]) -> void:
	if value is Dictionary:
		for key: Variant in value:
			if DANGER_KEYS.has(str(key)):
				out.append("%s.%s" % [path, key])
			_danger_keys(value[key], "%s.%s" % [path, key], out)
	elif value is Array:
		for item: Variant in value:
			_danger_keys(item, path + "[]", out)


func _choice_ids(sim: Simulation, key: String) -> Array:
	return (sim.conversation_view(key)["choices"] as Array).map(func(choice: Dictionary) -> String: return str(choice["id"]))


func _trade_visit(sim: Simulation) -> Market.Trader:
	var trader: Market.Trader = sim.traders[0]
	var draw := RandomNumberGenerator.new()
	draw.seed = 7
	DeskVisits.open_trader_visit(sim, trader, draw)
	return trader


# --- A debrief --------------------------------------------------------------------------


func test_a_debrief_writes_what_the_party_says_of_the_road() -> void:
	var sim := _sim()
	assert_eq(sim.view()["roads"], [], "nothing heard before anyone has been down a road")
	var party := _back(sim, {"travel": 50, "main": 20, "return": -12})
	assert_eq(str(party.layers[2]["tier"]["id"]), "retreat", "the road home sent them the long way round")
	var words := _words(sim, "home", "retreat")
	assert_eq(sim.road_notes["fenn_road"], {"words": words, "heard_day": sim.calendar.day, "source": RoadNotes.DEBRIEF,
		"from": "the party back from “%s”" % (sim.quests["q1"] as Quest).title})
	var line := "The Fenn road: %s, heard day %d" % [words, sim.calendar.day]
	var page: Array = sim.view()["roads"]
	assert_eq(page.size(), 1, "only the road the party walked")
	assert_eq(str(page[0]["line"]), line)
	assert_eq(str(sim.quest_view(sim.quests["q1"])["road_note"]), line, "the dispatch form's line under the road's name")


func test_a_party_the_road_turned_back_says_so() -> void:
	var sim := _sim()
	var party := _back(sim, {"travel": -12})
	assert_false(party.reached_work)
	var tier := str(party.layers[0]["tier"]["id"])
	assert_eq(str(sim.road_notes["fenn_road"]["words"]), _words(sim, "travel", tier), "the road out's tier: %s" % tier)


func test_what_followed_a_party_home_is_what_they_say_of_the_road() -> void:
	var data := H.content_data(LAYERS)
	var out := {"layer": LayerFit.TRAVEL, "tier": {"id": "swift"}}
	var work := {"layer": LayerFit.MAIN, "tier": {"id": "triumph"}}
	var home := {"layer": LayerFit.RETURN, "tier": {"id": "clean_success"}, "encounter": {}}
	var said: Dictionary = data.road_notes["debrief"]
	assert_eq(RoadNotes.debrief_words([out, work, home], data), str(said["home"]["clean_success"]), "a quiet way home")
	home["encounter"] = {"tag": "beasts", "from": ReturnTrouble.FROM_ROAD, "line": "?"}
	assert_eq(RoadNotes.debrief_words([out, work, home], data), "wolves in daylight", "what followed them, by its tag")
	home["encounter"] = {"tag": "heavy_combat", "from": ReturnTrouble.FROM_LOOT, "line": "?"}
	assert_eq(RoadNotes.debrief_words([out, work, home], data), str(said["carrying"]), "bandits after what they carried")
	assert_eq(RoadNotes.debrief_words([out, work], data), str(said["travel"]["swift"]), "the road out, if not home")
	assert_eq(RoadNotes.debrief_words([work], data), "", "a job in town says nothing of a road")


func test_a_later_word_replaces_the_last() -> void:
	var sim := _sim()
	RoadNotes.hear(sim, "fenn_road", "quiet", RoadNotes.CLIENT, "Someone")
	H.end_days(sim, 2)
	RoadNotes.hear(sim, "fenn_road", "hard going", RoadNotes.TRADER, "Someone else")
	assert_eq(sim.road_notes["fenn_road"], {"words": "hard going", "heard_day": sim.calendar.day,
		"source": RoadNotes.TRADER, "from": "Someone else"})


# --- A client and a tradesperson --------------------------------------------------------


func test_a_client_asked_about_the_road_writes_its_note() -> void:
	var sim := _sim()
	var key := Simulation.intake_key("q1")
	sim.see_client("q1")
	assert_has(_choice_ids(sim, key), "ask_road")
	assert_true(bool(sim.choose(key, "ask_road")["ok"]))
	var quest: Quest = sim.quests["q1"]
	var note: Dictionary = sim.road_notes["fenn_road"]
	assert_eq(str(note["source"]), RoadNotes.CLIENT)
	assert_eq(str(note["from"]), quest.client_name)
	assert_eq(int(note["heard_day"]), sim.calendar.day)
	assert_has((sim.data.road_notes["heard"] as Dictionary).values(), str(note["words"]), "something met on the road")
	var said := H.said(sim, key)
	assert_true(said.contains("I came in by the Fenn road. %s." % RoadNotes.capitalised(str(note["words"]))), said)
	assert_does_not_have(_choice_ids(sim, key), "ask_road", "asked once")
	assert_false(str(quest.notes).contains("Fenn"), "the road's note is the desk's, not the slip's")


func test_a_job_in_town_has_no_road_to_ask_about() -> void:
	var sim := _sim(LAYERS, {"visible_tags": ["heavy_combat"], "distance_days": 0})
	sim.see_client("q1")
	assert_does_not_have(_choice_ids(sim, Simulation.intake_key("q1")), "ask_road")


func test_a_tradesperson_tells_of_a_road_they_came_by() -> void:
	var sim := _sim()
	var trader := _trade_visit(sim)
	assert_eq(sim.road_notes.size(), 1, "one road a visit")
	var road_id: String = sim.road_notes.keys()[0]
	var note: Dictionary = sim.road_notes[road_id]
	assert_eq(str(note["source"]), RoadNotes.TRADER)
	assert_eq(str(note["from"]), "%s, the %s" % [trader.name, trader.trade])
	var said := H.said(sim, Simulation.trade_key(trader.id))
	var road_name := str(sim.data.road_def(road_id)["name"])
	assert_true(said.contains("Came by %s on my way here. %s." % [road_name, RoadNotes.capitalised(str(note["words"]))]), said)


# --- Threats raise danger (RD-4, RET-5) -------------------------------------------------


func test_a_raised_by_entry_raises_the_roads_danger() -> void:
	var sim := _sim()
	var quest: Quest = sim.quests["q1"]
	var e := sim.data.rank_value("E")
	assert_eq(int(Roads.for_quest(quest, sim.data, RoadNotes.state(sim))["danger_rank"]), e)
	RoadNotes.raise(sim, "fenn_road", "test_threat", 2)
	var road := Roads.for_quest(quest, sim.data, RoadNotes.state(sim))
	assert_eq(int(road["danger_rank"]), e + 2, "two ranks worse")
	assert_eq(road["threats"], ["test_threat"] as Array[String])
	assert_eq(int(Roads.for_quest(quest, sim.data, {"day": sim.calendar.day - 1, "raised_by": sim.road_raises})["danger_rank"]),
		e, "not before the day it was raised")
	assert_eq(int(Roads.for_quest(quest, sim.data)["danger_rank"]), e, "nor without the campaign's state")
	RoadNotes.raise(sim, "fenn_road", "test_threat", -2)
	road = Roads.for_quest(quest, sim.data, RoadNotes.state(sim))
	assert_eq(int(road["danger_rank"]), e, "and back down once the threat is beaten")
	assert_eq(road["threats"], [] as Array[String])
	RoadNotes.raise(sim, "fenn_road", "another", 99)
	assert_eq(int(Roads.for_quest(quest, sim.data, RoadNotes.state(sim))["danger_rank"]), sim.data.ranks.size(),
		"never above the top rank")


func test_a_roads_own_raised_by_counts_too() -> void:
	var data := H.content_data(LAYERS)
	(data.road_def("fenn_road")["raised_by"] as Array).append({"source": "barrow_king", "by": 1, "from_day": 5})
	var quest := Quest.from_def(H.quest("q1", JOB), data, 1)
	assert_eq(int(Roads.for_quest(quest, data, {"day": 4, "raised_by": {}})["danger_rank"]), data.rank_value("E"))
	assert_eq(int(Roads.for_quest(quest, data, {"day": 5, "raised_by": {}})["danger_rank"]), data.rank_value("D"))
	assert_eq(Roads.validate(data), [] as Array[String])
	(data.road_def("fenn_road")["raised_by"] as Array).append({"by": 1})
	assert_eq(Roads.validate(data), ["Road fenn_road: each raised_by entry needs a source, by (ranks) and from_day."] as Array[String])


func test_the_party_sent_meets_the_road_as_raised() -> void:
	var sim := _sim()
	RoadNotes.raise(sim, "fenn_road", "test_threat", 1)
	var members: Array[Adventurer] = [sim.find_adventurer("a1")]
	var quest: Quest = sim.quests["q1"]
	var ctx := sim._resolve_context(quest, members, [], Talents.combine(members, sim.data), 1)
	var party := Party.new()
	Journeys.add_context(sim, ctx, party)
	assert_eq(int(ctx["road"]["danger_rank"]), sim.data.rank_value("D"), "the resolver reads the road as it is today")


func test_a_threat_brings_its_own_trouble_onto_the_road_it_raises() -> void:
	var data := H.content_data(LAYERS)
	data.return_trouble["threats"] = [{"tag": "undead", "weight": 1, "line": "Something from the barrows.", "source": "barrow_king"}]
	var quest := Quest.from_def(H.quest("q1", JOB), data, 1)
	var road := Roads.for_quest(quest, data)
	var from := func(options: Array[Dictionary]) -> Array:
		return options.map(func(option: Dictionary) -> String: return str(option["from"]))
	assert_does_not_have(from.call(ReturnTrouble.candidates(quest, road, false, data)), ReturnTrouble.FROM_THREAT)
	road = Roads.for_quest(quest, data, {"day": 1, "raised_by": {"fenn_road": [{"source": "barrow_king", "by": 1, "from_day": 1}]}})
	var options := ReturnTrouble.candidates(quest, road, false, data)
	assert_has(from.call(options), ReturnTrouble.FROM_THREAT)
	assert_eq(ReturnTrouble.validate(data), [] as Array[String])
	(data.return_trouble["threats"] as Array)[0].erase("source")
	assert_has(ReturnTrouble.validate(data), "return_trouble.json's threats undead names no source (the threat raising the road).")


func test_a_road_grown_worse_keeps_its_old_note_until_someone_tells() -> void:
	var sim := _sim()
	RoadNotes.hear(sim, "fenn_road", "quiet", RoadNotes.DEBRIEF, "a party")
	RoadNotes.raise(sim, "fenn_road", "test_threat", 1)
	assert_eq(str(sim.road_notes["fenn_road"]["words"]), "quiet", "the desk has not heard yet (RD-5)")
	var key := Simulation.intake_key("q1")
	sim.see_client("q1")
	sim.choose(key, "ask_road")
	assert_eq(str(sim.road_notes["fenn_road"]["words"]), str(sim.data.road_notes["worse"]), "a client who came by it says so")


# --- What the screen shows --------------------------------------------------------------


func test_no_view_holds_a_danger_rank() -> void:
	var sim := _sim()
	RoadNotes.raise(sim, "fenn_road", "test_threat", 1)
	_back(sim, {"travel": 50, "main": 20, "return": 20})
	_trade_visit(sim)
	var leaks: Array[String] = []
	_danger_keys(sim.view(), "view", leaks)
	for quest: Quest in sim.quests.values():
		_danger_keys(sim.quest_view(quest), "quest_view(%s)" % quest.id, leaks)
	assert_eq(leaks, [] as Array[String])
	for road: Dictionary in sim.view()["roads"]:
		assert_eq(road.keys(), ["id", "name", "words", "heard_day", "source", "from", "line"], "words and a day, nothing more")


func test_the_roads_page_shows_only_what_was_heard() -> void:
	var sim := _sim()
	var book := TrackingBook.new()
	add_child_autofree(book)
	book.open_book(sim.view())
	assert_not_null(_label_with(book, "Nothing heard of the roads yet."), "a Roads page with nothing on it yet")
	_back(sim, {"travel": 50, "main": 20, "return": -12})
	book.show_view(sim.view())
	var words := book.find_child("RoadWords_fenn_road", true, false) as Label
	assert_not_null(words, "the road the party walked is written in")
	assert_eq(words.text, "The Fenn road: %s" % _words(sim, "home", "retreat"))
	assert_not_null(_label_with(book, "Heard day %d, from the party back from “%s”" % [sim.calendar.day,
		(sim.quests["q1"] as Quest).title]), "with the day it was heard")
	for road: Dictionary in sim.data.roads:
		if str(road["id"]) != "fenn_road":
			assert_null(book.find_child("RoadWords_%s" % road["id"], true, false), "%s: nobody has been down it" % road["id"])


func test_the_dispatch_form_shows_the_roads_last_note_under_its_name() -> void:
	var sim := _sim()
	H.post(sim, "q1", "D", 2)
	var form := DispatchForm.new()
	add_child_autofree(form)
	form.open_for(sim.quest_view(sim.quests["q1"]), sim.view())
	assert_null(form.find_child("RoadNote", true, false), "nothing heard of the road yet")
	RoadNotes.hear(sim, "fenn_road", "wolves in daylight", RoadNotes.CLIENT, "Someone")
	form.open_for(sim.quest_view(sim.quests["q1"]), sim.view())
	var note := form.find_child("RoadNote", true, false) as Label
	assert_not_null(note)
	assert_eq(note.text, "The Fenn road: wolves in daylight, heard day %d" % sim.calendar.day)


func _label_with(root: Node, text: String) -> Label:
	for node: Node in root.find_children("*", "Label", true, false):
		if (node as Label).text == text:
			return node
	return null


# --- With the layers off ----------------------------------------------------------------


func test_with_the_layers_off_nothing_is_heard() -> void:
	var sim := _sim({})
	assert_false(Resolver.layers_on(sim.tuning))
	var key := Simulation.intake_key("q1")
	sim.see_client("q1")
	assert_does_not_have(_choice_ids(sim, key), "ask_road", "no road to ask about")
	var trader := _trade_visit(sim)
	assert_eq(sim.conversation_view(Simulation.trade_key(trader.id))["transcript"].size(), 1, "their greeting, and no road talk")
	sim.set_form("q1", "rating", "D")
	sim.set_form("q1", "party_size", 2)
	sim.choose(key, "talk_fee")
	sim.choose(key, "accept_fee")
	assert_true(bool(sim.post_quest("q1")["ok"]))
	H.force_margin(sim, "q1", ["a1", "a2"], 20)
	var party := sim.find_party(int(H.send(sim, "q1", ["a1", "a2"])["party_id"]))
	H.end_days_until(sim, party.return_day)
	assert_true(bool(sim.debrief(party.id)["ok"]))
	assert_eq(sim.road_notes, {})
	assert_false(sim.view().has("roads"), "no Roads page")
	assert_false(sim.quest_view(sim.quests["q1"]).has("road_note"))


func test_the_words_are_checked() -> void:
	var data := H.content_data(LAYERS)
	assert_eq(RoadNotes.validate(data), [] as Array[String])
	(data.road_notes["debrief"]["travel"] as Dictionary).erase("ambushed")
	(data.road_notes["heard"] as Dictionary)["no_such_tag"] = "words"
	data.road_notes["client"] = "No road here."
	data.road_notes["moving"] = ["beasts", "carrying", "no_such_tag"]
	assert_eq(RoadNotes.validate(data), [
		"road_notes.json's debrief.travel has no words for ambushed.",
		"road_notes.json's heard names no_such_tag, which it cannot be.",
		"road_notes.json's moving names no_such_tag, which is not a tag.",
		"road_notes.json's client line must hold {road} and {words}.",
	] as Array[String])
