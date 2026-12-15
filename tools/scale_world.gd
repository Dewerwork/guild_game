extends RefCounted
## A synthetic world at version 1's planned scale (docs/design/architecture.md):
## about 100 people over a full year of 12 months. The town does not exist
## yet, so the extra people are adventurers: copies of data/adventurers.json's
## sheets (not the cast, whose stories and special cases would fire many times
## over), each with its own id, name, fact ids and temperament. It stands in
## for the load the town's people will put on the systems everyone shares (the
## hall, relationships, memory, the clock), not for real content. Used by
## tools/bench.gd, which plays the year, and the slow golden campaign at
## scale (tools/golden.gd), which plays its first two months.

const H := preload("res://tests/helpers.gd")

## How many people the world holds in all, the starting roster included.
const PEOPLE := 100
const MONTHS := 12
## The warnings that dismiss the clerk here: more than a year's reviews can
## give, so the year at scale is always a whole year. The random player's
## clerk is careless, and whether they last the year is chance: any change
## to the game moves every review after it.
const WARNINGS_TO_DISMISS := MONTHS + 1
const TEMPERAMENT: Array[String] = ["courage", "honesty", "ambition", "discipline", "empathy", "sociability"]


## The world's data: today's content with these settings over the given
## months, and copies of the generic sheets until there are PEOPLE adventurers.
static func data(settings: Dictionary, months: int = MONTHS) -> GameData:
	var all := settings.duplicate()
	all["calendar.months_in_campaign"] = months
	all["career.warnings_to_dismiss"] = WARNINGS_TO_DISMISS
	var out := H.content_data(all)
	var templates: Array = (GameData.read_json("res://data/adventurers.json") as Dictionary).get("adventurers", [])
	var picker := RandomNumberGenerator.new()
	picker.seed = "scale_world".hash()
	var copy := 0
	while out.adventurers.size() < PEOPLE:
		var template: Dictionary = templates[copy % templates.size()]
		copy += 1
		out.adventurers.append(GameData._complete_sheet(_copy_of(template, copy, picker), out.classes))
	return out


## One copy of a sheet: a new id, name and fact ids, and its own temperament.
static func _copy_of(template: Dictionary, number: int, picker: RandomNumberGenerator) -> Dictionary:
	var sheet := template.duplicate(true)
	sheet["id"] = "%s_x%d" % [template["id"], number]
	sheet["name"] = "%s %d" % [template["name"], number]
	for fact: Dictionary in sheet.get("facts", []):
		fact["id"] = "%s_x%d" % [fact["id"], number]
	var scores := {}
	for score_name: String in TEMPERAMENT:
		scores[score_name] = picker.randi_range(20, 80)
	sheet["temperament"] = scores
	return sheet
