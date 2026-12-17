class_name EnchantmentsBook
extends RefCounted
## The book of enchantments, the clerk's third book (desk build brief DS7;
## docs/design/enchantments-book-requirements.md): the reference for reading
## a piece under the glass. It prints the game's own rules, built from the
## records the game plays by (data/aspects.json, data/skills.json,
## data/reagents.json, Enchant, Reading and tuning), so it cannot drift from
## them and nothing in it is ever wrong. Words are
## data/reports/enchantments_book.json's, drafts for David.
##
## Everything is printed from the start but two kinds of line, which the
## clerk writes in by hand as the guild reads pieces (read()):
##   - the grid's four spare cells, "Not known to the College" until a piece
##     on one is called right under the glass;
##   - the makers' marks, an index line for each piece with a maker's mark
##     called right.
## What is written is kept in books_known under BOOK, as the other books'
## learning is: entry id -> key -> {"day", "source", "from": the item's id}.
## The alchemy section (the processes, then the recipes) is printed with the
## bench on (Alchemy.on, K10); the materials index still waits (the
## requirements' question 1, 5.3).
##
## view(sim) -> {} with reading off (Reading.on), else {"heading", "title",
## "subtitle", "sections": [section], "index_name", "indexes": [index]}. A section is
## {"id", "name", "intro", "rows": [row]}, in reading order. A row is one of:
##   {"kind": "heading", "text", "id"?}
##   {"kind": "text", "text", "id"?, "hand"?, "note"?, "links"?: [{"id", "name"}]}
##   {"kind": "rune", "rune", "name", "text", "id"?, "links"?}
##   {"kind": "table", "columns": [words], "rows": [{"id"?, "cells": [cell]}]}
## A cell is {"text", "runes"?: [rune ids], "link"?: an id, "hand"?, "note"?,
## "faint"?}. An "id" names a block the book can turn to: "aspect_<aspect>",
## "rune_<rune>", "skill_<skill>", "cell_<aspect>_<aspect>", "tag_<tag>",
## "curse_<kind>" (and "curse_maker"), "reagent_<reagent>",
## "process_<process>", "recipe_<recipe>", and the headings "grid",
## "domain", "impact", "mark", "processes" and "recipes". An index is the other
## books' shape: {"id", "heading", "lines": [{"text", "links", "hand"?,
## "note"?}]}.

const BOOK := "enchantments"
## The sections in the order a reading goes (requirements 3).
const SECTIONS: Array[String] = ["aspects", "runes", "skills", "pieces", "curses", "reading", "reagents"]
## The section after them with the bench on (requirements 3).
const ALCHEMY := "alchemy"
## Where the view is kept on the simulation (as metadata, never saved).
const KEPT := &"enchantments_book_kept"
## Where the clerk's hand came from: the glass at the desk.
const SOURCE := "reading"
## The key a spare cell's line and a maker's line are written under.
const CELL_KEY := "piece"
const MAKER_KEY := "mark"


static func on(tuning: Tuning) -> bool:
	return Reading.on(tuning)


## The sections printed, in order: the alchemy section last, with the bench on.
static func sections_of(tuning: Tuning) -> Array[String]:
	var out := SECTIONS.duplicate()
	if Alchemy.on(tuning):
		out.append(ALCHEMY)
	return out


# --- What the clerk writes in -------------------------------------------------------


## A call made right under the glass (Reading): a piece on a spare cell
## writes the cell, and a maker's mark writes the makers' index.
static func read(sim: Simulation, entry: Dictionary) -> void:
	if not on(sim.tuning):
		return
	var enchant := Enchant.of_entry(entry, sim.data)
	var item := str(entry.get("item", ""))
	if enchant.has("aspects") and Enchant.skill_of(enchant, sim.data).is_empty():
		_write(sim, cell_id(Enchant.aspects_of(enchant, sim.data)), CELL_KEY, item)
	if Enchant.mark_kind(enchant) == Enchant.MAKER:
		_write(sim, "maker_" + item, MAKER_KEY, item)


