class_name GameData
extends RefCounted
## All content and numbers, loaded from the JSON files in data/.

const DATA_DIR := "res://data"
## One character sheet per file: the cast who come to the desk to sign up.
const CAST_DIR := "res://data/cast"
## One record per file: the guild's staff, such as Sister Thole.
const STAFF_DIR := "res://data/staff"
## One quest per file, named by its id. Read in file-name order, which is the
## order the quest pool is drawn from, so ids sort as the quests should.
const QUESTS_DIR := "res://data/quests"
## One place per file: the town, its districts and buildings (see Places).
const PLACES_DIR := "res://data/places"
## One townsperson per file (see Townsfolk).
const TOWNSFOLK_DIR := "res://data/townsfolk"
## One road per file: the ways out of town a quest's party takes (see Roads).
const ROADS_DIR := "res://data/roads"
const REMEDIES_DIR := "res://data/remedies"
const REPLIES_DIR := "res://data/replies"
const LEADS_DIR := "res://data/leads"
const STANCES_DIR := "res://data/stances"
const VOICES_DIR := "res://data/voices"
const FACTS_DIR := "res://data/facts"
const MISREMEMBERING_DIR := "res://data/misremembering"
const GLIMPSES_DIR := "res://data/glimpses"
const TURNS_DIR := "res://data/turns"
const QUESTIONS_DIR := "res://data/questions"
## One creature per file: what it looks like and what it asks of a party
## (dispatch puzzle K5; FactsToTags).
const BESTIARY_DIR := "res://data/bestiary"
const PERILS_DIR := "res://data/perils"
## Each book's sign words, beside its records (Books).
const SIGNS_FILE := "signs.json"
## The tutorial week (Onboarding): its start record, curated quests, lessons,
## fallbacks and quarrel, each in its own file or folder.
const ONBOARDING_DIR := "res://data/onboarding"
## Report templates, one file per kind of report, each keyed by who writes it.
const REPORTS_DIR := "res://data/reports"
## Each conversation graph the game runs, by name, and the file it lives in.
const DIALOG_FILES := {
	"quest_intake": "res://data/dialog/quest_intake.json",
	"adventurer_talk": "res://data/dialog/adventurer_talk.json",
	"sign_up": "res://data/dialog/sign_up.json",
	"work_request": "res://data/dialog/work_request.json",
	"story": "res://data/dialog/story.json",
	"debrief": "res://data/dialog/debrief.json",
	"trade_talk": "res://data/dialog/trade_talk.json",
	"farewell": "res://data/dialog/farewell.json",
	"staff_talk": "res://data/dialog/staff_talk.json",
	"kin": "res://data/dialog/kin.json",
}
## The growth speeds a sheet may give.
const GROWTH_SPEEDS: Array[String] = ["slow", "steady", "fast"]
## The temperament traits every cast sheet scores from 0 to 100.
const TEMPERAMENT: Array[String] = ["courage", "honesty", "ambition", "discipline", "empathy", "sociability"]
## The lines every applicant needs for the sign-up desk.
const SIGN_UP_LINES: Array[String] = ["pitch", "experience", "motivation", "limits"]
## The kinds of backstory fact a sheet may hold.
const FACT_KINDS: Array[String] = ["origin", "family", "trade", "formative", "loss", "debt", "habit", "secret"]
## How private a fact is: told to anyone who asks, told only with enough
## trust, or never told (until lies and holding back arrive).
const PRIVACY: Array[String] = ["open", "guarded", "secret"]


## Rank letters from weakest to strongest. A rank's number is its position + 1.
var ranks: Array[String] = []
## Demand tag ids, such as "heavy_combat".
var tags: Array[String] = []
## Tag id -> label shown on screen, such as "Heavy combat".
var tag_labels: Dictionary = {}
## Tag id -> the line a debriefing party uses when that tag was a hidden hazard.
var hazard_lines: Dictionary = {}
## Tag id -> Array of rumours a client may pass on about it, when the quest has none of its own.
var rumour_lines: Dictionary = {}
## Tag id -> where loot from that kind of job comes from, in a debriefing
## party's words: "The grave goods came out of the barrow."
var loot_from: Dictionary = {}
## Tag id -> the attribute a party brings to it in the work (quest resolution
## ATR-4), or "casting": each member's casting attribute. "" for none.
var tag_attributes: Dictionary = {}
## Class name -> its casting attribute, for the classes that cast.
var casting_attributes: Dictionary = {}
## Class name -> Array[String] of the tags it covers.
var classes: Dictionary = {}
## Class name -> the skills it grants, [{"skill", "level"}], from classes.json
## (dispatch puzzle K0; see Skills).
var class_grants: Dictionary = {}
## Skill id -> its record in skills.json: {"id", "name", "tag", "aspects"}
## (dispatch puzzle K0; see Skills), and the ids in the file's order.
var skills: Dictionary = {}
var skill_order: Array[String] = []
## Aspect id -> its record in aspects.json: {"id", "name", "opposite"}.
var aspects: Dictionary = {}
## Field skill id -> what it does on a quest, from field_skills.json (see
## FieldSkills).
var field_skills: Dictionary = {}
## What can follow a party home, from return_trouble.json (quest resolution
## Q5: see ReturnTrouble): {"quest_tags", "road", "carrying", "threats"}.
var return_trouble: Dictionary = {}
## What the desk hears said of a road, from road_notes.json (quest
## resolution Q7: see RoadNotes).
var road_notes: Dictionary = {}
## The reagents for reading an item at the desk, from reagents.json
## (dispatch puzzle K3; see Reading): {"reagents", "starting", "stock",
## "category", "road"}.
var reagents_doc: Dictionary = {}
## The words of a three-part debrief, from reports/debrief_layers.json
## (quest resolution Q9: see DebriefLayers).
var debrief_layers: Dictionary = {}
var quests: Array[Dictionary] = []
## Every adventurer's sheet: the starting roster from adventurers.json, then
## the cast from data/cast/. Each has class_claimed, class_best, skills and
## arrives_day filled in, even if its file gave only a class.
var adventurers: Array[Dictionary] = []
## What an injured adventurer may say when you talk: {"hurt": [...], "badly_hurt": [...]}.
var injury_lines: Dictionary = {}
## What anyone says when their sheet has no voice line of its own, such as
## {"keeping": [...], "keeping_low": [...]}.
var default_voice: Dictionary = {}
## Event -> {"loyalty", "morale", "once"}: how anyone whose sheet says nothing
## takes what happens to them. See Reactions.
var default_reactions: Dictionary = {}
## Talent id -> {"label", "text", "effects"}, from talents.json. See Talents.
var talents: Dictionary = {}
var tuning: Tuning = Tuning.new()
## Graph name -> DialogScript, one for each entry in DIALOG_FILES.
var dialogs: Dictionary = {}
## Item id -> its definition from items.json: gear to lend, consumables to hand
## out, and loot parties bring back.
var items: Dictionary = {}
## Item category id -> label, such as "hides" -> "Hides and horn".
var item_categories: Dictionary = {}
## Tag id -> Array of loot item ids a party may bring back from a quest with that tag.
var loot_tables: Dictionary = {}
## Item ids the guild's armoury holds on day 1.
var starting_armoury: Array[String] = []
## Healing items the armoury holds on day 1 as well, with medicine on (Q6).
var starting_armoury_medicine: Array[String] = []
## How people feel about what happens to them: "base", each part's feeling by
## event type, and "tastes"' "events", from the event types (data/events/);
## the rest from data/memory/appraisal.json. See Memory.
var appraisal: Dictionary = {}
## The hall chat's topics and approaches, from data/talk/.
var talk_topics: Dictionary = {}
var talk_approaches: Dictionary = {}
## The lines anyone may say, and the words for the clerk's answers, from data/lines/generic.json. See LineBank.
var lines_generic: Dictionary = {}
## What events do to how people feel about each other, from the event types (data/events/). See Relations.
var relations_rules: Array = []
## What passes between people at a table, from data/relations/interactions.json. See HallLife.
var interactions: Dictionary = {}
## What two people say when overheard, from data/lines/exchanges.json. See ExchangeBank.
var lines_exchanges: Dictionary = {}
## What the clerk can promise, from data/talk/promises.json. See Promises.
var talk_promises: Dictionary = {}
## How the town is filled out around its written people, from
## data/town/households.json, and the names the people made take, from
## data/town/names.json. See TownMaker.
var town_households: Dictionary = {}
var town_names: Dictionary = {}
## What adventurers do with free time, from data/town/activities.json. See
## Activities and Downtime.
var town_activities: Dictionary = {}
## The appraisal stones, from data/stones.json: {"appraisal_stones": [{"id", "name",
## "at_sign_up", "cost", "rank_needed", "reads", "text"}]}; and how a skill is
## proven, from data/trials.json: {"bout": {"tag"}, "rooms": {tag: room}}
## (dispatch puzzle K6; SheetKnowledge).
var appraisal_stones: Dictionary = {}
var trials: Dictionary = {}
## The alchemy bench (dispatch puzzle K10; Alchemy): its processes, from
## data/processes.json ({"categories", "processes": [{"id", "name", "tool",
## "form", "form_name", "takes", "dry", "same_aspect"}]}), and its recipes,
## from data/recipes.json ({"recipes": [{"id", "makes", "aspect", "needs"}]}).
var processes: Dictionary = {}
var recipes: Dictionary = {}
## What the clerk can make up about someone, from data/talk/inventions.json,
## in the file's order. See Inventions.
var inventions: Array[Dictionary] = []
## The file as written, for Inventions.validate.
var _inventions_doc: Variant = null
## The tradespeople who visit the desk, as written in traders.json.
var traders: Array[Dictionary] = []
## Condition id -> its definition from conditions.json. See Conditions.
var conditions: Dictionary = {}
## Condition ids in the order the file lists them.
var condition_order: Array[String] = []
## Treatment id -> its definition from treatments.json.
var treatments: Dictionary = {}
## Every member of staff's record, from data/staff/, in file-name order.
var staff_defs: Array[Dictionary] = []
## Report kind -> {staff id -> templates}, from data/reports/<kind>.json.
var reports: Dictionary = {}
## Every rank exam, F to S, from exams.json. See Exams.
var exams: Array[Dictionary] = []
## The other desks in the front office, from desks.json: their clerks, and
## the names their nominees are drawn from.
var desks: Dictionary = {}
## The furnishings the clerk can buy for their room (L7; OWN-8), by id, from
## furnishings.json: {"id", "name", "price", "size", "sold_by", "description"}.
var furnishings: Dictionary = {}
var furnishing_order: Array[String] = []
## The fixtures a room can be fitted with (RM-7), by id, from fixtures.json:
## {id, name, room, cost, does, effect, phase}.
var fixtures: Dictionary = {}
## Fixture ids in file order.
var fixture_order: Array[String] = []
## The attribute test formats (R4), by id, from tests.json; see AttributeTests.
var tests: Dictionary = {}
## Test format ids in file order.
var test_order: Array[String] = []
## The rest of tests.json: catch_by_skill and weakness_tags.
var tests_meta: Dictionary = {}
## Party drills (R6), by id, from drills.json; the twists by id; and the
## rest of it: headings, words, report, supper_lines. See Drills.
var drills: Dictionary = {}
var drill_order: Array[String] = []
var drill_twists: Dictionary = {}
var drills_meta: Dictionary = {}
## The names a chartered party can take, from charter_names.json (R6-2).
var charter_names: Array[String] = []
## Every place, from data/places/, in file-name order. See Places.
var places: Array[Dictionary] = []
## Every townsperson, from data/townsfolk/, in file-name order. See Townsfolk.
var townsfolk: Array[Dictionary] = []
## Every road, from data/roads/, in file-name order. See Roads.
var roads: Array[Dictionary] = []
## Every monster remedy, from data/remedies/, in file-name order (Q6b). Each
## is an item as well (Remedies.item_of). See Remedies.
var remedies: Array[Dictionary] = []
## The clerk's replies to what is on someone's mind, by kind of event, from
## data/replies/ in file-name order (OnMind, dialog D2).
var replies: Array[Dictionary] = []
## How the clerk words a lead, by kind of thing learned, from data/leads/ in
## file-name order (Leads, dialog D3).
var leads: Array[Dictionary] = []
## How people take what happens (data/stances/), the voice types shared
## lines are written in (data/voices/), and the plain fact said first, by
## event type (data/facts/), in file-name order (Stances, dialog D4).
var stances: Array[Dictionary] = []
var voices: Array[Dictionary] = []
var facts: Array[Dictionary] = []
## The ways people misremember, by temperament (data/misremembering/, in
## file-name order; Misremember).
var misremembering: Array[Dictionary] = []
## What the clerk glimpses of two people at a table, by interaction
## (data/glimpses/; Glimpses, dialog D5).
var glimpses: Array[Dictionary] = []
## The cast's turning points, one a file (data/turns/<who>.<name>.json; Turns,
## dialog D6).
var turns: Array[Dictionary] = []
## The questions people ask the clerk, one a file (data/questions/; Questions,
## dialog D7).
var questions: Array[Dictionary] = []
## "Something on their mind" (dispatch puzzle K9; Minds): {"kinds": [the
## kinds of data/minds/kinds.json], "scenes": {kind id: [its scenes, from
## data/minds/<kind id>.json]}}.
var minds: Dictionary = {}
## The bestiary, one creature a file (data/bestiary/<id>.json), in file-name
## order, and the book of perils, one peril a file (data/perils/<id>.json),
## in the shapes Books gives (dispatch puzzle K5a).
var bestiary: Array[Dictionary] = []
var perils: Array[Dictionary] = []
## Each book's signs: book ("bestiary", "perils") -> sign id -> its words,
## from the signs.json beside its records.
var book_signs: Dictionary = {"bestiary": {}, "perils": {}}
## The villain (data/villains/, one file) and the plots (data/plots/<id>/),
## as PlotContent.read gives them: each plot its plot.json record with its
## facts, beats, ripples and finale under it. Read-only. Checked by
## PlotChecks (plot build brief, P1).
var villains: Array[Dictionary] = []
var plots: Array[Dictionary] = []
## What reading them found (a file that is not JSON, a newer format, a file
## not named by its id), reported by validate().
var plot_problems: Array[String] = []
## The tutorial week's content, from data/onboarding/ (see Onboarding.read):
## {"start", "quests": {id: record}, "quest_order", "lessons", "fallbacks",
## "quarrel", "targets", "staff": [records], "files"}. Its quests never join
## the quest pool, and its staff are on the staff only while it runs.
var onboarding: Dictionary = {}
## For each one-record-per-file folder read from disk ("quests", "cast",
## "staff", "places", "townsfolk", "roads", "remedies", "replies", "leads"): [file name, the id inside] for each file,
## so validate() can check every file is named by its id.
var record_files: Dictionary = {}

