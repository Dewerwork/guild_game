extends GutTest
## The day in three segments, stage K7 (docs/design/dispatch-puzzle-build-brief.md,
## 12; redesign 12): only a dispatch (and, once they are built, reading an
## item and a quest of the desk's own) spends a segment; everything else is
## free, at any hour; a day can end with segments left, and End Day plays the
## rest out as before; the view names the segment the day is in; the screen
## and the random player ask by action; and with the switch off every stamp
## costs its slot as before.

const H := preload("res://tests/helpers.gd")
const ON := {"calendar.segments": true, "calendar.slots_per_day": 3}
## Four slips on the first morning and nobody else at the counter.
const FOUR_SLIPS := {"intake.min_slips_per_day": 4, "intake.max_slips_per_day": 4,
	"trade.visit_chance_percent": 0, "work_requests.chance_percent": 0}


## Four quests on the desk and four people to send, one to a quest.
func _sim(overrides: Dictionary = ON) -> Simulation:
	var all := FOUR_SLIPS.duplicate()
	all.merge(overrides, true)
	var quests := []
	var people := []
	for i: int in range(1, 5):
		quests.append(H.quest("q%d" % i, {"distance_days": 2}))
		people.append(H.adventurer("a%d" % i, "Fighter", "D"))
	return Simulation.new(H.custom_data(quests, people, all), 1)


func _send(sim: Simulation, n: int) -> Dictionary:
	var quest_id := "q%d" % n
	if (sim.quests[quest_id] as Quest).status != Quest.Status.POSTED:
		H.post(sim, quest_id, "D")
	return H.send(sim, quest_id, ["a%d" % n])


# --- What spends one ------------------------------------------------------------------


func test_off_every_stamp_costs_its_slot() -> void:
	var tuning := H.brief_tuning()
	assert_false(Segments.on(tuning))
	for action: String in (tuning.value("slot_costs") as Dictionary):
		assert_eq(Segments.cost(action, tuning), tuning.get_int("slot_costs." + action), action)
	assert_false(_sim({}).view().has("segments"), "the view has no segments with the switch off")


func test_on_only_a_dispatch_a_reading_and_a_quest_of_the_desks_own_spend_one() -> void:
	var tuning := H.brief_tuning(ON)
	assert_true(Segments.on(tuning))
	for action: String in (tuning.value("slot_costs") as Dictionary):
		assert_eq(Segments.cost(action, tuning), 1 if Segments.SPENDING.has(action) else 0, action)
	assert_eq(Segments.cost("read_item", tuning), 1)
	assert_eq(Segments.cost("custom_quest", tuning), 1)
	assert_eq(Segments.SPENDING, ["dispatch", "read_item", "custom_quest"] as Array[String])


func test_posting_and_the_rest_are_free_and_a_dispatch_spends_a_segment() -> void:
	var sim := _sim()
	assert_eq(sim.calendar.slots_left, 3, "three segments a day")
	assert_true(H.post(sim, "q1", "D")["ok"])
	assert_eq(sim.calendar.slots_left, 3, "posting is free")
	assert_true(_send(sim, 1)["ok"])
	assert_eq(sim.calendar.slots_left, 2, "the dispatch spent one")
	for n: int in range(2, 5):
		assert_true(H.post(sim, "q%d" % n, "D")["ok"], "q%d is posted, free" % n)
	assert_eq(sim.calendar.slots_left, 2)


func test_with_no_segment_left_a_dispatch_is_refused_and_free_work_goes_on() -> void:
	var sim := _sim()
	for n: int in range(1, 4):
		assert_true(_send(sim, n)["ok"], "dispatch %d" % n)
	assert_eq(sim.calendar.slots_left, 0)
	assert_true(H.post(sim, "q4", "D")["ok"], "a post with nothing left: free")
	var refused := H.send(sim, "q4", ["a4"])
	assert_false(refused["ok"], "a fourth dispatch")
	assert_eq(str(refused["error"]), str(Segments.words_of(sim.data)["none_left"]), "in the segments' words")
	assert_eq((sim.quests["q4"] as Quest).status, Quest.Status.POSTED, "the slip waits for tomorrow")
	sim.end_day()
	assert_eq(sim.calendar.slots_left, 3, "the morning brings three more")
	assert_true(H.send(sim, "q4", ["a4"])["ok"])


