extends GutTest
## Three-part debriefs (quest resolution Q9, DEB-1 to DEB-5): a part for each
## layer reached, a note for each thing that made the difference and none for
## what did not happen, words that name no fit, roll or rank, and the two new
## questions, answered from the right layer.

const H := preload("res://tests/helpers.gd")
const LAYERS := {"resolution.layers": true, "roll.max_drops_tier": true, "resolution.pooling": true,
	"resolution.hazards": true, "sheet.field_min": -3}
const NOBODY_DIES := {"tiers.4.death_chance_percent": 0, "harm.stacked_death_percent": 0}
const LIARS := {"temperament.honest_at": 50}
## No noticing skill at all, whatever a class's sheet might give.
const BLIND := {"perception": 0, "lore": 0, "animal_handling": 0, "locks_and_devices": 0}
## A word for each bank, so a test can see which bank a line came from.
const MARKS := {
	"seen": "SEEN {name} {what}", "seen_together": "SEEN_TOGETHER {what}", "turned_back": "TURNED_BACK",
	"pushed_on": "PUSHED_ON {led}", "split": "SPLIT {led} / {held}", "led": "LED", "held_back": "HELD_BACK",
	"covered": "COVERED {name} {skill} {what}", "softened": "SOFTENED {name} {skill} {what}",
	"road_found": "ROAD_FOUND {name}", "morale": "MORALE {name}", "slowed": "SLOWED {name}", "found": "FOUND {name}",
	"soak": "SOAK {name}'s armour", "gear_helped": "GEAR_HELPED {item}", "gear_unused": "GEAR_UNUSED {item}",
}
## What no line may say: a number, or the words of the hidden workings.
const NEVER := ["fit", "roll", "margin", "tier", "rank", "percent", "points", "pool", "chance"]

var _data: GameData
var _quest: Quest
var _members: Array = []


func before_each() -> void:
	_data = H.content_data()
	_quest = Quest.from_def(H.quest("q1", {"visible_tags": ["heavy_combat"], "hidden_hazards": ["undead"]}), _data, 1)
	_members = [_member("a1", "Tamsin Ferrow"), _member("a2", "Bryn Holt"), _member("a3", "Hal Dray")]


func _member(id: String, name: String, fields: Dictionary = {}) -> Adventurer:
	var all := {"name": name, "temperament": {"honesty": 80}, "field_skills": BLIND.duplicate()}
	all.merge(fields, true)
	return Adventurer.from_def(GameData._complete_sheet(H.adventurer(id, "Fighter", "D", all), _data.classes), _data)


## The words with each bank marked (MARKS), the road's and the fight's by
## layer and tier, and each treatment's by what it did.
func _mark() -> void:
	var words := _data.debrief_layers.duplicate(true)
	for bank: String in MARKS:
		words[bank] = [MARKS[bank]]
	for layer: String in words["road"]:
		for tier_id: String in words["road"][layer]:
			words["road"][layer][tier_id] = ["ROAD %s %s {road}" % [layer, tier_id]]
	for tier_id: String in words["fought"]:
		words["fought"][tier_id] = ["FOUGHT " + tier_id]
	for did: String in words["treated"]:
		words["treated"][did] = ["TREATED %s {name} {on}" % did]
	_data.debrief_layers = words


func _layer(name: String, tier_id: String, fields: Dictionary = {}) -> Dictionary:
	var layer := {"layer": name, "tier": {"id": tier_id}, "hazards": [], "encounter": {}, "skill_notes": [],
		"found": [], "gear_used": []}
	layer.merge(fields, true)
	return layer


func _hazard(tag: String, discovered: bool, seen_by: String = "", fields: Dictionary = {}) -> Dictionary:
	var one := {"tag": tag, "discovered": discovered, "seen_by": seen_by, "choice": "", "led": "", "held_back": []}
	one.merge(fields, true)
	return one


func _note(skill_name: String, did: String, lead: String, decided: bool = true, fields: Dictionary = {}) -> Dictionary:
	var note := {"skill": skill_name, "did": did, "who": [lead], "tag": "", "lead": lead, "decided": decided}
	note.merge(fields, true)
	return note


