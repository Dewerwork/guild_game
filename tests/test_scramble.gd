extends GutTest
## The screen sees no hidden truth (architecture 2.1, rule 3). A campaign is
## replayed with every feature on and stopped at several days. At each stop,
## each field in Visibility.HIDDEN is changed to something else on everyone
## it belongs to, everything the screen can read is built again, and none of
## it may differ. Then the field is put back. The same is done to the truth
## of every condition that is not on the clerk's file. A difference names the field
## and where on the screen it showed.

const Golden := preload("res://tools/golden.gd")
const PlotHelpers := preload("res://tests/plot_helpers.gd")

## The days the replay stops at.
const STOPS: Array[int] = [6, 13, 20, 27, 41, 55]
## Leaks known and not yet fixed, or shown on purpose while a decision
## waits: "Class.field" -> why. The test fails on a leak not listed, and on a
## listed one that no longer leaks.
const KNOWN_LEAKS := {
	"Quest.true_rank": "the dispatch puzzle's default lines ask each tag at the level of the job's true rank (brief "
		+ "K-1 and 6.4; redesign 2, slips fully filled in), so a posted slip shows it; for David whether a default "
		+ "line should show the client's estimate instead",
}

## How a leak of a condition the clerk does not know of is named.
const UNKNOWN_CONDITION := "a condition the clerk does not know of"

var _rng := RandomNumberGenerator.new()


## Everything the screen can read, as text by where it comes from.
func _screen(sim: Simulation) -> Dictionary:
	var out := {"view": JSON.stringify(sim._build_view()), "files_view": JSON.stringify(sim.files_view()),
		"staff_view": JSON.stringify(sim.staff_view())}
	for adventurer: Adventurer in sim.adventurers:
		var id := adventurer.id
		out["file_view %s" % id] = JSON.stringify(sim.file_view(id))
		out["tests_for %s" % id] = JSON.stringify(sim.tests_for(id))
		out["training_options %s" % id] = JSON.stringify(sim.training_options(id))
		out["training_rooms %s" % id] = JSON.stringify(sim.training_rooms(id))
		out["reading_options %s" % id] = JSON.stringify(sim.reading_options(id))
	for key: Variant in sim.conversations:
		out["conversation_view %s" % key] = JSON.stringify(sim.conversation_view(str(key)))
	return out


## The objects a class's hidden fields are changed on, right now.
func _holders(sim: Simulation, cls: String) -> Array:
	match cls:
		"Adventurer":
			return sim.adventurers
		"Quest":
			return sim.quests.values().filter(func(quest: Quest) -> bool: return not quest.debriefed)
		"Party":
			return sim.parties.filter(func(party: Party) -> bool: return party.state == Party.State.AWAY)
		"Staff":
			return sim.staff.values()
		"Townsperson":
			return sim.town.values()
		"Trader":
			return sim.traders
		"Bargain":
			var bargains: Array = []
			for party: Party in sim.parties:
				if party.bargain != null:
					bargains.append(party.bargain)
			for trader: Market.Trader in sim.traders:
				if trader.bargain != null:
					bargains.append(trader.bargain)
			return bargains
		"PlotWorld":
			return [sim.plot_world] if sim.plot_world != null else []
	return []


## Something else of the same kind as was.
func _other(sim: Simulation, how: String, was: Variant) -> Variant:
	var tags := sim.data.tags
	match how:
		"percent":
			return (int(was) + _rng.randi_range(20, 80)) % 101
		"rank":
			return 1 + (int(was) - 1 + _rng.randi_range(1, sim.data.ranks.size() - 1)) % sim.data.ranks.size()
		"class":
			var names := sim.data.class_names()
			return names[(names.find(str(was)) + _rng.randi_range(1, names.size() - 1)) % names.size()]
		"amount":
			return int(was) + _rng.randi_range(1, 9)
		"flag":
			return not bool(was)
		"debts":
			var owed: Array[Dictionary] = [{"to": "someone", "amount": _rng.randi_range(1, 9), "since": 1}]
			return owed
		"word":
			return "%s_x" % was
		"ratings":
			var ratings := {}
			for tag: String in tags:
				ratings[tag] = (int((was as Dictionary).get(tag, 0)) + _rng.randi_range(1, 3)) % 4
			return ratings
		"scores":
			var scores := {}
			for key: Variant in was:
				scores[key] = 3 + (int(was[key]) - 3 + _rng.randi_range(1, 17)) % 18
			return scores
		"tags":
			var some: Array[String] = []
			for tag: String in tags:
				if (was as Array).has(tag) != (_rng.randi_range(0, 1) == 1):
					some.append(tag)
			if some.is_empty() and (was as Array).is_empty():
				some.append(tags[0])
			return some
		"table", "list":
			return PlotHelpers.scrambled(was, _rng)
	fail_test("no way to change a %s" % how)
	return was


