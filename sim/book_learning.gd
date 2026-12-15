class_name BookLearning
extends RefCounted
## How the clerk's two books fill in (dispatch puzzle K5a; brief 10.4;
## bestiary-requirements 5 and 6, perils-book-requirements 5). Each source
## writes its own keys (Books.KEYS), so the player can tell why a line
## appeared, and nothing about a job's creature or peril is written until a
## debrief confirms which it was: a client who named the wrong one never
## writes a wrong line.
##
##   debriefed (the debrief): the levels, counting and stake (tags and
##     calls_for) and books.debrief_signs signs, the client's first, in the
##     party's lead's name; the client's folk name and the count (group) or
##     how far it ran, in the client's; with the job done and every line
##     covered, the look-alikes and every part; each part brought home, its
##     line. A rare entry has what an uncommon copy prints after its first
##     debrief, and everything after books.rare_debriefs.
##   traded: a part bought from or sold to a trader, its line and
##     books.trader_signs signs, in each entry that has the part.
##   buy_page (an action): the Collegium's copied page, every key of one
##     entry, from a trader whose record sells pages ("pages": true), at
##     books.collegium_page for its rarity; a rare page only from clerk rank
##     books.rare_page_rank.
##
## Scouting and hall talk write nothing yet: no custom quest is aimed at a
## creature, and the hall's talk carries no creature to name (K-36).

## Where an entry's debriefs are counted, beside its keys in books_known.
const DEBRIEFS := "debriefs"


## After a debrief: what the job's facts named, now it is confirmed.
## completed is true for a job done.
static func debriefed(sim: Simulation, party: Party, quest: Quest, completed: bool) -> void:
	if not Books.on(sim.tuning) or not party.reached_work:
		return
	var facts := FactsToTags.of(quest, sim.data)
	if facts.is_empty():
		return
	var lead := sim.find_adventurer(party.lead_id)
	var from := str(_words(sim.data).get("party", "")).format({"name": lead.name}) if lead != null else ""
	var covered := completed and (party.puzzle.get("rolled", []) as Array).all(
		func(line: Dictionary) -> bool: return int(line.get("short", 0)) == 0)
	var met := {Books.BESTIARY: facts.get("creature"), Books.PERILS: facts.get("peril")}
	for book: String in Books.BOOKS:
		var id := str(met[book]) if met[book] != null else ""
		if id.is_empty() or Books.def_of(sim.data, book, id).is_empty():
			continue
		_met(sim, book, id, facts, {"party": from, "client": quest.client_name, "covered": covered,
			"loot": party.loot})


static func _met(sim: Simulation, book: String, id: String, facts: Dictionary, how: Dictionary) -> void:
	var def := Books.def_of(sim.data, book, id)
	var from := str(how["party"])
	var debriefs := _count_debrief(sim, book, id)
	if str(def.get("rarity", "")) == "rare":
		var as_uncommon := def.duplicate()
		as_uncommon["rarity"] = "uncommon"
		as_uncommon.erase("known_at_start")
		var keys := Books.all_keys(def, book) if debriefs >= sim.tuning.get_int("books.rare_debriefs") \
			else Books.printed(as_uncommon, book, sim.tuning)
		Books.learn(sim, book, id, keys, "debrief", from)
	var told: Array[String] = ["tags", "calls_for"]
	told.append_array(_signs(sim, book, id, facts, sim.tuning.get_int("books.debrief_signs")))
	Books.learn(sim, book, id, told, "debrief", from)
	var said: Array[String] = ["group"]
	if not str(facts.get("folk_name", "")).is_empty():
		said.append("folk_names")
	Books.learn(sim, book, id, said, "client", str(how["client"]))
	var parts: Array[String] = []
	for part: Variant in Books.parts_of(def, book):
		parts.append(Books.PART + str((part as Dictionary).get("id", "")))
	if bool(how["covered"]):
		var well: Array[String] = ["look_alikes"]
		well.append_array(parts)
		Books.learn(sim, book, id, well, "job", from)
	for key: String in parts:
		if (how["loot"] as Array).has(key.trim_prefix(Books.PART)):
			Books.learn(sim, book, id, [key], "part", from)


## Counts a debrief that met the entry, and returns how many have.
static func _count_debrief(sim: Simulation, book: String, id: String) -> int:
	if not sim.books_known.has(book):
		sim.books_known[book] = {}
	if not (sim.books_known[book] as Dictionary).has(id):
		sim.books_known[book][id] = {}
	var count := int((sim.books_known[book][id] as Dictionary).get(DEBRIEFS, 0)) + 1
	sim.books_known[book][id][DEBRIEFS] = count
	return count