static func _write(sim: Simulation, id: String, key: String, item: String) -> void:
	if not learned(sim, id, key).is_empty():
		return
	if not sim.books_known.has(BOOK):
		sim.books_known[BOOK] = {}
	if not (sim.books_known[BOOK] as Dictionary).has(id):
		sim.books_known[BOOK][id] = {}
	sim.books_known[BOOK][id][key] = {"day": sim.calendar.day, "source": SOURCE, "from": item}


## How a line was written in: {"day", "source", "from"}, or {}.
static func learned(sim: Simulation, id: String, key: String) -> Dictionary:
	var by_entry: Variant = (sim.books_known.get(BOOK, {}) as Dictionary).get(id)
	if not by_entry is Dictionary:
		return {}
	var found: Variant = (by_entry as Dictionary).get(key)
	return found if found is Dictionary else {}


## A cell of the grid by its pair, in the aspects' order: "cell_fire_water".
static func cell_id(pair: Array) -> String:
	var both: Array[String] = []
	for aspect: Variant in pair:
		both.append(str(aspect))
	return "cell_%s_%s" % [both[0], both[1]]


# --- The view -------------------------------------------------------------------------


static func view(sim: Simulation) -> Dictionary:
	if not on(sim.tuning):
		return {}
	var key := [sim.data.get_instance_id(), sim.tuning.get_instance_id(), (sim.books_known.get(BOOK, {}) as Dictionary).hash()]
	var kept: Variant = sim.get_meta(KEPT) if sim.has_meta(KEPT) else null
	if kept is Dictionary and (kept as Dictionary)["key"] == key:
		return (kept as Dictionary)["view"]
	var words := words_of(sim.data)
	var sections: Array[Dictionary] = []
	var named: Dictionary = words.get("sections", {})
	for id: String in sections_of(sim.tuning):
		var said: Dictionary = named.get(id, {})
		sections.append({"id": id, "name": str(said.get("name", id)), "intro": str(said.get("intro", "")),
			"rows": Callable(EnchantmentsBook, "_" + id).call(sim)})
	var out := {"heading": str(words.get("heading", "")), "title": str(words.get("title", "")),
		"subtitle": str(words.get("subtitle", "")), "sections": sections,
		"index_name": str((named.get("index", {}) as Dictionary).get("name", "")),
		"indexes": [_names_index(sim, sections), _makers_index(sim)]}
	sim.set_meta(KEPT, {"key": key, "view": out})
	return out


## Aspects: a table of the seven, each with its rune, opposite and reagent.
static func _aspects(sim: Simulation) -> Array[Dictionary]:
	var data := sim.data
	var words := words_of(data)
	var columns: Dictionary = words.get("columns", {})
	var rows: Array[Dictionary] = []
	for aspect: String in data.aspects:
		var opposite := opposite_of(data, aspect)
		var reagent := Reading.reagent(data, aspect)
		rows.append({"id": "aspect_" + aspect, "cells": [
			{"text": "", "runes": [aspect]},
			{"text": aspect_name(data, aspect)},
			{"text": str(words.get("own_opposite", "")) if opposite == aspect else aspect_name(data, opposite),
				"link": "aspect_" + opposite},
			{"text": str(reagent.get("name", "")), "link": "reagent_" + str(reagent.get("id", ""))}]})
	var out: Array[Dictionary] = [_table([columns.get("rune"), columns.get("aspect"), columns.get("opposite"),
		columns.get("reagent")], rows)]
	return out


