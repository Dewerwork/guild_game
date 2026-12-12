extends RefCounted
## Shared set-up for the tests. Not a test script itself (no "test_" prefix).
##
## Tests read the brief's starting numbers from tests/fixtures/tuning_brief.json
## rather than data/tuning.json, so tuning the game never breaks them.
## test_data.gd checks that both files have the same keys.

const FIXTURE_TUNING := "res://tests/fixtures/tuning_brief.json"
const CLASSES := "res://data/classes.json"

## Overrides that make exactly one slip arrive each morning.
const ONE_SLIP_A_DAY := {"intake.min_slips_per_day": 1, "intake.max_slips_per_day": 1}
## Overrides that keep tradespeople and adventurers away from the counter, for
## tests about something else.
const QUIET := {"trade.visit_chance_percent": 0, "work_requests.chance_percent": 0}

## A tradesperson made for tests: buys salvage at full price and arms at half,
## and sells a silvered blade, a healing draught, and (only to friends) a longbow.
const TEST_TRADER := {
	"id": "t1",
	"name": "Test Trader",
	"trade": "smith",
	"standing": 50,
	"buys": {"salvage": 100, "arms": 50},
	"sells": [
		{"item": "silvered_blade", "min_standing": 0},
		{"item": "healing_draught", "min_standing": 0},
		{"item": "yew_longbow", "min_standing": 80},
	],
	"greetings": {"warm": ["Warm hello."], "friendly": ["Friendly hello."], "cool": ["Cool hello."], "wary": ["Wary hello."]},
}


static func brief_tuning(overrides: Dictionary = {}) -> Tuning:
	return Tuning.from_file(FIXTURE_TUNING).with_overrides(overrides)


## The real classes, quests, and adventurers, with the brief's tuning.
static func content_data(overrides: Dictionary = {}) -> GameData:
	var data := GameData.load_files(
		CLASSES,
		GameData.QUESTS_DIR,
		"res://data/adventurers.json",
		FIXTURE_TUNING)
	data.tuning = data.tuning.with_overrides(overrides)
	return data


## The real classes and talents with quests and adventurers made for one test.
## extras may replace the items or traders (see GameData.from_parts).
static func custom_data(quest_list: Array, adventurer_list: Array, overrides: Dictionary = {},
		extras: Dictionary = {}) -> GameData:
	var classes_doc: Dictionary = GameData.read_json(CLASSES)
	var data := GameData.from_parts(classes_doc, quest_list, adventurer_list, brief_tuning(overrides), {}, extras)
	data.talents = GameData.read_talents("res://data/talents.json")
	return data


static func quest(id: String, fields: Dictionary = {}) -> Dictionary:
	var out := {
		"id": id,
		"title": "Test quest " + id,
		"client_text": "A quest made for a test.",
		"claimed_rank": "D",
		"true_rank": "D",
		"visible_tags": ["undead"],
		"hidden_hazards": [],
		"party_size": 1,
		"distance_days": 1,
		"work_days": 1,
		"reward": 400,
		"deadline_days": null,
	}
	out.merge(fields, true)
	return out


static func adventurer(id: String, cls: String, rank: String, fields: Dictionary = {}) -> Dictionary:
	var out := {
		"id": id,
		"name": "Adventurer " + id,
		"class": cls,
		"true_rank": rank,
		"claimed_rank": rank,
		"greetings": ["Hello."],
		"goodbyes": ["Goodbye."],
		"facts": [{"id": id + ".story", "kind": "trade", "privacy": "open", "brief": "said hm", "tell": ["Hm."]}],
	}
	out.merge(fields, true)
	return out


## Someone who walks in to sign up on the given day, with just enough of a
## character sheet for the sign-up desk.
static func applicant(id: String, cls: String, rank: String, day: int = 1, fields: Dictionary = {}) -> Dictionary:
	var out := adventurer(id, cls, rank, {
		"class_claimed": cls,
		"class_best": cls,
		"arrives_day": day,
		"people": "Human",
		"age": 25,
		"loyalty": 50,
		"morale": 50,
		"about": {"description": "An applicant made for a test."},
		"sign_up": {
			"patience": 6,
			"pitch": ["I'm %s. I'd like to sign on." % id],
			"experience": ["Some work here and there."],
			"motivation": ["The pay."],
			"limits": ["Nothing."],
		},
	})
	out.erase("class")
	out.merge(fields, true)
	return out


