extends GutTest
## Custom missions (regional map M9; regional-map-build-brief.md section 10):
## a request of the guild's own aimed at a marker on the clerk's map (CUS-1),
## to go and look (scout, CUS-2) or deal with it (investigate and resolve).
## What is there is the true map's, hidden from the clerk (CUS-4); what comes
## back confirms or strikes the marker (CUS-5); a place helped may send
## thanks (CUS-6); it counts toward the quota whatever comes of it (CUS-7),
## its loot goes at its appraised value (CUS-3), and danger beyond the party
## goes in the inquiry record (CUS-8). A patrol walks a road the desk has
## heard of and deals with whatever troubles it (CUS-2).

const H := preload("res://tests/helpers.gd")
const ON := {"region.enabled": true, "route.enabled": true, "nav.enabled": true, "map.enabled": true,
	"notice.enabled": true, "seed.enabled": true, "mission.enabled": true, "intake.min_slips_per_day": 0,
	"intake.max_slips_per_day": 0, "seed.work_least": 0, "seed.end_percent": 0, "seed.passing_base": 0,
	"seed.passing_per_size": 0, "seed.moving_tags": [], "seed.strike_days": [30, 30], "seed.either_days": [30, 30],
	"trade.visit_chance_percent": 0, "work_requests.chance_percent": 0}
const ROOK := "forgotten_rook"
const VILLAGE := "westcombe"
const ROAD := "north_road"


func _sim(overrides: Dictionary = {}) -> Simulation:
	var all := ON.duplicate()
	all.merge(overrides, true)
	var quests := [
		H.quest("cave", {"region_place": ROOK, "true_rank": "D", "visible_tags": ["beasts"]}),
		H.quest("village", {"region_place": VILLAGE, "true_rank": "C", "visible_tags": ["undead"]}),
	]
	var data := H.custom_data(quests, [H.adventurer("a1", "Fighter", "E"), H.adventurer("a2", "Rogue", "E")], all)
	var sim := Simulation.new(data, 1)
	sim.plot_world = PlotWorld.new()
	return sim


func _cell(place: String) -> Vector2i:
	var spot: Dictionary = Region.map().places[place]
	return Vector2i(int(spot["x"]), int(spot["y"]))


## A marker on the map at a place, as a party's sighting puts one. Its id.
func _marker(sim: Simulation, place: String, about: String = "seed:99") -> int:
	MapNotes.hear_sight(sim, about, "something big laired up", true, RoadNotes.DEBRIEF, "Someone", "party:90", _cell(place),
		sim.calendar.day)
	var markers: Array = sim.map_notes[MapNotes.MARKERS]
	return int(markers[markers.size() - 1]["id"])


func _write(sim: Simulation, marker_id: int, kind: String) -> String:
	var written := sim.write_request(Missions.PREFIX + str(marker_id), kind)
	assert_true(written["ok"], "written: %s" % [written])
	return str(written.get("quest_id", ""))


func _entry(sim: Simulation, quest_id: String) -> Dictionary:
	return (sim.plot_world as PlotWorld).custom[quest_id]


## A party back from a mission at a main tier, there or not, everyone home.
func _party(sim: Simulation, quest_id: String, tier_id: String, reached: bool = true) -> Party:
	var party := Party.new()
	party.id = 7
	party.quest_id = quest_id
	party.member_ids.assign(["a1", "a2"])
	party.lead_id = "a1"
	party.depart_day = sim.calendar.day
	party.trip = {"out_days": 1.0}
	party.reached_work = reached
	for tier: Dictionary in sim.tuning.get_list("tiers"):
		if str(tier["id"]) == tier_id:
			party.tier = tier.duplicate(true)
	for member_id: String in party.member_ids:
		party.fates[member_id] = Outcome.FATE_NONE
	return party


func _settle(sim: Simulation, party: Party) -> Dictionary:
	var outcome := {"deaths": []}
	Causes.settle_request(sim, party, sim.quests[party.quest_id], outcome)
	return Causes.settle(sim, party, sim.quests[party.quest_id], outcome)


func _record(sim: Simulation, def_id: String) -> Dictionary:
	for record: Dictionary in Seeding.causes(sim):
		if str(record["def_id"]) == def_id:
			return record
	return {}


