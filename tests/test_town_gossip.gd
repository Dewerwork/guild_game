extends GutTest
## Gossip in town (town-build-brief 10): townspeople are somewhere through
## the day and the evening, the people at a place fall into talk, news
## crosses the guild's door both ways, a rumour names a source tied to the
## speaker by the tie's words, something heard in town is one tell, and
## staff talk at their posts. Every belief agreeing with its event on every
## hard fact is checked over the golden campaigns, which play all of this
## (test_golden_campaigns).

const H := preload("res://tests/helpers.gd")

const ON := {"gossip.enabled": true, "town.downtime": true, "town.gossip": true, "rooms.daily_places": true,
	"requests.follow_base": 100}
## Every rumour that is weighed passes, so a test can say what passes.
const ALWAYS := {"gossip.base_percent": 100, "gossip.score.cap": 100, "gossip.score.discreet": 0}


func _sim(overrides: Dictionary = {}, people: Array = []) -> Simulation:
	var sheets := people if not people.is_empty() else [H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Wizard", "D")]
	return H.quiet_sim({}, sheets, ON.merged(overrides, true))


## A cast member's own sheet, on the roster from the first day.
func _cast(id: String) -> Dictionary:
	var sheet: Dictionary = GameData.read_json("res://data/cast/%s.json" % id)
	sheet["arrives_day"] = 0
	return sheet


func _rng(seed_value: int = 1) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## The evening on each of these days, each with a fresh day's count of tells.
func _evenings(sim: Simulation, from: int, to: int) -> void:
	for day: int in range(from, to + 1):
		sim.calendar.day = day
		sim.telling = {}
		Downtime.evening(sim)


func _gossip_rows(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: Dictionary in sim.beliefs.rows:
		if row["how"] == "gossip" and row["knower"] != EventLog.CLERK and row["from"] != EventLog.CLERK:
			out.append(row)
	return out


# --- Where townspeople are (10.1) -----------------------------------------------------------


func test_townspeople_are_at_work_by_day_and_at_home_or_out_of_an_evening() -> void:
	var sim := _sim()
	var open := TownTalk.open_of_an_evening(sim.data)
	assert_false(open.has("guild_hall"), "nobody but the guild spends an evening there")
	for place: Dictionary in sim.data.places:
		if str(place["kind"]) == TownTalk.WILD:
			assert_false(open.has(str(place["id"])), "nor in the wild")
	TownTalk.by_day(sim)
	for person: Townsperson in sim.town.values():
		if person.reach == "town":
			assert_eq(person.where, person.works_at if not person.works_at.is_empty() else person.lives_at,
				"%s is at work by day" % person.id)
	var went_out := 0
	for day: int in range(1, 6):
		TownTalk.of_an_evening(sim, _rng(day))
		for person: Townsperson in sim.town.values():
			if person.reach == "country":
				assert_eq(person.where, "", "a country client is never anywhere in town")
			elif person.where != person.lives_at:
				went_out += 1
				assert_true(open.has(person.where), "%s is out at %s, which is open of an evening" % [person.id, person.where])
	assert_gt(went_out, 0, "some went out")


func test_twos_and_threes_leave_nobody_alone_who_has_company() -> void:
	for count: int in range(0, 11):
		var people := range(count)
		var sizes: Array = TownTalk.twos_and_threes(people).map(func(group: Array) -> int: return group.size())
		var total := 0
		for size: int in sizes:
			assert_true(size == 2 or size == 3, "%d people: groups %s" % [count, sizes])
			total += size
		assert_eq(total, count if count >= 2 else 0, "%d people: everyone has a group" % count)


func test_with_town_gossip_off_townspeople_stay_put_and_tell_nobody() -> void:
	var sim := _sim(ALWAYS.merged({"town.gossip": false}))
	var where := {}
	for person: Townsperson in sim.town.values():
		where[person.id] = person.where
	sim._write_event("hurt", 3, {"a1": "hurt"}, {"condition": "Hurt"})
	_evenings(sim, 2, 8)
	for person: Townsperson in sim.town.values():
		assert_eq(person.where, where[person.id], "%s has not moved" % person.id)
	assert_eq(_gossip_rows(sim), [] as Array[Dictionary], "and nobody told anyone in town")


# --- News crosses the door (10.2, 10.3) --------------------------------------------------------


## The client hears how the job went at the debrief; within a few days
## someone in town who was not the client has it, from a chain of tellers in
## the town. News of strangers is heard at half strength (closeness), so
## it is the bad news that travels: a bad failure.
func test_a_jobs_outcome_reaches_a_townsperson_who_was_not_the_client_through_the_town() -> void:
	var sim := _sim(ALWAYS)
	var client: Townsperson = null
	for person: Townsperson in TownTalk.townsfolk(sim):
		if person.roles.has("client") and not person.works_at.is_empty():
			client = person
			break
	assert_not_null(client, "a client in town who works somewhere")
	var event_id := sim._write_event("quest_returned", 3, {"a1": "member", client.id: "client"},
		{"tier": "bad_failure", "tier_name": "Bad failure"}, [], "q1")
	assert_false(client.memories.is_empty(), "the client remembers it")
	_evenings(sim, 2, 9)
	var through_town := ""
	for person: Townsperson in sim.town.values():
		if person == client or not sim.beliefs.knows(person.id, event_id):
			continue
		var chain := sim.beliefs.chain(person.id, event_id)
		if not chain.is_empty() and chain.all(func(id: String) -> bool: return sim.town.has(id)):
			through_town = person.id
			break
	assert_ne(through_town, "", "news of the job went from the client through the town")


func test_news_crosses_the_door_both_ways_of_an_evening() -> void:
	var people := ["hal_dray", "ivo_kesh"].map(_cast)
	var sim := _sim(ALWAYS.merged({"town.evening_out_percent": 200, "town.townsfolk_out_percent": 100}), people)
	var hal_news := sim._write_event("hurt", 3, {"hal_dray": "hurt"}, {"condition": "Hurt"})
	var mags: Townsperson = sim.town["mags_dray"]
	var town_news := sim._write_event("town_brawl", 2, {"mags_dray": "started", "rosie_dray": "hit"},
		{"where": "lower_quay"}, [], "", false)
	assert_false(mags.memories.is_empty())
	_evenings(sim, 2, 30)
	var into_town := 0
	for person: Townsperson in sim.town.values():
		if sim.beliefs.knows(person.id, hal_news):
			into_town += 1
	assert_gt(into_town, 0, "an adventurer's news reached the town")
	assert_true(sim.beliefs.knows("hal_dray", town_news) or sim.beliefs.knows("ivo_kesh", town_news),
		"and the town's reached an adventurer")


## A townsperson has feelings only for those they are tied to or have met:
## telling a stranger moves nothing between them, and makes no record. News
## of a stranger is heard at half strength, so it must be big to be passed
## on: a bad hurt.
func test_a_townsperson_tells_a_stranger_by_a_strangers_bond_and_keeps_no_feelings_for_them() -> void:
	var sim := _sim(ALWAYS)
	var a1 := sim.find_adventurer("a1")
	var stranger: Townsperson = TownTalk.townsfolk(sim)[0]
	assert_false(stranger.relations.has("a1"))
	var bond := Gossip.bond(sim, stranger, a1)
	var expected := roundi(Chemistry.starting_feeling(stranger, a1, sim.tuning) * sim.tuning.get_float("relations.liking_per_chemistry"))
	assert_eq(bond, float(expected), "a stranger's bond, as feelings would start")
	var event_id := sim._write_event("hurt", 3, {"a2": "hurt"}, {"condition": "Badly hurt"})
	sim.beliefs.tell("a2", stranger.id, sim.events.find(event_id), 1, {}, {})
	Gossip.form_heard(sim, stranger, sim.events.find(event_id))
	Gossip.meet(sim, stranger, a1, _rng(), Gossip.new_day({}))
	assert_true(sim.beliefs.knows("a1", event_id), "told")
	assert_false(stranger.relations.has("a1"), "no record is made for a stranger")


func test_news_of_someone_is_close_to_home_for_those_tied_to_them() -> void:
	var people := ["hal_dray"].map(_cast)
	people.append(H.adventurer("a1", "Fighter", "D"))
	var sim := _sim({}, people)
	var mags: Townsperson = sim.town["mags_dray"]
	var rosie: Townsperson = sim.town["rosie_dray"]
	var stranger: Townsperson = null
	for person: Townsperson in TownTalk.townsfolk(sim):
		if Gossip.tie_kind(sim, person.id, "hal_dray").is_empty() and Gossip.tie_kind(sim, person.id, "mags_dray").is_empty():
			stranger = person
			break
	var subjects: Array[String] = ["hal_dray"]
	assert_true(Gossip._close_to_home(sim, stranger, mags, subjects), "news of her son is close to home for his mother")
	assert_true(Gossip._knows(sim, "rosie_dray", "hal_dray"), "his sister knows him")
	assert_true(Gossip._knows(sim, "hal_dray", "mags_dray"), "and he knows his mother")
	assert_true(Gossip._close_to_home(sim, rosie, mags, subjects), "both know him")
	assert_false(Gossip._close_to_home(sim, stranger, sim.find_adventurer("a1"), subjects),
		"to someone who knows neither, it is only news")


# --- "My mother says" (10.4) ---------------------------------------------------------------------


func test_a_rumour_told_to_the_clerk_names_a_townsperson_source_by_the_tie() -> void:
	var people := ["hal_dray", "ivo_kesh"].map(_cast)
	var sim := _sim({}, people)
	var event := sim.events.find(sim._write_event("hurt", 3, {"ivo_kesh": "hurt"}, {"condition": "Hurt"}))
	sim.beliefs.tell("mags_dray", "hal_dray", event, 1, {}, {})
	Gossip.form_heard(sim, sim.find_adventurer("hal_dray"), event)
	sim.talk("hal_dray")
	sim.ask("adventurer:hal_dray", "talk", "warm")
	var lines: Array = (sim.conversations["adventurer:hal_dray"] as Conversation).transcript
	var said: Dictionary = lines[lines.size() - 1]
	assert_eq(str(said.get("line_id", "")), "generic.rumour.hurt.heard_tied")
	assert_string_starts_with(str(said["text"]), "My mother says")
	var held := sim.beliefs.about(int(event["id"])).filter(func(row: Dictionary) -> bool: return row["knower"] == EventLog.CLERK)
	assert_eq(str(held[0]["from"]), "hal_dray", "the clerk has it from Hal")


func test_a_townsperson_source_with_no_tie_to_the_speaker_is_named() -> void:
	var people := ["hal_dray", "ivo_kesh"].map(_cast)
	var sim := _sim({}, people)
	var event := sim.events.find(sim._write_event("hurt", 3, {"ivo_kesh": "hurt"}, {"condition": "Hurt"}))
	var hal := sim.find_adventurer("hal_dray")
	var said := RumourWords.say(sim, hal, Gossip.as_told(event, {}), -20, "gil_kesh", false, _rng())
	assert_ne(str(said["line_id"]), "generic.rumour.hurt.heard_tied")
	assert_string_contains(str(said["text"]), "Gil", "Gil Kesh is Ivo's father, nothing to Hal")
	var ivo := sim.find_adventurer("ivo_kesh")
	assert_eq(RumourWords.source_name(sim, "gil_kesh", ivo), "my father", "but to Ivo he is his father")


# --- Something heard in town (10.5) --------------------------------------------------------------


func test_something_heard_in_town_is_one_tell_from_a_townsperson_there() -> void:
	var sim := _sim({"town.evening_out_percent": 200, "town.outcome_percent": 1000, "town.taste_lean": 1000,
		"town.townsfolk_out_percent": -100})
	var a1 := sim.find_adventurer("a1")
	a1.downtime_tastes = {"likes": ["drinking"], "avoids": []}
	a1.coin = 40
	sim.find_adventurer("a2").in_bed = true
	var news := sim.events.find(sim._write_event("hurt", 3, {"a2": "hurt"}, {"condition": "Badly hurt"}))
	for person: Townsperson in TownTalk.townsfolk(sim):
		sim.beliefs.tell("a2", person.id, news, 1, {}, {})
		Gossip.form_heard(sim, person, news)
	_evenings(sim, 2, 2)
	var heard := sim.events.of_type("heard_in_town")
	assert_eq(heard.size(), 1, "one evening's drinking, one thing heard")
	var teller := ""
	for id: Variant in heard[0]["people"]:
		if heard[0]["people"][id] == "told":
			teller = str(id)
	assert_eq(str(heard[0]["people"]["a1"]), "listened")
	assert_eq((sim.town[teller] as Townsperson).where, str(heard[0]["facts"]["where"]), "from someone there")
	assert_eq(str(sim.beliefs.latest("a1", int(news["id"]))["from"]), teller, "who told them the news")


# --- The day's share (10.2, 10.6) ----------------------------------------------------------------


## Played day by day, with the hall, the posts and the evening: nobody passes
## on more than gossip.tells_per_day in a day, wherever they were.
func test_nobody_tells_more_than_the_days_share_across_the_hall_the_posts_and_the_evening() -> void:
	var people := ["hal_dray", "ivo_kesh", "linna_kesh", "edda_quill"].map(_cast)
	var sim := _sim(ALWAYS.merged({"gossip.staff": true, "town.evening_out_percent": 200,
		"town.townsfolk_out_percent": 100}), people)
	for id: String in ["hal_dray", "ivo_kesh", "linna_kesh", "edda_quill"]:
		for i: int in 3:
			sim._write_event("hurt", 3, {id: "hurt"}, {"condition": "Hurt"})
	sim.find_adventurer("edda_quill").in_bed = true
	H.end_days(sim, 12)
	var told := {}
	var places := {}
	for row: Dictionary in _gossip_rows(sim):
		var key := "%s on day %d" % [row["from"], row["day"]]
		told[key] = int(told.get(key, 0)) + 1
		var teller := People.find(sim, str(row["from"]))
		places["staff" if teller is Staff else ("town" if teller is Townsperson else "guild")] = true
		for id: String in [str(row["from"]), str(row["knower"])]:
			var person: Townsperson = sim.town.get(id)
			assert_false(person != null and person.reach == "country", "a country client never tells or hears: %s" % id)
	var most := 0
	for key: String in told:
		most = maxi(most, int(told[key]))
		assert_true(int(told[key]) <= sim.tuning.get_int("gossip.tells_per_day"), "%s told %d" % [key, told[key]])
	assert_eq(most, sim.tuning.get_int("gossip.tells_per_day"), "and some told their full share")
	assert_true(places.has("town") and places.has("guild"), "tellers in the guild and the town: %s" % [places.keys()])


## On the night a week ends, when the weekly drift runs, each group in town
## falls into talk only town.week_end_talk_percent in 100 times
## (TownTalk._quiet): at 0 a client's news goes nowhere in town that night,
## and on any other night it goes as far as at 100.
func test_on_the_night_a_week_ends_the_town_talks_less() -> void:
	var told := {}
	for day: int in [6, 7]:
		for percent: int in [0, 100]:
			var sim := _sim(ALWAYS.merged({"town.week_end_talk_percent": percent}))
			sim.calendar.day = day
			sim.telling = {}
			var client := _client_with_workmates(sim)
			assert_not_null(client, "a client in town who works beside others")
			var event_id := sim._write_event("quest_returned", 3, {"a1": "member", client.id: "client"},
				{"tier": "bad_failure", "tier_name": "Bad failure"}, [], "q1")
			Downtime.evening(sim)
			var heard := 0
			for row: Dictionary in sim.beliefs.about(event_id):
				if row["how"] == "gossip" and sim.town.has(str(row["knower"])):
					heard += 1
			told["day %d at %d" % [day, percent]] = heard
	assert_false(_sim().calendar.is_week_end(), "day 1 is no week's end")
	assert_gt(int(told["day 6 at 100"]), 0, "the client tells someone on an ordinary night: %s" % told)
	assert_eq(told["day 6 at 0"], told["day 6 at 100"], "and the setting changes nothing that night")
	assert_gt(int(told["day 7 at 100"]), 0, "at 100 the week's end is as any night: %s" % told)
	assert_eq(told["day 7 at 0"], 0, "at 0 nobody in town talks on the night the week ends")


## A client in town who works where others work by day, or null.
func _client_with_workmates(sim: Simulation) -> Townsperson:
	var at := TownTalk.by_day(sim)
	for person: Townsperson in TownTalk.townsfolk(sim):
		if person.roles.has("client") and (at.get(person.works_at, []) as Array).size() > 1:
			return person
	return null


# --- Staff at their posts (10.6) -----------------------------------------------------------------


## What the evening reads of the day's telling, how many each has told and
## which pairs have shared news, is saved with the town's talk, so a game
## loaded during the day talks on as it would have (TownTalk.saved; the
## round trip over whole campaigns is test_save_load's). Without the town's
## talk a save is as it was.
func test_the_days_telling_is_saved_with_the_towns_talk_and_only_with_it() -> void:
	for town_gossip: bool in [true, false]:
		var sim := _sim({"town.gossip": town_gossip})
		sim.telling = Gossip.new_day({})
		(sim.telling["tells"] as Dictionary)["a1"] = sim.tuning.get_int("gossip.tells_per_day")
		(sim.telling["shared"] as Dictionary)[Chemistry.pair_key("a1", "a2")] = true
		var saved := sim.snapshot()
		assert_eq(saved.has("telling"), town_gossip)
		var loaded := Simulation.from_save(sim.data, bytes_to_var(var_to_bytes(saved)))
		if not town_gossip:
			assert_true(loaded.telling.is_empty(), "made afresh when next read")
			continue
		assert_eq(Gossip.tells_left(loaded, loaded.find_adventurer("a1"), TownTalk.telling(loaded)), 0, "a1 has told all they will")
		assert_eq(Gossip.tells_left(loaded, loaded.find_adventurer("a2"), TownTalk.telling(loaded)),
			sim.tuning.get_int("gossip.tells_per_day"))
		assert_true((loaded.telling["shared"] as Dictionary).has(Chemistry.pair_key("a1", "a2")))
		assert_eq(var_to_bytes(loaded.snapshot()), var_to_bytes(saved), "saved again, the same")
		saved["telling"]["day"] = sim.calendar.day - 1
		assert_true(Simulation.from_save(sim.data, saved).telling.is_empty(), "another day's telling is not today's")


func _infirmarian(sim: Simulation) -> Staff:
	return sim.staff.get(str(sim._keeper_of("infirmary").get("id", "")))


func test_news_passes_from_a_patient_to_the_infirmarian_and_on_to_the_next() -> void:
	var sim := _sim(ALWAYS.merged({"gossip.staff": true}),
		[H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Wizard", "D"), H.adventurer("a3", "Rogue", "D")])
	var keeper := _infirmarian(sim)
	assert_not_null(keeper, "someone keeps the Infirmary")
	var news := sim._write_event("hurt", 3, {"a3": "hurt"}, {"condition": "Badly hurt"}, ["a1"])
	var a1 := sim.find_adventurer("a1")
	var a2 := sim.find_adventurer("a2")
	a1.in_bed = true
	sim.telling = {}
	TownTalk.at_posts(sim)
	assert_eq(str(sim.beliefs.latest(keeper.id, news)["from"]), "a1", "the patient told the Infirmarian")
	assert_false(keeper.memories.is_empty(), "who remembers it")
	a1.in_bed = false
	a2.in_bed = true
	sim.calendar.day += 1
	sim.telling = {}
	TownTalk.at_posts(sim)
	assert_eq(str(sim.beliefs.latest("a2", news)["from"]), keeper.id, "and she told the next patient")
	assert_false(sim.beliefs.knows("a3", news), "nobody tells someone what they were in")


func test_a_member_of_staff_who_has_left_meets_nobody() -> void:
	var sim := _sim(ALWAYS.merged({"gossip.staff": true}))
	var keeper := _infirmarian(sim)
	keeper.gone = true
	var news := sim._write_event("hurt", 3, {"a2": "hurt"}, {"condition": "Hurt"}, ["a1"])
	sim.find_adventurer("a1").in_bed = true
	TownTalk.at_posts(sim)
	assert_false(sim.beliefs.knows(keeper.id, news))


func test_with_gossip_staff_off_staff_remember_nothing_and_hear_nothing() -> void:
	var sim := _sim(ALWAYS)
	var keeper := _infirmarian(sim)
	sim._write_event("hurt", 3, {"a2": "hurt"}, {"condition": "Hurt"}, ["a1", keeper.id])
	sim.find_adventurer("a1").in_bed = true
	H.end_days(sim, 5)
	for member: Staff in sim.staff.values():
		assert_eq(member.memories, [] as Array[Dictionary], "%s formed no memory" % member.id)
	for row: Dictionary in sim.beliefs.rows:
		assert_false(sim.staff.has(str(row["knower"])) or sim.staff.has(str(row["from"])), "no member of staff told or was told")
