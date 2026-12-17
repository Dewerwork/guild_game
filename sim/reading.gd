class_name Reading
extends RefCounted
## Reading an item at the desk (dispatch puzzle K3; brief 8; redesign 8 and
## 16). A piece found on a job (a magical record with an enchantment) comes
## home unread: the desk knows how many runes the glass shows and nothing
## else, and its card, price and curse stay hidden until it is read. A piece
## bought from a tradesperson, or the guild's own, is known: the seller says
## what it does. An unread piece still works in the field, good or bad.
##
## The glass (slots()) shows the item's runes as rough shapes, in an order of
## the piece's own that is not the rune order, and never the mark's: those
## show only once every other rune left on it is lit (redesign 8.3). A test
## lays a measure of one reagent on one rune and uses it up:
##
##   lit      the reagent's aspect is the rune's: the rune shows its shape
##   flare    the rune is one of the two aspects the reagent is opposed to
##   neutral  neither; or a Boost, Grant or mark rune while any domain rune
##            left is unlit. Once they all are, those light to any reagent
##            (K-9)
##
## Each test puts reading.stress on the piece by its result, off its
## condition, which starts at reading.segment for each rune it was made with
## (the mark's included). When a test takes the condition across a segment's
## end, the rune under test is burnt out for good ("gone": Enchant.of_entry
## reads what is left), except by the test that first lights it; at nothing
## the piece breaks. Burning a rune on purpose, by working a lit one again,
## is how the desk takes off a Boost, a curse or a skill.
##
## The call names the whole card: skill, boost, grants, mark and its level.
## Right, the piece is known and its card shows. Wrong, it costs
## reading.wrong_call off the condition, and burns nothing.
##
## A reading is opened for the day (Segments: it spends one) and stays open
## until the day ends or another piece is opened. Per armoury entry:
## "read" (the lit runes, as indices into Enchant.runes()), "gone",
## "condition", "notes" (by slot: the reagents that did nothing, and those
## that flared), "reading_day" and "known". A save needs no step: an entry
## without them is unread, untouched and whole.
##
## On the road (road()), the best of the party's survivors in the tag named
## in data/reagents.json's "road" reads a few runes on the unread pieces it
## carried, after the job: no stress, no reagent.
##
## Only with items.reading and the enchantments on (on()).

const LIT := "lit"
const NEUTRAL := "neutral"
const FLARE := "flare"
## A reagent is an item of this kind; so is a part, which names the aspect
## it serves as its "reagent".
const KIND := "reagent"
## How many rough shapes the glass draws an unread rune with (the screen's).
const SHAPES := 8
## The steps read_item takes: open the piece under the glass for the day,
## test a rune with a reagent, and make the call.
const STEPS: Array[String] = ["open", "test", "call"]
const RARITIES: Array[String] = ["common", "uncommon", "rare"]


static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("items.reading")) and Enchant.on(tuning)


## The kits the desk's lever can bring up (desk build brief DS5, DB-10),
## for Simulation.kits_view: {"reading", "alchemy"}, reading while reading
## at the desk is on, alchemy while the bench is (Alchemy.on, K10). Not in
## view(), which the golden masters trace day by day.
static func kits(tuning: Tuning) -> Dictionary:
	return {"reading": on(tuning), "alchemy": tuning.has("items.alchemy") and Alchemy.on(tuning)}


# --- The reagents --------------------------------------------------------------------


static func reagents(data: GameData) -> Array:
	return data.reagents_doc.get("reagents", [])


## A reagent's record by its aspect, or {}.
static func reagent(data: GameData, aspect: String) -> Dictionary:
	for record: Variant in reagents(data):
		if record is Dictionary and str((record as Dictionary).get("aspect", "")) == aspect:
			return record
	return {}


## The item a reagent with a price is sold as, or one the alchemy bench makes
## is stored as (GameData.from_parts): worth its price, or with none, its
## value, and what it was worth before a switch, as its value_without (K-67:
## K-11's prices with the bench off).
static func item_of(record: Dictionary, doc: Dictionary) -> Dictionary:
	var item := {
		"id": str(record.get("id", "")),
		"picture": record.get("picture", []),
		"name": str(record.get("name", "")),
		"kind": KIND,
		"category": str(doc.get("category", "")),
		"value": int(record.get("price", 0)) if int(record.get("price", 0)) > 0 else int(record.get("value", 0)),
		"helps": [],
		"bonus": 0,
		"soak": 0,
		"reagent": str(record.get("aspect", "")),
		"description": str(record.get("description", "")),
	}
	if record.get("value_without") is Dictionary:
		item["value_without"] = (record["value_without"] as Dictionary).duplicate()
	return item