func _level(sim: Simulation, marker_id: int) -> String:
	return MapNotes.level(MapNotes.marker(sim, marker_id))


# --- The form (CUS-1) ---------------------------------------------------------------


func test_the_form_offers_the_markers_on_the_map_by_the_place_nearest() -> void:
	var sim := _sim()
	assert_true(Causes.form_view(sim).is_empty(), "nothing on the map, no case notes: no form")
	var id := _marker(sim, ROOK)
	var rows: Array = Causes.form_view(sim)["places"]
	assert_eq(rows.size(), 1)
	assert_eq(str(rows[0]["place"]), Missions.PREFIX + str(id))
	assert_eq(str(rows[0]["name"]), "something big laired up, near Forgotten Rook")
	MapNotes.mark(sim, id, "strike")
	assert_true(Causes.form_view(sim).is_empty(), "a struck marker is not offered")


func test_with_missions_off_the_markers_are_not_offered() -> void:
	var sim := _sim({"mission.enabled": false})
	_marker(sim, ROOK)
	assert_true(Causes.form_view(sim).is_empty())
	assert_false(sim.write_request(Missions.PREFIX + "1", Causes.DEAL)["ok"])


# --- What is there (CUS-4) ----------------------------------------------------------


func test_dealing_with_it_is_as_hard_as_what_is_truly_there() -> void:
	var sim := _sim()
	var record := Seeding.plant(sim, "cave")
	var quest: Quest = sim.quests[_write(sim, _marker(sim, ROOK), Causes.DEAL)]
	var trouble: Dictionary = _entry(sim, quest.id)["trouble"]
	assert_eq(str(trouble["id"]), str(record["id"]), "the cause out there, unknown to the clerk")
	assert_eq(quest.true_rank, sim.data.rank_value("D"))
	assert_eq(quest.claimed_rank, sim.data.rank_value("F"), "the slip says nothing of it")
	assert_has(quest.hidden_hazards, "beasts")
	assert_eq(quest.region_place, ROOK)
	assert_eq(quest.reward, 0, "nobody pays")
	var loaded := Simulation.from_save(sim.data, sim.snapshot())
	assert_eq((loaded.quests[quest.id] as Quest).true_rank, quest.true_rank, "the same after a load")


func test_going_to_look_keeps_clear_of_it() -> void:
	var sim := _sim()
	Seeding.plant(sim, "cave")
	var quest: Quest = sim.quests[_write(sim, _marker(sim, ROOK), Causes.LOOK)]
	assert_false((_entry(sim, quest.id)["trouble"] as Dictionary).is_empty())
	assert_eq(quest.true_rank, sim.data.rank_value("F"), "they look and come away (CUS-2)")
	assert_true(quest.hidden_hazards.is_empty())


# --- What comes back (CUS-5, CUS-6) -------------------------------------------------


func test_found_it_confirms_the_marker_and_its_client_comes_in() -> void:
	var sim := _sim()
	var record := Seeding.plant(sim, "cave")
	var id := _marker(sim, ROOK)
	assert_eq(_level(sim, id), "reported")
	var quest_id := _write(sim, id, Causes.LOOK)
	var said := _settle(sim, _party(sim, quest_id, "clean_success"))
	assert_eq(str(_entry(sim, quest_id)["band"]), "looked")
	assert_eq(_level(sim, id), "confirmed", "the mission's word confirms it (CUS-5)")
	assert_false(bool(MapNotes.marker(sim, id)["struck"]))
	assert_eq(int(record["noticed"]), sim.calendar.day, "noticed now, so its client comes")
	assert_string_contains(str(said["plot_opening"]), "Forgotten Rook")
	assert_eq((sim.quests[quest_id] as Quest).status, Quest.Status.COMPLETED)