## Runes: the alphabet in three kinds, each rune with its shape.
static func _runes(sim: Simulation) -> Array[Dictionary]:
	var data := sim.data
	var words := words_of(data)
	var headings: Dictionary = words.get("headings", {})
	var lines: Dictionary = words.get("rune_lines", {})
	var kinds: Dictionary = (Reading.words_of(data).get("kinds", {}) as Dictionary)
	var out: Array[Dictionary] = [{"kind": "heading", "text": str(headings.get("domain", "")), "id": "domain"}]
	for aspect: String in data.aspects:
		out.append({"kind": "rune", "rune": aspect, "name": aspect_name(data, aspect), "id": "rune_" + aspect,
			"text": str(lines.get("domain", "")).format({"aspect": aspect_name(data, aspect),
				"reagent": Reading.reagent(data, aspect).get("name", "")})})
	out.append({"kind": "heading", "text": str(headings.get("impact", "")), "id": "impact"})
	for rune: String in [Enchant.BOOST, Enchant.GRANT]:
		out.append({"kind": "rune", "rune": rune, "name": str(kinds.get(rune, rune)), "id": "rune_" + rune,
			"text": str(lines.get(rune, ""))})
	out.append({"kind": "heading", "text": str(headings.get("mark", "")), "id": "mark"})
	for rune: String in [Enchant.MAKER] + Enchant.CURSES:
		var name := str(kinds.get(rune, rune))
		var row := {"kind": "rune", "rune": rune, "name": name, "id": "rune_" + rune,
			"text": str(lines.get(rune if rune == Enchant.MAKER else "curse", "")).format({"curse": name})}
		row["links"] = [{"id": "curse_" + rune, "name": name}]
		out.append(row)
	return out


## Skills: the grid of 28 pairs, spare cells written in as they are read;
## then the skills under each tag.
static func _skills(sim: Simulation) -> Array[Dictionary]:
	var data := sim.data
	var words := words_of(data)
	var headings: Dictionary = words.get("headings", {})
	var columns: Dictionary = words.get("columns", {})
	var aspects: Array = data.aspects.keys()
	var rows: Array[Dictionary] = []
	for i: int in aspects.size():
		for j: int in range(i, aspects.size()):
			var pair := [str(aspects[i]), str(aspects[j])]
			var skill := Enchant.skill_at(pair, data)
			var cells: Array = [{"text": pair_words(data, pair), "runes": pair}]
			if not skill.is_empty():
				cells.append({"text": str(Skills.def_of(data, skill).get("name", skill)), "link": "tag_" + Skills.tag_of(data, skill)})
				rows.append({"id": "skill_" + skill, "cells": cells})
				continue
			var id := cell_id(pair)
			var how := learned(sim, id, CELL_KEY)
			if how.is_empty():
				cells.append({"text": str(words.get("not_known", "")), "faint": true})
			else:
				var item := data.item_def(str(how["from"]))
				cells.append({"text": str(words.get("cell_read", "")).format({"item": item.get("name", how["from"]),
					"card": Enchant.card(Enchant.of_item(item), data)}), "hand": true,
					"note": str(words.get("learned", "")).format({"day": int(how["day"])})})
			rows.append({"id": id, "cells": cells})
	var out: Array[Dictionary] = [{"kind": "heading", "text": str(headings.get("grid", "")), "id": "grid"},
		_table([columns.get("pair"), columns.get("skill")], rows),
		{"kind": "heading", "text": str(headings.get("under_tags", ""))}]
	for tag: String in tags(data):
		var links: Array[Dictionary] = []
		var said := PackedStringArray()
		for skill: String in Skills.for_tag(data, tag):
			var def := Skills.def_of(data, skill)
			said.append("%s (%s)" % [def.get("name", skill), pair_words(data, def.get("aspects", []))])
			links.append({"id": "skill_" + skill, "name": str(def.get("name", skill))})
		out.append({"kind": "text", "id": "tag_" + tag, "text": "%s: %s." % [data.tag_label(tag), ", ".join(said)],
			"links": links})
	return out


