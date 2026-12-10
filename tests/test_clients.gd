extends GutTest
## Clients as people (town-build-brief section 8, town design 7): every quest
## but those passing through names its client by id; the client learns how
## their job went, the day the clerk does; and how it went moves them at
## their next intake for it, and how they greet the clerk.

const H := preload("res://tests/helpers.gd")
## Each quest's client as its file wrote them before clients were people.
const BEFORE := "res://tests/fixtures/quest_clients_before.json"
## The quests whose client is passing through, with a name and an about of
## their own.
const PASSING: Array[String] = ["q004", "q021", "q023", "q024", "q034", "q038", "q043"]
## The tutorial week's curated clients who are town clients, named by id
## since their words match their record, as each read before (town-build-brief
## 8.1): [name, about].
const CURATED_BEFORE := {
	"ob_fb_q02": ["Brother Cuthbert", "curate of St Bride's"],
	"ob_party_b": ["Salter Bramwell", "salt merchant"],
	"ob_t05": ["Cedric Vane", "wine merchant"],
	"ob_t08": ["Aurelian Gold", "banker of the Exchange"],
	"ob_t09": ["Brother Cuthbert", "curate of St Bride's"],
	"ob_t10": ["Agnes Loom", "master weaver"],
	"ob_t13": ["Gideon Halloran", "glass merchant"],
}
## A country client, the goatherd of q001.
const CLIENT := "hob_fenner"
const ON := {"clients.enabled": true, "calendar.months_in_campaign": 2}
## The month the job comes back to the desk.
const NEXT := "q1-m2"


func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	return H.quiet_sim({"client": CLIENT, "deadline_days": 8}, [H.adventurer("a1", "Fighter", "D")], all)


## The job goes out on day 1 and comes home at this margin, and is debriefed.
## A job that failed goes back on the board until its deadline. Returns the
## event of its coming home.
func _job(sim: Simulation, margin: int) -> Dictionary:
	var party_id := H.post_and_dispatch(sim, ["a1"], margin)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	assert_true(sim.debrief(party_id)["ok"], "the debrief is stamped")
	return JournalLookups.return_of(sim, "q1")


## The quest as the desk drew it, before the client's view moved anything.
func _drawn(sim: Simulation, quest_id: String) -> Quest:
	var quest := Quest.from_def(sim.data.quest_def("q1"), sim.data, sim.calendar.day, quest_id)
	Interview.draw_client(quest, sim.data, "%d|quest:%s" % [sim.rng_seed, quest_id])
	return quest


## The day the job comes back to the desk next month, done or past its
## deadline, with its client waiting.
func _next_intake(sim: Simulation) -> Quest:
	H.end_days_until(sim, sim.tuning.get_int("calendar.days_in_month") + 1)
	assert_true(sim.intake.has(NEXT), "the job is back at the desk")
	return sim.quests[NEXT]


func _greetings(band: String) -> Array:
	return (GameData.load_default().lines_generic["client_greetings"] as Dictionary)[band]


func test_every_quest_names_a_client_who_exists_or_is_passing() -> void:
	var data := GameData.load_default()
	var passing: Array[String] = []
	for def: Dictionary in data.quests:
		var client: Variant = def["client"]
		if client is String:
			var record := data.townsperson_def(str(client))
			assert_true((record.get("roles", []) as Array).has("client"), "%s's client %s is a client" % [def["id"], client])
		else:
			passing.append(str(def["id"]))
	assert_eq(passing, PASSING, "only those passing through keep a block of their own")


func test_every_quest_reads_its_client_as_it_did_before() -> void:
	var data := GameData.load_default()
	var before: Dictionary = GameData.read_json(BEFORE)["clients"]
	assert_eq(before.size(), data.quests.size(), "the fixture has every quest")
	for id: String in before:
		var quest := Quest.from_def(data.quest_def(id), data, 1)
		assert_eq([quest.client_name, quest.client_about], [before[id]["name"], before[id]["about"]], id)


