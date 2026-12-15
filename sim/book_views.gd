class_name BookViews
extends RefCounted
## The two books as the clerk's copy shows them (dispatch puzzle K5a; brief
## 10.5): what each page prints, what the clerk has written in and when,
## and the indexes. The screen reads only this, so nothing in it is a field
## the clerk has not been printed or learned (tests/test_book_views.gd).
##
## view(sim) -> {"books": {book: {"heading", "title", "entries": [entry],
## "indexes": [index], "rules": [words]}}}, books in Books.BOOKS' order;
## {} with the facts off. An entry is {"id", "name", "letter", "kind",
## "rows": [row]}, entries in order of name. A row is {"key", "label",
## "text", "hand": true when the clerk wrote it in, "note": the day and
## where from, small, "links": [{"id", "name"}] for a row that names other
## entries}; a field the page has but the copy does not yet show is a row
## with its label and "blank": true, and no text. With the books learning,
## an entry a visiting trader would copy has "page" (BookLearning.page_offer).
## An index is {"id", "heading", "lines": [{"text", "links": [{"id",
## "name"}]}]}, lines in order of their words. Words are
## data/reports/books.json's. The screen shows them as two books
## (ui/desk/clerk_book.gd, K5b).


## Where the books' view is kept on the simulation (as metadata, never saved).
const KEPT := &"book_views_kept"


static func view(sim: Simulation) -> Dictionary:
	if not FactsToTags.on(sim.tuning):
		return {}
	# Both books are most of what a view costs, and they change only as the
	# clerk learns and, with the books learning, as a copied page's offer
	# does: so they are kept on the simulation until then.
	var key := _key(sim)
	var kept: Variant = sim.get_meta(KEPT) if sim.has_meta(KEPT) else null
	if kept is Dictionary and (kept as Dictionary)["key"] == key:
		return (kept as Dictionary)["view"]
	var books := {}
	for book: String in Books.BOOKS:
		books[book] = book_view(sim, book)
	var out := {"books": books}
	sim.set_meta(KEPT, {"key": key, "view": out})
	return out


## Everything the books' view is drawn from that can change in play.
static func _key(sim: Simulation) -> Array:
	var key: Array = [sim.data.get_instance_id(), sim.tuning.get_instance_id(), sim.books_known.hash()]
	if Books.on(sim.tuning):
		key.append_array([sim.money.desk_budget, sim.clerk_rank])
		for trader: Market.Trader in sim.traders:
			key.append(trader.visiting)
	return key


## One book as the clerk's copy shows it.
static func book_view(sim: Simulation, book: String) -> Dictionary:
	var data := sim.data
	var words := Books.words_of(data, book)
	var entries: Array[Dictionary] = []
	for def: Dictionary in Books.defs(data, book):
		entries.append(entry_view(sim, book, str(def["id"])))
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["name"]).naturalnocasecmp_to(str(b["name"])) < 0)
	var indexes: Array[Dictionary] = [_names_index(sim, book, entries), _signs_index(sim, book)]
	if book == Books.PERILS:
		indexes.append(_places_index(sim, book))
	return {"heading": str(words.get("heading", "")), "title": str(words.get("title", "")), "entries": entries,
		"indexes": indexes, "rules": FactsToTags.map_rules(data) if book == Books.BESTIARY else []}


## One entry's page.
static func entry_view(sim: Simulation, book: String, id: String) -> Dictionary:
	var data := sim.data
	var def := Books.def_of(data, book, id)
	var shared := _shared(data)
	var words := Books.words_of(data, book)
	var name := str(def.get("name", id))
	var rows: Array[Dictionary] = []
	var kinds: Dictionary = words.get("kinds", {})
	if Books.knows(sim, book, id, "kind"):
		rows.append(_row(sim, book, id, "kind", str(kinds.get(str(def.get("kind", "")), ""))))
	if not str(def.get("hearsay", "")).is_empty() and Books.knows(sim, book, id, "hearsay"):
		rows.append(_row(sim, book, id, "hearsay", str(shared.get("hearsay", "{text}")).format({"text": def["hearsay"]})))
	var folk: Array = def.get("folk_names", [])
	rows.append_array(_field(sim, book, id, "folk_names", str(shared.get("folk_names", "")).format(
		{"names": ", ".join(PackedStringArray(folk))}), folk.is_empty()))
	for sign: Variant in def.get("signs", []):
		var key := Books.SIGN + str(sign)
		if Books.knows(sim, book, id, key):
			rows.append(_row(sim, book, id, key, Books.sign_text(data, book, str(sign))))
	rows.append_array(_field(sim, book, id, "lives_in", str(words.get("places", "")).format(
		{"places": _places(data, Books.places_of(def, book))}), false))
	rows.append_array(_calls_rows(sim, book, id, def))
	rows.append_array(_field(sim, book, id, "group", _group_text(data, book, def), false))
	var alike: Array = def.get("look_alikes", [])
	var links: Array[Dictionary] = []
	for other: Variant in alike:
		links.append({"id": str(other), "name": str(Books.def_of(data, book, str(other)).get("name", other))})
	var alike_rows := _field(sim, book, id, "look_alikes", str(shared.get("look_alikes", "")).format(
		{"names": ", ".join(PackedStringArray(links.map(func(link: Dictionary) -> String: return str(link["name"]))))}),
		alike.is_empty())
	if not alike_rows.is_empty() and not bool(alike_rows[0].get("blank", false)):
		alike_rows[0]["links"] = links
	rows.append_array(alike_rows)
	var aspects := data.aspects
	for part: Variant in Books.parts_of(def, book):
		var key := Books.PART + str(part.get("id", ""))
		if Books.knows(sim, book, id, key):
			var aspect: Dictionary = aspects.get(str(part.get("aspect", "")), {})
			rows.append(_row(sim, book, id, key, str(shared.get("part", "{name}")).format(
				{"name": _part_name(data, part), "aspect": str(aspect.get("name", part.get("aspect", "")))})))
	if not str(def.get("lore", "")).is_empty():
		rows.append_array(_field(sim, book, id, "lore", str(def["lore"]), false))
	var out := {"id": id, "name": name, "letter": name.substr(0, 1).to_upper(), "rows": rows}
	var page := BookLearning.page_offer(sim, book, id)
	if not page.is_empty():
		out["page"] = page
	return out