func test_dealt_with_it_ends_the_cause_strikes_the_marker_and_the_place_may_thank_the_guild() -> void:
	var sim := _sim({"mission.pays_percent": 100})
	var record := Seeding.plant(sim, "village")
	var id := _marker(sim, VILLAGE)
	var quest_id := _write(sim, id, Causes.DEAL)
	var said := _settle(sim, _party(sim, quest_id, "clean_success"))
	assert_eq(str(_entry(sim, quest_id)["band"]), "done")
	assert_eq(str(record["stage"]), Seeding.ENDED, "dealt with: its client never comes")
	assert_eq(_level(sim, id), "confirmed")
	assert_true(bool(MapNotes.marker(sim, id)["struck"]), "and struck, done with")
	assert_string_contains(str(said["plot_opening"]), "the dead up and walking")
	var thanks_day := int(_entry(sim, quest_id)["thanks_day"])
	assert_eq(thanks_day, sim.calendar.day + sim.tuning.get_int("mission.thanks_days"), "Westcombe is a village (CUS-6)")
	var before := sim.money.desk_budget
	while sim.calendar.day < thanks_day:
		sim.end_day()
	Missions.morning(sim)
	assert_eq(str(_entry(sim, quest_id)["thanks"]), Missions.PAID)
	assert_eq(sim.money.desk_budget - before, 160, "for a C-rank trouble dealt with")
	assert_true(sim.day_log.any(func(line: String) -> bool: return line.begins_with("Westcombe sent word of thanks")))
	Missions.morning(sim)
	assert_eq(sim.money.desk_budget - before, 160, "once")


func test_some_places_send_thanks_and_nothing_more() -> void:
	var sim := _sim({"mission.pays_percent": 0})
	Seeding.plant(sim, "village")
	var quest_id := _write(sim, _marker(sim, VILLAGE), Causes.DEAL)
	_settle(sim, _party(sim, quest_id, "clean_success"))
	var before := sim.money.desk_budget
	while sim.calendar.day < int(_entry(sim, quest_id)["thanks_day"]):
		sim.end_day()
	Missions.morning(sim)
	assert_eq(str(_entry(sim, quest_id)["thanks"]), Missions.THANKED)
	assert_eq(sim.money.desk_budget, before)


func test_nobody_thanks_the_guild_for_a_cave() -> void:
	var sim := _sim()
	Seeding.plant(sim, "cave")
	var quest_id := _write(sim, _marker(sim, ROOK), Causes.DEAL)
	_settle(sim, _party(sim, quest_id, "clean_success"))
	assert_eq(int(_entry(sim, quest_id)["thanks_day"]), -1)


func test_beaten_back_it_is_confirmed_and_still_there() -> void:
	var sim := _sim()
	var record := Seeding.plant(sim, "cave")
	var id := _marker(sim, ROOK)
	var quest_id := _write(sim, id, Causes.DEAL)
	_settle(sim, _party(sim, quest_id, "retreat"))
	assert_eq(str(_entry(sim, quest_id)["band"]), "failed")
	assert_eq(_level(sim, id), "confirmed")
	assert_false(bool(MapNotes.marker(sim, id)["struck"]))
	assert_ne(str(record["stage"]), Seeding.ENDED)
	assert_eq(int(record["noticed"]), sim.calendar.day)


func test_nothing_there_strikes_the_marker() -> void:
	var sim := _sim()
	var id := _marker(sim, ROOK)
	var quest_id := _write(sim, id, Causes.DEAL)
	assert_true((_entry(sim, quest_id)["trouble"] as Dictionary).is_empty())
	var said := _settle(sim, _party(sim, quest_id, "clean_success"))
	assert_eq(str(_entry(sim, quest_id)["band"]), "nothing")
	assert_true(bool(MapNotes.marker(sim, id)["struck"]), "nothing there (CUS-5)")
	assert_eq(_level(sim, id), "reported", "and nobody confirms it")
	assert_string_contains(str(said["plot_opening"]), "Forgotten Rook")


func test_gone_before_they_got_there_strikes_it_too() -> void:
	var sim := _sim()
	var record := Seeding.plant(sim, "cave")
	var id := _marker(sim, ROOK)
	var quest_id := _write(sim, id, Causes.LOOK)
	record["stage"] = Seeding.ENDED
	record["closed_day"] = sim.calendar.day
	_settle(sim, _party(sim, quest_id, "clean_success"))
	assert_eq(str(_entry(sim, quest_id)["band"]), "gone")
	assert_true(bool(MapNotes.marker(sim, id)["struck"]))