## The measures in store on day 1, by item id, with reading on.
static func starting_stock(data: GameData) -> Array[String]:
	var out: Array[String] = []
	if not on(data.tuning):
		return out
	var starting: Dictionary = data.reagents_doc.get("starting", {})
	for aspect: Variant in starting:
		for i: int in range(int(starting[aspect])):
			out.append(str(reagent(data, str(aspect)).get("id", "")))
	return out


## A tradesperson who sells reagents brings data/reagents.json's "stock"
## measures of each, with reading on.
static func offer(sim: Simulation, trader: Market.Trader) -> void:
	if not on(sim.tuning):
		return
	for record: Variant in reagents(sim.data):
		if str(record.get("sold_by", "")) != trader.id or int(record.get("price", 0)) <= 0:
			continue
		for i: int in range(int(sim.data.reagents_doc.get("stock", 0))):
			trader.stock.append({"uid": sim._new_uid(), "item": str(record["id"])})


## The measures of an aspect's reagent in the stores, cheapest first: the
## reagent itself, and any part that serves for it. With the alchemy bench
## on, a part no longer serves by itself: the bench makes reagents of it
## (Alchemy, K-56).
static func measures(sim: Simulation, aspect: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var bench := Alchemy.on(sim.tuning)
	for entry: Dictionary in sim.armoury:
		var item := sim.data.item_def(str(entry["item"]))
		if int(entry["lent"]) == 0 and not bool(entry["lost"]) and str(item.get("reagent", "")) == aspect \
				and not (bench and Alchemy.is_material(item)):
			out.append(entry)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return Market.value_of(sim.data.item_def(str(a["item"])), sim.tuning) \
			< Market.value_of(sim.data.item_def(str(b["item"])), sim.tuning))
	return out


