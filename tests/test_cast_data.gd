extends GutTest
## The cast: twelve character sheets in data/cast/, each with its design
## document in docs/cast/ that must agree with it.

const H := preload("res://tests/helpers.gd")

const CAST := [
	"tamsin_ferrow", "maren_voss", "hob_garrity", "corvin_ashby", "hal_dray", "bram_oxley",
	"edda_quill", "linna_kesh", "ivo_kesh", "nessa_pryce", "dunmore_pike", "isaura_vell",
]

var data: GameData


func before_all() -> void:
	data = GameData.load_default()


func _cast() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for def: Dictionary in data.adventurers:
		if int(def["arrives_day"]) > 0:
			out.append(def)
	return out


func test_all_twelve_come_to_the_desk_and_pass_validation() -> void:
	var ids: Array[String] = []
	for def: Dictionary in _cast():
		ids.append(str(def["id"]))
	ids.sort()
	var expected: Array[String] = []
	expected.assign(CAST)
	expected.sort()
	assert_eq(ids, expected)
	assert_eq(data.validate(), [] as Array[String])


## A fact names a written townsperson by id; anyone the game does not hold
## is named in words (town-build-brief 7.5).
func test_facts_name_townspeople_by_id() -> void:
	var town := {}
	for record: Dictionary in data.townsfolk:
		town[str(record["id"])] = str(record["name"])
	var by_id := 0
	for def: Dictionary in data.adventurers:
		for fact: Dictionary in def.get("facts", []):
			for named: Variant in fact.get("people", []):
				assert_false(town.values().has(str(named)), "%s names %s by name" % [fact["id"], named])
				if town.has(str(named)):
					by_id += 1
	assert_eq(by_id, 11, "Pikes, Drays, Brother Teague, Brother Anselm, Nan Ostry, Master Ambrel and Gil Kesh")
	var sheet := data.adventurer_def("hal_dray")
	var facts: Array = sheet["facts"]
	var mags: Dictionary = facts.filter(func(fact: Dictionary) -> bool: return fact["id"] == "hal.mags")[0]
	var kept: Array = mags["people"]
	mags["people"] = ["Mags Dray"]
	assert_has(data.validate(), "Adventurer hal_dray's fact hal.mags names Mags Dray, who lives in town: name them by their id, mags_dray.")
	mags["people"] = ["mags_dry"]
	assert_has(data.validate(), "Adventurer hal_dray's fact hal.mags names mags_dry, who is no adventurer or written townsperson.")
	mags["people"] = [""]
	assert_has(data.validate(), "Adventurer hal_dray's fact hal.mags names someone with no name.")
	mags["people"] = kept
	assert_eq(data.validate(), [] as Array[String])


func test_tamsin_is_first_and_everyone_arrives_in_the_first_two_months() -> void:
	for def: Dictionary in _cast():
		var day := int(def["arrives_day"])
		assert_between(day, 1, 56, str(def["id"]))
		if def["id"] != "tamsin_ferrow":
			assert_gt(day, 1, "%s comes after Tamsin" % def["id"])
	assert_eq(int(data.adventurer_def("tamsin_ferrow")["arrives_day"]), 1)
	assert_eq(int(data.adventurer_def("linna_kesh")["arrives_day"]), int(data.adventurer_def("ivo_kesh")["arrives_day"]),
		"the Kesh siblings come in together")


func test_everyone_has_chemistry_with_everyone_else_in_the_cast() -> void:
	for def: Dictionary in _cast():
		var chemistry: Dictionary = def["chemistry"]
		for other: String in CAST:
			if other != def["id"]:
				assert_true(chemistry.has(other), "%s has chemistry with %s" % [def["id"], other])


func test_some_are_misfiled_and_some_misjudge_their_rank() -> void:
	var misfiled := 0
	var over := 0
	var under := 0
	for def: Dictionary in _cast():
		if def["class_claimed"] != def["class_best"]:
			misfiled += 1
		var gap := data.rank_value(str(def["claimed_rank"])) - data.rank_value(str(def["true_rank"]))
		if gap > 0:
			over += 1
		elif gap < 0:
			under += 1
	assert_gte(misfiled, 3, "several claim a class that does not suit them")
	assert_gte(over, 2, "some claim too much")
	assert_gte(under, 2, "some claim too little")


func test_no_dashes_in_the_sheets() -> void:
	for id: String in CAST:
		for path: String in ["res://data/cast/%s.json" % id, "res://docs/cast/%s.md" % id]:
			var text := FileAccess.get_file_as_string(path)
			assert_false(text.is_empty(), "%s exists" % path)
			assert_false(text.contains("—") or text.contains("–"), "%s has no em or en dashes" % path)


func test_each_design_sheet_agrees_with_the_game_data() -> void:
	for id: String in CAST:
		var def := data.adventurer_def(id)
		var glance := _at_a_glance("res://docs/cast/%s.md" % id)
		assert_false(glance.is_empty(), "%s.md has an At a glance table" % id)
		if glance.is_empty():
			continue
		var expected := {
			"People": str(def["people"]),
			"Age": str(int(def["age"])),
			"Class on file": str(def["class_claimed"]),
			"Best-fit class": str(def["class_best"]),
			"Claimed rank": str(def["claimed_rank"]),
			"True rank": str(def["true_rank"]),
			"Potential": str(def["potential"]),
			"Growth": str(def["growth"]).capitalize(),
			"Starting loyalty": str(int(def["loyalty"])),
			"Starting morale": str(int(def["morale"])),
		}
		for field: String in expected:
			assert_eq(glance.get(field, ""), expected[field], "%s: %s" % [id, field])
		var arrives := str(glance.get("Arrives", ""))
		assert_true(arrives.begins_with("Day %d" % int(def["arrives_day"])), "%s arrives on day %d, not \"%s\"" % [
			id, int(def["arrives_day"]), arrives])


## Field -> value from the table under "## At a glance".
func _at_a_glance(path: String) -> Dictionary:
	var out := {}
	var inside := false
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("## "):
			if inside:
				break
			inside = line.strip_edges() == "## At a glance"
			continue
		if not inside or not line.begins_with("|"):
			continue
		var cells := line.split("|")
		if cells.size() < 4:
			continue
		var field := cells[1].strip_edges()
		var value := cells[2].strip_edges()
		if field == "Field" or field.begins_with("---"):
			continue
		out[field] = value
	return out