## A field's row: the text where the copy shows it, a blank row with its
## label where it does not, and none where it shows it and it is empty.
static func _field(sim: Simulation, book: String, id: String, key: String, text: String, empty: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not Books.knows(sim, book, id, key):
		out.append(_blank(sim.data, book, key))
	elif not empty:
		out.append(_row(sim, book, id, key, text))
	return out


static func _row(sim: Simulation, book: String, id: String, key: String, text: String) -> Dictionary:
	var how := Books.learned(sim, book, id, key)
	var row := {"key": key, "label": _label(sim.data, book, key), "text": text, "hand": not how.is_empty(), "note": ""}
	if not how.is_empty():
		var shared := _shared(sim.data)
		var sources: Dictionary = shared.get("sources", {})
		row["note"] = str(shared.get("learned_from" if how.has("from") else "learned", "")).format({"day": int(how["day"]),
			"source": str(sources.get(str(how["source"]), how["source"])), "from": str(how.get("from", ""))})
	return row


static func _blank(data: GameData, book: String, key: String) -> Dictionary:
	return {"key": key, "label": _label(data, book, key), "text": "", "hand": false, "note": "", "blank": true}


## A field's label: the book's own, or the one both books share.
static func _label(data: GameData, book: String, key: String) -> String:
	var own: Dictionary = Books.words_of(data, book).get("labels", {}) if Books.words_of(data, book).get("labels") is Dictionary else {}
	return str(own.get(key, (_shared(data).get("labels", {}) as Dictionary).get(key, "")))


## The lines it calls for: in full where the copy shows calls_for; the tags
## with "?" for their levels where it shows only which tags; else blank.
static func _calls_rows(sim: Simulation, book: String, id: String, def: Dictionary) -> Array[Dictionary]:
	var data := sim.data
	var shared := _shared(data)
	if Books.knows(sim, book, id, "calls_for"):
		var out: Array[Dictionary] = []
		var ways: Array = Books.WAYS if book == Books.BESTIARY else [""]
		var one_way := book == Books.PERILS or not (def.get("calls_for", {}) as Dictionary).has("by_bargain")
		for way: String in ways:
			if book == Books.BESTIARY and not (def.get("calls_for", {}) as Dictionary).has(way):
				continue
			var lines := PackedStringArray()
			for line: Variant in Books.calls(def, book, way):
				lines.append(_line_text(data, line))
			var form := "calls_for" if one_way else way
			var row := _row(sim, book, id, "calls_for", str(shared.get(form, "")).format({"lines": "; ".join(lines)}))
			out.append(row)
		return out
	if Books.knows(sim, book, id, "tags"):
		var tags := PackedStringArray()
		var seen := {}
		var ways: Array = Books.WAYS if book == Books.BESTIARY else [""]
		for way: String in ways:
			for line: Variant in Books.calls(def, book, way):
				if line is Dictionary and not seen.has(str(line["tag"])):
					seen[str(line["tag"])] = true
					tags.append(str(shared.get("line_unknown", "")).format({"tag": data.tag_label(str(line["tag"]))}))
		var known: Array[Dictionary] = [_row(sim, book, id, "tags", str(shared.get("calls_for", "")).format({"lines": ", ".join(tags)}))]
		return known
	var blank: Array[Dictionary] = [_blank(data, book, "calls_for")]
	return blank


static func _line_text(data: GameData, line: Dictionary) -> String:
	var shared := _shared(data)
	var stakes: Dictionary = ((data.reports.get("puzzle", {}) as Dictionary).get("stakes", {}))
	return str(shared.get("line", "")).format({"tag": data.tag_label(str(line["tag"])), "level": int(line["level"]),
		"count": str((shared.get("counts", {}) as Dictionary).get(str(line["count"]), line["count"])),
		"stake": str(stakes.get(str(line["stake"]), line["stake"]))})


## How many there usually are, and what more adds (bestiary); how far it
## runs (perils).
static func _group_text(data: GameData, book: String, def: Dictionary) -> String:
	var words := Books.words_of(data, book)
	if book == Books.PERILS:
		return str((words.get("runs", {}) as Dictionary).get(str(def.get("runs", "")), ""))
	var group: Dictionary = def.get("group", {})
	var out := str((words.get("group", {}) as Dictionary).get(str(group.get("usual", "one")), ""))
	var counts: Dictionary = _shared(data).get("count_names", {})
	for count: String in Books.COUNTS:
		var adds := Books.count_adds(def, count, data.tuning)
		if adds > 0:
			out += " " + str(words.get("group_adds", "")).format({"count": str(counts.get(count, count)),
				"adds": adds})
	return out


static func _places(data: GameData, kinds: Array) -> String:
	var names: Dictionary = _shared(data).get("place_names", {})
	var out := PackedStringArray()
	for kind: Variant in kinds:
		out.append(str(names.get(str(kind), str(kind).replace("_", " "))))
	if out.size() < 2:
		return ", ".join(out)
	return "%s and %s" % [", ".join(out.slice(0, out.size() - 1)), out[out.size() - 1]]


static func _part_name(data: GameData, part: Dictionary) -> String:
	if not str(part.get("name", "")).is_empty():
		return str(part["name"])
	return str(data.item_def(str(part.get("id", ""))).get("name", part.get("id", "")))


# ---------------------------------------------------------------------------
# Indexes


## Every entry's name, and every folk name the copy shows, each a link to
## its page ("hooter, see owlbear").
static func _names_index(sim: Simulation, book: String, entries: Array[Dictionary]) -> Dictionary:
	var shared := _shared(sim.data)
	var lines: Array[Dictionary] = []
	for entry: Dictionary in entries:
		var link := {"id": entry["id"], "name": entry["name"]}
		lines.append({"text": str(entry["name"]), "links": [link]})
		if Books.knows(sim, book, str(entry["id"]), "folk_names"):
			for folk: Variant in Books.def_of(sim.data, book, str(entry["id"])).get("folk_names", []):
				lines.append({"text": str(shared.get("see", "")).format({"name": folk, "entry": entry["name"]}), "links": [link]})
	return {"id": "names", "heading": str(shared.get("index_names", "")), "lines": _sorted(lines)}


## Every sign the copy shows, with the entries it is printed or written in.
static func _signs_index(sim: Simulation, book: String) -> Dictionary:
	var by_sign := {}
	for def: Dictionary in Books.defs(sim.data, book):
		var id := str(def["id"])
		for sign: Variant in def.get("signs", []):
			if Books.knows(sim, book, id, Books.SIGN + str(sign)):
				var text := Books.sign_text(sim.data, book, str(sign))
				if not by_sign.has(text):
					by_sign[text] = []
				(by_sign[text] as Array).append({"id": id, "name": str(def.get("name", id))})
	return {"id": "signs", "heading": str(Books.words_of(sim.data, book).get("index_signs", "")), "lines": _lines_of(by_sign)}


## The book of perils' index of places: each kind of place, with the
## perils whose page shows it is found there.
static func _places_index(sim: Simulation, book: String) -> Dictionary:
	var names: Dictionary = _shared(sim.data).get("place_names", {})
	var by_place := {}
	for def: Dictionary in Books.defs(sim.data, book):
		var id := str(def["id"])
		if not Books.knows(sim, book, id, "lives_in"):
			continue
		for kind: Variant in Books.places_of(def, book):
			var text := str(names.get(str(kind), kind)).capitalize()
			if not by_place.has(text):
				by_place[text] = []
			(by_place[text] as Array).append({"id": id, "name": str(def.get("name", id))})
	return {"id": "places", "heading": str(Books.words_of(sim.data, book).get("index_places", "")), "lines": _lines_of(by_place)}


static func _lines_of(by_text: Dictionary) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for text: String in by_text:
		var links: Array = by_text[text]
		links.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["name"]).naturalnocasecmp_to(str(b["name"])) < 0)
		lines.append({"text": "%s: %s" % [text, ", ".join(PackedStringArray(links.map(func(link: Dictionary) -> String: return str(link["name"]))))], "links": links})
	return _sorted(lines)


static func _sorted(lines: Array[Dictionary]) -> Array[Dictionary]:
	lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["text"]).naturalnocasecmp_to(str(b["text"])) < 0)
	return lines


static func _shared(data: GameData) -> Dictionary:
	var doc: Variant = data.reports.get("books", {})
	return doc if doc is Dictionary else {}