func test_off_the_ninth_stamp_is_refused_as_before() -> void:
	var sim := _sim({})
	assert_eq(sim.calendar.slots_left, 8)
	assert_true(H.post(sim, "q1", "D")["ok"])
	assert_eq(sim.calendar.slots_left, 7, "posting costs a slot")
	sim.calendar.slots_left = 0
	assert_eq(str(H.post(sim, "q2", "D")["error"]), Simulation.NO_SLOTS)


# --- The day ends -----------------------------------------------------------------------


## The same desk work played with the switch on and off: the post, the send
## and three nights. Returns what each party and quest came to.
func _played(overrides: Dictionary) -> Dictionary:
	var sim := _sim(overrides)
	_send(sim, 1)
	_send(sim, 2)
	var left := sim.calendar.slots_left
	H.end_days(sim, 3)
	var out := {"day": sim.calendar.day, "left_at_bell": left, "parties": [], "quests": {}}
	for party: Party in sim.parties:
		(out["parties"] as Array).append([party.id, party.state, party.quest_id])
	for quest_id: String in sim.quests:
		out["quests"][quest_id] = (sim.quests[quest_id] as Quest).status
	return out


func test_a_day_can_end_with_segments_left_and_end_day_plays_the_rest_out_as_before() -> void:
	var on := _played(ON)
	var off := _played({})
	assert_eq(int(on["left_at_bell"]), 1, "the day ended with a segment left")
	assert_eq(int(on["day"]), 4)
	assert_eq(on["parties"], off["parties"], "the parties went and came as with candles")
	assert_eq(on["quests"], off["quests"])


# --- What the view and the screen are told ----------------------------------------------


func test_the_view_names_the_segment_the_day_is_in() -> void:
	var sim := _sim()
	var words := Segments.words_of(sim.data)
	var names: Array = words["names"]
	assert_eq(names.size(), 3)
	var segments: Dictionary = sim.view()["segments"]
	assert_eq(segments["names"], names)
	assert_eq(str(segments["now"]), str(names[0]))
	assert_eq(int(segments["index"]), 0)
	assert_eq(segments["spends"], Segments.SPENDING)
	assert_false(str(segments["tooltip"]).is_empty())
	assert_eq(str(segments["none_left"]), str(words["none_left"]))
	for n: int in range(1, 4):
		_send(sim, n)
		segments = sim.view()["segments"]
		assert_eq(int(segments["index"]), n)
		assert_eq(str(segments["now"]), str(names[n]) if n < names.size() else str(words["spent"]))
	H.post(sim, "q4", "D")
	assert_eq(str(sim.view()["segments"]["now"]), str(words["spent"]), "a free stamp moves no segment on")


func test_left_for_asks_by_action() -> void:
	var off := {"slots_left": 2}
	assert_eq(Segments.left_for(off, "dispatch"), 2)
	assert_eq(Segments.left_for(off, "post_quest"), 2)
	assert_eq(Segments.left_for(off, ""), 2)
	var on := {"slots_left": 0, "segments": {}}
	assert_eq(Segments.left_for(on, "dispatch"), 0)
	assert_eq(Segments.left_for(on, "post_quest"), Segments.FREE)
	assert_eq(Segments.left_for(on, ""), Segments.FREE, "a box with no action is free")


func test_the_view_stays_sound_on_a_save_from_a_longer_day() -> void:
	var sim := _sim()
	sim.calendar.slots_left = 6  # a save made with eight candles, opened with three segments
	var segments: Dictionary = sim.view()["segments"]
	assert_eq(int(segments["index"]), 0)
	assert_eq(str(segments["now"]), str((segments["names"] as Array)[0]))


# --- The words ----------------------------------------------------------------------------


func test_the_words_are_whole_and_a_segment_is_named_for_each_part_of_the_day() -> void:
	var data := H.content_data(ON)
	assert_eq(Segments.validate(data), [] as Array[String])
	assert_true(bool(Segments.words_of(data).get("draft", false)), "draft, for David to reword")
	var eight := H.content_data({"calendar.segments": true})
	var problems := "\n".join(PackedStringArray(Segments.validate(eight)))
	assert_string_contains(problems, "calendar.slots_per_day (8)")
	assert_eq(Segments.validate(H.content_data()), [] as Array[String], "eight candles are fine with the switch off")
	var missing := H.content_data(ON)
	missing.reports["segments"] = {"names": ["Morning", ""], "spent": "Done"}
	problems = "\n".join(PackedStringArray(Segments.validate(missing)))
	assert_string_contains(problems, "a segment with no name")
	assert_string_contains(problems, "missing tooltip")
	assert_string_contains(problems, "missing none_left")