## Queues the roll that gives the wanted margin for this party on this quest.
static func force_margin(sim: Simulation, quest_id: String, member_ids: Array, margin: int) -> void:
	var fit := int(sim.debug_fit_preview(quest_id, member_ids)["fit"])
	var roll := fit - margin
	if roll < sim.tuning.get_int("roll.min") or roll > sim.tuning.get_int("roll.max"):
		push_error("Test set-up needs roll %d for margin %d at fit %d, outside the roll range." % [roll, margin, fit])
	sim.forced_rolls.append(roll)


## Queues the rolls for the next party sent (quest resolution 5.7):
## {"travel": n, "main": n, "return": n}, any of them. The main roll goes on
## forced_rolls, as force_margin's does; the road's on forced_layer_rolls.
static func force_layer_rolls(sim: Simulation, rolls: Dictionary) -> void:
	var road := {}
	for key: Variant in rolls:
		if str(key) == "main":
			sim.forced_rolls.append(int(rolls[key]))
		else:
			road[str(key)] = int(rolls[key])
	sim.forced_layer_rolls.append(road)


## Forces each layer's margin for the party about to be sent on quest_id:
## {"travel": m, "main": m, "return": m}, any of them, with layers on. Each
## layer's fit is worked out as the resolver will: exactly, when the road out
## is Swift or Smooth (Hard going tires someone) and nobody is hurt before the
## way home; otherwise the later margins are near what was asked.
static func force_margins(sim: Simulation, quest_id: String, member_ids: Array, margins: Dictionary,
		kit_uids: Array = []) -> void:
	var quest: Quest = sim.quests[quest_id]
	var members: Array[Adventurer] = []
	for member_id: Variant in member_ids:
		members.append(sim.find_adventurer(str(member_id)))
	var kit: Array[String] = []
	for uid: int in Journeys.kit_uids(kit_uids):
		kit.append(str(sim.find_stored(uid)["item"]))
	var ctx := sim._resolve_context(quest, members, kit, Talents.combine(members, sim.data), 0)
	var road := Roads.for_quest(quest, sim.data)
	var so_far := {"carried": Journeys.carried_items(sim, Journeys.pairing(member_ids, kit_uids)), "spent": {},
		"fates": {}, "fatigue": {}, "main_bonus": 0}
	var rolls := {}
	if margins.has("travel") and not road.is_empty():
		rolls["travel"] = int(LayerFit.breakdown(LayerFit.TRAVEL, ctx, road, so_far)["fit"]) - int(margins["travel"])
		var tier := Outcome.tier_in(sim.tuning.get_list("tiers_travel"), int(margins["travel"]))
		so_far["main_bonus"] = int(tier.get("main_bonus", 0))
	if margins.has("main"):
		rolls["main"] = int(LayerFit.breakdown(LayerFit.MAIN, ctx, road, so_far)["fit"]) - int(margins["main"])
	so_far["main_bonus"] = 0
	if margins.has("return") and not road.is_empty():
		rolls["return"] = int(LayerFit.breakdown(LayerFit.RETURN, ctx, road, so_far)["fit"]) - int(margins["return"])
	force_layer_rolls(sim, rolls)


## Fixes whether the next party sent sees the hidden hazards in each layer
## (Hazards.meet), with hazards on: {"travel": bool, "main": bool, "return":
## bool}, any of them, for every hazard in that layer. Call it after
## force_layer_rolls or force_margins for the same party, if any: it joins
## the rolls queued last.
static func force_discovery(sim: Simulation, layers: Dictionary) -> void:
	_last_layer_rolls(sim)["discover"] = layers.duplicate()


## Fixes whether the next party sent pushes on from a hazard it saw and cannot
## cover, in each layer: {"travel": bool, ...}; and, when it would turn back
## and a heroic member goes on anyway, who follows: {member id: bool}. As
## force_discovery, it joins the rolls queued last.
static func force_push_on(sim: Simulation, layers: Dictionary, follow: Dictionary = {}) -> void:
	var rolls := _last_layer_rolls(sim)
	rolls["push"] = layers.duplicate()
	rolls["follow"] = follow.duplicate()


