extends GutTest
## The blank records in docs/content/ match what the game checks: each
## template's JSON parses, has every field its kind needs and no field the
## kind does not know, so the pages cannot drift from the validators.

const DIR := "res://docs/content"
## Template -> [the fields it must have, the others it may have]. An empty
## second list means any others are allowed (the large sheets).
var _kinds := {
	"quest": [Quest.FIELDS, Quest.OTHER_FIELDS],
	"place": [Places.FIELDS, Places.OPTIONAL],
	"townsperson": [Townsfolk.FIELDS, Townsfolk.OPTIONAL],
	"event": [["id", "parts"] as Array[String], EventLog.RECORD_KEYS],
	"staff": [Staff.FIELDS, [] as Array[String]],
	"reply": [OnMind.FIELDS, OnMind.OPTIONAL],
	"lead": [Leads.FIELDS, Leads.OPTIONAL],
	"stance": [Stances.STANCE_FIELDS, Stances.STANCE_OPTIONAL],
	"voice": [Stances.VOICE_FIELDS, Stances.VOICE_OPTIONAL],
	"fact": [Stances.FACT_FIELDS, Stances.FACT_OPTIONAL],
	"misremembering": [Misremember.FIELDS, Misremember.OPTIONAL],
	"glimpse": [Glimpses.FIELDS, Glimpses.OPTIONAL],
	"turn": [Turns.FIELDS, Turns.OPTIONAL],
	"question": [Questions.FIELDS, Questions.OPTIONAL],
	"mind": [Minds.SCENE_FIELDS, Minds.SCENE_OPTIONAL],
	"creature": [Books.CREATURE_NEEDED, Books.CREATURE_FIELDS],
	"peril": [Books.PERIL_NEEDED, Books.PERIL_FIELDS],
	"adventurer": [["id", "name", "class_claimed", "class_best", "true_rank", "claimed_rank", "skills", "greetings",
		"goodbyes", "facts", "people", "age", "potential", "growth", "loyalty", "morale", "about", "temperament", "voice",
		"sign_up", "reactions", "chemistry"] as Array[String], [] as Array[String]],
}