## What a piece does: Grant and Boost in plain words, the card, and that
## pieces never stack.
static func _pieces(sim: Simulation) -> Array[Dictionary]:
	var data := sim.data
	var does: Dictionary = words_of(data).get("does", {})
	var kinds: Dictionary = (Reading.words_of(data).get("kinds", {}) as Dictionary)
	var example := Enchant.card({"skill": str(data.skill_order[0]) if not data.skill_order.is_empty() else "",
		"grants": 1, Enchant.BOOST: 2}, data)
	var out: Array[Dictionary] = [
		{"kind": "rune", "rune": Enchant.GRANT, "name": str(kinds.get(Enchant.GRANT, "")),
			"text": str(does.get("grant", "")).format({"level": Enchant.GRANT_LEVEL}), "id": "does_grant"},
		{"kind": "rune", "rune": Enchant.BOOST, "name": str(kinds.get(Enchant.BOOST, "")), "text": str(does.get("boost", "")),
			"id": "does_boost"},
		{"kind": "text", "text": str(does.get("card", "")).format({"example": example})},
		{"kind": "text", "text": str(does.get("stack", ""))},
		{"kind": "text", "text": str(does.get("kit", ""))}]
	return out


## Curses: the maker's mark, the four curses with their numbers from tuning,
## how one comes off, and what Tithe takes from each skill.
static func _curses(sim: Simulation) -> Array[Dictionary]:
	var data := sim.data
	var tuning := sim.tuning
	var words := words_of(data)
	var lines: Dictionary = words.get("curse_lines", {})
	var kinds: Dictionary = (Reading.words_of(data).get("kinds", {}) as Dictionary)
	var price: Dictionary = tuning.value("items.price")
	var table: Dictionary = tuning.value("items.unlucky")
	var days := tuning.get_int("items.dawdle_days")
	var out: Array[Dictionary] = []
	for kind: String in [Enchant.MAKER] + Enchant.CURSES:
		var text := str(lines.get(kind, "")).format({"maker": int(price.get("maker", 0)),
			"loot": SimMath.round_half_up(tuning.get_float("items.unlucky_loot_factor") * 100.0),
			"from": _first_unlucky(table), "days": str(lines.get("day", "")) if days == 1
				else str(lines.get("days", "")).format({"days": days})})
		out.append({"kind": "rune", "rune": kind, "name": str(kinds.get(kind, kind)), "text": text, "id": "curse_" + kind})
		if kind == Enchant.UNLUCKY:
			for level: int in range(_first_unlucky(table), Enchant.MAX_LEVEL + 1):
				var at: Dictionary = table.get(str(level), {})
				out.append({"kind": "text", "text": str(lines.get("unlucky_level", "")).format({"level": level,
					"per_level": int(at.get("per_level", 0)), "per_gap": int(at.get("per_gap", 0))})})
	out.append({"kind": "text", "text": str(lines.get("highest", ""))})
	out.append({"kind": "text", "text": str(lines.get("off", "")).format({"cost": tuning.get_int("money.temple_curse")})})
	var columns: Dictionary = words.get("columns", {})
	var rows: Array[Dictionary] = []
	for skill: String in data.skill_order:
		var mirrored := Enchant.mirror({"skill": skill}, data)
		rows.append({"cells": [{"text": str(Skills.def_of(data, skill).get("name", skill)), "link": "skill_" + skill},
			{"text": str(Skills.def_of(data, mirrored).get("name", mirrored)) if not mirrored.is_empty()
				else str(words.get("nothing", "")), "link": "skill_" + mirrored if not mirrored.is_empty() else ""}]})
	out.append({"kind": "heading", "text": str((words.get("headings", {}) as Dictionary).get("mirror", ""))})
	out.append(_table([columns.get("skill"), columns.get("takes")], rows))
	return out


## The first level of Unlucky that makes a short line likelier to go wrong.
static func _first_unlucky(table: Dictionary) -> int:
	for level: int in range(1, Enchant.MAX_LEVEL + 1):
		var at: Dictionary = table.get(str(level), {})
		if int(at.get("per_level", 0)) > 0 or int(at.get("per_gap", 0)) > 0:
			return level
	return Enchant.MAX_LEVEL