## Fixes whether something follows the next party sent home (ReturnTrouble),
## with return trouble on; what follows is still drawn. As force_discovery,
## it joins the rolls queued last.
static func force_encounter(sim: Simulation, follows: bool) -> void:
	_last_layer_rolls(sim)["encounter"] = follows


static func _last_layer_rolls(sim: Simulation) -> Dictionary:
	if sim.forced_layer_rolls.is_empty():
		sim.forced_layer_rolls.append({})
	return sim.forced_layer_rolls[sim.forced_layer_rolls.size() - 1]


## A sim with one quest and the given adventurers. The quest's slip arrives on day 1.
static func single_quest_sim(quest_fields: Dictionary, adventurer_list: Array, overrides: Dictionary = {},
		extras: Dictionary = {}) -> Simulation:
	var all_overrides := ONE_SLIP_A_DAY.duplicate()
	all_overrides.merge(overrides, true)
	var data := custom_data([quest("q1", quest_fields)], adventurer_list, all_overrides, extras)
	return Simulation.new(data, 1)


## Like single_quest_sim, with nobody else coming to the counter.
static func quiet_sim(quest_fields: Dictionary, adventurer_list: Array, overrides: Dictionary = {},
		extras: Dictionary = {}) -> Simulation:
	var all_overrides := QUIET.duplicate()
	all_overrides.merge(overrides, true)
	return single_quest_sim(quest_fields, adventurer_list, all_overrides, extras)


## Puts an item in the sim's armoury and returns its uid.
static func stock(sim: Simulation, item_id: String) -> int:
	sim._store(item_id)
	sim.changed()  # changed directly, not by an action: tell the view cache
	return int(sim.armoury[sim.armoury.size() - 1]["uid"])


## The uid of the first item of this kind in store, or -1.
static func stored_uid(sim: Simulation, item_id: String) -> int:
	for entry: Dictionary in sim.armoury:
		if entry["item"] == item_id and int(entry["lent"]) == 0 and not entry["lost"]:
			return int(entry["uid"])
	return -1
## Sees an applicant, files them as the given class and rank, and signs them:
## the shortest way through the sign-up desk.
static func sign(sim: Simulation, adventurer_id: String, cls: String, rating: String) -> Dictionary:
	sim.see_applicant(adventurer_id)
	sim.set_sign_up(adventurer_id, "class", cls)
	sim.set_sign_up(adventurer_id, "rating", rating)
	return sim.sign_up(adventurer_id)


## Sees the client, rates the quest, sets the party size, takes the client's
## first offer and posts it: the shortest way through the front desk.
static func post(sim: Simulation, quest_id: String, rating: String, party_size: int = 1) -> Dictionary:
	var key := Simulation.intake_key(quest_id)
	sim.see_client(quest_id)
	sim.set_form(quest_id, "rating", rating)
	sim.set_form(quest_id, "party_size", party_size)
	sim.choose(key, "talk_fee")
	sim.choose(key, "accept_fee")
	return sim.post_quest(quest_id)


## Posts a quest and pins its slip to the board, where adventurers can ask
## for it (L4).
static func post_and_pin(sim: Simulation, quest_id: String, rating: String, party_size: int = 1) -> Dictionary:
	var result := post(sim, quest_id, rating, party_size)
	if result["ok"]:
		sim.pin_quest(quest_id)
	return result


## Posts q1, forces the margin, and dispatches the party. Returns the party id.
static func post_and_dispatch(sim: Simulation, member_ids: Array, margin: int, kit_uids: Array = []) -> int:
	post(sim, "q1", "D")
	force_margin_with_kit(sim, "q1", member_ids, margin, kit_uids)
	return int(send(sim, "q1", member_ids, kit_uids)["party_id"])


