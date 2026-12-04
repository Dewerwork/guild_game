extends GutTest
## Stage 2's acceptance scenarios from the brief's "done when", played on the
## real cast rather than fixtures.

const H := preload("res://tests/helpers.gd")
const CAST := ["bram_oxley", "corvin_ashby", "dunmore_pike", "edda_quill", "hal_dray", "hob_garrity", "isaura_vell",
	"ivo_kesh", "linna_kesh", "maren_voss", "nessa_pryce", "tamsin_ferrow"]


## The twelve and the generic six, all in the hall from day 1, with nothing
## else at the counter and a job posted for two.
func _town(seed_value: int = 4, overrides: Dictionary = {}) -> Simulation:
	var people: Array = []
	for sheet: Dictionary in GameData.read_json("res://data/adventurers.json")["adventurers"]:
		people.append(sheet)
	for id: String in CAST:
		var sheet: Dictionary = GameData.read_json("res://data/cast/%s.json" % id)
		sheet["arrives_day"] = 0
		people.append(sheet)
	var all := H.QUIET.duplicate()
	all.merge(overrides, true)
	var sim := H.with_voice(Simulation.new(H.custom_data([H.quest("q1")], people, all), seed_value))
	H.post(sim, "q1", "D", 2)
	return sim


func test_a_bad_pressing_on_sours_corvin_on_hal_and_a_broken_promise_costs_the_clerk() -> void:
	var sim := _town()
	var corvin := sim.find_adventurer("corvin_ashby")
	var hal := sim.find_adventurer("hal_dray")
	var trust_before := int(corvin.relations["hal_dray"]["trust"])
	# Hal pressed on, and Corvin came back hurt.
	sim._write_event("pressed_on", 3, {"hal_dray": "pressed_on", "corvin_ashby": "member"}, {"went_badly": true}, ["corvin_ashby"], "q1")
	assert_lt(int(corvin.relations["hal_dray"]["trust"]), trust_before, "Corvin's trust in Hal falls")
	assert_eq(sim.shunned_by(corvin), hal, "below relations.distrust_at: he would rather not go out with Hal")
	# Asked about work, he names Hal.
	corvin.trust = 60
	sim.talk("corvin_ashby")
	sim.ask("adventurer:corvin_ashby", "work", "warm")
	assert_eq(Array(sim.known_fallings_out("corvin_ashby")), ["hal_dray"])
	sim.choose("adventurer:corvin_ashby", "goodbye")
	# Later he comes to the desk asking not to be sent out with him, and the clerk promises.
	sim.end_day()
	DeskVisits.open_request(sim, corvin, "not_with", "hal_dray")
	var request: Dictionary = sim.view()["requests"][0]
	assert_eq(request["kind"], "not_with")
	assert_eq(request["about"], "Hal Dray")
	assert_true(sim.choose(Simulation.request_key("corvin_ashby"), "promise_apart")["ok"])
	assert_eq(corvin.promises[0]["kind"], "keep_apart")
	assert_eq(corvin.promises[0]["person"], "hal_dray")
	# The dispatch form warns first; the clerk sends them out together anyway.
	var warnings := sim.promise_warnings("q1", ["corvin_ashby", "hal_dray"])
	assert_eq(warnings.size(), 1)
	assert_true(str(warnings[0]).begins_with("You promised Corvin you would keep them from Hal until day"), str(warnings))
	var clerk_trust := corvin.trust
	H.force_margin(sim, "q1", ["corvin_ashby", "hal_dray"], 20)
	var result := H.send(sim, "q1", ["corvin_ashby", "hal_dray"])
	assert_true(result["ok"], str(result.get("error", "")))
	assert_eq(corvin.promises, [], "the promise is broken")
	assert_eq(corvin.trust, clerk_trust - 12, "promise.broken_trust")
	assert_true(sim.events.events.any(func(e: Dictionary) -> bool: return e["type"] == "promise_broken"))


func test_day_one_has_the_two_grudges_and_the_kin_the_sheets_describe() -> void:
	var sim := _town()
	var grudges: Array = []
	for key: Variant in sim.relations.pairs:
		var pair: Dictionary = sim.relations.pairs[key]
		if pair["kind"] == "grudge" or pair["kind"] == "feud":
			grudges.append("%s:%s" % [pair["kind"], pair["who"]])
	grudges.sort()
	assert_eq(grudges, ["grudge:hal_dray", "grudge:isaura_vell"])
	assert_eq(sim.relations.kind_of("ivo_kesh", "linna_kesh"), "kin")
	assert_eq(sim.relations.kind_of("hob_garrity", "tamsin_ferrow"), "like_kin")
	assert_false(Relations.can_be_drawn(sim.find_adventurer("hob_garrity"), sim.find_adventurer("tamsin_ferrow"), sim.relations, sim.tuning))
	assert_true(Relations.can_be_drawn(sim.find_adventurer("corvin_ashby"), sim.find_adventurer("tamsin_ferrow"), sim.relations, sim.tuning))
	assert_true(Relations.can_be_drawn(sim.find_adventurer("edda_quill"), sim.find_adventurer("isaura_vell"), sim.relations, sim.tuning))
	assert_false(Relations.can_be_drawn(sim.find_adventurer("isaura_vell"), sim.find_adventurer("corvin_ashby"), sim.relations, sim.tuning))