var _quests_by_id: Dictionary = {}
## Indexes for adventurer_def, staff_def and trader_def (see _def_in).
var _adventurers_by_id: Dictionary = {}
var _staff_by_id: Dictionary = {}
var _traders_by_id: Dictionary = {}
var _places_by_id: Dictionary = {}
var _roads_by_id: Dictionary = {}
var _townsfolk_by_id: Dictionary = {}
var _bestiary_by_id: Dictionary = {}
var _perils_by_id: Dictionary = {}


static func load_default() -> GameData:
	return load_files(
		DATA_DIR.path_join("classes.json"),
		QUESTS_DIR,
		DATA_DIR.path_join("adventurers.json"),
		DATA_DIR.path_join("tuning.json"))


## Loads every file. quests_dir holds one quest per .json file and cast_dir
## one character sheet per .json file, each read in name order; a cast_dir of
## "" loads no cast.
static func load_files(classes_path: String, quests_dir: String, adventurers_path: String, tuning_path: String,
		cast_dir: String = CAST_DIR) -> GameData:
	var classes_doc: Variant = read_json(classes_path)
	var adventurers_doc: Variant = read_json(adventurers_path)
	var adventurer_list := _list_in(adventurers_doc, "adventurers", adventurers_path).duplicate()
	var cast_files: Array = []
	adventurer_list.append_array(read_cast(cast_dir, cast_files))
	var quest_files: Array = []
	var data := from_parts(
		classes_doc if classes_doc is Dictionary else {},
		read_records(quests_dir, quest_files),
		adventurer_list,
		Tuning.from_file(tuning_path))
	data.record_files["quests"] = quest_files
	data.record_files["cast"] = cast_files
	if adventurers_doc is Dictionary:
		var doc := adventurers_doc as Dictionary
		data.injury_lines = doc.get("injury_lines", {})
		data.default_voice = doc.get("default_voice", {})
		data.default_reactions = doc.get("default_reactions", {})
	data.talents = read_talents(classes_path.get_base_dir().path_join("talents.json"))
	return data