## Offers the quest to the party and, if all agree, dispatches them: what
## dispatch() alone did before L5. A refusal comes back as dispatch used to
## give it: {"ok": false, "error": "<name> won't go: “<line>”", "refused_by",
## "reason", "person"}, for the first who said no.
static func send(sim: Simulation, quest_id: String, member_ids: Array, kit_uids: Array = []) -> Dictionary:
	var offered := sim.offer(quest_id, member_ids, kit_uids)
	if not offered["ok"]:
		return offered
	if not offered["all_agree"]:
		for answer: Dictionary in offered["answers"]:
			if not answer["agrees"]:
				var who := sim.find_adventurer(str(answer["id"]))
				return {"ok": false, "error": "%s won't go: “%s”" % [who.name, answer["line"]],
					"refused_by": str(answer["id"]), "reason": str(answer["reason"]), "person": str(answer["person"])}
	return sim.dispatch(quest_id, member_ids, kit_uids)


## force_margin for a party that will carry this kit.
static func force_margin_with_kit(sim: Simulation, quest_id: String, member_ids: Array, margin: int, kit_uids: Array) -> void:
	var fit := int(sim.debug_fit_preview(quest_id, member_ids, kit_uids)["fit"])
	sim.forced_rolls.append(fit - margin)


static func end_days(sim: Simulation, count: int) -> void:
	for i: int in range(count):
		sim.end_day()


static func end_days_until(sim: Simulation, day: int) -> void:
	while sim.calendar.day < day and not sim.campaign_over:
		sim.end_day()


## Gives a sim built from custom data the real default reactions from
## adventurers.json, for tests about how events move spirits. Returns the sim.
static func with_reactions(sim: Simulation) -> Simulation:
	sim.data.default_reactions = GameData.read_json("res://data/adventurers.json")["default_reactions"]
	return sim


## Gives a sim built from custom data the real lines anyone may say at the
## desk (default_voice), for conversations that draw on them.
static func with_voice(sim: Simulation) -> Simulation:
	sim.data.default_voice = GameData.read_json("res://data/adventurers.json")["default_voice"]
	return sim


# --- Debriefs and haggles -------------------------------------------------------------


## Says each choice in turn in a conversation, opening the debrief's menus on
## the way: "ask_rank" goes by "about_job" first. key may be a party id.
## Returns the last result.
static func ask(sim: Simulation, key: Variant, choice_ids: Array) -> Dictionary:
	var talk_key := _talk_key(key)
	var result := {}
	for choice_id: Variant in choice_ids:
		_open_menu_for(sim, talk_key, str(choice_id))
		result = sim.choose(talk_key, str(choice_id))
	return result


## Every line said so far in a conversation, as minutes ("Name: “words”").
static func said(sim: Simulation, key: Variant) -> String:
	return Debrief.minutes(sim.conversation_view(_talk_key(key)).get("transcript", []))


## Asks a debriefed party every question on offer about the job and the
## party, and returns everything said.
static func ask_everything(sim: Simulation, party_id: int) -> String:
	var key := Simulation.debrief_key(party_id)
	for menu: String in ["about_job", "about_party"]:
		if not _offered(sim, key, menu):
			continue
		sim.choose(key, menu)
		while true:
			var asks: Array = sim.conversation_view(key)["choices"].filter(
				func(choice: Dictionary) -> bool: return str(choice["id"]).begins_with("ask_"))
			if asks.is_empty():
				break
			sim.choose(key, str(asks[0]["id"]))
		for back: String in ["back_job", "back_party"]:
			if _offered(sim, key, back):
				sim.choose(key, back)
	return said(sim, key)


## Makes a case in a haggle, then strikes the middle of the first zone of the
## given kind ("big" or "small"), or a gap for "miss". Opens the debrief's
## haul menu and names the price first if need be. Returns the strike's result.
static func haggle(sim: Simulation, key: Variant, argument: String, kind: String) -> Dictionary:
	var talk_key := _talk_key(key)
	if _bargain_of(sim, talk_key) == null:
		ask(sim, talk_key, ["talk_price"])
	ask(sim, talk_key, ["arg_" + argument])
	var bargain := _bargain_of(sim, talk_key)
	if bargain == null or bargain.phase != Bargain.STRIKE:
		return {"ok": false, "error": "no strike due"}
	var at := bargain.gap() if kind == "miss" else bargain.middle_of(kind)
	return sim.haggle_strike(talk_key, at)


