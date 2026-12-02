extends GutTest
## The view cache: the screen asks for view() several times between actions,
## so a simulation with cache_views on keeps the last one until the game
## changes. It is off unless the screen turns it on.

const H := preload("res://tests/helpers.gd")
const Golden := preload("res://tools/golden.gd")


func _sim() -> Simulation:
	return H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")], {})


func test_it_is_off_unless_turned_on() -> void:
	var sim := _sim()
	assert_false(sim.cache_views)
	assert_false(is_same(sim.view(), sim.view()), "each call builds the view afresh")


func test_on_it_is_the_same_view_until_the_game_changes() -> void:
	var sim := _sim()
	sim.cache_views = true
	var first := sim.view()
	assert_true(is_same(first, sim.view()), "nothing changed: the same view")
	sim.end_day()
	var next := sim.view()
	assert_false(is_same(first, next), "an action renews it")
	assert_ne(int(next["day"]), int(first["day"]))


func test_a_refusal_the_tuning_notices_and_changed_each_renew_it() -> void:
	var sim := _sim()
	sim.cache_views = true
	var before := sim.view()
	assert_false(sim.pin_quest("no_such_quest")["ok"])
	var refused := sim.view()
	assert_false(is_same(before, refused), "a refused action")
	sim.tuning = sim.tuning.with_overrides({})
	var tuned := sim.view()
	assert_false(is_same(refused, tuned), "new tuning")
	sim.take_notices()
	var noticed := sim.view()
	assert_false(is_same(tuned, noticed), "taking the notices")
	sim.changed()
	assert_false(is_same(noticed, sim.view()), "changed()")


func test_in_a_debug_build_the_kept_view_is_read_only_all_the_way_down() -> void:
	if not OS.is_debug_build():
		pass_test("only in a debug build")
		return
	var sim := _sim()
	sim.cache_views = true
	var view := sim.view()
	assert_true(view.is_read_only())
	assert_true((view["hall"] as Array).is_read_only())
	assert_true(((view["hall"] as Array)[0] as Dictionary).is_read_only())


## The random player reads view() many times between actions to choose what
## to do: a stale view would change its choices and so the campaign, and a
## kept view that something edits would fail. It must end as recorded.
func test_a_campaign_played_with_the_cache_on_ends_as_recorded() -> void:
	var recorded: Dictionary = (GameData.read_json(Golden.FIXTURE)["campaigns"] as Array)[0]
	var sim := Simulation.new(Golden.data_for(recorded), int(recorded["sim_seed"]))
	sim.cache_views = true
	Golden.RandomPlayer.new(int(recorded["player_seed"])).play_campaign(sim)
	assert_eq(Golden.changed_parts(recorded["digests"], Golden.digests(sim)), [] as Array[String])