func test_a_party_that_never_got_there_tells_nothing_of_it() -> void:
	var sim := _sim()
	Seeding.plant(sim, "cave")
	var id := _marker(sim, ROOK)
	var quest_id := _write(sim, id, Causes.DEAL)
	var said := _settle(sim, _party(sim, quest_id, "retreat", false))
	assert_eq(str(_entry(sim, quest_id)["band"]), "turned_back")
	assert_eq(_level(sim, id), "reported")
	assert_false(bool(MapNotes.marker(sim, id)["struck"]))
	assert_eq(str(said["plot_opening"]), "")


# --- The desk's side (CUS-3, CUS-7, CUS-8) ------------------------------------------


func test_it_counts_toward_the_quota_whatever_comes_of_it() -> void:
	var sim := _sim()
	Seeding.plant(sim, "cave")
	var quest_id := _write(sim, _marker(sim, ROOK), Causes.DEAL)
	var before := sim._current_week().completed
	_settle(sim, _party(sim, quest_id, "retreat", false))
	assert_eq((sim.quests[quest_id] as Quest).status, Quest.Status.FAILED)
	assert_eq(sim._current_week().completed, before + 1, "CUS-7")


func test_with_missions_off_a_failed_request_does_not_count() -> void:
	var sim := _sim({"mission.enabled": false})
	var quest := Quest.new()
	quest.id = "custom:1"
	quest.def_id = "custom:1"
	assert_false(Missions.counts_anyway(sim, quest))


func test_its_loot_goes_at_what_it_is_worth_without_haggling() -> void:
	var sim := _sim()
	var party := _party(sim, "custom:1", "clean_success")
	var ids: Array = sim.data.items.keys()
	ids.sort()
	var item_id := str(ids[0])
	party.loot.assign([item_id, item_id])
	party.loot_wear.assign(["sound", "worn"])
	party.loot_said.assign(["sound", "sound"])
	var value := Market.value_of(sim.data.item_def(item_id), sim.tuning)
	var expected := maxi(1, SimMath.round_half_up(value)) \
		+ maxi(1, SimMath.round_half_up(value * Market.wear_value("worn", sim.tuning) / 100.0))
	assert_eq(DebriefTalk.asking(party, [0, 1], sim.find_adventurer("a1"), sim.data), expected,
		"its true worth, worn as it is (CUS-3)")
	party.quest_id = "cave"
	assert_ne(DebriefTalk.asking(party, [0, 1], sim.find_adventurer("a1"), sim.data), expected, "a client's job haggles")


func test_sent_into_danger_beyond_them_it_goes_on_the_record() -> void:
	var sim := _sim()
	Seeding.plant(sim, "village")
	var quest: Quest = sim.quests[_write(sim, _marker(sim, VILLAGE), Causes.DEAL)]
	var party := _party(sim, quest.id, "clean_success")
	Missions.note_dispatch(sim, quest, party)
	var entries := sim.inquiry_record.filter(func(entry: Dictionary) -> bool: return str(entry["kind"]) == Missions.BEYOND)
	assert_eq(entries.size(), 1, "C-rank trouble, E-rank on file (CUS-8)")
	assert_eq((entries[0]["who"] as Array).size(), 2)
	var looking: Quest = sim.quests[_write(sim, _marker(sim, VILLAGE, "seed:98"), Causes.LOOK)]
	Missions.note_dispatch(sim, looking, _party(sim, looking.id, "clean_success"))
	assert_eq(sim.inquiry_record.filter(func(entry: Dictionary) -> bool: return str(entry["kind"]) == Missions.BEYOND).size(), 1,
		"a scout keeps clear")


func test_sent_and_home_the_debrief_tells_it_and_the_loot_goes_at_its_worth() -> void:
	var sim := _sim({"loot.worn_percent": 100})
	var record := Seeding.plant(sim, "cave")
	var id := _marker(sim, ROOK)
	var quest_id := _write(sim, id, Causes.DEAL)
	var sent := H.send(sim, quest_id, ["a1", "a2"])
	assert_true(sent["ok"], "sent: %s" % [sent])
	var party := sim.find_party(int(sent.get("party_id", 0)))
	var told := _home(sim, party)
	assert_string_contains(str(told["report"]["plot_opening"]), "Forgotten Rook")
	assert_eq(str(record["stage"]), Seeding.ENDED)
	assert_true(bool(MapNotes.marker(sim, id)["struck"]))
	assert_false(party.loot.is_empty(), "a clean success brings something back")
	H.ask(sim, party.id, ["talk_worth"])
	assert_not_null(party.bargain, "they named a price")
	assert_eq(party.bargain.phase, Bargain.FINAL, "and there is no haggling over it (CUS-3)")
	var picks: Array = range(party.loot.size()) if party.loot_picks.is_empty() else party.loot_picks
	assert_eq(party.loot_price, Missions.appraised(party, picks, sim.data), "worn, and priced as worn")
	assert_false(H._offered(sim, Simulation.debrief_key(party.id), "talk_price"))