func _template(kind: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(DIR.path_join("%s.md" % kind))
	var start := text.find("```json")
	var end := text.find("```", start + 7)
	assert_true(start >= 0 and end > start, "%s.md has a json block" % kind)
	var parsed: Variant = JSON.parse_string(text.substr(start + 7, end - start - 7))
	assert_true(parsed is Dictionary, "%s.md's blank record is valid JSON" % kind)
	return parsed if parsed is Dictionary else {}


func test_each_blank_record_has_its_kinds_fields() -> void:
	for kind: String in _kinds:
		var blank := _template(kind)
		var needed: Array = _kinds[kind][0]
		var others: Array = _kinds[kind][1]
		for field: Variant in needed:
			assert_true(blank.has(field), "%s.md has %s" % [kind, field])
		if not others.is_empty():
			for field: Variant in blank:
				assert_true(needed.has(field) or others.has(field), "%s.md's %s is a field the game knows" % [kind, field])


func test_each_plot_page_blank_has_its_shapes_fields() -> void:
	for kind: String in ["villain", "plot", "beat", "ripple", "finale"]:
		var blank := _template(kind)
		var fields: Dictionary = PlotContent.SHAPES[kind]
		for field: String in fields:
			assert_true(blank.has(field), "%s.md has %s" % [kind, field])
		for field: Variant in blank:
			assert_true(fields.has(field) or PlotContent.FILE_EXTRAS.has(field), "%s.md's %s is a field the game knows" % [
				kind, field])


func test_the_plot_pages_blanks_pass_the_shape_checks() -> void:
	var data := preload("res://tests/helpers.gd").content_data()
	for kind: String in ["villain", "plot", "beat", "ripple", "finale"]:
		var blank := _template(kind)
		var fields: Dictionary = PlotContent.SHAPES[kind]
		for field: String in fields:
			if str(blank.get(field)).is_empty() and fields[field] in ["id", "name"]:
				blank[field] = "a_blank" if fields[field] == "id" else "A Blank"
		if kind == "ripple":
			blank["surfaces"]["gossip"] = {"faint": "Faint.", "clear": "Clear.", "plain": "Plain."}
		var problems: Array[String] = []
		PlotChecks._shape(kind, blank, kind, data, problems, PlotContent.FILE_EXTRAS)
		assert_eq(problems, [] as Array[String], "%s.md's blank, with its ids, names and words" % kind)


## Every JSON block of a page that parses as an object.
func _blocks(kind: String) -> Array[Dictionary]:
	var text := FileAccess.get_file_as_string(DIR.path_join("%s.md" % kind))
	var out: Array[Dictionary] = []
	var start := text.find("```json")
	while start >= 0:
		var end := text.find("```", start + 7)
		var parsed: Variant = JSON.parse_string(text.substr(start + 7, end - start - 7))
		if parsed is Dictionary:
			out.append(parsed)
		start = text.find("```json", end + 3)
	return out


func test_the_slip_cause_and_band_blanks_have_their_shapes_fields() -> void:
	var found := {}
	for block: Dictionary in _blocks("beat"):
		var shape := "slip" if block.has("client") else "cause" if block.has("closes_on") else "band" if block.has("aftermath") else ""
		if shape.is_empty():
			continue
		found[shape] = true
		assert_eq(block.keys(), PlotContent.SHAPES[shape].keys(), "beat.md's %s blank has the %s fields in order" % [shape, shape])
	assert_eq(found.keys().size(), 3, "beat.md has a slip, a cause and a band")
	var slip: Dictionary = _blocks("beat").filter(func(block: Dictionary) -> bool: return block.has("client"))[0]
	for field: String in ["debrief", "interview"]:
		assert_eq(slip[field].keys(), PlotContent.SHAPES[field].keys(), "the slip's %s" % field)
	assert_eq(slip["debrief"]["endings"].keys(), PlotContent.SHAPES["endings"].keys(), "the slip's endings")


func test_the_how_to_is_there_and_the_threat_page_is_retired() -> void:
	assert_string_contains(FileAccess.get_file_as_string(DIR.path_join("README.md")), "One record per file, named by its id")
	assert_false(FileAccess.file_exists(DIR.path_join("threat.md")), "threats are plots now (NAM-3)")
	assert_false(_template("quest").has("threat"), "quests no longer carry a threat")
	assert_true(FileAccess.file_exists(DIR.path_join("writing-a-plot.md")), "the plot how-to")


func test_a_blank_quest_and_place_filled_in_pass_the_checks() -> void:
	var quest := _template("quest")
	quest.merge({"title": "A test", "client": {"name": "A client", "about": "from the mill"}, "client_text": "Help."}, true)
	var place := _template("place")
	place.merge({"id": "docks", "name": "The docks", "about": "By the river."}, true)
	var town := {"id": "town", "name": "Town", "kind": "town", "in": "", "home": true, "meets": 3, "about": "The town."}
	var data := preload("res://tests/helpers.gd").custom_data([quest], [], {}, {"places": [town, place]})
	assert_eq(Quest.validate(data), [] as Array[String])
	assert_eq(Places.validate(data), [] as Array[String])


func test_a_blank_household_filled_in_passes_the_checks() -> void:
	var household := _template("household")
	assert_eq(household.keys(), ["id", "anchor_age", "members"], "household.md's blank is a household")
	var member: Dictionary = household["members"][0]
	member.merge({"as": "spouse", "work": ["keeps house"]}, true)
	var data := preload("res://tests/helpers.gd").content_data()
	data.town_households = data.town_households.duplicate(true)
	var households: Array = data.town_households["households"]
	household["id"] = households[0]["id"]
	households[0] = household
	assert_eq(TownMaker.validate(data), [] as Array[String])