## A party of a1 (the lead), a2 and a3 on the north road, with these layers.
func _party(layers: Array, kit: Array[String] = []) -> Party:
	var party := Party.new()
	party.id = 1
	party.lead_id = "a1"
	party.member_ids.assign(["a1", "a2", "a3"])
	party.road_id = "north_road"
	party.layers.assign(layers)
	party.reached_work = layers.any(func(layer: Dictionary) -> bool: return str(layer["layer"]) == LayerFit.MAIN)
	party.tier = {"id": "clean_success", "completed": true}
	party.kit = kit
	return party


## A whole trip with nothing to tell but the road.
func _trip() -> Array:
	return [_layer(LayerFit.TRAVEL, "smooth"), _layer(LayerFit.MAIN, "clean_success"),
		_layer(LayerFit.RETURN, "clean_success")]


func _parts(party: Party) -> Array[Dictionary]:
	return DebriefLayers.parts(party, _quest, _members, _data, "test")


## Every line told, or a part's: [{"who", "text"}].
func _lines(parts: Array[Dictionary], layer: String = "") -> Array:
	var out: Array = []
	for part: Dictionary in parts:
		if layer.is_empty() or str(part["layer"]) == layer:
			out.append_array(part["lines"])
	return out


func _texts(parts: Array[Dictionary], layer: String = "") -> Array[String]:
	var out: Array[String] = []
	for line: Dictionary in _lines(parts, layer):
		out.append(str(line["text"]))
	return out


## True when a line told starts with this mark.
func _told(parts: Array[Dictionary], mark: String, layer: String = "") -> bool:
	return _texts(parts, layer).any(func(text: String) -> bool: return text.begins_with(mark))


# --- One part for each layer reached (DEB-1) --------------------------------------------


func _sim(quest_fields: Dictionary = {}, overrides: Dictionary = {}, people: Array = []) -> Simulation:
	var all := LAYERS.duplicate()
	all.merge(NOBODY_DIES, true)
	all.merge(overrides, true)
	if people.is_empty():
		people = [H.adventurer("a1", "Fighter", "D", {"temperament": {"sociability": 90}}),
			H.adventurer("a2", "Cleric", "D")]
	return H.quiet_sim(quest_fields, people, all)


## Posts q1 and sends a1 and a2 with these margins (H.force_margins).
func _send(sim: Simulation, margins: Dictionary) -> Party:
	H.post(sim, "q1", "D", 2)
	H.force_margins(sim, "q1", ["a1", "a2"], margins)
	var sent := H.send(sim, "q1", ["a1", "a2"])
	assert_true(bool(sent["ok"]), str(sent.get("error", "")))
	return sim.find_party(int(sent.get("party_id", 0)))


func _debrief(sim: Simulation, party: Party) -> void:
	H.end_days_until(sim, party.return_day)
	assert_true(bool(sim.debrief(party.id)["ok"]))


func test_a_party_turned_back_on_the_road_has_one_part() -> void:
	var sim := _sim({"distance_days": 2})
	var party := _send(sim, {"travel": -5})
	_debrief(sim, party)
	var parts: Array = party.report["parts"]
	assert_eq(parts.size(), 1)
	assert_eq(str(parts[0]["layer"]), LayerFit.TRAVEL)
	var said := H.said(sim, party.id)
	assert_string_contains(said, "The way there")
	assert_false(said.contains("The work"))
	assert_false(said.contains("The way home"))


func test_a_whole_trip_has_three_parts_in_order() -> void:
	var sim := _sim({"distance_days": 2})
	var party := _send(sim, {"travel": 20, "main": 20, "return": 20})
	_debrief(sim, party)
	var headings: Array = (party.report["parts"] as Array).map(func(part: Dictionary) -> String: return part["heading"])
	assert_eq(headings, ["The way there", "The work", "The way home"])
	var said := H.said(sim, party.id)
	assert_lt(said.find("The way there"), said.find("The way home"), "the road out comes first")
	assert_string_contains(said.to_lower(), "fenn road", "each road part tells the road")