## Reading: the rules of the glass, with tuning's numbers, and what the road
## reads.
static func _reading(sim: Simulation) -> Array[Dictionary]:
	var data := sim.data
	var tuning := sim.tuning
	var words := words_of(data)
	var lines: Dictionary = words.get("reading_lines", {})
	var segment := tuning.get_int("reading.segment")
	var out: Array[Dictionary] = []
	for key: String in ["open", "test", "impact"]:
		out.append({"kind": "text", "text": str(lines.get(key, ""))})
	out.append({"kind": "text", "text": str(lines.get("stress", "")).format({
		"aligned": tuning.get_int("reading.stress.aligned"), "opposed": tuning.get_int("reading.stress.opposed"),
		"neutral": tuning.get_int("reading.stress.neutral")})})
	out.append({"kind": "text", "text": str(lines.get("condition", "")).format({"segment": segment})})
	for key: String in ["burn", "mark"]:
		out.append({"kind": "text", "text": str(lines.get(key, ""))})
	out.append({"kind": "text", "text": str(lines.get("call", "")).format({"wrong": tuning.get_int("reading.wrong_call")})})
	var road: Dictionary = data.reagents_doc.get("road", {})
	out.append({"kind": "heading", "text": str((words.get("headings", {}) as Dictionary).get("road", ""))})
	out.append({"kind": "text", "text": str(lines.get("road", "")).format({"tag": data.tag_label(str(road.get("tag", "")))})})
	var columns: Dictionary = words.get("columns", {})
	var rows: Array[Dictionary] = []
	for level: Variant in road.get("levels", []):
		rows.append({"cells": [{"text": str(int(level["level"]))}, {"text": str(int(level["items"]))},
			{"text": str(int(level["runes"]))}]})
	out.append(_table([columns.get("level"), columns.get("pieces"), columns.get("runes")], rows))
	return out


## Reagents: the ring, then each reagent's rarity, seller and parts.
static func _reagents(sim: Simulation) -> Array[Dictionary]:
	var data := sim.data
	var words := words_of(data)
	var columns: Dictionary = words.get("columns", {})
	var rows: Array[Dictionary] = []
	var out: Array[Dictionary] = [{"kind": "heading", "text": str((words.get("headings", {}) as Dictionary).get("ring", ""))}]
	for record: Variant in Reading.reagents(data):
		var reagent := record as Dictionary
		var aspect := str(reagent.get("aspect", ""))
		var against := PackedStringArray()
		for other: Variant in reagent.get("opposed", []):
			against.append(aspect_name(data, str(other)))
		rows.append({"id": "reagent_" + str(reagent.get("id", "")), "cells": [{"text": str(reagent.get("name", ""))},
			{"text": aspect_name(data, aspect), "runes": [aspect], "link": "aspect_" + aspect},
			{"text": ", ".join(against)}]})
	out.append(_table([columns.get("reagent"), columns.get("aspect"), columns.get("flares")], rows))
	var rarities: Dictionary = words.get("rarities", {})
	for record: Variant in Reading.reagents(data):
		var reagent := record as Dictionary
		var seller := str(reagent.get("sold_by", ""))
		var sold := str(words.get("sold_by", "")).format({"trader": data.trader_def(seller).get("name", seller)}) \
			if not seller.is_empty() else str(words.get("sold_by_nobody", ""))
		var text := str(words.get("reagent_line", "")).format({"rarity": rarities.get(str(reagent.get("rarity", "")), ""),
			"sold": sold})
		var parts := parts_for(data, str(reagent.get("aspect", "")))
		if not parts.is_empty():
			text += " " + str(words.get("parts", "")).format({"parts": ", ".join(parts)})
		out.append({"kind": "rune", "rune": str(reagent.get("aspect", "")), "name": str(reagent.get("name", "")), "text": text})
	return out