## The talents in a talents.json file, or {} if there is none.
static func read_talents(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var doc: Variant = read_json(path)
	if doc is Dictionary and (doc as Dictionary).get("talents") is Dictionary:
		return doc["talents"]
	push_error("%s should hold an object with a \"talents\" object." % path)
	return {}


## Every character sheet in a folder, in file-name order. Each file's name and
## the id inside it are added to files, as [name, id].
static func read_cast(cast_dir: String, files: Array = []) -> Array:
	var out: Array = []
	if cast_dir.is_empty():
		return out
	var names := Array(DirAccess.get_files_at(cast_dir))
	names.sort()
	for file_name: String in names:
		if not file_name.ends_with(".json"):
			continue
		var sheet: Variant = read_json(cast_dir.path_join(file_name))
		if sheet is Dictionary:
			out.append(sheet)
			files.append([file_name.get_basename(), str((sheet as Dictionary).get("id", ""))])
		else:
			push_error("%s should hold one character sheet, as an object." % cast_dir.path_join(file_name))
	return out


## Builds data from already-parsed parts. Tests use this to supply their own quests.
## Without dialogs, the game's own graphs are loaded. Without extras, the
## game's own items, traders, and request lines are loaded; extras may hold
## "items", "traders" and "requests" documents to use instead.
static func from_parts(classes_doc: Dictionary, quest_list: Array, adventurer_list: Array, tuning_value: Tuning,
		dialog_graphs: Dictionary = {}, extras: Dictionary = {}) -> GameData:
	var data := GameData.new()
	data.ranks.assign(classes_doc.get("ranks", []))
	var tag_doc: Dictionary = classes_doc.get("tags", {})
	for tag: String in tag_doc:
		data.tags.append(tag)
		var info: Dictionary = tag_doc[tag]
		data.tag_labels[tag] = str(info.get("label", tag))
		data.hazard_lines[tag] = str(info.get("hazard_line", ""))
		data.loot_from[tag] = str(info.get("loot_from", ""))
		data.tag_attributes[tag] = str(info.get("attribute", ""))
		var rumours: Variant = info.get("rumours", [])
		data.rumour_lines[tag] = rumours if rumours is Array else []
	var casting: Variant = classes_doc.get("casting", {})
	data.casting_attributes = (casting as Dictionary).duplicate() if casting is Dictionary else {}
	var class_doc: Dictionary = classes_doc.get("classes", {})
	for cls: String in class_doc:
		var covered: Array[String] = []
		covered.assign(class_doc[cls])
		data.classes[cls] = covered
	var grants_doc: Variant = classes_doc.get("grants", {})
	data.class_grants = (grants_doc as Dictionary).duplicate(true) if grants_doc is Dictionary else {}
	data._load_skills(extras.get("skills", read_json(DATA_DIR.path_join("skills.json"))),
		extras.get("aspects", read_json(DATA_DIR.path_join("aspects.json"))))
	for quest: Variant in quest_list:
		data.quests.append(quest)
		data._quests_by_id[str(quest["id"])] = quest
	for adventurer: Variant in adventurer_list:
		data.adventurers.append(_complete_sheet(adventurer, data.classes))
	data.tuning = tuning_value
	data.dialogs = dialog_graphs if not dialog_graphs.is_empty() else load_dialogs()
	data._load_items(extras.get("items", read_json(DATA_DIR.path_join("items.json"))))
	var appraisal_doc: Variant = extras.get("appraisal", read_json(DATA_DIR.path_join("memory/appraisal.json")))
	data.appraisal = (appraisal_doc as Dictionary).duplicate() if appraisal_doc is Dictionary else {}
	data.appraisal["base"] = EventLog.appraisals()
	var tastes: Dictionary = (data.appraisal.get("tastes", {}) as Dictionary).duplicate() if data.appraisal.get("tastes") is Dictionary else {}
	tastes["events"] = EventLog.tastes()
	data.appraisal["tastes"] = tastes
	data.relations_rules = EventLog.relation_rules()
	for pair: Array in [["talk_topics", "talk/topics.json"], ["talk_approaches", "talk/approaches.json"],
			["lines_generic", "lines/generic.json"], ["lines_exchanges", "lines/exchanges.json"],
			["talk_promises", "talk/promises.json"], ["town_households", "town/households.json"],
			["town_names", "town/names.json"], ["town_activities", "town/activities.json"],
			["appraisal_stones", "stones.json"], ["trials", "trials.json"], ["processes", "processes.json"],
			["recipes", "recipes.json"]]:
		var doc: Variant = extras.get(pair[0], read_json(DATA_DIR.path_join(pair[1])))
		data.set(pair[0], doc if doc is Dictionary else {})
	data._inventions_doc = extras.get("inventions", read_json(DATA_DIR.path_join("talk/inventions.json")))
	if data._inventions_doc is Dictionary and (data._inventions_doc as Dictionary).get("inventions") is Array:
		for def: Variant in data._inventions_doc["inventions"]:
			if def is Dictionary:
				data.inventions.append(def)
	var interactions_doc: Variant = extras.get("interactions", read_json(DATA_DIR.path_join("relations/interactions.json")))
	if interactions_doc is Dictionary and (interactions_doc as Dictionary).get("interactions") is Dictionary:
		data.interactions = interactions_doc["interactions"]
	var traders_doc: Variant = extras.get("traders", read_json(DATA_DIR.path_join("traders.json")))
	if traders_doc is Dictionary and (traders_doc as Dictionary).get("traders") is Array:
		for trader: Variant in traders_doc["traders"]:
			data.traders.append(trader)
	data._load_conditions(extras.get("conditions", read_json(DATA_DIR.path_join("conditions.json"))))
	var skills_doc: Variant = extras.get("field_skills", read_json(DATA_DIR.path_join("field_skills.json")))
	if skills_doc is Dictionary and (skills_doc as Dictionary).get("skills") is Dictionary:
		data.field_skills = skills_doc["skills"]
	var trouble_doc: Variant = extras.get("return_trouble", read_json(DATA_DIR.path_join("return_trouble.json")))
	data.return_trouble = trouble_doc if trouble_doc is Dictionary else {}
	var notes_doc: Variant = extras.get("road_notes", read_json(DATA_DIR.path_join("road_notes.json")))
	data.road_notes = notes_doc if notes_doc is Dictionary else {}
	var layers_doc: Variant = extras.get("debrief_layers", read_json(DATA_DIR.path_join("reports/debrief_layers.json")))
	data.debrief_layers = layers_doc if layers_doc is Dictionary else {}
	var treatments_doc: Variant = extras.get("treatments", read_json(DATA_DIR.path_join("treatments.json")))
	if treatments_doc is Dictionary and (treatments_doc as Dictionary).get("treatments") is Dictionary:
		data.treatments = treatments_doc["treatments"]
	for folder: Array in [["staff", STAFF_DIR, data.staff_defs], ["places", PLACES_DIR, data.places],
			["townsfolk", TOWNSFOLK_DIR, data.townsfolk], ["roads", ROADS_DIR, data.roads],
			["remedies", REMEDIES_DIR, data.remedies], ["replies", REPLIES_DIR, data.replies],
			["leads", LEADS_DIR, data.leads], ["stances", STANCES_DIR, data.stances],
			["voices", VOICES_DIR, data.voices], ["facts", FACTS_DIR, data.facts],
			["misremembering", MISREMEMBERING_DIR, data.misremembering],
			["glimpses", GLIMPSES_DIR, data.glimpses], ["turns", TURNS_DIR, data.turns],
			["questions", QUESTIONS_DIR, data.questions], ["bestiary", BESTIARY_DIR, data.bestiary],
			["perils", PERILS_DIR, data.perils]]:
		var files: Array = []
		var records: Variant = extras[folder[0]] if extras.has(folder[0]) else read_records(folder[1], files)
		for record: Variant in records:
			(folder[2] as Array).append(record)
		if not extras.has(folder[0]):
			data.record_files[folder[0]] = files
	for book: Array in [["bestiary", BESTIARY_DIR], ["perils", PERILS_DIR]]:
		var signs_doc: Variant = extras.get(book[0] + "_signs", read_json(str(book[1]).path_join(SIGNS_FILE)))
		data.book_signs[book[0]] = (signs_doc as Dictionary).duplicate() if signs_doc is Dictionary else {}
	data.minds = extras["minds"] if extras.has("minds") else Minds.read()
	for remedy: Dictionary in data.remedies:
		# A remedy is an item too, unless items.json already has the id (Remedies.validate says so).
		if not data.items.has(str(remedy.get("id", ""))):
			data.items[str(remedy.get("id", ""))] = Remedies.item_of(remedy)
	var reagents_doc: Variant = extras.get("reagents", read_json(DATA_DIR.path_join("reagents.json")))
	data.reagents_doc = reagents_doc if reagents_doc is Dictionary else {}
	for reagent: Variant in Reading.reagents(data):
		# A reagent with a price, or one the bench makes (K10), is an item too,
		# unless items.json has the id (Reading.validate says so).
		if reagent is Dictionary and (int(reagent.get("price", 0)) > 0 or Alchemy.makes(data, str(reagent.get("id", "")))) \
				and not data.items.has(str(reagent.get("id", ""))):
			data.items[str(reagent["id"])] = Reading.item_of(reagent, data.reagents_doc)
	var plot_doc: Dictionary = {"villains": PlotContent.freeze(extras.get("villains", [])),
		"plots": PlotContent.freeze(extras.get("plots", [])), "problems": []} \
		if extras.has("villains") or extras.has("plots") else PlotContent.read()
	data.villains.assign(plot_doc["villains"])
	data.plots.assign(plot_doc["plots"])
	data.plot_problems.assign(plot_doc["problems"])
	data.onboarding = extras["onboarding"] if extras.has("onboarding") else Onboarding.read(ONBOARDING_DIR)
	# Staff who are here only for the tutorial week are kept apart, so a
	# campaign without it has the staff it always had.
	var guides: Array = []
	for record: Dictionary in data.staff_defs.duplicate():
		if bool(record.get("onboarding", false)):
			data.staff_defs.erase(record)
			guides.append(record)
	data.onboarding["staff"] = guides
	data.reports = extras.get("reports", read_reports(REPORTS_DIR))
	var exams_doc: Variant = extras.get("exams", read_json(DATA_DIR.path_join("exams.json")))
	if exams_doc is Dictionary:
		for def: Variant in (exams_doc as Dictionary).get("exams", []):
			data.exams.append(def)
	var desks_doc: Variant = extras.get("desks", read_json(DATA_DIR.path_join("desks.json")))
	if desks_doc is Dictionary:
		data.desks = desks_doc
	var fixtures_doc: Variant = extras.get("fixtures", read_json(DATA_DIR.path_join("fixtures.json")))
	if fixtures_doc is Dictionary:
		for def: Variant in (fixtures_doc as Dictionary).get("fixtures", []):
			data.fixtures[str((def as Dictionary).get("id", ""))] = def
			data.fixture_order.append(str((def as Dictionary).get("id", "")))
	var furnishings_doc: Variant = extras.get("furnishings", read_json(DATA_DIR.path_join("furnishings.json")))
	if furnishings_doc is Dictionary:
		for def: Variant in (furnishings_doc as Dictionary).get("furnishings", []):
			data.furnishings[str((def as Dictionary).get("id", ""))] = def
			data.furnishing_order.append(str((def as Dictionary).get("id", "")))
	var tests_doc: Variant = extras.get("tests", read_json(DATA_DIR.path_join("tests.json")))
	if tests_doc is Dictionary:
		for def: Variant in (tests_doc as Dictionary).get("formats", []):
			data.tests[str((def as Dictionary).get("id", ""))] = def
			data.test_order.append(str((def as Dictionary).get("id", "")))
		for key: String in (tests_doc as Dictionary):
			if key != "formats" and key != "about":
				data.tests_meta[key] = tests_doc[key]
	var drills_doc: Variant = extras.get("drills", read_json(DATA_DIR.path_join("drills.json")))
	if drills_doc is Dictionary:
		for def: Variant in (drills_doc as Dictionary).get("drills", []):
			data.drills[str((def as Dictionary).get("id", ""))] = def
			data.drill_order.append(str((def as Dictionary).get("id", "")))
		for twist: Variant in (drills_doc as Dictionary).get("twists", []):
			data.drill_twists[str((twist as Dictionary).get("id", ""))] = twist
		for key: String in (drills_doc as Dictionary):
			if not ["drills", "twists", "about"].has(key):
				data.drills_meta[key] = drills_doc[key]
	var names_doc: Variant = extras.get("charter_names", read_json(DATA_DIR.path_join("charter_names.json")))
	if names_doc is Dictionary:
		for name: Variant in (names_doc as Dictionary).get("names", []):
			data.charter_names.append(str(name))
	return data


func _load_skills(skills_doc: Variant, aspects_doc: Variant) -> void:
	if skills_doc is Dictionary:
		for def: Variant in (skills_doc as Dictionary).get("skills", []):
			if def is Dictionary:
				# A repeated id is listed twice in skill_order, so validate() finds it.
				var id := str((def as Dictionary).get("id", ""))
				skill_order.append(id)
				skills[id] = def
	if aspects_doc is Dictionary:
		for def: Variant in (aspects_doc as Dictionary).get("aspects", []):
			if def is Dictionary:
				aspects[str((def as Dictionary).get("id", ""))] = def


func _load_conditions(doc: Variant) -> void:
	if not doc is Dictionary:
		return
	for def: Variant in (doc as Dictionary).get("conditions", []):
		var id := str((def as Dictionary).get("id", ""))
		conditions[id] = def
		condition_order.append(id)


## Every record in a folder, one object per .json file, in file-name order.
## Each file's name and the id inside it are added to files, as [name, id].
static func read_records(dir_path: String, files: Array = []) -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(dir_path):
		return out
	var names := Array(DirAccess.get_files_at(dir_path))
	names.sort()
	for file_name: String in names:
		# A book's signs sit beside its records (Books).
		if not file_name.ends_with(".json") or file_name == SIGNS_FILE:
			continue
		var record: Variant = read_json(dir_path.path_join(file_name))
		if record is Dictionary:
			out.append(record)
			files.append([file_name.get_basename(), str((record as Dictionary).get("id", ""))])
		else:
			push_error("%s should hold one record, as an object." % dir_path.path_join(file_name))
	return out


## Report kind -> templates, one kind per .json file in the folder.
static func read_reports(dir_path: String) -> Dictionary:
	var out := {}
	if not DirAccess.dir_exists_absolute(dir_path):
		return out
	for file_name: String in DirAccess.get_files_at(dir_path):
		if file_name.ends_with(".json"):
			var doc: Variant = read_json(dir_path.path_join(file_name))
			if doc is Dictionary:
				out[file_name.get_basename()] = doc
	# A folder is a kind of its own, file name to document (reports/beats/, K4).
	for folder: String in DirAccess.get_directories_at(dir_path):
		var docs := {}
		for file_name: String in DirAccess.get_files_at(dir_path.path_join(folder)):
			var doc: Variant = read_json(dir_path.path_join(folder).path_join(file_name)) if file_name.ends_with(".json") else null
			if doc is Dictionary:
				docs[file_name.get_basename()] = doc
		out[folder] = docs
	return out


func _load_items(doc: Variant) -> void:
	if not doc is Dictionary:
		return
	for item: Variant in (doc as Dictionary).get("items", []):
		items[str(item["id"])] = item
	item_categories = (doc as Dictionary).get("categories", {})
	var tables: Variant = (doc as Dictionary).get("loot", {})
	if tables is Dictionary:
		for tag: Variant in tables:
			var ids: Array[String] = []
			ids.assign(tables[tag])
			loot_tables[str(tag)] = ids
	starting_armoury.assign((doc as Dictionary).get("starting_armoury", []))
	starting_armoury_medicine.assign((doc as Dictionary).get("starting_armoury_medicine", []))
## Fills in what a short sheet leaves out. A starting-roster entry gives only a
## class: that is both what they claim and what suits them, and they rate 1
## in each of the class's tags.
static func _complete_sheet(def: Dictionary, class_tags: Dictionary) -> Dictionary:
	var out := def.duplicate(true)
	if not out.has("class_claimed") and out.has("class"):
		out["class_claimed"] = out["class"]
	if not out.has("class_best") and out.has("class_claimed"):
		out["class_best"] = out["class_claimed"]
	if not out.has("class") and out.has("class_claimed"):
		out["class"] = out["class_claimed"]
	if not out.has("skills"):
		var skills := {}
		for tag: String in class_tags.get(str(out.get("class_best", "")), []):
			skills[tag] = 1
		out["skills"] = skills
	if not out.has("arrives_day"):
		out["arrives_day"] = 0
	return out


static func load_dialogs() -> Dictionary:
	var out := {}
	for graph_name: String in DIALOG_FILES:
		out[graph_name] = DialogScript.from_file(DIALOG_FILES[graph_name])
	return out


## The SPEC of the context that runs each graph, for validation.
static func dialog_spec(graph_name: String) -> Dictionary:
	match graph_name:
		"quest_intake":
			return Interview.SPEC
		"adventurer_talk":
			return HallTalk.SPEC
		"sign_up":
			return SignUp.SPEC
		"work_request":
			return WorkRequest.SPEC
		"story":
			return Story.SPEC
		"debrief":
			return DebriefTalk.SPEC
		"trade_talk":
			return TradeTalk.SPEC
		"farewell":
			return Farewell.SPEC
		"staff_talk":
			return StaffTalk.SPEC
		"kin":
			return KinTalk.SPEC
	return {}


## Every furnishing has its fields, a price, a size, and a tradesperson who
## sells it (L7).
func _validate_furnishings() -> Array[String]:
	var problems: Array[String] = []
	if furnishings.is_empty():
		problems.append("furnishings.json lists no furnishings.")
	for id: String in furnishing_order:
		var def: Dictionary = furnishings[id]
		for key: String in ["name", "price", "size", "sold_by", "description"]:
			if not def.has(key):
				problems.append("Furnishing %s has no %s." % [id, key])
		if int(def.get("price", 0)) <= 0:
			problems.append("Furnishing %s has no price." % id)
		if not ["small", "large"].has(str(def.get("size", ""))):
			problems.append("Furnishing %s is neither small nor large." % id)
		if trader_def(str(def.get("sold_by", ""))).is_empty():
			problems.append("Furnishing %s is sold by nobody who visits: %s." % [id, def.get("sold_by", "")])
	return problems


func _validate_items() -> Array[String]:
	var problems: Array[String] = []
	if items.is_empty():
		problems.append("items.json lists no items.")
	var item_fields := ["id", "name", "kind", "category", "value", "helps", "bonus", "soak", "description"]
	for id: String in items:
		var item: Dictionary = items[id]
		for field: String in item_fields:
			if not item.has(field):
				problems.append("Item %s is missing %s." % [id, field])
		if not ["gear", "consumable", "loot", "limb", Medicine.KIND, Reading.KIND].has(str(item.get("kind", ""))):
			problems.append("Item %s has an unknown kind." % id)
		if str(item.get("kind", "")) == "limb":
			var restores: Variant = item.get("restores")
			if not restores is Dictionary or ((restores as Dictionary).get("conditions", []) as Array).is_empty():
				problems.append("Limb %s restores nothing." % id)
			else:
				for cond_id: Variant in restores["conditions"]:
					if str(conditions.get(str(cond_id), {}).get("kind", "")) != "loss":
						problems.append("Limb %s restores %s, which is not a loss." % [id, cond_id])
		if not item_categories.has(str(item.get("category", ""))):
			problems.append("Item %s has an unknown category." % id)
		if int(item.get("value", 0)) <= 0 and not Medicine.found_only(item):
			problems.append("Item %s needs a value above 0." % id)
		# Q6: loot found only with a switch on, and a value from before a switch.
		if item.has("needs") and not _is_switch(item["needs"]):
			problems.append("Item %s is loot only with %s, which is not a resolution switch." % [id, item["needs"]])
		if item.has("needs") and str(item.get("kind", "")) != "loot":
			problems.append("Item %s needs a switch, but only loot may." % id)
		var without: Variant = item.get("value_without", {})
		if not without is Dictionary:
			problems.append("Item %s's value_without must be {switch: value}." % id)
		else:
			for switch: Variant in without:
				var before: Variant = (without as Dictionary)[switch]
				if not _is_switch(switch) or not (before is int or before is float) or int(before) <= 0:
					problems.append("Item %s's value_without needs a resolution switch and a value above 0." % id)
		for tag: Variant in item.get("helps", []):
			if not tags.has(str(tag)):
				problems.append("Item %s helps with unknown tag %s." % [id, tag])
		problems.append_array(Gear.validate_soak("Item %s" % id, item))
	for tag: String in tags:
		var table: Array = loot_tables.get(tag, [])
		if table.is_empty():
			problems.append("items.json has no loot for %s." % tag)
		for item_id: String in table:
			if str(item_def(item_id).get("kind", "")) != "loot":
				problems.append("Loot for %s lists %s, which is not a loot item." % [tag, item_id])
	for item_id: String in starting_armoury:
		if not items.has(item_id) or not ["gear", "consumable", Medicine.KIND].has(str(item_def(item_id)["kind"])):
			problems.append("The starting armoury lists %s, which is not gear, a consumable or a healing item." % item_id)
	for item_id: String in starting_armoury_medicine:
		if not items.has(item_id) or str(item_def(item_id)["kind"]) != Medicine.KIND or Medicine.found_only(item_def(item_id)):
			problems.append("The starting armoury's medicine lists %s, which is not a healing item to be had." % item_id)
	return problems


## True for the name of one of quest resolution's switches (Q6's "needs"),
## or the items' (an enchanted find, dispatch puzzle K2).
func _is_switch(name: Variant) -> bool:
	return (str(name).begins_with("resolution.") or str(name).begins_with("items.")) and tuning.has(str(name)) \
		and tuning.value(str(name)) is bool


func _validate_traders() -> Array[String]:
	var problems: Array[String] = []
	if traders.is_empty():
		problems.append("traders.json lists no traders.")
	for trader: Dictionary in traders:
		var label := str(trader.get("id", "?"))
		for field: String in ["id", "name", "trade", "standing", "buys", "sells", "greetings"]:
			if not trader.has(field):
				problems.append("Trader %s is missing %s." % [label, field])
		if trader.has("pages") and not trader["pages"] is bool:
			problems.append("Trader %s's pages should be true or false: whether they sell copied pages of the books." % label)
		for category: Variant in trader.get("buys", {}):
			if not item_categories.has(str(category)):
				problems.append("Trader %s buys unknown category %s." % [label, category])
		for entry: Variant in trader.get("sells", []):
			var item_id := str((entry as Dictionary).get("item", ""))
			if not items.has(item_id) or str(item_def(item_id)["kind"]) == "loot" or Medicine.found_only(item_def(item_id)):
				problems.append("Trader %s sells %s, which is not gear, a consumable, a healing item or a limb." % [label, item_id])
			var needs: Variant = (entry as Dictionary).get("needs")
			if needs != null and not _is_switch(needs):
				problems.append("Trader %s sells %s only with %s, which is not a resolution switch." % [label, item_id, needs])
		for attitude: String in Market.ATTITUDES:
			if ((trader.get("greetings", {}) as Dictionary).get(attitude, []) as Array).is_empty():
				problems.append("Trader %s has no %s greetings." % [label, attitude])
		var profile: Variant = trader.get("bargain", {})
		if not profile is Dictionary:
			problems.append("Trader %s has a bargain that is not an object." % label)
			continue
		for key: String in (profile as Dictionary):
			if not Market.BARGAIN_DEFAULTS.has(key):
				problems.append("Trader %s's bargain has unknown field %s." % [label, key])
		for side: String in ["soft_on", "hard_on"]:
			for argument: Variant in (profile as Dictionary).get(side, []):
				if not Market.TRADE_ARGUMENTS.has(str(argument)):
					problems.append("Trader %s is %s %s, which is not an argument." % [label, side, argument])
	return problems


## The hall chat's topics and approaches.
func _validate_talk() -> Array[String]:
	var problems: Array[String] = []
	var topics: Dictionary = talk_topics.get("topics", {})
	var headings: Array = talk_topics.get("headings", [])
	for topic_id: String in HallTalk.THEM_TOPICS + ["quest", "person", "talk", "roads", "road"]:
		if not topics.has(topic_id):
			problems.append("data/talk/topics.json has no topic %s." % topic_id)
	var approach_ids: Array = (talk_approaches.get("approaches", {}) as Dictionary).keys()
	for topic_id: Variant in topics:
		var def: Dictionary = topics[topic_id]
		# A follow-up has no heading: it comes first on the sheet (Leads).
		if not headings.has(str(def.get("heading", ""))) and not Leads.FOLLOW_TOPICS.has(str(topic_id)):
			problems.append("Topic %s has an unknown heading." % topic_id)
		if int(def.get("cost", -1)) < 0:
			problems.append("Topic %s needs a patience cost of 0 or more." % topic_id)
		for approach: Variant in approach_ids:
			if not (def.get("ask", {}) as Dictionary).get(approach) is Array:
				problems.append("Topic %s has nothing for the clerk to say %s." % [topic_id, approach])
		# What each wording asks (HallTalk.ASPECTS), one for each "ask" line.
		var aspects: Variant = def.get("aspects", {})
		if not aspects is Dictionary or (not (aspects as Dictionary).is_empty() and not HallTalk.ASPECTS.has(str(topic_id))):
			problems.append("Topic %s has aspects, which only %s take." % [topic_id, ", ".join(PackedStringArray(HallTalk.ASPECTS.keys()))])
			continue
		for approach: Variant in aspects:
			var asks: Variant = (def.get("ask", {}) as Dictionary).get(approach, [])
			var said: Variant = aspects[approach]
			if not said is Array or not asks is Array or (said as Array).size() != (asks as Array).size():
				problems.append("Topic %s's aspects for %s need one for each of its ask lines." % [topic_id, approach])
				continue
			for aspect: Variant in said:
				if not (HallTalk.ASPECTS[str(topic_id)] as Array).has(str(aspect)):
					problems.append("Topic %s has unknown aspect %s." % [topic_id, aspect])
	for approach: Variant in approach_ids:
		var def: Dictionary = talk_approaches["approaches"][approach]
		if str(def.get("label", "")).is_empty():
			problems.append("Approach %s has no label." % approach)
		for key: Variant in def:
			if not ["label", "patience", "trust", "liking", "guarded_discount", "pressed_event", "rules", "mediate"].has(str(key)):
				problems.append("Approach %s has unknown key %s." % [approach, key])
		for rule: Variant in def.get("rules", []):
			if not TEMPERAMENT.has(str((rule as Dictionary).get("trait", ""))):
				problems.append("Approach %s has a rule with an unknown trait." % approach)
			for key: Variant in rule:
				if not ["trait", "at_least", "below", "patience", "liking", "trust"].has(str(key)):
					problems.append("Approach %s has a rule with unknown key %s." % [approach, key])
	if not (talk_approaches.get("order", []) as Array).all(func(id: Variant) -> bool: return approach_ids.has(id)):
		problems.append("data/talk/approaches.json orders an unknown approach.")
	return problems


## A reaction entry: an object of known keys, with whole-number changes.
static func _validate_reaction_entry(where: String, entry: Variant) -> Array[String]:
	if not entry is Dictionary:
		return ["%s is not an object." % where]
	var problems: Array[String] = []
	for key: Variant in entry:
		if not Reactions.ENTRY_KEYS.has(str(key)):
			problems.append("%s has unknown key %s." % [where, key])
	return problems


## Whom a backstory fact can name by id, and the written townspeople by
## name: {"ids": {id: true}, "names": {name: id}}. Anyone else a fact names
## is named in words.
func _people_facts_name() -> Dictionary:
	var known := {}
	var townsfolk_names := {}
	for adventurer: Dictionary in adventurers:
		known[str(adventurer.get("id", ""))] = true
	for record: Dictionary in townsfolk:
		known[str(record.get("id", ""))] = true
		townsfolk_names[str(record.get("name", ""))] = str(record.get("id", ""))
	return {"ids": known, "names": townsfolk_names}


## A sheet's backstory facts. Fact ids are unique across the whole game. A
## fact names someone the game holds by id (an adventurer or a written
## townsperson), and anyone else by name; an entry shaped like an id must
## be one (people is what _people_facts_name gives).
func _validate_facts(label: String, facts: Variant, seen: Dictionary, people: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	if not facts is Array:
		return ["Adventurer %s has facts that are not a list." % label]
	for fact: Variant in facts:
		if not fact is Dictionary:
			problems.append("Adventurer %s has a fact that is not an object." % label)
			continue
		var fact_id := str((fact as Dictionary).get("id", ""))
		var where := "Adventurer %s's fact %s" % [label, fact_id]
		if fact_id.is_empty():
			problems.append("Adventurer %s has a fact without an id." % label)
		elif seen.has(fact_id):
			problems.append("Fact id %s is used twice." % fact_id)
		seen[fact_id] = true
		if not FACT_KINDS.has(str(fact.get("kind", ""))):
			problems.append("%s has an unknown kind." % where)
		if not PRIVACY.has(str(fact.get("privacy", ""))):
			problems.append("%s has an unknown privacy." % where)
		if fact.has("feeling") and (int(fact["feeling"]) < -100 or int(fact["feeling"]) > 100):
			problems.append("%s has a feeling outside -100 to 100." % where)
		if str(fact.get("brief", "")).is_empty():
			problems.append("%s has no brief." % where)
		if not fact.get("tell") is Array or (fact["tell"] as Array).is_empty():
			problems.append("%s has no tell lines." % where)
		for key: String in ["people", "places"]:
			if fact.has(key) and not fact[key] is Array:
				problems.append("%s has %s that are not a list." % [where, key])
		if fact.get("people") is Array:
			problems.append_array(_fact_people_problems(where, fact["people"], people))
	return problems


func _fact_people_problems(where: String, named: Array, people: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var id_shape := RegEx.create_from_string("^[a-z0-9_]+$")
	for entry: Variant in named:
		var said := str(entry)
		if said.strip_edges().is_empty():
			problems.append("%s names someone with no name." % where)
		elif (people["names"] as Dictionary).has(said):
			problems.append("%s names %s, who lives in town: name them by their id, %s." % [where, said, people["names"][said]])
		elif id_shape.search(said) != null and not (people["ids"] as Dictionary).has(said):
			problems.append("%s names %s, who is no adventurer or written townsperson." % [where, said])
	return problems


func _validate_desks() -> Array[String]:
	var problems: Array[String] = []
	var clerks: Variant = desks.get("desks", [])
	if not clerks is Array or (clerks as Array).is_empty():
		problems.append("desks.json lists no other desks.")
	else:
		for desk: Variant in clerks:
			if not desk is Dictionary or str((desk as Dictionary).get("name", "")).is_empty() \
					or str(desk.get("id", "")).is_empty():
				problems.append("Every desk in desks.json needs an id and a name.")
	for key: String in ["first_names", "family_names"]:
		if not desks.get(key) is Array or (desks[key] as Array).size() < 4:
			problems.append("desks.json needs at least four %s for nominees." % key)
	return problems


func _validate_treatments() -> Array[String]:
	var problems: Array[String] = []
	for id: String in treatments:
		var def: Dictionary = treatments[id]
		if str(def.get("name", "")).is_empty():
			problems.append("Treatment %s has no name." % id)
		if def.has("bed") and not ["needed", "home_ok"].has(str(def["bed"])):
			problems.append("Treatment %s has an unknown bed rule." % id)
		var cost := str(def.get("cost", "none"))
		if cost != "none" and not tuning.has(cost):
			problems.append("Treatment %s costs %s, which is not a tuning value." % [id, cost])
	return problems


## What is not wrong but wants a look: fields drafted for David's review
## (D21), and story beats that wait for a system not built yet (D20).
## test_data.gd prints these and fails only on validate()'s problems.
func warnings() -> Array[String]:
	var out: Array[String] = []
	for adventurer: Dictionary in adventurers:
		for entry: Variant in adventurer.get("conditions", []):
			if entry is Dictionary and bool((entry as Dictionary).get("draft", false)):
				out.append("Draft: %s starts with %s." % [adventurer.get("id", "?"), entry.get("id", "?")])
		for field: Variant in adventurer.get("draft_fields", []):
			var value: Variant = adventurer.get(str(field), "?")
			if value is float and is_equal_approx(value, roundf(value)):
				value = int(value)
			out.append("Draft: %s %s is %s." % [adventurer.get("id", "?"), field, value])
	for type: String in EventLog.TYPES:
		var drafted: Variant = EventLog.record(type).get("draft", [])
		if drafted is Array and not (drafted as Array).is_empty():
			out.append("Draft: event %s, %s." % [type, ", ".join(PackedStringArray(drafted))])
	for record: Dictionary in replies:
		var drafted := (record.get("replies", []) as Array).filter(func(reply: Variant) -> bool:
			return reply is Dictionary and bool((reply as Dictionary).get("draft", false)))
		if bool(record.get("draft", false)) or not drafted.is_empty():
			out.append("Draft: replies %s, %d of %d." % [record.get("id", "?"), drafted.size(), (record.get("replies", []) as Array).size()])
	var leads_drafted := leads.filter(func(record: Dictionary) -> bool: return bool(record.get("draft", false)))
	if not leads_drafted.is_empty():
		out.append("Draft: leads, %d of %d." % [leads_drafted.size(), leads.size()])
	for folder: Array in [["stances", stances], ["voice types", voices], ["facts", facts],
			["misremembering", misremembering], ["glimpses", glimpses], ["turning points", turns],
			["questions", questions]]:
		var drafted_records := (folder[1] as Array).filter(func(record: Dictionary) -> bool: return bool(record.get("draft", false)))
		if not drafted_records.is_empty():
			out.append("Draft: %s, %d of %d." % [folder[0], drafted_records.size(), (folder[1] as Array).size()])
	# "Something on their mind" (K9): its kinds and scenes.
	var kinds_drafted := (minds.get("kinds", []) as Array).filter(func(kind: Variant) -> bool:
		return kind is Dictionary and bool((kind as Dictionary).get("draft", false)))
	var scenes_all: Array = []
	for kind_scenes: Variant in (minds.get("scenes", {}) as Dictionary).values():
		scenes_all.append_array(kind_scenes)
	var scenes_drafted := scenes_all.filter(func(scene: Variant) -> bool: return scene is Dictionary and bool(scene.get("draft", false)))
	if not kinds_drafted.is_empty() or not scenes_drafted.is_empty():
		out.append("Draft: minds, %d of %d kinds and %d of %d scenes." % [kinds_drafted.size(), (minds.get("kinds", []) as Array).size(),
			scenes_drafted.size(), scenes_all.size()])
	# The dispatch puzzle's skill table and the class grants it proposes (K0).
	for table: Array in [["skills", skill_order.map(func(id: String) -> Dictionary: return skills[id])],
			["aspects", aspects.values()]]:
		var drafted_defs := (table[1] as Array).filter(func(def: Dictionary) -> bool: return bool(def.get("draft", false)))
		if not drafted_defs.is_empty():
			out.append("Draft: %s, %d of %d." % [table[0], drafted_defs.size(), (table[1] as Array).size()])
	for cls: String in class_grants:
		for grant: Variant in class_grants[cls]:
			if grant is Dictionary and bool((grant as Dictionary).get("draft", false)):
				out.append("Draft: %s grants %s at %d." % [cls, grant.get("skill", "?"), int(grant.get("level", 0))])
	# Staff beats waiting for systems not built yet (R8-1).
	out.append_array(StaffStory.waiting(self))
	out.append_array(Onboarding.drafts(self))
	out.append_array(PlotChecks.warnings(self))
	return out


static func read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("Data file not found: %s" % path)
		return null
	var json := JSON.new()
	var error := json.parse(FileAccess.get_file_as_string(path))
	if error != OK:
		push_error("%s, line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return null
	return json.data


static func _list_in(doc: Variant, key: String, path: String) -> Array:
	if doc is Dictionary and (doc as Dictionary).get(key) is Array:
		return doc[key]
	push_error("%s should hold an object with a \"%s\" list." % [path, key])
	return []


func rank_value(letter: String) -> int:
	var index := ranks.find(letter)
	if index < 0:
		push_error("Unknown rank: %s" % letter)
		return 0
	return index + 1


func rank_letter(value: int) -> String:
	if value < 1 or value > ranks.size():
		push_error("Rank number out of range: %d" % value)
		return "?"
	return ranks[value - 1]


## Every class, in alphabetical order.
func class_names() -> Array[String]:
	var out: Array[String] = []
	out.assign(classes.keys())
	out.sort()
	return out


func class_covers(cls: String, tag: String) -> bool:
	return classes.has(cls) and (classes[cls] as Array).has(tag)


func quest_def(id: String) -> Dictionary:
	if _quests_by_id.has(id):
		return _quests_by_id[id]
	return (onboarding.get("quests", {}) as Dictionary).get(id, {})


func adventurer_def(id: String) -> Dictionary:
	return _def_in(_adventurers_by_id, adventurers, id)


## The first record in the list with this id, or {}, through an index that is
## rebuilt when the list has grown (tools/scale_world.gd adds to it after
## loading) or no longer matches.
static func _def_in(index: Dictionary, list: Array, id: String) -> Dictionary:
	var found: Variant = index.get(id)
	if found != null and str((found as Dictionary).get("id", "")) == id:
		return found
	if found == null and index.size() == list.size():
		return {}
	index.clear()
	for record: Dictionary in list:
		var key := str(record.get("id", ""))
		if not index.has(key):
			index[key] = record
	return index.get(id, {})


func tag_label(tag: String) -> String:
	return str(tag_labels.get(tag, tag))


## An item by id, or {}. A piece a plot's band brings back is an item too
## (PlotContent.loot_item), made from the plot's content when asked for.
func item_def(id: String) -> Dictionary:
	if not items.has(id) and id.begins_with(PlotContent.LOOT_PREFIX):
		return PlotContent.loot_item(self, id)
	return items.get(id, {})


func item_name(id: String) -> String:
	return str(item_def(id).get("name", id))


func condition_def(id: String) -> Dictionary:
	return conditions.get(id, {})


## The exam for a rank letter, or {}.
func exam_for_rank(letter: String) -> Dictionary:
	for def: Dictionary in exams:
		if str(def.get("rank", "")) == letter:
			return def
	return {}


func exam_def(id: String) -> Dictionary:
	for def: Dictionary in exams:
		if str(def.get("id", "")) == id:
			return def
	return {}


## A test format by id, or {}.
func test_format(id: String) -> Dictionary:
	return tests.get(id, {})


## A drill by id, or {}.
func drill_def(id: String) -> Dictionary:
	return drills.get(id, {})


func staff_def(id: String) -> Dictionary:
	var found := _def_in(_staff_by_id, staff_defs, id)
	if not found.is_empty():
		return found
	for record: Variant in onboarding.get("staff", []):
		if str((record as Dictionary).get("id", "")) == id:
			return record
	return {}


## The templates a member of staff writes a kind of report with, or {}.
func report_lines(kind: String, staff_id: String) -> Dictionary:
	return (reports.get(kind, {}) as Dictionary).get(staff_id, {})


func trader_def(id: String) -> Dictionary:
	return _def_in(_traders_by_id, traders, id)


func place_def(id: String) -> Dictionary:
	return _def_in(_places_by_id, places, id)


func townsperson_def(id: String) -> Dictionary:
	return _def_in(_townsfolk_by_id, townsfolk, id)


func road_def(id: String) -> Dictionary:
	return _def_in(_roads_by_id, roads, id)


## A creature's bestiary record, or {} (Books, FactsToTags).
func creature_def(id: String) -> Dictionary:
	return _def_in(_bestiary_by_id, bestiary, id)


## A peril's record in the book of perils, or {} (Books, FactsToTags).
func peril_def(id: String) -> Dictionary:
	return _def_in(_perils_by_id, perils, id)


## A kind of successor a member of staff can take on (RM-8), from the
## "successors" on their record: {"post", "room", "skills", "stands_in"}, or
## {} if no record has it.
func successor_kind(kind: String) -> Dictionary:
	for record: Dictionary in staff_defs:
		var kinds: Variant = record.get("successors", {})
		if kinds is Dictionary and (kinds as Dictionary).get(kind) is Dictionary:
			return kinds[kind]
	return {}


## The town the guild stands in: the place marked home, or {} if there are
## no places.
func home_place() -> Dictionary:
	for place: Dictionary in places:
		if place.get("home", false) == true:
			return place
	return {}


## A digest of everything this data holds. Two loads of the same files with
## the same tuning give the same digest; a changed quest, line, graph or
## tuning value gives another. The screen checks content once a process for
## each digest (Main), not every time it opens.
func digest() -> String:
	var parts := {}
	for property: Dictionary in get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			parts[property["name"]] = _plain(get(property["name"]))
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(var_to_bytes(parts))
	return hashing.finish().hex_encode()


## value with the objects GameData holds written out as what is in them.
## var_to_bytes writes any other object as its id, which no other load
## shares, so an object this misses costs a check and never skips one.
static func _plain(value: Variant) -> Variant:
	if value is Tuning:
		return (value as Tuning)._root  # its _found only remembers lookups
	if value is DialogScript:
		var graph := value as DialogScript
		return [graph.id, graph.start, graph.hub, graph.on_out_of_patience, graph.player, graph.moods, graph.nodes]
	if value is Dictionary and (value as Dictionary).values().any(func(entry: Variant) -> bool: return entry is Object):
		var out := {}
		for key: Variant in value:
			out[key] = _plain(value[key])
		return out
	return value


## Checks that every file refers only to ranks, tags, and classes that exist,
## and that every field the simulation reads is present. Returns the problems found.
func validate() -> Array[String]:
	var problems: Array[String] = []
	if ranks.is_empty():
		problems.append("classes.json lists no ranks.")
	if tags.is_empty():
		problems.append("classes.json lists no tags.")
	for cls: String in classes:
		for tag: String in classes[cls]:
			if not tags.has(tag):
				problems.append("Class %s covers unknown tag %s." % [cls, tag])
	problems.append_array(ClassRoles.validate(self))
	problems.append_array(Quest.validate(self))
	for tag: String in tags:
		if (rumour_lines.get(tag, []) as Array).is_empty():
			problems.append("classes.json has no rumours for %s." % tag)
	for key: String in ["hurt", "badly_hurt"]:
		if (injury_lines.get(key, []) as Array).is_empty():
			problems.append("adventurers.json has no injury_lines for %s." % key)
	for key: String in ["keeping", "keeping_low", "ask_work", "refused", "wont_go", "will_go", "grown", "refuses_room",
			"cannot_pay", "barred", "last_words", "route_shorter", "route_safer"]:
		if not default_voice.get(key) is Array or (default_voice[key] as Array).is_empty():
			problems.append("adventurers.json has no default_voice lines for %s." % key)
	for event: Variant in default_reactions:
		if not Reactions.is_known(str(event)) or str(event).contains(":"):
			problems.append("adventurers.json has a default reaction to unknown event %s." % event)
		problems.append_array(_validate_reaction_entry("adventurers.json's default reaction to %s" % event, default_reactions[event]))
	var event_files: Array = []
	var event_records := read_records(EventLog.DIR, event_files)
	problems.append_array(EventLog.validate(event_records, event_files))
	problems.append_array(Memory.validate(appraisal, TEMPERAMENT))
	for fixture_id: String in fixture_order:
		var fixture: Dictionary = fixtures[fixture_id]
		for key: String in ["name", "room", "cost", "does", "effect"]:
			if not fixture.has(key):
				problems.append("Fixture %s has no %s." % [fixture_id, key])
		if not ["testing", "yard", "magic", "infirmary", "cellar"].has(str(fixture.get("room", ""))):
			problems.append("Fixture %s is for a room the guild does not have: %s." % [fixture_id, fixture.get("room", "")])
	problems.append_array(_validate_furnishings())
	problems.append_array(_validate_talk())
	problems.append_array(HallLife.validate(interactions))
	problems.append_array(ExchangeBank.new(self).validate())
	problems.append_array(Promises.validate(talk_promises))
	problems.append_array(Inventions.validate(_inventions_doc))
	problems.append_array(LineBank.new(self).validate(self))
	problems.append_array(_validate_adventurers())
	problems.append_array(Talents.validate(talents))
	problems.append_array(_validate_items())
	problems.append_array(_validate_traders())
	problems.append_array(Conditions.validate(self))
	problems.append_array(_validate_treatments())
	problems.append_array(ContentHooks.validate(self))
	problems.append_array(Staff.validate(self))
	problems.append_array(Places.validate(self))
	problems.append_array(Roads.validate(self))
	problems.append_array(Region.validate(self))
	problems.append_array(FieldSkills.validate(self))
	problems.append_array(Skills.validate(self))
	problems.append_array(Puzzle.validate(self))
	problems.append_array(Enchant.validate(self))
	problems.append_array(Reading.validate(self))
	problems.append_array(Alchemy.validate(self))
	problems.append_array(Segments.validate(self))
	problems.append_array(Beats.validate(self))
	problems.append_array(Books.validate(self))
	problems.append_array(FactsToTags.validate(self))
	problems.append_array(SheetKnowledge.validate(self))
	if reports.has("automatic_rooms"):
		problems.append_array(Infirmary.validate(self))
		problems.append_array(SkillTraining.validate(self))
	problems.append_array(ReturnTrouble.validate(self))
	problems.append_array(RoadNotes.validate(self))
	problems.append_array(DebriefLayers.validate(self))
	problems.append_array(Medicine.validate(self))
	problems.append_array(Remedies.validate(self))
	problems.append_array(OnMind.validate(self))
	problems.append_array(Leads.validate(self))
	problems.append_array(Stances.validate(self))
	problems.append_array(Misremember.validate(self))
	problems.append_array(Glimpses.validate(self))
	problems.append_array(Turns.validate(self))
	problems.append_array(Questions.validate(self))
	problems.append_array(Minds.validate(self))
	problems.append_array(Attributes.validate(self))
	problems.append_array(Townsfolk.validate(self))
	problems.append_array(Clients.validate(self))
	problems.append_array(TownMaker.validate(self))
	problems.append_array(Activities.validate(self))
	problems.append_array(Advice.validate(self))
	problems.append_array(_validate_record_files())
	problems.append_array(Exams.validate(self))
	problems.append_array(Career.validate(self))
	problems.append_array(Repute.validate(self))
	problems.append_array(AttributeTests.validate(self))
	problems.append_array(_validate_drills())
	problems.append_array(_validate_desks())
	problems.append_array(Onboarding.validate(self))
	problems.append_array(plot_problems)
	problems.append_array(PlotChecks.validate(self))
	for graph_name: String in DIALOG_FILES:
		if not dialogs.has(graph_name):
			problems.append("The %s conversation is not loaded." % graph_name)
			continue
		problems.append_array((dialogs[graph_name] as DialogScript).validate(dialog_spec(graph_name), tuning))
	return problems


## Checks drills.json and charter_names.json.
func _validate_drills() -> Array[String]:
	var problems: Array[String] = []
	var words: Dictionary = drills_meta.get("words", {})
	for drill_id: String in drill_order:
		var def: Dictionary = drills[drill_id]
		for key: String in ["name", "room", "text", "beats"]:
			if not def.has(key):
				problems.append("Drill %s has no %s." % [drill_id, key])
		if not ["yard", "cellar", "hall"].has(str(def.get("room", ""))):
			problems.append("Drill %s is in a room drills cannot use: %s." % [drill_id, def.get("room", "")])
		for beat: Variant in def.get("beats", []):
			for read: Variant in (beat as Dictionary).get("reads", []):
				if not words.keys().any(func(key: Variant) -> bool: return str(key) == str(read) or str(key).begins_with("%s_" % read)):
					problems.append("Drill %s reads %s, which has no words." % [drill_id, read])
		var twist: Variant = def.get("staff_twist", {})
		if twist is Dictionary and not (twist as Dictionary).is_empty():
			if not drill_twists.has(str(twist.get("twist", ""))):
				problems.append("Drill %s's staff twist is unknown: %s." % [drill_id, twist.get("twist", "")])
			if int(twist.get("beat", 0)) >= (def.get("beats", []) as Array).size():
				problems.append("Drill %s's staff twist comes after its last beat." % drill_id)
		for cond_id: Variant in def.get("harm", []):
			if condition_def(str(cond_id)).is_empty():
				problems.append("Drill %s can leave an unknown condition: %s." % [drill_id, cond_id])
		if drill_id != "supper" and not (tuning.value("drills.cost") as Dictionary).has(drill_id):
			problems.append("Drill %s has no cost in drills.cost." % drill_id)
	for twist_id: String in drill_twists:
		if not words.has("twist_%s" % twist_id):
			problems.append("Twist %s has no words." % twist_id)
	if charter_names.size() < 10:
		problems.append("charter_names.json needs at least ten names.")
	return problems


## Every file in a one-record-per-file folder is named by the id inside it,
## so an author can find a record from its id.
func _validate_record_files() -> Array[String]:
	var problems: Array[String] = []
	for folder: String in record_files:
		for pair: Array in record_files[folder]:
			if str(pair[0]) != str(pair[1]):
				problems.append("data/%s/%s.json holds %s; name each file by the id inside it (%s.json)." % [
					folder, pair[0], "a record with no id" if str(pair[1]).is_empty() else str(pair[1]), pair[1]])
	return problems


func _validate_adventurers() -> Array[String]:
	var problems: Array[String] = []
	var adventurer_fields := ["id", "name", "class_claimed", "class_best", "true_rank", "claimed_rank", "skills",
		"greetings", "goodbyes", "facts"]
	var cast_fields := ["people", "age", "potential", "growth", "loyalty", "morale", "about", "temperament",
		"voice", "sign_up", "reactions", "chemistry"]
	var ids: Dictionary = {}
	var names: Dictionary = {}
	var fact_ids: Dictionary = {}
	var by_id: Dictionary = {}
	var people := _people_facts_name()
	for adventurer: Dictionary in adventurers:
		var label := str(adventurer.get("id", "?"))
		if ids.has(label):
			problems.append("Adventurer id %s is used twice." % label)
		ids[label] = true
		by_id[label] = adventurer
		var shown_name := str(adventurer.get("name", ""))
		if names.has(shown_name):
			problems.append("Two adventurers are called %s." % shown_name)
		names[shown_name] = true
	var genders := {}
	var plurals := {"man": "men", "woman": "women"}
	for adventurer: Dictionary in adventurers:
		if not str(adventurer.get("gender", "")).is_empty():
			genders[str(adventurer["gender"])] = true
			plurals[str(plurals.get(str(adventurer["gender"]), str(adventurer["gender"])))] = true
	for adventurer: Dictionary in adventurers:
		var label := str(adventurer.get("id", "?"))
		for field: String in adventurer_fields:
			if not adventurer.has(field):
				problems.append("Adventurer %s is missing %s." % [label, field])
		for field: String in ["class_claimed", "class_best"]:
			if not classes.has(str(adventurer.get(field, ""))):
				problems.append("Adventurer %s has an unknown %s." % [label, field])
		for field: String in ["claimed_rank", "true_rank"]:
			if not ranks.has(str(adventurer.get(field, ""))):
				problems.append("Adventurer %s has an unknown %s." % [label, field])
		var skills: Variant = adventurer.get("skills", {})
		if skills is Dictionary:
			for tag: Variant in skills:
				if not tags.has(str(tag)):
					problems.append("Adventurer %s has a skill in unknown tag %s." % [label, tag])
				elif int(skills[tag]) < 0 or int(skills[tag]) > 3:
					problems.append("Adventurer %s rates %s outside 0 to 3." % [label, tag])
		for field: String in ["dreads", "seeks", "avoids"]:
			for tag: Variant in adventurer.get(field, []):
				if not tags.has(str(tag)):
					problems.append("Adventurer %s %s unknown tag %s." % [label, field, tag])
		var reactions: Variant = adventurer.get("reactions", {})
		if reactions is Dictionary:
			for event: Variant in reactions:
				if not Reactions.is_known(str(event)):
					problems.append("Adventurer %s reacts to unknown event %s." % [label, event])
				elif str(event).contains(":") and not ids.has(str(event).get_slice(":", 1)):
					problems.append("Adventurer %s reacts to %s, who is not in the game." % [label, event])
				problems.append_array(_validate_reaction_entry("Adventurer %s's reaction to %s" % [label, event], reactions[event]))
		problems.append_array(_validate_facts(label, adventurer.get("facts", []), fact_ids, people))
		problems.append_array(Memory.validate_sheet(label, adventurer.get("appraisal")))
		for field: String in ["trust", "liking"]:
			if adventurer.has(field) and (int(adventurer[field]) < 0 or int(adventurer[field]) > 100):
				problems.append("Adventurer %s has %s outside 0 to 100." % [label, field])
		if adventurer.has("holds_on") and int(adventurer["holds_on"]) <= 0:
			problems.append("Adventurer %s has a holds_on of 0 or less." % label)
		# Heroic (TMP-4): set by the writer; without it, from Courage and Empathy.
		if adventurer.has("heroic") and not adventurer["heroic"] is bool:
			problems.append("Adventurer %s's heroic should be true or false." % label)
		# How they stand with named people on day 1 (see Relations).
		for field: String in ["trust_in", "respect_for", "drawn_to_person", "compatibility"]:
			var entries: Variant = adventurer.get(field, {})
			if not entries is Dictionary:
				problems.append("Adventurer %s's %s is not an object of id -> number." % [label, field])
				continue
			for other: Variant in entries:
				if not ids.has(str(other)) or str(other) == label:
					problems.append("Adventurer %s has %s for unknown adventurer %s." % [label, field, other])
		# Romance (see Relations.can_be_drawn): drawn_to lists genders some sheet uses,
		# in the plural ("women") or as written, and needs a gender and an adult age.
		if adventurer.has("drawn_to"):
			var wants: Variant = adventurer["drawn_to"]
			if not wants is Array:
				problems.append("Adventurer %s's drawn_to is not a list." % label)
			else:
				for wanted: Variant in wants:
					if not genders.has(str(wanted)) and not plurals.has(str(wanted)):
						problems.append("Adventurer %s is drawn to %s, a gender no sheet uses." % [label, wanted])
			if str(adventurer.get("gender", "")).is_empty():
				problems.append("Adventurer %s has drawn_to but no gender." % label)
			if int(adventurer.get("age", 0)) < 18:
				problems.append("Adventurer %s has drawn_to but is not an adult, or has no age." % label)
		for field: String in ["kin", "like_kin"]:
			var listed: Variant = adventurer.get(field, [])
			if not listed is Array:
				problems.append("Adventurer %s's %s is not a list." % [label, field])
				continue
			for other: Variant in listed:
				if not ids.has(str(other)) or str(other) == label:
					problems.append("Adventurer %s lists unknown adventurer %s as %s." % [label, other, field])
				elif field == "kin" and not ((by_id[str(other)] as Dictionary).get("kin", []) as Array).has(label):
					problems.append("Adventurer %s lists %s as kin, but not the other way round." % [label, other])
		for talent_id: Variant in adventurer.get("talents", []):
			if not talents.has(str(talent_id)):
				problems.append("Adventurer %s has unknown talent %s." % [label, talent_id])
		var follows := str(adventurer.get("leaves_with", ""))
		if not follows.is_empty() and (not ids.has(follows) or follows == label):
			problems.append("Adventurer %s leaves with unknown adventurer %s." % [label, follows])
		var chemistry: Variant = adventurer.get("chemistry", {})
		if chemistry is Dictionary:
			for other: Variant in chemistry:
				if not ids.has(str(other)):
					problems.append("Adventurer %s has chemistry with unknown adventurer %s." % [label, other])
				elif str(other) == label:
					problems.append("Adventurer %s has chemistry with themselves." % label)
		if int(adventurer.get("arrives_day", 0)) <= 0:
			continue
		# Everyone who comes to the desk to sign up has a full sheet.
		for field: String in cast_fields:
			if not adventurer.has(field):
				problems.append("Cast member %s is missing %s." % [label, field])
		if not ranks.has(str(adventurer.get("potential", ""))):
			problems.append("Cast member %s has an unknown potential." % label)
		elif rank_value(str(adventurer.get("potential", "F"))) < rank_value(str(adventurer.get("true_rank", "F"))):
			problems.append("Cast member %s has a potential below their true rank." % label)
		if not GROWTH_SPEEDS.has(str(adventurer.get("growth", ""))):
			problems.append("Cast member %s has an unknown growth speed." % label)
		for field: String in ["loyalty", "morale"]:
			if int(adventurer.get(field, -1)) < 0 or int(adventurer.get(field, -1)) > 100:
				problems.append("Cast member %s has %s outside 0 to 100." % [label, field])
		var temperament: Variant = adventurer.get("temperament", {})
		for trait_name: String in TEMPERAMENT:
			if not temperament is Dictionary or not (temperament as Dictionary).has(trait_name):
				problems.append("Cast member %s has no %s score." % [label, trait_name])
			elif int(temperament[trait_name]) < 0 or int(temperament[trait_name]) > 100:
				problems.append("Cast member %s scores %s outside 0 to 100." % [label, trait_name])
		var lines: Variant = adventurer.get("sign_up", {})
		for key: String in SIGN_UP_LINES:
			if not lines is Dictionary or not (lines as Dictionary).get(key) is Array or (lines[key] as Array).is_empty():
				problems.append("Cast member %s has no sign-up %s lines." % [label, key])
		problems.append_array(Growth.validate(label, adventurer, self))
		for item: Variant in adventurer.get("inventory", []):
			if item is Dictionary:
				problems.append_array(Gear.validate_soak("Cast member %s's %s" % [label, item.get("item", "?")], item))
			if not item is Dictionary or not (item as Dictionary).has("fix"):
				continue
			var fix: Variant = item["fix"]
			var what := str((item as Dictionary).get("item", "?"))
			if not fix is Dictionary:
				problems.append("Cast member %s's %s has a fix that is not an object." % [label, what])
				continue
			if str((fix as Dictionary).get("how", "")).is_empty() or str(fix.get("called", "")).is_empty() \
					or int(fix.get("cost", -1)) < 0:
				problems.append("Cast member %s's %s fix needs how, called, and a cost of 0 or more." % [label, what])
			for key: String in ["accept", "refuse"]:
				if not fix.get(key) is Array or (fix[key] as Array).is_empty():
					problems.append("Cast member %s's %s fix has no %s lines." % [label, what, key])
			# What the clerk says to offer it, naming the fix (HallTalk.lookup_kit_offer).
			var offer: Variant = fix.get("offer")
			if not offer is Dictionary or str((offer as Dictionary).get("text", "")).is_empty():
				problems.append("Cast member %s's %s fix needs an offer: {\"text\"}, what the clerk says to offer it." % [label, what])
			var rule: Variant = fix.get("willing", {})
			if rule is Dictionary:
				for key: Variant in rule:
					if not ["loyalty_at_least", "or_quested_with"].has(str(key)):
						problems.append("Cast member %s's %s fix has unknown rule %s." % [label, what, key])
				if (rule as Dictionary).has("or_quested_with") and not ids.has(str(rule["or_quested_with"])):
					problems.append("Cast member %s's %s fix names unknown adventurer %s." % [label, what, rule["or_quested_with"]])
		for entry: Variant in adventurer.get("conditions", []):
			if not entry is Dictionary or not conditions.has(str((entry as Dictionary).get("id", ""))):
				problems.append("Cast member %s starts with an unknown condition." % label)
				continue
			var cond_def: Dictionary = conditions[str(entry["id"])]
			if entry.has("place") and not (cond_def["places"] as Array).has(str(entry["place"])):
				problems.append("Cast member %s's %s cannot be in the %s." % [label, entry["id"], entry["place"]])
		if adventurer.has("years_adventuring") and int(adventurer["years_adventuring"]) < 0:
			problems.append("Cast member %s has years_adventuring below 0." % label)
		if adventurer.has("explains") and not adventurer["explains"] is bool:
			problems.append("Cast member %s's explains should be true or false." % label)
		for field: Variant in adventurer.get("draft_fields", []):
			if not adventurer.has(str(field)):
				problems.append("Cast member %s marks %s as a draft but has no %s." % [label, field, field])
		var last_words: Variant = adventurer.get("last_words")
		if last_words != null and (not last_words is Array or (last_words as Array).is_empty()):
			problems.append("Cast member %s's last_words should be a list of lines." % label)
		var penalty: Variant = adventurer.get("trip_penalty")
		if penalty != null and (not penalty is Dictionary or not (penalty as Dictionary).has("from_distance")
				or not ["", "hurt"].has(str((penalty as Dictionary).get("comes_back", "")))):
			problems.append("Cast member %s has a trip_penalty without from_distance, or an unknown comes_back." % label)
		problems.append_array(Story.validate(label, adventurer, self, ids))
		# Their own words are said as written: a {placeholder} would not be filled in,
		# except {person} in the desk lines that name someone (WorkRequest, Farewell).
		for section: String in ["sign_up", "voice"]:
			var block: Variant = adventurer.get(section, {})
			if not block is Dictionary:
				continue
			for key: Variant in block:
				if not block[key] is Array:
					continue
				var names_someone := section == "voice" and ["ask_with", "ask_not_with", "farewell_grief", "farewell_follows"].has(str(key))
				for text: Variant in block[key]:
					if str(text).replace("{person}" if names_someone else "{", "").contains("{"):
						problems.append("Cast member %s has a %s %s line with a {placeholder} in it." % [label, section, key])
	return problems