func test_without_layers_there_are_no_parts_and_no_questions() -> void:
	var sim := H.quiet_sim({}, [H.adventurer("a1", "Fighter", "D")])
	var party_id := H.post_and_dispatch(sim, ["a1"], 20)
	H.end_days_until(sim, sim.find_party(party_id).return_day)
	assert_true(sim.debrief(party_id)["ok"])
	assert_false(sim.find_party(party_id).report.has("parts"), "the report is as it always was")
	assert_false(H.said(sim, party_id).contains("The way there"))
	var offered: Array = sim.conversation_view(Simulation.debrief_key(party_id))["choices"].map(
		func(choice: Dictionary) -> String: return str(choice["id"]))
	assert_false(offered.has("ask_road"))
	assert_false(offered.has("ask_seen"))


func test_the_parts_are_drawn_from_the_debriefs_own_seed() -> void:
	var party := _party(_trip())
	assert_eq(_parts(party), _parts(party), "the same seed, the same words")


# --- Hazards: noticed or a surprise (DEB-2) ---------------------------------------------


func test_a_hazard_seen_is_told_as_noticing_by_whoever_saw_it() -> void:
	_mark()
	var trip := _trip()
	trip[0]["hazards"] = [_hazard("beasts", true, "a2")]
	trip[2]["hazards"] = [_hazard("wilderness", true, "a1")]
	var parts := _parts(_party(trip))
	assert_true(_texts(parts, LayerFit.TRAVEL).has("SEEN Bryn the beasts"))
	assert_true(_texts(parts, LayerFit.RETURN).has("SEEN I the bad country"), "the lead speaks for themselves")
	assert_false(_told(parts, "SEEN", LayerFit.MAIN))
	trip[0]["hazards"] = [_hazard("beasts", true)]
	assert_true(_texts(_parts(_party(trip)), LayerFit.TRAVEL).has("SEEN_TOGETHER the beasts"), "nobody's doing")


func test_a_hazard_unseen_is_told_as_a_surprise_with_its_line() -> void:
	_mark()
	var trip := _trip()
	trip[1]["hazards"] = [_hazard("undead", false)]
	var parts := _parts(_party(trip))
	assert_true(_texts(parts, LayerFit.MAIN).has(str(_data.hazard_lines["undead"])))
	assert_false(_told(parts, "SEEN"))
	assert_true(bool(parts[1]["told_hazard"]))
	var quiet := _parts(_party(_trip()))
	assert_false(_texts(quiet).has(str(_data.hazard_lines["undead"])), "never when it did not happen")
	assert_false(bool(quiet[1]["told_hazard"]))


func test_a_lead_who_would_lie_leaves_the_jobs_hidden_hazards_out() -> void:
	_mark()
	_data.tuning = _data.tuning.with_overrides(LIARS)
	_members[0] = _member("a1", "Tamsin Ferrow", {"temperament": {"honesty": 20}})
	var trip := _trip()
	trip[0]["hazards"] = [_hazard("beasts", true, "a2")]
	trip[1]["hazards"] = [_hazard("undead", true, "a3")]
	trip[1]["skill_notes"] = [_note("locks_and_devices", "covered", "a3", true, {"tag": "undead"}),
		_note("athletics", "covered", "a2", true, {"tag": "heavy_combat"})]
	var parts := _parts(_party(trip))
	assert_false(_told(parts, "SEEN Hal"), "the job's hazard is not told")
	assert_false(_told(parts, "COVERED Hal"), "nor what covered it")
	assert_true(_texts(parts).has("COVERED Bryn athletics the armed men"), "what the slip said is told")
	assert_true(_texts(parts).has("SEEN Bryn the beasts"), "and the road's own")
	assert_false(bool(parts[1]["told_hazard"]))


func test_an_honest_lead_telling_the_jobs_hazard_reports_it() -> void:
	var people := [H.adventurer("a1", "Fighter", "D", {"temperament": {"sociability": 90, "honesty": 90}}),
		H.adventurer("a2", "Cleric", "D", {"temperament": {"honesty": 90}})]
	var sim := _sim({"distance_days": 2, "hidden_hazards": ["arcane"]}, {}, people)
	var party := _send(sim, {"travel": 20, "main": 20, "return": 20})
	_debrief(sim, party)
	assert_true(bool(party.report["parts"][1]["told_hazard"]))
	assert_true((sim.quests["q1"] as Quest).hazards_reported, "told in the opening, as an answer would")