# --- A patrol (CUS-2) ---------------------------------------------------------------


func _hear_road(sim: Simulation) -> void:
	RoadNotes.hear(sim, ROAD, "quiet", RoadNotes.DEBRIEF, "Someone")


## A seeded cause put on the road, halfway along it.
func _on_the_road(sim: Simulation, def_id: String) -> Dictionary:
	var record := Seeding.plant(sim, def_id)
	var cells: Array = Region.map().ways[ROAD]["cells"]
	var at: Vector2i = cells[cells.size() / 2]
	record.merge({"x": at.x, "y": at.y, "start_x": at.x, "start_y": at.y}, true)
	return record


func _raised(sim: Simulation, day: int) -> int:
	return int(Roads.raised_by(ROAD, sim.data.road_def(ROAD), {"day": day, "raised_by": sim.road_raises})["by"])


func test_a_road_heard_of_can_be_patrolled_and_nothing_else() -> void:
	var sim := _sim()
	assert_true(Causes.form_view(sim).is_empty(), "no road heard of")
	_hear_road(sim)
	var form := Causes.form_view(sim)
	var rows: Array = (form["places"] as Array).filter(func(row: Dictionary) -> bool:
		return str(row["place"]) == Missions.ROAD + ROAD)
	assert_eq(rows.size(), 1)
	assert_eq(str(rows[0]["name"]), "The north road")
	assert_has(form["kinds"].map(func(row: Dictionary) -> String: return str(row["kind"])), Missions.PATROL)
	assert_false(Missions.along(sim, ROAD).is_empty(), "somewhere along it to walk to")
	assert_false(sim.write_request(Missions.ROAD + ROAD, Causes.LOOK)["ok"], "a road is patrolled")
	var id := _marker(sim, ROOK)
	assert_false(sim.write_request(Missions.PREFIX + str(id), Missions.PATROL)["ok"], "a marker is not")
	var quest: Quest = sim.quests[_write_patrol(sim)]
	assert_eq(quest.title, "Patrol it: The north road")
	assert_eq(quest.true_rank, sim.data.rank_value("F"), "a quiet road")
	assert_eq(quest.road, ROAD)


func test_with_missions_off_no_road_is_offered() -> void:
	var sim := _sim({"mission.enabled": false})
	_hear_road(sim)
	assert_true(Causes.form_view(sim).is_empty())
	assert_false(sim.write_request(Missions.ROAD + ROAD, Missions.PATROL)["ok"])


func _write_patrol(sim: Simulation) -> String:
	var written := sim.write_request(Missions.ROAD + ROAD, Missions.PATROL)
	assert_true(written["ok"], "written: %s" % [written])
	return str(written.get("quest_id", ""))


func test_a_patrol_takes_on_whatever_is_along_the_road() -> void:
	var sim := _sim()
	_hear_road(sim)
	var record := _on_the_road(sim, "cave")
	var quest: Quest = sim.quests[_write_patrol(sim)]
	assert_eq(quest.true_rank, sim.data.rank_value("D"), "what is truly there")
	assert_has(quest.hidden_hazards, "beasts")
	assert_eq(str((_entry(sim, quest.id)["troubles"] as Array)[0]["id"]), str(record["id"]))
	var loaded := Simulation.from_save(sim.data, sim.snapshot())
	assert_eq((loaded.quests[quest.id] as Quest).true_rank, quest.true_rank, "the same after a load")