static func _bargain_of(sim: Simulation, key: String) -> Bargain:
	if key.begins_with("debrief:"):
		return sim.find_party(int(key.trim_prefix("debrief:"))).bargain
	if key.begins_with("trade:"):
		return sim.find_trader(key.trim_prefix("trade:")).bargain
	return null


static func _talk_key(key: Variant) -> String:
	if key is int:
		return Simulation.debrief_key(key)
	return str(key)


static func _offered(sim: Simulation, key: String, choice_id: String) -> bool:
	for choice: Dictionary in sim.conversation_view(key).get("choices", []):
		if choice["id"] == choice_id:
			return true
	return false


## In a debrief, goes to the menu a question lives in, if it is not showing.
static func _open_menu_for(sim: Simulation, key: String, choice_id: String) -> void:
	if not key.begins_with("debrief:") or _offered(sim, key, choice_id):
		return
	for back: String in ["back_job", "back_party", "back_loot"]:
		if _offered(sim, key, back):
			sim.choose(key, back)
	if choice_id in ["ask_road", "ask_seen"]:
		return  # asked at the hub
	var menu := "about_loot"
	if DebriefTalk.JOB_QUESTIONS.has(choice_id):
		menu = "about_job"
	elif choice_id in ["ask_self", "ask_get_on", "ask_spirits", "ask_kit"] or choice_id.begins_with("ask_member_"):
		menu = "about_party"
	if _offered(sim, key, menu):
		sim.choose(key, menu)


# --- Worst cases for the fit test (tests/test_ui_fit.gd) ------------------------

## A long, ordinary sentence to pad papers with.
const LONG_WORDS := "The north road was washed out past the mill, so we went round by the old quarry and lost a day to it, then another to the rain."


## Text of this many characters, in words.
static func long_text(characters: int) -> String:
	var out := ""
	while out.length() < characters:
		out += LONG_WORDS + " "
	return out.left(characters)


## The longest description on any of the cast's sheets.
static func longest_description(data: GameData) -> String:
	var best := ""
	for sheet: Dictionary in data.adventurers:
		var text := str(sheet.get("description", ""))
		if text.length() > best.length():
			best = text
	return best if not best.is_empty() else long_text(400)


## A conversation as conversation_view() shows it, padded to `lines` lines
## said and `topics` more topics to raise, from a real one.
static func padded_talk(talk: Dictionary, lines: int, topics: int) -> Dictionary:
	var out := talk.duplicate(true)
	var transcript: Array = out.get("transcript", [])
	var name := "Someone"
	for line: Dictionary in transcript:
		if str(line.get("speaker", "")) != "clerk" and not str(line.get("name", "")).is_empty():
			name = str(line["name"])
	while transcript.size() < lines:
		var theirs := transcript.size() % 2 == 0
		transcript.append({"can_recall": theirs, "index": transcript.size(), "name": name if theirs else "",
			"speaker": "adventurer" if theirs else "clerk", "text": LONG_WORDS, "aside": "(they look away)" if theirs else ""})
	out["transcript"] = transcript
	var choices: Array = out.get("choices", [])
	var headings := ["Them", "Work", "Quests", "People"]
	var goodbye: Array = choices.filter(func(c: Dictionary) -> bool: return str(c["id"]) == "goodbye")
	choices = choices.filter(func(c: Dictionary) -> bool: return str(c["id"]) != "goodbye")
	for i: int in range(topics):
		choices.append({"heading": headings[i % headings.size()], "id": "pad_topic_%d" % i, "more": false,
			"text": "\"The Long Business of the %d Drowned Bells at Sallow Fen\"" % i, "topic": true})
	choices.append_array(goodbye)
	out["choices"] = choices
	out["ended"] = false
	return out


## A condition as the file and the infirmary show it, from conditions.json.
static func condition_view(def: Dictionary, uid: int) -> Dictionary:
	var treatments: Array = (def.get("treatments", {}) as Dictionary).keys()
	return {"fitted": "", "id": str(def["id"]), "kind": str(def["kind"]), "lasting": def.get("heal_days") == null,
		"name": str(def["name"]), "note": str(def.get("note", "")), "severity": "Serious", "treated": [],
		"treatments": treatments, "uid": uid}