# --- Choices: each in their own voice (DEB-2) -------------------------------------------


func test_who_went_on_and_who_held_back_speak_for_themselves() -> void:
	_mark()
	var trip := _trip()
	trip[1]["hazards"] = [_hazard("undead", true, "a2", {"choice": Hazards.PUSHED_ON, "led": "a2",
		"held_back": ["a3"]})]
	var lines := _lines(_parts(_party(trip)), LayerFit.MAIN)
	assert_true(lines.has({"who": "", "text": "SPLIT Bryn Holt / Hal Dray"}), "the lead tells it")
	assert_true(lines.has({"who": "a2", "text": "LED"}), "who went on says so")
	assert_true(lines.has({"who": "a3", "text": "HELD_BACK"}), "and who held back")
	trip[1]["hazards"] = [_hazard("undead", true, "a2", {"choice": Hazards.PUSHED_ON, "led": "a1"})]
	lines = _lines(_parts(_party(trip)), LayerFit.MAIN)
	assert_true(lines.has({"who": "", "text": "PUSHED_ON I"}))
	assert_false(lines.any(func(line: Dictionary) -> bool: return line["text"] == "LED"), "the lead has said it")


func test_turning_back_is_told_and_no_choice_is_never_told() -> void:
	_mark()
	var trip := _trip()
	trip[1]["hazards"] = [_hazard("undead", true, "a2", {"choice": Hazards.TURNED_BACK})]
	var parts := _parts(_party(trip))
	assert_true(_texts(parts).has("TURNED_BACK"))
	assert_false(_told(parts, "LED") or _told(parts, "HELD_BACK") or _told(parts, "PUSHED_ON"))
	trip[1]["hazards"] = [_hazard("undead", true, "a2")]
	parts = _parts(_party(trip))
	for mark: String in ["TURNED_BACK", "PUSHED_ON", "SPLIT", "LED", "HELD_BACK"]:
		assert_false(_told(parts, mark), "no %s without a choice" % mark)


# --- Skills that made the difference (DEB-3) --------------------------------------------


func test_a_skill_is_told_only_when_it_made_the_difference() -> void:
	_mark()
	var trip := _trip()
	trip[0]["skill_notes"] = [_note("survival", "road", "a2"), _note("athletics", "speed", "a3", true, {"slowed": true}),
		_note("lore", "morale", "a1")]
	trip[1]["skill_notes"] = [_note("athletics", "covered", "a2", true, {"tag": "heavy_combat"}),
		_note("lore", "softened", "a3", true, {"tag": "arcane"})]
	trip[2]["skill_notes"] = [_note("lore", "morale", "a1"), _note("survival", "road", "a3", false)]
	var parts := _parts(_party(trip))
	var travel := _texts(parts, LayerFit.TRAVEL)
	assert_true(travel.has("ROAD_FOUND Bryn"))
	assert_true(travel.has("SLOWED Hal"), "whose Athletics slowed the party")
	assert_true(travel.has("MORALE I"))
	var work := _texts(parts, LayerFit.MAIN)
	assert_true(work.has("COVERED Bryn athletics the armed men"))
	assert_true(work.has("SOFTENED Hal lore the magic in it"))
	var home := _texts(parts, LayerFit.RETURN)
	assert_false(home.has("MORALE I"), "the tales are told once")
	assert_false(_told(parts, "ROAD_FOUND Hal"), "a skill that changed nothing is not told")