## Alchemy (K10): each process with its tool, what goes in and what comes
## out; then the recipes, each a product and what it needs by form and
## aspect, the opposite worked out (Alchemy.need_aspect).
static func _alchemy(sim: Simulation) -> Array[Dictionary]:
	var data := sim.data
	var words := words_of(data)
	var lines: Dictionary = words.get("alchemy_lines", {})
	var headings: Dictionary = words.get("headings", {})
	var columns: Dictionary = words.get("columns", {})
	var forms := {}
	var out: Array[Dictionary] = [{"kind": "heading", "text": str(headings.get("processes", "")), "id": "processes"}]
	for record: Variant in Alchemy.processes(data):
		var process := record as Dictionary
		var takes := int(process.get("takes", 1))
		forms[str(process.get("form", ""))] = str(process.get("form_name", ""))
		var goes_in := str(lines.get("one" if takes == 1 else "many", "")).format({"count": Simulation.NUMBER_WORDS[mini(takes, 8)],
			"dry": str(lines.get("dry", "")) if bool(process.get("dry", false)) else ""}).strip_edges().replace("  ", " ")
		if bool(process.get("same_aspect", false)):
			goes_in += " " + str(lines.get("one_aspect", ""))
		out.append({"kind": "text", "id": "process_" + str(process.get("id", "")), "text": str(lines.get(
			"process" if takes == 1 else "process_many", "")).format({"name": str(process.get("name", "")),
				"tool": str(process.get("tool", "")).to_lower(), "in": _first_up(goes_in),
				"form": str(process.get("form_name", "")).to_lower()})})
	out.append({"kind": "text", "text": str(lines.get("materials", ""))})
	out.append({"kind": "heading", "text": str(headings.get("recipes", "")), "id": "recipes"})
	var rows: Array[Dictionary] = []
	for record: Variant in Alchemy.recipes(data):
		var recipe := record as Dictionary
		var makes := str(recipe.get("makes", ""))
		var aspect := str(recipe.get("aspect", ""))
		var needs := PackedStringArray()
		for need: Variant in recipe.get("needs", []):
			var wants := Alchemy.need_aspect(data, recipe, need)
			needs.append(str(lines.get("stock", "")).format({"aspect": aspect_name(data, wants) if not wants.is_empty()
				else str(lines.get("any", "")), "form": str(forms.get(str((need as Dictionary).get("form", "")), "")).to_lower()}))
		var said := str(lines.get("and", " and ")).join(needs).to_lower()
		rows.append({"id": "recipe_" + str(recipe.get("id", "")), "cells": [
			{"text": data.item_name(makes), "link": "reagent_" + makes if _is_reagent(data, makes) else ""},
			{"text": aspect_name(data, aspect), "runes": [aspect], "link": "aspect_" + aspect},
			{"text": _first_up(said)}]})
	out.append(_table([columns.get("product"), columns.get("aspect"), columns.get("needs")], rows))
	out.append({"kind": "text", "text": str(lines.get("keeps", ""))})
	return out


static func _is_reagent(data: GameData, id: String) -> bool:
	for record: Variant in Reading.reagents(data):
		if str((record as Dictionary).get("id", "")) == id:
			return true
	return false


