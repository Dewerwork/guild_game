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
		"res://data/quests.json",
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


## Posts q1, forces the margin, and dispatches the party. Returns the party id.
static func post_and_dispatch(sim: Simulation, member_ids: Array, margin: int, kit_uids: Array = []) -> int:
	post(sim, "q1", "D")
	force_margin_with_kit(sim, "q1", member_ids, margin, kit_uids)
	return int(sim.dispatch("q1", member_ids, kit_uids)["party_id"])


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
	var menu := "about_loot"
	if DebriefTalk.JOB_QUESTIONS.has(choice_id):
		menu = "about_job"
	elif choice_id in ["ask_self", "ask_get_on", "ask_spirits", "ask_kit"] or choice_id.begins_with("ask_member_"):
		menu = "about_party"
	if _offered(sim, key, menu):
		sim.choose(key, menu)