func test_no_skill_is_told_when_nothing_was_decided() -> void:
	_mark()
	var trip := _trip()
	trip[0]["skill_notes"] = [_note("survival", "road", "a2", false), _note("athletics", "speed", "a3", true),
		_note("athletics", "speed", "a2", false, {"slowed": true})]
	trip[1]["skill_notes"] = [_note("athletics", "covered", "a2", false, {"tag": "heavy_combat"}),
		_note("lore", "softened", "", true, {"tag": "arcane"})]
	var parts := _parts(_party(trip))
	for mark: String in ["ROAD_FOUND", "SLOWED", "MORALE", "COVERED", "SOFTENED"]:
		assert_false(_told(parts, mark), "no %s" % mark)


func test_tales_are_told_only_when_they_kept_spirits_up() -> void:
	_data.tuning = _data.tuning.with_overrides({"lore.morale_per_point_per_road_layer": 2, "sheet.field_min": -3})
	for rating: int in [2, -2]:
		var members: Array[Adventurer] = [_member("a1", "Tamsin Ferrow", {"field_skills": {"lore": rating}})]
		var layer := {"fit": {"pools": {"lore": rating}}, "skill_notes": []}
		Resolver._lore(layer, members, _data)
		var note: Dictionary = layer["skill_notes"][0]
		assert_eq(str(note["lead"]), "a1")
		assert_eq(bool(note["decided"]), rating > 0, "Lore %d" % rating)


func test_a_skill_decided_a_layer_when_its_points_cross_a_tier() -> void:
	var tiers := _data.tuning.tiers()
	var layer := {"fit": {"raw": 60.0}, "roll": 40, "margin": 20}
	assert_false(DebriefLayers._changes_tier(layer, 4.0, tiers, _data.tuning), "16 is still a clean success")
	assert_true(DebriefLayers._changes_tier(layer, 6.0, tiers, _data.tuning), "14 is a costly success")
	assert_true(DebriefLayers._changes_tier(layer, -20.0, tiers, _data.tuning), "a gap softened counts the other way")


func test_the_top_contributor_is_the_best_rated_or_for_a_pool_below_nothing_the_worst() -> void:
	var by_id := {}
	for adventurer: Adventurer in [_member("a1", "A", {"field_skills": {"athletics": 1}}),
			_member("a2", "B", {"field_skills": {"athletics": 3}}), _member("a3", "C", {"field_skills": {"athletics": -2}})]:
		by_id[adventurer.id] = adventurer
	assert_eq(DebriefLayers.top(["a1", "a2", "a3"], "athletics", 2, by_id, _data), "a2")
	assert_eq(DebriefLayers.top(["a1", "a2", "a3"], "athletics", -1, by_id, _data), "a3", "who slowed them")
	assert_eq(DebriefLayers.top([], "athletics", 2, by_id, _data), "")


func test_who_saw_it_is_whoever_covers_it_best_or_else_notices_best() -> void:
	var watcher := _member("a2", "Bryn Holt", {"field_skills": {"perception": 3}})
	var keeper := _member("a3", "Hal Dray", {"skills": {"arcane": 2}})
	var standing: Array[Adventurer] = [_members[0], watcher, keeper]
	assert_eq(DebriefLayers.seer("arcane", standing, _data), "a3", "covering it beats noticing it")
	assert_eq(DebriefLayers.seer("flying", standing, _data), "a2")
	assert_eq(DebriefLayers.seer("flying", [_members[0]] as Array[Adventurer], _data), "", "nobody's doing")


# --- Herbs, treatment and gear (DEB-3) --------------------------------------------------


func test_herbs_found_and_field_treatment_are_told_with_who_did_it() -> void:
	_mark()
	var trip := _trip()
	trip[0]["found"] = [{"skill": "survival", "item": "gathered_herbs", "by": "a2"}]
	var party := _party(trip)
	party.medicine = {"treated": [
		{"layer": LayerFit.MAIN, "by": "a2", "item": Medicine.FIELD, "on": "a3", "did": Medicine.DRESS},
		{"layer": LayerFit.RETURN, "by": "a3", "item": Medicine.FIELD, "on": "a3", "did": Medicine.HEAL_HURT},
		{"layer": LayerFit.RETURN, "by": "a2", "item": "field_dressings", "on": "a1", "did": Medicine.DRESS}]}
	var parts := _parts(party)
	assert_true(_texts(parts, LayerFit.TRAVEL).has("FOUND Bryn"))
	assert_true(_texts(parts, LayerFit.MAIN).has("TREATED dress Bryn Hal"))
	var home := _texts(parts, LayerFit.RETURN)
	assert_true(home.has("TREATED heal_hurt Hal themselves"))
	assert_true(home.has("We bound me up with the dressings on the way home."), "the lead, of themselves")
	var quiet := _parts(_party(_trip()))
	assert_false(_told(quiet, "FOUND") or _told(quiet, "TREATED"), "never when it did not happen")