static func _first_up(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## The names of the parts whose record names an aspect as their reagent.
static func parts_for(data: GameData, aspect: String) -> PackedStringArray:
	var out := PackedStringArray()
	for item: Variant in data.items.values():
		if item is Dictionary and str((item as Dictionary).get("reagent", "")) == aspect and str(item.get("kind", "")) != Reading.KIND:
			out.append(str(item.get("name", "")))
	out.sort()
	return out


# --- Indexes ---------------------------------------------------------------------------


## Every name the book prints a block for, each a link to where it is:
## "Fire: the aspect, the rune".
static func _names_index(sim: Simulation, sections: Array[Dictionary]) -> Dictionary:
	var words := words_of(sim.data)
	var kinds: Dictionary = words.get("index_kinds", {})
	var by_name := {}
	var add := func(name: String, id: String, kind: String) -> void:
		if name.is_empty():
			return
		if not by_name.has(name):
			by_name[name] = []
		(by_name[name] as Array).append({"id": id, "name": str(kinds.get(kind, kind))})
	for aspect: String in sim.data.aspects:
		add.call(aspect_name(sim.data, aspect), "aspect_" + aspect, "aspect")
		add.call(aspect_name(sim.data, aspect), "rune_" + aspect, "rune")
	var reading_kinds: Dictionary = Reading.words_of(sim.data).get("kinds", {})
	for rune: String in [Enchant.BOOST, Enchant.GRANT, Enchant.MAKER]:
		add.call(str(reading_kinds.get(rune, rune)), "rune_" + rune, "rune")
	for kind: String in Enchant.CURSES:
		add.call(str(reading_kinds.get(kind, kind)), "curse_" + kind, "curse")
	for skill: String in sim.data.skill_order:
		add.call(str(Skills.def_of(sim.data, skill).get("name", skill)), "skill_" + skill, "skill")
	for tag: String in tags(sim.data):
		add.call(sim.data.tag_label(tag), "tag_" + tag, "tag")
	for record: Variant in Reading.reagents(sim.data):
		add.call(str((record as Dictionary).get("name", "")), "reagent_" + str((record as Dictionary).get("id", "")), "reagent")
	if Alchemy.on(sim.tuning):
		for record: Variant in Alchemy.processes(sim.data):
			add.call(str((record as Dictionary).get("name", "")), "process_" + str((record as Dictionary).get("id", "")), "process")
		for record: Variant in Alchemy.recipes(sim.data):
			add.call(sim.data.item_name(str((record as Dictionary).get("makes", ""))),
				"recipe_" + str((record as Dictionary).get("id", "")), "recipe")
	var lines: Array[Dictionary] = []
	for name: String in by_name:
		var links: Array = by_name[name]
		lines.append({"text": "%s: %s" % [name, ", ".join(PackedStringArray(links.map(func(link: Dictionary) -> String: return str(link["name"]))))],
			"links": links})
	lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["text"]).naturalnocasecmp_to(str(b["text"])) < 0)
	return {"id": "names", "heading": str(words.get("index_names", "")), "lines": lines}


## The makers' marks the guild has read, in the clerk's hand.
static func _makers_index(sim: Simulation) -> Dictionary:
	var words := words_of(sim.data)
	var lines: Array[Dictionary] = []
	var known: Dictionary = sim.books_known.get(BOOK, {})
	for id: String in known:
		var how := learned(sim, id, MAKER_KEY)
		if not id.begins_with("maker_") or how.is_empty():
			continue
		var item := sim.data.item_def(str(how["from"]))
		var mark: Variant = Enchant.of_item(item).get("mark")
		var text := str((mark as Dictionary).get("text", "")) if mark is Dictionary else ""
		lines.append({"text": str(words.get("maker_line", "")).format({"text": text}), "links": [], "hand": true,
			"note": str(words.get("maker_note", "")).format({"item": str(item.get("name", how["from"])).to_lower(),
				"day": int(how["day"])})})
	lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["text"]).naturalnocasecmp_to(str(b["text"])) < 0)
	return {"id": "makers", "heading": str(words.get("index_makers", "")), "lines": lines}


# --- Helpers ---------------------------------------------------------------------------


static func _table(columns: Array, rows: Array[Dictionary]) -> Dictionary:
	var heads: Array[String] = []
	for column: Variant in columns:
		heads.append(str(column) if column != null else "")
	return {"kind": "table", "columns": heads, "rows": rows}


## The tags in the skills' order.
static func tags(data: GameData) -> Array[String]:
	var out: Array[String] = []
	for skill: String in data.skill_order:
		var tag := Skills.tag_of(data, skill)
		if not out.has(tag):
			out.append(tag)
	return out


static func aspect_name(data: GameData, aspect: String) -> String:
	return str((data.aspects.get(aspect, {}) as Dictionary).get("name", aspect))


static func opposite_of(data: GameData, aspect: String) -> String:
	return str((data.aspects.get(aspect, {}) as Dictionary).get("opposite", aspect))


## "Fire and Body"; "Body and Body".
static func pair_words(data: GameData, pair: Array) -> String:
	if pair.size() < 2:
		return ""
	return str(words_of(data).get("pair", "")).format({"one": aspect_name(data, str(pair[0])),
		"other": aspect_name(data, str(pair[1]))})


static func words_of(data: GameData) -> Dictionary:
	var doc: Variant = data.reports.get(BOOK + "_book", {})
	return doc if doc is Dictionary else {}