## Up to how_many sign keys the copy does not show: the client's signs
## first, then the rest in page order.
static func _signs(sim: Simulation, book: String, id: String, facts: Dictionary, how_many: int) -> Array[String]:
	var order: Array = []
	order.append_array(facts.get("signs", []))
	order.append_array(facts.get("more_signs", []))
	order.append_array(Books.def_of(sim.data, book, id).get("signs", []))
	var out: Array[String] = []
	for sign: Variant in order:
		var key := Books.SIGN + str(sign)
		if out.size() < how_many and not out.has(key) and Books.all_keys(Books.def_of(sim.data, book, id), book).has(key) \
				and not Books.knows(sim, book, id, key):
			out.append(key)
	return out


## A bill signed with a trader: each part on it fills its line, and a sign,
## in every entry that has the part.
static func traded(sim: Simulation, trader: Market.Trader, items: Array) -> void:
	if not Books.on(sim.tuning) or items.is_empty():
		return
	for book: String in Books.BOOKS:
		for def: Dictionary in Books.defs(sim.data, book):
			for part: Variant in Books.parts_of(def, book):
				var part_id := str((part as Dictionary).get("id", ""))
				if not items.has(part_id):
					continue
				var id := str(def["id"])
				var keys: Array[String] = [Books.PART + part_id]
				keys.append_array(_signs(sim, book, id, {}, sim.tuning.get_int("books.trader_signs")))
				Books.learn(sim, book, id, keys, "trader", trader.name)


## What a copied page costs for an entry, by its rarity.
static func page_price(data: GameData, book: String, id: String) -> int:
	var prices: Variant = data.tuning.value("books.collegium_page")
	var rarity := str(Books.def_of(data, book, id).get("rarity", "common"))
	return int((prices as Dictionary).get(rarity, 0)) if prices is Dictionary else 0


## The line on an entry's page to buy its copied page (K5b): while a trader
## who copies pages is in town and the clerk's copy is not complete,
## {"trader", "text", "refused": why not now, or ""}. Otherwise, and always
## with the books not learning, {}.
static func page_offer(sim: Simulation, book: String, id: String) -> Dictionary:
	if not Books.on(sim.tuning) or Books.complete(sim, book, id):
		return {}
	for trader: Market.Trader in sim.traders:
		if trader.visiting and bool(sim.data.trader_def(trader.id).get("pages", false)):
			return {"trader": trader.id, "text": str(_words(sim.data).get("page_offer", "")).format(
				{"trader": trader.name, "cost": page_price(sim.data, book, id)}),
				"refused": page_refusal(sim, trader.id, book, id)}
	return {}


## Why the clerk may not buy an entry's page from a trader now, or "".
static func page_refusal(sim: Simulation, trader_id: String, book: String, id: String) -> String:
	var refused: Dictionary = _words(sim.data).get("refused", {})
	if not Books.on(sim.tuning):
		return str(refused.get("off", ""))
	var trader := sim.find_trader(trader_id)
	if trader == null or not trader.visiting or not bool(sim.data.trader_def(trader_id).get("pages", false)):
		return str(refused.get("no_pages", ""))
	var def := Books.def_of(sim.data, book, id)
	if def.is_empty():
		return str(refused.get("no_entry", ""))
	if Books.complete(sim, book, id):
		return str(refused.get("complete", "")).format({"name": def.get("name", id)})
	if str(def.get("rarity", "")) == "rare" and sim.clerk_rank < sim.tuning.get_int("books.rare_page_rank"):
		return str(refused.get("rank", "")).format({"rank": Career.title(sim, sim.tuning.get_int("books.rare_page_rank"))})
	if sim.money.desk_budget < page_price(sim.data, book, id):
		return str(refused.get("budget", ""))
	return ""


## The action: buys a copied page of one entry from a trader who sells
## them, paid from the desk budget like the grey stone.
static func buy_page(sim: Simulation, trader_id: String, book: String, id: String) -> Dictionary:
	sim._record("buy_page", [trader_id, book, id])
	if sim.campaign_over:
		return sim._refuse(Simulation.CAMPAIGN_OVER)
	var why := page_refusal(sim, trader_id, book, id)
	if not why.is_empty():
		return sim._refuse(why)
	if not sim._stamp("buy_page"):
		return sim._refuse(Simulation.NO_SLOTS)
	var cost := page_price(sim.data, book, id)
	if cost > 0:
		sim.money.spend(cost)
		sim._current_week().spending += cost
	var trader := sim.find_trader(trader_id)
	var def := Books.def_of(sim.data, book, id)
	Books.learn(sim, book, id, Books.all_keys(def, book), "collegium", trader.name)
	sim._log(str(_words(sim.data).get("page_bought", "")).format({"name": def.get("name", id), "trader": trader.name,
		"cost": cost}))
	return sim._done({"book": book, "id": id, "cost": cost})


static func _words(data: GameData) -> Dictionary:
	var doc: Variant = data.reports.get("books", {})
	return doc if doc is Dictionary else {}