func test_the_tutorial_clients_named_by_id_read_as_before() -> void:
	var data := GameData.load_default()
	var named := []
	var curated: Dictionary = data.onboarding["quests"]
	for id: String in curated:
		if curated[id]["client"] is String:
			named.append(id)
	named.sort()
	assert_eq(named, CURATED_BEFORE.keys(), "only the seven whose words match their record")
	for id: String in CURATED_BEFORE:
		var quest := Quest.from_def(data.quest_def(id), data, 1)
		assert_eq([quest.client_name, quest.client_about], CURATED_BEFORE[id], id)
		assert_eq(quest.client_id, str(curated[id]["client"]), "and the quest knows who they are")


func test_a_client_learns_how_their_job_went_and_is_never_named_in_its_wording() -> void:
	var sim := _sim()
	var back := _job(sim, -10)
	assert_eq(str(back["facts"]["tier"]), "retreat")
	assert_eq(str(back["people"][CLIENT]), Clients.PART, "the client has a part of their own")
	var client: Townsperson = sim.town[CLIENT]
	var remembered := client.memories.filter(func(memory: Dictionary) -> bool: return int(memory["event"]) == int(back["id"]))
	assert_eq(remembered.size(), 1, "and remembers it")
	assert_lt(int(remembered[0]["valence"]), 0, "a retreat sits badly with them")
	assert_lt(Repute.of(sim, client), 0, "and lowers their view of the guild")
	for entry: Dictionary in sim.knowledge.entries:
		if (entry["events"] as Array).has(int(back["id"])):
			assert_false(str(entry["words"]).contains(client.name), "the clerk's file does not name them")
	assert_false(RumourWords.gist(sim, back).contains(client.name), "nor does the news of it")
	assert_eq(Contradictions.people_in(sim, {"stands_for": back["id"]}, "a1"), [], "nor are they one of the party")


func test_a_client_who_was_failed_is_harder_at_their_next_intake() -> void:
	var sim := _sim()
	_job(sim, -10)
	var quest := _next_intake(sim)
	var drawn := _drawn(sim, NEXT)
	assert_lt(quest.ceiling_percent, drawn.ceiling_percent, "they will pay less")
	assert_lte(quest.client_patience, drawn.client_patience, "and wait no longer")
	assert_eq(sim.conversations[Simulation.intake_key(NEXT)].patience, quest.client_patience, "the conversation has their patience")
	var band := Clients.band(Repute.of(sim, sim.town[CLIENT]), sim.tuning)
	assert_true(["cool", "wary"].has(band), "they are cool or wary")
	assert_has(_greetings(band), quest.client_greeting)
	sim.see_client(NEXT)
	assert_string_contains(H.said(sim, Simulation.intake_key(NEXT)), quest.client_greeting + " " + quest.client_text, "and say so first")


## INT-8: a client who names their patience still has it moved by their view
## of the guild, from their word.
func test_a_named_patience_is_still_moved_by_the_clients_view() -> void:
	var all := ON.duplicate()
	all.merge({"interview.named_patience": true}, true)
	var sim := H.quiet_sim({"client": CLIENT, "deadline_days": 8, "patience": "urgent"}, [H.adventurer("a1", "Fighter", "D")], all)
	_job(sim, -10)
	var quest := _next_intake(sim)
	var word := int((sim.tuning.value("interview.patience_words") as Dictionary)["urgent"])
	var share := float(Repute.of(sim, sim.town[CLIENT])) / float(sim.tuning.get_int("repute.cap"))
	var moved := maxi(1, word + roundi(word * share * sim.tuning.get_float("clients.patience_percent") / 100.0))
	assert_eq(quest.client_patience, moved, "their word, moved by their view")


func test_a_client_who_was_done_well_by_is_easier_and_warmer() -> void:
	var sim := _sim()
	_job(sim, 50)
	var quest := _next_intake(sim)
	var drawn := _drawn(sim, NEXT)
	assert_gt(quest.ceiling_percent, drawn.ceiling_percent, "they will pay more")
	assert_gte(quest.client_patience, drawn.client_patience, "and wait as long")
	assert_has(_greetings("friendly"), quest.client_greeting)