## The most conditions anyone can carry at once: one in each place, a hurt of
## the mind among them.
static func many_conditions(data: GameData) -> Array:
	var out: Array = []
	var places := {}
	var ids: Array = data.conditions.keys()
	ids.sort()
	for id: Variant in ids:
		var def: Dictionary = data.conditions[id]
		var place := str((def.get("places", ["body"]) as Array)[0])
		if places.has(place) or str(def["id"]) in ["hurt", "badly_hurt"]:
			continue
		places[place] = true
		out.append(condition_view(def, out.size() + 1))
	return out


## An adventurer's row in the hall at its longest: a long description and
## history, long notes, full kit, every condition, every order the file can
## show, and an exam history beside an unexamined rank.
static func worst_file_entry(entry: Dictionary, data: GameData) -> Dictionary:
	var out := entry.duplicate(true)
	out["description"] = longest_description(data)
	out["notes"] = long_text(2000)
	var history: Array = []
	for i: int in range(40):
		history.append({"condition": "badly hurt" if i % 3 == 0 else "unhurt", "day": i + 1,
			"outcome": "Costly success", "quest": "The Long Business of the Drowned Bells at Sallow Fen"})
	out["history"] = history
	out["kit"] = [{"item": "Aldric's militia sword", "state": "notched, needs seeing to"},
		{"item": "Old guild shield", "state": "dented"}, {"item": "Healing draught", "state": ""},
		{"item": "Yew longbow", "state": "string frayed"}]
	out["conditions"] = many_conditions(data)
	out["held"] = true
	out["signed_fit"] = false
	out["waiting_debrief"] = true
	out["in_bed"] = true
	out["examined"] = false
	out["certified"] = "A"
	out["petitioned"] = false
	out["rank_line"] = "D, unexamined"
	out["open_run"] = 0
	out["busy"] = false
	var exams: Array = []
	for i: int in range(6):
		exams.append({"day": i + 2, "rank": "DCBAAS"[i], "words": "passed well, with credit in every part",
			"signed_by": "Hugh Tallis", "run": 900 + i, "reexam": i % 2 == 0})
	out["exams"] = exams
	out["company"] = ["Odo Pell", "Tamsin Ferrow", "Sister Maelis", "Corvin Ashby", "Linna Kesh", "Ivo Kesh"]
	out["promises"] = [long_text(120), long_text(160), long_text(90)]
	var reports: Array = []
	for i: int in range(4):
		reports.append({"day": 10 + i, "title": "Assessment", "kind": "assessment", "by": "Sister Thole",
			"lines": [long_text(220), long_text(180), long_text(140), "M. Thole"]})
	out["reports"] = reports
	return out


## The view the worst file is opened against: the examiner's nominations open,
## her results on file waiting to be argued, and slots and coin to spare.
static func worst_file_view(view: Dictionary) -> Dictionary:
	var out := view.duplicate(true)
	var results: Array = []
	for i: int in range(6):
		results.append({"run_id": 900 + i, "argued": false})
	out["examiner"].merge({"announced": true, "open": true, "start_day": 24, "end_day": 28, "close_day": 22,
		"start_day_of_month": 24, "end_day_of_month": 28, "results": results, "nominations": []}, true)
	out["slots_left"] = 8
	out["desk_budget"] = 900
	return out


## An item as the stock ledger and a bill of sale list it.
static func item_view(data: GameData, item_id: String, uid: int, status: String) -> Dictionary:
	var def := data.item_def(item_id)
	return {"category": str(def.get("category", "")), "description": str(def.get("description", "")), "item": item_id,
		"kind": str(def.get("kind", "gear")), "name": str(def.get("name", item_id)), "price": 999, "offer": 999,
		"uid": uid, "wear": "worn" if uid % 3 == 0 else "sound", "in_store": status.is_empty(),
		"status": status if not status.is_empty() else "In store", "restores": def.get("restores", [])}


## Every item the data knows, some lent and some lost.
static func every_item(data: GameData) -> Array:
	var out: Array = []
	var ids: Array = data.items.keys()
	ids.sort()
	for i: int in range(ids.size()):
		var status := ""
		if i % 5 == 1:
			status = "With the party on \"The Long Business of the Drowned Bells at Sallow Fen\""
		elif i % 7 == 2:
			status = "Lost with the party on \"The Witch of Sallow Fen\""
		out.append(item_view(data, str(ids[i]), 500 + i, status))
	return out


