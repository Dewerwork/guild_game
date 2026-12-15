extends GutTest
## The dispatch puzzle's switch, stage K1 (docs/design/dispatch-puzzle-build-brief.md,
## 6.7): off, dispatch is what it was (the fit, the roll, no puzzle record),
## and the main generator moves the same either way; on, a campaign with
## every rule plays through and each party meets its slip's lines with no
## fit and no roll.

const H := preload("res://tests/helpers.gd")
const Golden := preload("res://tools/golden.gd")
const RandomPlayer := preload("res://tools/random_player.gd")
const DAYS := 28


func _sim(overrides: Dictionary) -> Simulation:
	var all := {"resolution.layers": true}
	all.merge(overrides, true)
	return H.quiet_sim({"visible_tags": ["heavy_combat"], "distance_days": 1},
		[H.adventurer("a1", "Fighter", "D"), H.adventurer("a2", "Cleric", "D")], all)


func _send(sim: Simulation) -> Party:
	H.post(sim, "q1", "D", 2)
	var sent := H.send(sim, "q1", ["a1", "a2"])
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	return sim.find_party(int(sent.get("party_id", 0)))


func test_off_a_party_goes_out_on_its_fit_and_roll_with_no_puzzle() -> void:
	var party := _send(_sim({"resolution.puzzle": false}))
	assert_true(party.fit.has("fit"))
	assert_true(party.puzzle.is_empty())
	for layer: Dictionary in party.layers:
		assert_false(layer.has("rolled"))
		assert_false((layer["fit"] as Dictionary).is_empty())


func test_on_a_party_meets_its_lines_with_no_fit_and_no_roll() -> void:
	var party := _send(_sim({"resolution.puzzle": true}))
	assert_true(party.fit.is_empty())
	assert_eq(party.roll, 0)
	assert_eq(int(party.puzzle["gauge"].get("short", -1)) >= 0, true)
	assert_eq(int(party.puzzle["rolled"][0]["level"]), 3, "a D job asks level 3")
	for layer: Dictionary in party.layers:
		assert_true(layer.has("rolled"), "%s met its lines" % layer["layer"])
		assert_true((layer["fit"] as Dictionary).is_empty())


func test_the_main_generator_moves_the_same_on_or_off() -> void:
	var off := _sim({"resolution.puzzle": false})
	var on := _sim({"resolution.puzzle": true})
	_send(off)
	_send(on)
	assert_eq(on.rng.state, off.rng.state, "the main roll is drawn either way")


func test_on_a_campaign_with_every_rule_plays_through() -> void:
	var settings := Golden.SETTINGS.duplicate()
	settings["resolution.puzzle"] = true
	var sim := Simulation.new(H.content_data(settings), 41)
	var player := RandomPlayer.new(41)
	while not sim.campaign_over and sim.calendar.day <= DAYS:
		player.play_day(sim)
	var sent := 0
	for party: Party in sim.parties:
		if party.is_search() or party.layers.is_empty():
			continue
		sent += 1
		assert_true(party.fit.is_empty(), "party %d had no fit" % party.id)
		assert_false(party.puzzle.is_empty(), "party %d kept its puzzle" % party.id)
		assert_false(party.tier.is_empty(), "party %d has a tier" % party.id)
	assert_gt(sent, 5, "parties went out")