func test_gear_is_told_where_it_helped_and_what_was_never_needed_at_the_end() -> void:
	_mark()
	var trip := _trip()
	trip[1]["gear_used"] = [{"item": "silvered_blade", "tag": "undead", "did": "bonus", "spent": false, "id": ""},
		{"item": "guild_shield", "tag": "", "did": "soak", "spent": false, "id": "a2"},
		{"item": "guild_shield", "tag": "", "did": "soak", "spent": false, "id": "a1"}]
	var kit: Array[String] = ["silvered_blade", "guild_shield", "boar_spear"]
	var parts := _parts(_party(trip, kit))
	var work := _texts(parts, LayerFit.MAIN)
	assert_true(work.has("GEAR_HELPED silvered blade"))
	assert_true(work.has("SOAK Bryn's armour"))
	assert_true(work.has("SOAK my armour"))
	assert_eq(_texts(parts, LayerFit.RETURN).filter(func(text: String) -> bool: return text.begins_with("GEAR_UNUSED")),
		["GEAR_UNUSED boar spear"], "the last part tells what never helped")
	assert_false(_told(parts, "GEAR_UNUSED", LayerFit.MAIN))
	var bare := _parts(_party(_trip()))
	assert_false(_told(bare, "GEAR") or _told(bare, "SOAK"), "no kit, nothing to tell")


# --- The road (DEB-4) -------------------------------------------------------------------


func test_each_road_part_tells_the_road_by_its_tier() -> void:
	_mark()
	var trip := [_layer(LayerFit.TRAVEL, "hard_going"), _layer(LayerFit.MAIN, "retreat"),
		_layer(LayerFit.RETURN, "costly_success")]
	var parts := _parts(_party(trip))
	assert_eq(_texts(parts, LayerFit.TRAVEL)[0], "ROAD travel hard_going The north road")
	assert_eq(_texts(parts, LayerFit.RETURN)[0], "ROAD return costly_success The north road")
	assert_false(_told(parts, "ROAD", LayerFit.MAIN), "the work is not the road")


func test_what_followed_them_home_is_told_with_how_the_fight_went() -> void:
	_mark()
	var trip := _trip()
	trip[2]["encounter"] = {"tag": "heavy_combat", "from": ReturnTrouble.FROM_QUEST, "line": "They came after us."}
	trip[2]["hazards"] = [_hazard("heavy_combat", true, "a2")]
	var home := _texts(_parts(_party(trip)), LayerFit.RETURN)
	assert_eq(home, ["They came after us.", "SEEN Bryn the armed men", "FOUGHT clean_success"] as Array[String])
	trip[2]["hazards"] = [_hazard("heavy_combat", false)]
	home = _texts(_parts(_party(trip)), LayerFit.RETURN)
	assert_eq(home, ["They came after us.", "FOUGHT clean_success"] as Array[String], "the line is the surprise")


# --- Words only (14.3) ------------------------------------------------------------------


## Every line of the words, the about field aside.
func _all_lines(value: Variant, into: Array[String]) -> void:
	if value is String:
		into.append(value)
	elif value is Array:
		for each: Variant in value:
			_all_lines(each, into)
	elif value is Dictionary:
		for key: Variant in value:
			if str(key) != "about":
				_all_lines(value[key], into)


func _plain(text: String) -> String:
	var problems: Array[String] = []
	var number := RegEx.create_from_string("[0-9]")
	if number.search(text) != null:
		problems.append("a number")
	var words := RegEx.create_from_string("[a-z]+")
	for found: RegExMatch in words.search_all(text.to_lower()):
		if NEVER.has(found.get_string()):
			problems.append(found.get_string())
	var letter := RegEx.create_from_string("\\b[FEDCBAS]-")
	if letter.search(text) != null:
		problems.append("a rank letter")
	return ", ".join(problems)