## The tracking book at its fullest: ten parties away, each with news and
## someone gone after it.
static func worst_tracking() -> Array:
	var out: Array = []
	for i: int in range(10):
		out.append({"can_mark_dead": i % 2 == 0, "expected_return_day": 3, "id": 700 + i, "kind": "quest",
			"known_return_day": 0, "left_day": 1, "members": ["Sister Maelis", "Corvin Ashby", "Tamsin Ferrow", "Odo Pell"],
			"news": LONG_WORDS, "quest_id": "q%03d" % i, "quest_title": "The Long Business of the Drowned Bells at Sallow Fen",
			"searching": true, "status": "Missing" if i % 2 == 0 else "Overdue"})
	return out


## The longest scene in any of the cast's stories, their turning points
## included, as a story notice.
static func longest_story_notice(data: GameData) -> Dictionary:
	var best: Dictionary = {}
	var best_length := -1
	for sheet: Dictionary in data.adventurers:
		var beats: Array = (sheet.get("arc", []) as Array).duplicate()
		beats.append_array(Turns.of(data, str(sheet.get("id", ""))))
		for beat: Variant in beats:
			if not beat is Dictionary:
				continue
			var branches: Array = (beat as Dictionary).get("branches", [])
			for branch: int in range(-1, branches.size()):
				var lines: Array = []
				var length := 0
				for line: Variant in Story.opening_lines(beat, branch):
					var speaker := str((line as Dictionary).get("speaker", ""))
					lines.append({"name": str(sheet.get("name", "")) if speaker == "self" else ("Someone" if speaker == "other" else ""),
						"text": str(line["text"])})
					length += str(line["text"]).length()
				if length > best_length:
					best_length = length
					best = {"type": "story", "id": str(sheet.get("id", "")), "name": str(sheet.get("name", "")),
						"title": str((beat as Dictionary).get("title", "")), "lines": lines}
	return best


# --- Stamps (L3) ------------------------------------------------------------------


## The box a test asks for by the name of the button it replaced: "FormRank_D"
## and "FileRank_D" are the one rank box, "FormRank" and "FileRank".
static func box_name(asked: String) -> String:
	for prefix: String in ["FormRank_", "FileRank_"]:
		if asked.begins_with(prefix):
			return prefix.trim_suffix("_")
	return asked


## The stamp a test presses into a box: for a rank box asked for as
## "FormRank_D", the D stamp; for any other, the first stamp it takes.
static func stamp_for(box: Node, asked: String) -> String:
	if asked.begins_with("FormRank_") or asked.begins_with("FileRank_"):
		return asked.get_slice("_", 1)
	return str((box.get("stamps") as Array)[0])


## Whether a stamp box is one: tests treat it as they treated the button.
static func is_box(node: Node) -> bool:
	return node != null and node.is_in_group("stamp_boxes")


# --- Papers of several pages (UX rework) -----------------------------------------


## Turns a paper to the page a node on it lies on, as the clerk would before
## pressing it. The foot is put in its place now (a paper opened this frame
## has not shown it yet); the pages are not laid out here, since blocks made
## this frame have no size yet: on a paper not laid out, and for a node in
## the foot, nothing is turned. Returns the page, or -1.
static func turn_to_page_of(paper: Node, node: Node) -> int:
	if paper == null or node == null or paper.get("body") == null:
		return -1
	var body: Node = paper.get("body")
	paper.call("_arrange")
	var block := node
	while block != null and block.get_parent() != body:
		block = block.get_parent()
	if block == null:
		return -1
	var page := int(body.call("page_of", block))
	if page >= 0:
		paper.call("turn_to", page)
	return page


## Turns whichever paper a node lies on to the node's page (see
## turn_to_page_of). A node on no paper is left alone.
static func turn_to_see(node: Node) -> void:
	var paper := node.get_parent() if node != null else null
	while paper != null and not paper.is_in_group("papers"):
		paper = paper.get_parent()
	if paper != null:
		turn_to_page_of(paper, node)