## The tray: each reagent, how many measures the stores hold, and its rarity.
static func tray(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for record: Variant in reagents(sim.data):
		var aspect := str(record["aspect"])
		out.append({"aspect": aspect, "name": str(record["name"]), "rarity": str(record["rarity"]),
			"aspect_name": str((sim.data.aspects.get(aspect, {}) as Dictionary).get("name", aspect)),
			"count": measures(sim, aspect).size()})
	return out


# --- A piece under the glass ---------------------------------------------------------


## True for a record that comes home unread: a found piece with an enchantment.
static func found_unread(item: Dictionary) -> bool:
	return bool(item.get("magical", false)) and not Enchant.of_item(item).is_empty()


## True for an armoury piece not yet read, with reading on.
static func is_unread(entry: Dictionary, data: GameData) -> bool:
	return on(data.tuning) and not bool(entry.get("known", false)) \
		and found_unread(data.item_def(str(entry.get("item", "")))) and not Enchant.of_entry(entry, data).is_empty()


## The glass's strip: the record's rune indices in the order the glass
## shows them, its own for each piece (drawn on its uid), the mark's last.
static func slots(entry: Dictionary, data: GameData) -> Array[int]:
	var record := Enchant.of_item(data.item_def(str(entry.get("item", ""))))
	var count := Enchant.runes(record, data).size()
	var marks := Enchant.mark_runes(record).size()
	var out: Array[int] = []
	out.assign(range(count - marks))
	var draw := RandomNumberGenerator.new()
	draw.seed = hash("%d|glass" % int(entry.get("uid", 0)))
	for i: int in range(out.size() - 1, 0, -1):
		var j := draw.randi_range(0, i)
		var held := out[i]
		out[i] = out[j]
		out[j] = held
	for i: int in range(count - marks, count):
		out.append(i)
	return out


## The rough shape the glass draws an unread slot with: drawn on the piece
## and the slot alone, so it says nothing of the rune.
static func shape(entry: Dictionary, position: int) -> int:
	return posmod(hash("%d|%d|shape" % [int(entry.get("uid", 0)), position]), SHAPES)


## True once every rune left on the piece but the mark's is lit: the glass
## shows the mark's slots from then on.
static func mark_shown(entry: Dictionary, data: GameData) -> bool:
	var record := Enchant.of_item(data.item_def(str(entry.get("item", ""))))
	var first_mark := Enchant.runes(record, data).size() - Enchant.mark_runes(record).size()
	var read: Array = entry.get("read", [])
	for i: int in Enchant.present(entry, data):
		if i < first_mark and not read.has(i):
			return false
	return true


## True once every domain rune left on the piece is lit (K-9).
static func domain_lit(entry: Dictionary, data: GameData) -> bool:
	var read: Array = entry.get("read", [])
	for i: int in Enchant.present(entry, data):
		if i < 2 and not read.has(i):
			return false
	return true


## The piece's condition, and the most it had.
static func condition(entry: Dictionary, data: GameData) -> int:
	return int(entry.get("condition", most(entry, data)))


static func most(entry: Dictionary, data: GameData) -> int:
	var record := Enchant.of_item(data.item_def(str(entry.get("item", ""))))
	return data.tuning.get_int("reading.segment") * Enchant.runes(record, data).size()


## How many segments a condition has left: a part-used one counts.
static func segments_left(value: int, tuning: Tuning) -> int:
	return ceili(float(value) / float(maxi(1, tuning.get_int("reading.segment"))))


## What a reagent does to a rune: LIT, FLARE or NEUTRAL.
static func result_of(entry: Dictionary, index: int, aspect: String, data: GameData) -> String:
	var rune := Enchant.runes(Enchant.of_item(data.item_def(str(entry["item"]))), data)[index]
	if index >= 2:
		return LIT if domain_lit(entry, data) else NEUTRAL
	if rune == aspect:
		return LIT
	return FLARE if (reagent(data, aspect).get("opposed", []) as Array).has(rune) else NEUTRAL


# --- The steps -----------------------------------------------------------------------


## The action (Simulation.read_item): step is "open", "test" (args: the
## slot's place on the strip and an aspect) or "call" (args: the card the
## desk names, {"skill", "boost", "grants", "mark", "level"}).
static func act(sim: Simulation, uid: int, step: String, args: Array) -> Dictionary:
	sim._record("read_item", [uid, step, args])
	if sim.campaign_over:
		return sim._refuse(Simulation.CAMPAIGN_OVER)
	if not on(sim.tuning):
		return sim._refuse("Nobody reads things under the glass yet.")
	var entry := sim.find_stored(uid)
	if entry.is_empty() or int(entry["lent"]) != 0 or bool(entry["lost"]):
		return sim._refuse("That is not in the guild's stores.")
	if not is_unread(entry, sim.data):
		return sim._refuse("There is nothing on that left to read.")
	match step:
		"open":
			return _open(sim, entry)
		"test":
			if args.size() != 2:
				return sim._refuse("A test needs a rune and a reagent.")
			return _test(sim, entry, int(args[0]), str(args[1]))
		"call":
			if args.size() != 1 or not args[0] is Dictionary:
				return sim._refuse("Name the whole card.")
			return _call_card(sim, entry, args[0])
	return sim._refuse("There is no such step in a reading.")


## Opens the piece under the glass for the day: a segment, unless it is
## open already. Any other piece open is put away.
static func _open(sim: Simulation, entry: Dictionary) -> Dictionary:
	if is_open(entry, sim):
		return sim._done({"uid": int(entry["uid"])})
	if not sim._stamp("read_item"):
		return sim._refuse(Segments.none_left(sim))
	for other: Dictionary in sim.armoury:
		other.erase("reading_day")
	entry["reading_day"] = sim.calendar.day
	return sim._done({"uid": int(entry["uid"])})


static func is_open(entry: Dictionary, sim: Simulation) -> bool:
	return int(entry.get("reading_day", -1)) == sim.calendar.day


static func _test(sim: Simulation, entry: Dictionary, position: int, aspect: String) -> Dictionary:
	if not is_open(entry, sim):
		return sim._refuse("Put it under the glass first.")
	var order := slots(entry, sim.data)
	var record := Enchant.of_item(sim.data.item_def(str(entry["item"])))
	var first_mark := Enchant.runes(record, sim.data).size() - Enchant.mark_runes(record).size()
	if position < 0 or position >= order.size() or (order[position] >= first_mark and not mark_shown(entry, sim.data)):
		return sim._refuse("The glass shows no rune there.")
	var index := order[position]
	if not Enchant.present(entry, sim.data).has(index):
		return sim._refuse("That rune is burnt out.")
	if reagent(sim.data, aspect).is_empty():
		return sim._refuse("There is no such reagent.")
	var measure := measures(sim, aspect)
	if measure.is_empty():
		return sim._refuse("There is no %s in the stores." % str(reagent(sim.data, aspect)["name"]).to_lower())
	sim.armoury.remove_at(sim._stored_index(int(measure[0]["uid"])))
	var result := result_of(entry, index, aspect, sim.data)
	var read: Array = entry.get("read", [])
	var first_light := result == LIT and not read.has(index)
	if first_light:
		read.append(index)
		entry["read"] = read
	elif result != LIT:
		var notes: Dictionary = entry.get("notes", {})
		var note: Dictionary = notes.get(str(position), {"not": [], "flared": []})
		var said: Array = note["flared" if result == FLARE else "not"]
		if not said.has(aspect):
			said.append(aspect)
		notes[str(position)] = note
		entry["notes"] = notes
	var words: Dictionary = words_of(sim.data)
	var out := {"uid": int(entry["uid"]), "result": result, "words": str((words.get("results", {}) as Dictionary).get(result, ""))}
	out.merge(_strain(sim, entry, sim.tuning.get_int("reading.stress." + {LIT: "aligned", FLARE: "opposed"}.get(result, "neutral")),
		-1 if first_light else index))
	if bool(out["burnt"]):
		out["words"] = "%s %s" % [out["words"], str(words.get("destroyed", ""))]
	return sim._done(out)


## Takes stress off a piece's condition. Across a segment's end, the rune
## burn (an index, or -1 for none) is burnt out; at nothing the piece breaks.
## {"condition", "burnt", "broke", "plain"}.
static func _strain(sim: Simulation, entry: Dictionary, stress: int, burn: int) -> Dictionary:
	var before := condition(entry, sim.data)
	var after := before - stress
	entry["condition"] = after
	var out := {"condition": after, "burnt": false, "broke": false, "plain": false}
	var name := str(sim.data.item_def(str(entry["item"])).get("name", "")).to_lower()
	if after <= 0:
		sim.armoury.remove_at(sim._stored_index(int(entry["uid"])))
		sim._log(str(words_of(sim.data).get("broke", "")).format({"item": name}))
		out["broke"] = true
		return out
	if burn >= 0 and segments_left(after, sim.tuning) < segments_left(before, sim.tuning):
		var gone: Array = entry.get("gone", [])
		gone.append(burn)
		entry["gone"] = gone
		out["burnt"] = true
		if Enchant.of_entry(entry, sim.data).is_empty():
			entry["known"] = true
			out["plain"] = true
			sim._log(str(words_of(sim.data).get("plain", "")).format({"item": name}))
	return out


## The call: right, the piece is known (and anything its record tells the
## case notes is learned, as an appraisal did, and a spare cell or a maker's
## mark is written into the book of enchantments, DS7); wrong,
## reading.wrong_call off its condition.
static func _call_card(sim: Simulation, entry: Dictionary, guess: Dictionary) -> Dictionary:
	if not is_open(entry, sim):
		return sim._refuse("Put it under the glass first.")
	var item := sim.data.item_def(str(entry["item"]))
	var name := str(item.get("name", "")).to_lower()
	if is_right(Enchant.of_entry(entry, sim.data), guess, sim.data):
		entry["known"] = true
		entry.erase("reading_day")
		CaseNotes.appraised(sim, item)
		EnchantmentsBook.read(sim, entry)
		sim._log(str(words_of(sim.data).get("right", "")).format({"item": name}))
		return sim._done({"uid": int(entry["uid"]), "right": true})
	var out := {"uid": int(entry["uid"]), "right": false,
		"words": str(words_of(sim.data).get("wrong", "")).format({"item": name})}
	out.merge(_strain(sim, entry, sim.tuning.get_int("reading.wrong_call"), -1))
	return sim._done(out)


## True when a call names the enchantment as it is: its skill ("" for none),
## boost, grants and mark kind ("" for none), and a levelled curse's level.
static func is_right(enchant: Dictionary, guess: Dictionary, data: GameData) -> bool:
	var kind := Enchant.mark_kind(enchant)
	return str(guess.get("skill", "")) == Enchant.skill_of(enchant, data) \
		and int(guess.get("boost", -1)) == int(enchant.get(Enchant.BOOST, 0)) \
		and int(guess.get("grants", -1)) == int(enchant.get("grants", 0)) \
		and str(guess.get("mark", "")) == kind \
		and (not Enchant.LEVELLED.has(kind) or int(guess.get("level", 0)) == Enchant.mark_level(enchant))


# --- On the road ---------------------------------------------------------------------


## After a job (Enchant.after_job): the survivor best at the road tag's
## skills reads by the table in data/reagents.json, slot by slot down the
## glass, on the unread pieces the party carried, in the stores' order.
static func road(sim: Simulation, party: Party) -> void:
	if not on(sim.tuning):
		return
	var table: Dictionary = sim.data.reagents_doc.get("road", {})
	var best := 0
	var reader := ""
	for member_id: String in party.survivor_ids():
		var adventurer := sim.find_adventurer(member_id)
		var level := Skills.best_for_tag(adventurer, str(table.get("tag", "")), sim.data) if adventurer != null else 0
		if level > best:
			best = level
			reader = adventurer.name
	var row := {}
	for candidate: Variant in table.get("levels", []):
		if int(candidate["level"]) <= best and int(candidate["level"]) >= int(row.get("level", 0)):
			row = candidate
	var pieces := int(row.get("items", 0))
	for entry: Dictionary in sim.armoury:
		if pieces <= 0:
			return
		if int(entry["lent"]) != party.id or not is_unread(entry, sim.data):
			continue
		var count := 0
		for i: int in range(int(row.get("runes", 0))):
			var index := _next_unlit(entry, sim.data)
			if index < 0:
				break
			var read: Array = entry.get("read", [])
			read.append(index)
			entry["read"] = read
			count += 1
		if count <= 0:
			continue
		pieces -= 1
		var words := words_of(sim.data)
		sim._log(str(words.get("road", "")).format({"name": reader,
			"runes": str(words.get("road_one", "")) if count == 1 else str(words.get("road_more", "")).format({"count": count}),
			"item": str(sim.data.item_def(str(entry["item"])).get("name", "")).to_lower()}))


## The rune in the first unlit slot the glass shows, or -1: the mark's only
## once the rest are lit.
static func _next_unlit(entry: Dictionary, data: GameData) -> int:
	var shown := mark_shown(entry, data)
	var record := Enchant.of_item(data.item_def(str(entry["item"])))
	var first_mark := Enchant.runes(record, data).size() - Enchant.mark_runes(record).size()
	var kept := Enchant.present(entry, data)
	var read: Array = entry.get("read", [])
	for index: int in slots(entry, data):
		if kept.has(index) and not read.has(index) and (index < first_mark or shown):
			return index
	return -1


# --- What the desk sees --------------------------------------------------------------


static func words_of(data: GameData) -> Dictionary:
	return data.reports.get("glass", {})


## How many runes the glass shows on a piece now: those left on it, the
## mark's never.
static func glass_count(entry: Dictionary, data: GameData) -> int:
	var record := Enchant.of_item(data.item_def(str(entry.get("item", ""))))
	var first_mark := Enchant.runes(record, data).size() - Enchant.mark_runes(record).size()
	return Enchant.present(entry, data).filter(func(i: int) -> bool: return i < first_mark).size()


## The card of a piece nobody has read: how many runes the glass shows, and
## how many are read.
static func unread_card(count: int, lit: int, data: GameData) -> String:
	var words := words_of(data)
	return str(words.get("unread_some" if lit > 0 else "unread", "")).format({"count": count, "lit": lit})


## What the guild pays for a piece nobody has read: only what the glass
## shows can be priced, so each rune past the two of its skill as a Boost,
## and no curse.
static func unread_price(count: int, wear: String, tuning: Tuning) -> int:
	var worth := float(Enchant.value({Enchant.BOOST: maxi(0, count - 2)}, tuning))
	return maxi(1, SimMath.round_half_up(worth * Market.wear_value(wear, tuning) / 100.0))


## An unread piece's armoury row (Enchant.row): the unread card, the unread
## price, a curse only once its rune is lit, whether it is under the glass
## today ("reading_open"), and for the one that is, "reading": what the
## glass and the sheet show (view()).
static func row(sim: Simulation, entry: Dictionary) -> Dictionary:
	var lit := lit_count(entry, sim.data)
	var count := glass_count(entry, sim.data)
	var card := unread_card(count, lit, sim.data)
	var mark := _lit_mark(entry, sim.data)
	var out := {"card": card, "does": card, "unread": true, "cursed": Enchant.CURSES.has(mark),
		"price": unread_price(count, str(entry.get("wear", "sound")), sim.tuning), "reading_open": is_open(entry, sim)}
	if out["reading_open"]:
		out["reading"] = view(sim, entry)
	if Enchant.CURSES.has(mark):
		out["lift_cost"] = sim.tuning.get_int("money.temple_curse")
	return out


## How many runes left on a piece are lit.
static func lit_count(entry: Dictionary, data: GameData) -> int:
	var read: Array = entry.get("read", [])
	return Enchant.present(entry, data).filter(func(i: int) -> bool: return read.has(i)).size()


## The kind of the piece's mark once one of its runes is lit, or "".
static func _lit_mark(entry: Dictionary, data: GameData) -> String:
	var record := Enchant.of_item(data.item_def(str(entry.get("item", ""))))
	var first_mark := Enchant.runes(record, data).size() - Enchant.mark_runes(record).size()
	for index: Variant in entry.get("read", []):
		if int(index) >= first_mark:
			return Enchant.mark_kind(record)
	return ""


## What the reading paper shows of a piece: {"open", "glass", "slots",
## "condition", "most", "segment", "tray", "sheet", "headings"}. A slot is
## {"position", "shape", "lit", "rune" (its kind once lit: an aspect,
## "boost", "grant" or the mark's) and "rune_name", "burnt", "mark", "not"
## and "flared" (the reagents tried on it)}; the mark's slots are left out
## until they show. The sheet is candidates() with "skill_names" (id to
## name, "" the words for none) and "mark_names" (one for each mark).
static func view(sim: Simulation, entry: Dictionary) -> Dictionary:
	var data := sim.data
	var record := Enchant.of_item(data.item_def(str(entry["item"])))
	var all := Enchant.runes(record, data)
	var first_mark := all.size() - Enchant.mark_runes(record).size()
	var kept := Enchant.present(entry, data)
	var read: Array = entry.get("read", [])
	var notes: Dictionary = entry.get("notes", {})
	var shown := mark_shown(entry, data)
	var strip: Array[Dictionary] = []
	var order := slots(entry, data)
	for position: int in order.size():
		var index := order[position]
		if index >= first_mark and not shown:
			continue
		var note: Dictionary = notes.get(str(position), {})
		strip.append({"position": position, "shape": shape(entry, position), "lit": read.has(index),
			"rune": all[index] if read.has(index) else "", "rune_name": rune_name(all[index], data) if read.has(index) else "",
			"burnt": not kept.has(index), "mark": index >= first_mark,
			"not": (note.get("not", []) as Array).duplicate(), "flared": (note.get("flared", []) as Array).duplicate()})
	var words := words_of(data)
	var sheet := candidates(entry, data)
	var skill_names := {}
	for skill: String in sheet["skills"]:
		skill_names[skill] = str(Skills.def_of(data, skill).get("name", skill)) if not skill.is_empty() \
			else str((words.get("sheet", {}) as Dictionary).get("no_skill", ""))
	sheet["skill_names"] = skill_names
	var mark_names: Array[String] = []
	for mark: Dictionary in sheet["marks"]:
		mark_names.append(mark_name(str(mark["kind"]), int(mark["level"]), data))
	sheet["mark_names"] = mark_names
	return {"open": is_open(entry, sim), "glass": glass_count(entry, data), "slots": strip,
		"condition": condition(entry, data), "most": most(entry, data), "segment": sim.tuning.get_int("reading.segment"),
		"tray": tray(sim), "sheet": sheet, "headings": (words.get("sheet", {}) as Dictionary).duplicate()}


## A rune's name: its aspect's, or the words for its kind.
static func rune_name(rune: String, data: GameData) -> String:
	if data.aspects.has(rune):
		return str((data.aspects[rune] as Dictionary).get("name", rune))
	return str((words_of(data).get("kinds", {}) as Dictionary).get(rune, rune))


## A mark's name on the sheet: "None", "Maker's mark", "Unlucky 2".
static func mark_name(kind: String, level: int, data: GameData) -> String:
	if kind.is_empty():
		return str((words_of(data).get("sheet", {}) as Dictionary).get("none", ""))
	return rune_name(kind, data) + (" %d" % level if Enchant.LEVELLED.has(kind) else "")


# --- The sheet -----------------------------------------------------------------------


## What the piece could still be, from what the glass has shown (the sheet,
## brief 8): {"skills": skill ids ("" for none), "boost": counts, "grants":
## counts, "marks": [{"kind" ("" for none), "level"}]}. It never crosses off
## the truth; it reads no more than a slot's lit rune, the reagents that did
## nothing or flared on it, and which slots are burnt.
static func candidates(entry: Dictionary, data: GameData) -> Dictionary:
	var record := Enchant.of_item(data.item_def(str(entry["item"])))
	var all := Enchant.runes(record, data)
	var first_mark := all.size() - Enchant.mark_runes(record).size()
	var kept := Enchant.present(entry, data)
	var read: Array = entry.get("read", [])
	var notes: Dictionary = entry.get("notes", {})
	var order := slots(entry, data)
	var known_domain: Array[String] = []  # Lit domain runes still on it.
	var known_burnt := 0  # Lit domain runes burnt out.
	var lit_boost := 0
	var lit_grant := 0
	var unknown: Array[int] = []  # Unlit slots, by position.
	for position: int in range(first_mark):
		var index := order[position]
		if read.has(index):
			if index < 2:
				if kept.has(index):
					known_domain.append(all[index])
				else:
					known_burnt += 1
			elif kept.has(index):
				lit_boost += 1 if all[index] == Enchant.BOOST else 0
				lit_grant += 1 if all[index] == Enchant.GRANT else 0
		else:
			unknown.append(position)
	var skills: Array[String] = []
	var boosts: Array[int] = []
	var grants: Array[int] = []
	var need := 2 - known_domain.size() - known_burnt
	for chosen: Array in _subsets(unknown, need):
		var flared_left := unknown.filter(func(p: int) -> bool:
			return not chosen.has(p) and not ((notes.get(str(p), {}) as Dictionary).get("flared", []) as Array).is_empty())
		if not flared_left.is_empty():
			continue  # A slot that flared holds a domain rune.
		var options: Array = [known_domain.duplicate()]
		for position: int in chosen:
			if not kept.has(order[position]):
				continue
			var next: Array = []
			for aspect: String in _aspects_for(notes.get(str(position), {}), data):
				for so_far: Array in options:
					next.append(so_far + [aspect])
			options = next
		for pair: Array in options:
			var skill := Enchant.skill_at(pair, data) if pair.size() == 2 \
				else (Enchant.skill_at([pair[0], pair[0]], data) if pair.size() == 1 else "")
			if (pair.size() == 1 and skill.is_empty()) or pair.is_empty():
				continue  # It would be plain gear, and so known.
			if not skills.has(skill):
				skills.append(skill)
		var open_impact := unknown.filter(func(p: int) -> bool: return not chosen.has(p) and kept.has(order[p])).size()
		for b: int in range(0, open_impact + 1):
			if lit_boost + b <= Enchant.MAX_BOOST:
				if not boosts.has(lit_boost + b):
					boosts.append(lit_boost + b)
				if not grants.has(lit_grant + open_impact - b):
					grants.append(lit_grant + open_impact - b)
	boosts.sort()
	grants.sort()
	return {"skills": skills, "boost": boosts, "grants": grants, "marks": _marks(entry, data, first_mark, kept, read)}


## Every way of choosing count positions from the list, in order.
static func _subsets(items: Array[int], count: int) -> Array:
	if count <= 0:
		return [[]]
	if items.size() < count:
		return []
	var out: Array = []
	for i: int in range(items.size()):
		for rest: Array in _subsets(items.slice(i + 1), count - 1):
			out.append([items[i]] + rest)
	return out


## The aspects an unlit domain rune could be, by what was tried on it: not
## a reagent that did nothing nor one of its opposed; one opposed to each
## reagent that flared.
static func _aspects_for(note: Dictionary, data: GameData) -> Array[String]:
	var out: Array[String] = []
	for aspect: String in data.aspects:
		var fits := true
		for tried: Variant in note.get("not", []):
			if aspect == str(tried) or (reagent(data, str(tried)).get("opposed", []) as Array).has(aspect):
				fits = false
		for tried: Variant in note.get("flared", []):
			if not (reagent(data, str(tried)).get("opposed", []) as Array).has(aspect):
				fits = false
		if fits:
			out.append(aspect)
	return out


## The marks it could carry: any while the glass hides the mark's slots;
## then as many runes as show, and the kind once one is lit.
static func _marks(entry: Dictionary, data: GameData, first_mark: int, kept: Array[int], read: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var all_marks: Array[Dictionary] = [{"kind": "", "level": 0}, {"kind": Enchant.MAKER, "level": 1}]
	for kind: String in Enchant.CURSES:
		for level: int in range(1, (Enchant.MAX_LEVEL if Enchant.LEVELLED.has(kind) else 1) + 1):
			all_marks.append({"kind": kind, "level": level})
	if not mark_shown(entry, data):
		return all_marks
	var showing := kept.filter(func(i: int) -> bool: return i >= first_mark).size()
	var lit := _lit_mark(entry, data)
	for mark: Dictionary in all_marks:
		var runes := 0 if str(mark["kind"]).is_empty() else int(mark["level"])
		if runes == showing and (lit.is_empty() or str(mark["kind"]) == lit):
			out.append(mark)
	return out


# --- A shelf to try the glass on -----------------------------------------------------


## How many measures of each reagent the test shelf leaves in the stores.
const TEST_MEASURES := 6


## Stocks a campaign for trying the glass out (the command line's
## --reading-test, ui/main.gd; nothing in play calls it): an unread piece in
## the Armoury for each kind of card the glass reads differently, the first
## of each in data/items.json (test_shape()), and each reagent topped up to
## TEST_MEASURES measures, Soul's from the cheapest part that serves for it.
## The uids of the pieces, in the order stored; none with reading off.
static func stock_test_shelf(sim: Simulation) -> Array[int]:
	var pieces: Array[int] = []
	if not on(sim.tuning):
		return pieces
	var shapes := {}
	for item_id: String in sim.data.items:
		var item := sim.data.item_def(item_id)
		var shape := test_shape(Enchant.of_item(item))
		if not found_unread(item) or shapes.has(shape):
			continue
		shapes[shape] = true
		sim._store(item_id, "sound", "armoury")
		pieces.append(int(sim.armoury.back()["uid"]))
	for record: Variant in reagents(sim.data):
		var aspect := str(record["aspect"])
		var measure := _cheapest_measure(sim, aspect)
		if measure.is_empty():
			continue
		var room := "cellar" if str(sim.data.item_def(measure).get("kind", "")) == "loot" else "armoury"
		for i: int in range(measures(sim, aspect).size(), TEST_MEASURES):
			sim._store(measure, "sound", room)
	sim.changed()  # stocked directly, not by an action: tell the view cache
	return pieces


## The kind of card an enchantment is, as the test shelf tells them apart:
## "spare" (a spare cell's), its mark's kind, or, with no mark, "boost",
## "grant" or "both".
static func test_shape(enchant: Dictionary) -> String:
	if enchant.has("aspects"):
		return "spare"
	if not Enchant.mark_kind(enchant).is_empty():
		return Enchant.mark_kind(enchant)
	if int(enchant.get("grants", 0)) <= 0:
		return Enchant.BOOST
	return Enchant.GRANT if int(enchant.get(Enchant.BOOST, 0)) <= 0 else "both"


## The cheapest item that serves as a measure of an aspect's reagent, or "".
static func _cheapest_measure(sim: Simulation, aspect: String) -> String:
	var best := ""
	var bench := Alchemy.on(sim.tuning)
	for item_id: String in sim.data.items:
		var item := sim.data.item_def(item_id)
		# With the bench on, a material is no measure (K-56): it is worked first.
		if bench and Alchemy.is_material(item):
			continue
		if str(item.get("reagent", "")) == aspect and (best.is_empty()
				or Market.value_of(item, sim.tuning) < Market.value_of(sim.data.item_def(best), sim.tuning)):
			best = item_id
	return best


# --- Checks --------------------------------------------------------------------------


## The problems with data/reagents.json: one reagent for each aspect, each
## with an id, a name, a known rarity, a price (above 0 for one that is
## sold, by a tradesperson who visits), the two aspects it is opposed to
## (known, and not its own), and a picture; the starting measures of
## reagents to be had; a stock; the road's tag and table; each part's
## reagent a known aspect; and the words in reports/glass.json.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var doc := data.reagents_doc
	var seen: Array[String] = []
	for record: Variant in reagents(data):
		if not record is Dictionary:
			problems.append("data/reagents.json has a reagent that is not a record.")
			continue
		var aspect := str(record.get("aspect", ""))
		var label := "The reagent %s" % str(record.get("id", aspect))
		if not data.aspects.has(aspect) or seen.has(aspect):
			problems.append("%s needs an aspect of its own." % label)
		seen.append(aspect)
		for field: String in ["id", "name", "description"]:
			if str(record.get(field, "")).is_empty():
				problems.append("%s has no %s." % [label, field])
		if not RARITIES.has(str(record.get("rarity", ""))):
			problems.append("%s has the rarity %s, which is none." % [label, record.get("rarity", "")])
		var opposed: Array = record.get("opposed", [])
		if opposed.size() != 2 or opposed.has(aspect) or not opposed.all(func(a: Variant) -> bool: return data.aspects.has(str(a))):
			problems.append("%s needs two known aspects it is opposed to, not its own." % label)
		var sold_by := str(record.get("sold_by", ""))
		if not sold_by.is_empty() and (data.trader_def(sold_by).is_empty() or int(record.get("price", 0)) <= 0):
			problems.append("%s is sold by %s, who needs to be a tradesperson, at a price above 0." % [label, sold_by])
		if int(record.get("price", 0)) > 0 and str(data.item_def(str(record.get("id", ""))).get("kind", "")) != KIND:
			problems.append("%s shares its id with an item." % label)
	for aspect: String in data.aspects:
		if not seen.has(aspect):
			problems.append("data/reagents.json has no reagent for %s." % aspect)
	var starting: Variant = doc.get("starting", {})
	if not starting is Dictionary:
		problems.append("data/reagents.json's starting is not a record.")
	else:
		for aspect: Variant in starting:
			if int(reagent(data, str(aspect)).get("price", 0)) <= 0 or int(starting[aspect]) < 0:
				problems.append("data/reagents.json starts the stores with %s, which is no reagent to be had." % aspect)
	if int(doc.get("stock", 0)) <= 0:
		problems.append("data/reagents.json needs a stock above 0.")
	if not data.item_categories.has(str(doc.get("category", ""))):
		problems.append("data/reagents.json's category is not an item category.")
	var road: Dictionary = doc.get("road", {})
	if Skills.for_tag(data, str(road.get("tag", ""))).is_empty():
		problems.append("data/reagents.json's road tag %s has no skills." % road.get("tag", ""))
	for row: Variant in road.get("levels", []):
		if int(row.get("level", 0)) < 1 or int(row.get("items", 0)) < 1 or int(row.get("runes", 0)) < 1:
			problems.append("data/reagents.json's road needs a level, items and runes of 1 or more on each row.")
	for item_id: String in data.items:
		var serves := str(data.item_def(item_id).get("reagent", ""))
		if not serves.is_empty() and not data.aspects.has(serves):
			problems.append("The item %s serves as the reagent for %s, which is no aspect." % [item_id, serves])
	var words := words_of(data)
	for key: String in ["unread", "unread_some", "destroyed", "broke", "right", "wrong", "plain", "plain_card", "road", "road_one", "road_more"]:
		if str(words.get(key, "")).is_empty():
			problems.append("reports/glass.json has no %s." % key)
	for result: String in [LIT, NEUTRAL, FLARE]:
		if str((words.get("results", {}) as Dictionary).get(result, "")).is_empty():
			problems.append("reports/glass.json has no words for a %s result." % result)
	return problems