func test_no_line_names_a_fit_a_roll_or_a_rank() -> void:
	var lines: Array[String] = []
	_all_lines(_data.debrief_layers, lines)
	assert_gt(lines.size(), 100)
	for text: String in lines:
		assert_eq(_plain(text), "", text)
	var trip := _trip()
	trip[0]["hazards"] = [_hazard("beasts", true, "a2", {"choice": Hazards.PUSHED_ON, "led": "a2", "held_back": ["a3"]})]
	trip[0]["skill_notes"] = [_note("survival", "road", "a2"), _note("athletics", "speed", "a3", true, {"slowed": true})]
	trip[1]["hazards"] = [_hazard("undead", false)]
	trip[1]["skill_notes"] = [_note("athletics", "covered", "a2", true, {"tag": "heavy_combat"})]
	trip[2]["encounter"] = {"tag": "heavy_combat", "from": ReturnTrouble.FROM_QUEST, "line": "They came after us."}
	trip[2]["hazards"] = [_hazard("heavy_combat", true)]
	for seed: String in ["a", "b", "c", "d"]:
		for text: String in _texts(DebriefLayers.parts(_party(trip, ["boar_spear"] as Array[String]), _quest, _members,
				_data, seed)):
			assert_eq(_plain(text), "", text)
			assert_false(text.contains("{"), "every placeholder filled: " + text)


func test_the_words_are_checked_when_the_data_loads() -> void:
	assert_eq(DebriefLayers.validate(_data), [] as Array[String])
	var words := _data.debrief_layers.duplicate(true)
	words["road"]["travel"].erase("ambushed")
	words["fought"]["retreat"] = []
	words["seen"] = ["{who} saw it."]
	words["spare"] = []
	_data.debrief_layers = words
	var problems := DebriefLayers.validate(_data)
	assert_true(problems.has("debrief_layers.json's road.travel.ambushed has no lines."), str(problems))
	assert_true(problems.has("debrief_layers.json's fought.retreat has no lines."), str(problems))
	assert_true(problems.has("debrief_layers.json has an unknown field, spare."), str(problems))
	assert_true(problems.any(func(problem: String) -> bool: return problem.contains("{who}")), str(problems))


# --- The two questions (DEB-5) ----------------------------------------------------------


func test_how_was_the_road_answers_from_the_road_layers_only() -> void:
	_mark()
	var rng := RandomNumberGenerator.new()
	var trip := [_layer(LayerFit.TRAVEL, "swift"), _layer(LayerFit.MAIN, "triumph"), _layer(LayerFit.RETURN, "triumph")]
	assert_eq(DebriefLayers.road_answer(_party(trip), _quest, _members, _data, rng, _members[0]),
		"ROAD travel swift The north road ROAD return triumph The north road")
	var turned := [_layer(LayerFit.TRAVEL, "turned_back")]
	assert_eq(DebriefLayers.road_answer(_party(turned), _quest, _members, _data, rng, _members[0]),
		"ROAD travel turned_back The north road", "only the road walked")
	var in_town := _party(trip)
	in_town.road_id = ""
	assert_eq(DebriefLayers.road_answer(in_town, _quest, _members, _data, rng, _members[0]), "")


func test_a_teller_who_would_lie_blames_the_road_for_a_job_that_went_wrong() -> void:
	_mark()
	_data.tuning = _data.tuning.with_overrides(LIARS)
	var liar := _member("a1", "Tamsin Ferrow", {"temperament": {"honesty": 20}})
	var rng := RandomNumberGenerator.new()
	var failed := _party(_trip())
	failed.tier = {"id": "retreat", "completed": false}
	var blamed := DebriefLayers.road_answer(failed, _quest, _members, _data, rng, liar)
	assert_false(blamed.contains("ROAD"))
	assert_string_contains(blamed.to_lower(), "north road")
	assert_string_contains(DebriefLayers.road_answer(_party(_trip()), _quest, _members, _data, rng, liar), "ROAD",
		"a job done needs no excuse")