func test_a_patrol_that_wins_ends_it_and_holds_off_the_roads_danger_for_a_while() -> void:
	var sim := _sim()
	_hear_road(sim)
	var record := _on_the_road(sim, "cave")
	MapNotes.hear_sight(sim, str(record["id"]), "something big laired up", true, RoadNotes.DEBRIEF, "Someone",
		"party:90", Vector2i(int(record["x"]), int(record["y"])), sim.calendar.day)
	var marker := MapNotes.marker_about(sim, MapNotes.SIGHT + str(record["id"]))
	RoadNotes.raise(sim, ROAD, "threat", 2)
	var quest_id := _write_patrol(sim)
	var said := _settle(sim, _party(sim, quest_id, "clean_success"))
	assert_eq((sim.quests[quest_id] as Quest).status, Quest.Status.COMPLETED)
	assert_eq(str(record["stage"]), Seeding.ENDED, "put an end to")
	assert_true(bool(marker["struck"]), "and its marker struck")
	assert_eq(MapNotes.level(marker), "confirmed")
	var today := sim.calendar.day
	assert_eq(_raised(sim, today), 0, "the threat held off")
	assert_eq(_raised(sim, today + sim.tuning.get_int("mission.patrol_days") - 1), 0)
	assert_eq(_raised(sim, today + sim.tuning.get_int("mission.patrol_days")), 2, "for a while")
	assert_string_contains(str(said["plot_opening"]), "the north road")
	assert_string_contains(str(said["plot_opening"]).to_lower(), "something big laired up")


func test_a_beaten_patrol_leaves_it_there_and_noticed() -> void:
	var sim := _sim()
	_hear_road(sim)
	var record := _on_the_road(sim, "cave")
	RoadNotes.raise(sim, ROAD, "threat", 2)
	var quest_id := _write_patrol(sim)
	_settle(sim, _party(sim, quest_id, "retreat"))
	assert_ne(str(record["stage"]), Seeding.ENDED)
	assert_eq(int(record["noticed"]), sim.calendar.day)
	assert_eq(_raised(sim, sim.calendar.day), 2, "nothing held off")


func test_a_quiet_road_is_walked_and_said_to_be_quiet() -> void:
	var sim := _sim()
	_hear_road(sim)
	var quest_id := _write_patrol(sim)
	var said := str(_settle(sim, _party(sim, quest_id, "clean_success"))["plot_opening"])
	assert_true(said.contains("Quiet the whole way") or said.contains("end to end"), said)
	assert_eq(_raised(sim, sim.calendar.day), 0)
	assert_true(sim.road_raises.get(ROAD, []).is_empty(), "nothing to hold off")


## A party sent and back home tomorrow at a clean success, unhurt, debriefed.
func _home(sim: Simulation, party: Party) -> Dictionary:
	for tier: Dictionary in sim.tuning.get_list("tiers"):
		if str(tier["id"]) == "clean_success":
			party.tier = tier.duplicate(true)
	party.reached_work = true
	party.returns = true
	party.word_day = 0
	party.return_day = sim.calendar.day + 1
	for member_id: String in party.member_ids:
		party.fates[member_id] = Outcome.FATE_NONE
	H.end_days_until(sim, party.return_day)
	assert_eq(party.state, Party.State.WAITING_DEBRIEF)
	var told := sim.debrief(party.id)
	assert_true(told["ok"], "debriefed: %s" % [told])
	return told


func test_sent_on_a_patrol_and_home_the_debrief_tells_of_the_road() -> void:
	var sim := _sim()
	_hear_road(sim)
	var record := _on_the_road(sim, "cave")
	var quest_id := _write_patrol(sim)
	sim.money.desk_budget = 5000
	var sent := H.send(sim, quest_id, ["a1", "a2"])
	assert_true(sent["ok"], "sent: %s" % [sent])
	var told := _home(sim, sim.find_party(int(sent.get("party_id", 0))))
	assert_string_contains(str(told["report"]["plot_opening"]), "the north road")
	assert_eq(str(record["stage"]), Seeding.ENDED)
	assert_string_contains(str(told["report"]["plot_opening"]), "as far as %s" % Causes.place_name(sim.data,
		Missions.along(sim, ROAD)))
	assert_ne(Region.map().places[Missions.along(sim, ROAD)]["kind"], Region.EXIT, "short of the way out")