func test_a_client_with_no_history_is_exactly_as_the_draw() -> void:
	var sim := _sim()
	var quest: Quest = sim.quests["q1"]
	var drawn := _drawn(sim, "q1")
	assert_false(Repute.has_history(sim.town[CLIENT]))
	assert_eq([quest.client_patience, quest.ceiling_percent, quest.belief_rumour, quest.belief_difficulty, quest.belief_party],
		[drawn.client_patience, drawn.ceiling_percent, drawn.belief_rumour, drawn.belief_difficulty, drawn.belief_party])
	assert_eq(quest.client_greeting, "", "and says nothing of a last time")
	sim.see_client("q1")
	assert_string_contains(H.said(sim, Simulation.intake_key("q1")), "“%s”" % quest.client_text, "the intake reads as before")


func test_a_client_of_their_own_greets_in_their_own_words() -> void:
	var sim := _sim()
	var client: Townsperson = sim.town[CLIENT]
	var record := client.sheet.duplicate(true)
	record["client"]["greetings"] = {"wary": ["You again."]}
	client.sheet = record
	assert_eq(Clients.greeting(sim.data, client, "wary", "x"), "You again.", "their own lines win")
	assert_has(_greetings("warm"), Clients.greeting(sim.data, client, "warm", "x"), "and the generic ones fill the rest")


func test_the_bands_follow_the_view() -> void:
	var tuning := H.brief_tuning()
	assert_eq(Clients.band(tuning.get_int("clients.warm_from"), tuning), "warm")
	assert_eq(Clients.band(tuning.get_int("clients.friendly_from"), tuning), "friendly")
	assert_eq(Clients.band(tuning.get_int("clients.cool_from"), tuning), "cool")
	assert_eq(Clients.band(tuning.get_int("clients.cool_from") - 1, tuning), "wary")


func test_a_party_marked_dead_is_a_wipe_out_to_its_client() -> void:
	var sim := _sim()
	var party_id := H.post_and_dispatch(sim, ["a1"], -70)
	assert_eq(sim.find_party(party_id).tier["id"], "wipe_out")
	H.end_days_until(sim, 12)
	assert_true(sim.mark_missing(party_id)["ok"])
	assert_true(sim.mark_dead(party_id)["ok"])
	var marked: Dictionary = sim.events.of_type("marked_dead")[0]
	assert_eq(str(marked["people"][CLIENT]), Clients.PART)
	assert_eq(Repute.amount_for("marked_dead", {}, Clients.PART), -5)
	assert_lt(Repute.of(sim, sim.town[CLIENT]), 0)


func test_with_clients_off_nobody_hears_and_the_intake_is_the_draw() -> void:
	var sim := _sim({"clients.enabled": false})
	var back := _job(sim, -10)
	assert_false((back["people"] as Dictionary).has(CLIENT), "the client has no part")
	assert_false(Repute.has_history(sim.town[CLIENT]))
	var quest := _next_intake(sim)
	var drawn := _drawn(sim, NEXT)
	assert_eq([quest.client_patience, quest.ceiling_percent, quest.client_greeting], [drawn.client_patience, drawn.ceiling_percent, ""])
	assert_false(bool(H.brief_tuning().value("clients.enabled")), "off in the fixture, so the rest of the suite plays as before")


func test_the_view_is_worked_out_again_after_a_load() -> void:
	var sim := _sim()
	_job(sim, -10)
	var view := Repute.of(sim, sim.town[CLIENT])
	var loaded := Simulation.from_save(sim.data, bytes_to_var(var_to_bytes(sim.snapshot())))
	assert_eq((loaded.town[CLIENT] as Townsperson).guild_memories, (sim.town[CLIENT] as Townsperson).guild_memories)
	assert_eq(Repute.of(loaded, loaded.town[CLIENT]), view)