func test_did_anyone_see_it_coming_answers_from_the_layer_it_was_seen_in() -> void:
	var rng := RandomNumberGenerator.new()
	var trip := _trip()
	trip[0]["hazards"] = [_hazard("beasts", true, "a2")]
	trip[1]["hazards"] = [_hazard("undead", true, "a3")]
	var said := DebriefLayers.seen_answer(_party(trip), _members, _data, rng, _members)
	assert_eq(str(said["answerer"]), "a2", "who saw it answers")
	assert_string_contains(str(said["text"]), "the beasts on the road out")
	assert_false(bool(said["of_the_job"]))
	said = DebriefLayers.seen_answer(_party(trip), _members, _data, rng, [_members[0], _members[2]])
	assert_ne(str(said["answerer"]), "a2", "the dead do not answer")
	assert_string_contains(str(said["text"]), "Bryn", "but are named")


func test_nobody_saw_it_coming_tells_the_surprise_and_a_liar_sees_nothing() -> void:
	var rng := RandomNumberGenerator.new()
	var trip := _trip()
	trip[1]["hazards"] = [_hazard("undead", false)]
	var said := DebriefLayers.seen_answer(_party(trip), _members, _data, rng, _members)
	assert_string_contains(str(said["text"]), str(_data.hazard_lines["undead"]))
	assert_true(bool(said["of_the_job"]))
	_data.tuning = _data.tuning.with_overrides(LIARS)
	var liar := _member("a1", "Tamsin Ferrow", {"temperament": {"honesty": 20}})
	said = DebriefLayers.seen_answer(_party(trip), [liar], _data, rng, [liar])
	assert_false(str(said["text"]).contains(str(_data.hazard_lines["undead"])))
	assert_true(_data.debrief_layers["answers"]["seen_nothing"].has(str(said["text"])))
	said = DebriefLayers.seen_answer(_party(_trip()), _members, _data, rng, _members)
	assert_true(_data.debrief_layers["answers"]["nothing_met"].has(str(said["text"])), "nothing met")


func test_the_two_questions_are_asked_once_each_at_the_desk() -> void:
	var people := [H.adventurer("a1", "Fighter", "D", {"temperament": {"sociability": 90, "honesty": 20}}),
		H.adventurer("a2", "Cleric", "D", {"temperament": {"honesty": 90}, "field_skills": {"perception": 3}})]
	var sim := _sim({"distance_days": 2, "hidden_hazards": ["arcane"]}, LIARS, people)
	H.post(sim, "q1", "D", 2)
	H.force_margins(sim, "q1", ["a1", "a2"], {"travel": 20, "main": 20, "return": 20})
	H.force_discovery(sim, {"main": true})
	H.force_push_on(sim, {"main": true})
	var party := sim.find_party(int(H.send(sim, "q1", ["a1", "a2"])["party_id"]))
	_debrief(sim, party)
	var key := Simulation.debrief_key(party.id)
	assert_false((sim.quests["q1"] as Quest).hazards_reported, "the lead kept it quiet")
	H.ask(sim, party.id, ["ask_road"])
	var lines: Array = sim.conversation_view(key)["transcript"]
	assert_eq(str(lines[lines.size() - 1]["name"]), "Adventurer a1", "the lead tells the road")
	assert_string_contains(str(lines[lines.size() - 1]["text"]).to_lower(), "fenn road")
	H.ask(sim, party.id, ["ask_seen"])
	lines = sim.conversation_view(key)["transcript"]
	assert_eq(str(lines[lines.size() - 1]["name"]), "Adventurer a2", "who saw it answers")
	assert_string_contains(str(lines[lines.size() - 1]["text"]), "at the job")
	assert_true((sim.quests["q1"] as Quest).hazards_reported, "and owns up to it")
	var offered: Array = sim.conversation_view(key)["choices"].map(func(choice: Dictionary) -> String: return choice["id"])
	assert_false(offered.has("ask_road") or offered.has("ask_seen"), "each asked once")