## Where two screens differ, as the places they come from.
func _differences(before: Dictionary, after: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key: String in before:
		if str(after.get(key, "")) != str(before[key]):
			out.append(key.get_slice(" ", 0) if key.contains(" ") else _view_parts(str(before[key]), str(after.get(key, ""))))
	var unique: Array[String] = []
	for where: String in out:
		if not unique.has(where):
			unique.append(where)
	return unique


## The top-level parts of view() that differ.
func _view_parts(before: String, after: String) -> String:
	var was: Variant = JSON.parse_string(before)
	var now: Variant = JSON.parse_string(after)
	var parts: Array[String] = []
	if was is Dictionary and now is Dictionary:
		for key: Variant in was:
			if JSON.stringify(was[key]) != JSON.stringify((now as Dictionary).get(key)):
				parts.append(str(key))
	return "view: %s" % ", ".join(parts)


func test_changing_any_hidden_truth_changes_nothing_on_the_screen() -> void:
	_rng.seed = 20261202
	var campaign: Dictionary = Golden.CAMPAIGNS[0]
	var actions: Array = Golden.play(campaign).action_log.duplicate(true)
	var sim := Simulation.new(Golden.data_for(campaign), int(campaign["sim_seed"]))
	var leaks := {}
	var stops := 0
	var changed := 0
	var conditions_changed := 0
	for action: Dictionary in actions:
		sim.apply_action(action)
		if str(action["action"]) != "end_day" or not STOPS.has(sim.calendar.day):
			continue
		stops += 1
		var before := _screen(sim)
		assert_eq(_differences(before, _screen(sim)), [] as Array[String], "building the screen twice gives the same")
		for cls: String in Visibility.HIDDEN:
			var holders := _holders(sim, cls)
			for field: String in Visibility.HIDDEN[cls]:
				var kept: Array = []
				for holder: Object in holders:
					var was: Variant = holder.get(field)
					kept.append(was.duplicate(true) if was is Dictionary or was is Array else was)
					var other: Variant = _other(sim, str(Visibility.HIDDEN[cls][field]), was)
					if was is Array:
						(holder.get(field) as Array).assign(other)
					else:
						holder.set(field, other)
					changed += 1
				var where := _differences(before, _screen(sim))
				for i: int in range(holders.size()):
					if kept[i] is Array:
						((holders[i] as Object).get(field) as Array).assign(kept[i])
					else:
						(holders[i] as Object).set(field, kept[i])
				if not where.is_empty():
					var name := "%s.%s" % [cls, field]
					var seen: Array = leaks.get(name, [])
					for place: String in where:
						if not seen.has(place):
							seen.append(place)
					leaks[name] = seen
		# The truth of every condition the clerk does not know of.
		var unknown: Array = []
		for adventurer: Adventurer in sim.adventurers:
			for cond: Dictionary in adventurer.conditions:
				if sim.knowledge.knows_condition(cond):
					continue
				unknown.append([cond, cond.duplicate(true)])
				cond["name"] = "%s_x" % cond["name"]
				cond["place"] = "%s_x" % cond["place"]
				cond["severity"] = 1 + int(cond["severity"]) % 4
				cond["pain"] = (int(cond["pain"]) + 1) % 3
				cond["since_day"] = int(cond["since_day"]) - 1
				cond["bars_dispatch"] = not bool(cond["bars_dispatch"])
				cond["visible"] = not bool(cond["visible"])
		conditions_changed += unknown.size()
		var shows := _differences(before, _screen(sim))
		for pair: Array in unknown:
			(pair[0] as Dictionary).clear()
			(pair[0] as Dictionary).merge(pair[1])
		if not shows.is_empty():
			var seen: Array = leaks.get(UNKNOWN_CONDITION, [])
			for place: String in shows:
				if not seen.has(place):
					seen.append(place)
			leaks[UNKNOWN_CONDITION] = seen
		assert_eq(_differences(before, _screen(sim)), [] as Array[String], "everything was put back on day %d" % sim.calendar.day)
	assert_eq(stops, STOPS.size(), "the campaign reached every stop")
	assert_gt(changed, 1000, "hidden truths were changed")
	assert_gt(conditions_changed, 0, "and conditions the clerk does not know of")
	var found: Array[String] = []
	for name: String in leaks:
		if not KNOWN_LEAKS.has(name):
			found.append("%s shows in %s" % [name, "; ".join(PackedStringArray(leaks[name]))])
	assert_eq(found, [] as Array[String], "the screen can tell a hidden truth")
	for name: String in KNOWN_LEAKS:
		assert_true(leaks.has(name), "%s no longer leaks: take it off KNOWN_LEAKS" % name)
	assert_eq(Golden.digests(sim), Golden.digests(Golden.play(campaign)), "and the replay still ends as the play did")


func test_a_field_is_hidden_or_shown_never_both_and_each_exists() -> void:
	var sim := Simulation.new(Golden.data(), 1)
	var samples := {"Adventurer": sim.adventurers[0], "Quest": Quest.new(), "Party": Party.new(),
		"Staff": sim.staff.values()[0], "Townsperson": Townsperson.new(), "Trader": sim.traders[0], "Bargain": Bargain.new(),
		"PlotWorld": PlotWorld.new()}
	for table: Dictionary in [Visibility.HIDDEN, Visibility.SHOWN]:
		for cls: String in table:
			assert_true(samples.has(cls), "%s is a class the test knows" % cls)
			for field: String in table[cls]:
				assert_true(field in (samples[cls] as Object), "%s has a %s" % [cls, field])
	for cls: String in Visibility.SHOWN:
		for field: String in Visibility.SHOWN[cls]:
			if cls == "Quest" and field == "true_rank":
				continue  # hidden everywhere but the month's review, which no stop of the replay reads
			assert_false((Visibility.HIDDEN.get(cls, {}) as Dictionary).has(field), "%s.%s is in one list" % [cls, field])
