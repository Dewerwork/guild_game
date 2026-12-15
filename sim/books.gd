class_name Books
extends RefCounted
## The two books at the desk (dispatch puzzle K5a; brief 10;
## docs/design/bestiary-requirements.md and perils-book-requirements.md):
## the bestiary, for what fights back, and the book of perils, for what a
## place does to people. Both are always right: they can be incomplete, but
## nothing printed or written in them is ever wrong.
##
## A creature (data/bestiary/<id>.json):
##
##   {"id", "name", "kind", "rarity": "common" | "uncommon" | "rare",
##    "folk_names": [...], "signs": [sign ids, data/bestiary/signs.json],
##    "lives_in": [map kinds], "calls_for": {"by_force": [line, ...],
##    "by_bargain": [line, ...]}, "group": {"usual": count, count: adds},
##    "look_alikes": [ids], "parts": [{"id", "name"?, "aspect", "form"}],
##    "lore", "hearsay"?, "known_at_start"?, "draft"}
##
## A peril (data/perils/<id>.json) has "found_in" for "lives_in", a plain
## list for "calls_for" (a peril cannot be bargained with), "runs" ("spot",
## "through" or "everywhere") for "group", and "salvage" for "parts". A
## line is {"tag", "level", "count": "best" | "whole", "stake"}.
##
## What the clerk knows is books_known on the simulation: book -> entry id
## -> key -> {"day", "source", "from"?}, holding only what was learned
## (and "debriefs", how many debriefs have met it: BookLearning). What
## a new copy prints comes from the entry's rarity (books.known_at_start),
## or the entry's own known_at_start. The keys: name, kind, hearsay,
## folk_names, lives_in (found_in), tags (which tags it calls for, without
## levels), calls_for (the levels, counting and stake), group (runs),
## look_alikes, lore, and one a sign ("sign:<id>") and a part ("part:<id>",
## a peril's salvage too). With books.learning off every entry is printed in
## full, as K5 had it.

const BESTIARY := "bestiary"
const PERILS := "perils"
const BOOKS: Array[String] = [BESTIARY, PERILS]
const RARITIES: Array[String] = ["common", "uncommon", "rare"]
## How many there are, fewest first: the facts' count, and a creature's usual group.
const COUNTS: Array[String] = ["one", "pair", "few", "pack", "many"]
## How far a peril runs, least first.
const RUNS: Array[String] = ["spot", "through", "everywhere"]
## A creature's ways of being dealt with; the client's want picks one.
const WAYS: Array[String] = ["by_force", "by_bargain"]
const FORCE := "by_force"
## A line's counting: the best single member, or the whole party (books.whole_rule).
const LINE_COUNTS: Array[String] = ["best", "whole"]
const CREATURE_FIELDS: Array[String] = ["id", "name", "kind", "rarity", "folk_names", "signs", "lives_in", "calls_for",
	"group", "look_alikes", "parts", "lore", "hearsay", "known_at_start", "draft"]
const PERIL_FIELDS: Array[String] = ["id", "name", "kind", "rarity", "folk_names", "signs", "found_in", "calls_for",
	"runs", "look_alikes", "salvage", "lore", "hearsay", "known_at_start", "draft"]
## The fields every entry must have (docs/content/creature.md, peril.md).
const CREATURE_NEEDED: Array[String] = ["id", "name", "kind", "rarity", "folk_names", "signs", "lives_in", "calls_for",
	"group", "look_alikes", "parts", "lore"]
const PERIL_NEEDED: Array[String] = ["id", "name", "kind", "rarity", "folk_names", "signs", "found_in", "calls_for",
	"runs", "look_alikes", "salvage", "lore"]
## The keys of an entry the clerk can know, in the order a page prints them.
## "signs" and "parts" stand for one key a sign or part.
const KEYS: Array[String] = ["name", "kind", "hearsay", "folk_names", "signs", "lives_in", "tags", "calls_for", "group",
	"look_alikes", "parts", "lore"]
## Where each learned key came from.
const SOURCES: Array[String] = ["debrief", "client", "job", "part", "collegium", "trader", "scouting", "hall"]
const SIGN := "sign:"
const PART := "part:"
## The aspects a part may have come from data/aspects.json (Skills).
const FORMS: Array[String] = ["raw"]
## The kinds of place an entry may live or be found in, beyond the map's
## terrains and kinds of place.
const ANYWHERE := "anywhere"


## True when the books start part-printed and the clerk learns the rest.
static func on(tuning: Tuning) -> bool:
	return tuning.has("books.learning") and bool(tuning.value("books.learning")) and FactsToTags.on(tuning)


# ---------------------------------------------------------------------------
# The records


## Every entry of a book, in file-name order.
static func defs(data: GameData, book: String) -> Array[Dictionary]:
	return data.bestiary if book == BESTIARY else data.perils


## An entry, or {}.
static func def_of(data: GameData, book: String, id: String) -> Dictionary:
	return data.creature_def(id) if book == BESTIARY else data.peril_def(id)


## A sign's words, or "".
static func sign_text(data: GameData, book: String, sign: String) -> String:
	return str((data.book_signs.get(book, {}) as Dictionary).get(sign, ""))


## Where an entry lives (bestiary) or is found (perils).
static func places_of(def: Dictionary, book: String) -> Array:
	var out: Variant = def.get("lives_in" if book == BESTIARY else "found_in", [])
	return out if out is Array else []


## An entry's parts (bestiary) or salvage (perils): [{"id", "name"?, "aspect", "form"}].
static func parts_of(def: Dictionary, book: String) -> Array:
	var out: Variant = def.get("parts" if book == BESTIARY else "salvage", [])
	return out if out is Array else []


## An entry's lines, the way picked for a creature (by_force unless the
## client wants a bargain and the creature takes one): [{"tag", "level",
## "count", "stake"}], as written.
static func calls(def: Dictionary, book: String, want: String = FORCE) -> Array:
	var calls_for: Variant = def.get("calls_for", [])
	if book == PERILS:
		return calls_for if calls_for is Array else []
	if not calls_for is Dictionary:
		return []
	var way: Variant = calls_for.get(want if (calls_for as Dictionary).has(want) else FORCE, [])
	return way if way is Array else []


## The levels a count adds to a creature's lines (brief 10.2; K-43): a pack
## adds books.pack_adds and many books.many_adds, less what the creature's
## usual group already adds, so a swarm creature adds nothing; the entry's
## group may give its own figure for a count (the owlbear's pair).
static func count_adds(def: Dictionary, count: String, tuning: Tuning) -> int:
	var group: Dictionary = def.get("group", {}) if def.get("group") is Dictionary else {}
	if group.has(count) and not count == "usual":
		return maxi(0, int(group[count]))
	return maxi(0, _plain_adds(count, tuning) - _plain_adds(str(group.get("usual", "one")), tuning))


static func _plain_adds(count: String, tuning: Tuning) -> int:
	match count:
		"pack":
			return tuning.get_int("books.pack_adds")
		"many":
			return tuning.get_int("books.many_adds")
	return 0


## The levels how far a peril runs adds: through the place
## books.through_adds, everywhere books.everywhere_adds.
static func runs_adds(runs: String, tuning: Tuning) -> int:
	match runs:
		"through":
			return tuning.get_int("books.through_adds")
		"everywhere":
			return tuning.get_int("books.everywhere_adds")
	return 0


## The puzzle's counting rule for a line's count word.
static func rule_of(count: String, tuning: Tuning) -> String:
	return str(tuning.value("books.whole_rule")) if count == "whole" else "best"


## Whether an ordinary job may come into the month's pool (brief 10.2;
## K-15): up to interview.name_creature_until_day, only one whose facts name
## no creature or peril but a common one, so clients name what the clerk's
## copy prints in full. The pool is drawn at each month's start. Any job,
## with the books not learning.
static func drawable(sim: Simulation, def: Dictionary) -> bool:
	var facts: Variant = def.get("facts")
	if not on(sim.tuning) or not facts is Dictionary \
			or sim.calendar.day > sim.tuning.get_int("interview.name_creature_until_day"):
		return true
	for book: String in BOOKS:
		var id: Variant = (facts as Dictionary).get("creature" if book == BESTIARY else "peril")
		if id is String and not (id as String).is_empty() \
				and str(def_of(sim.data, book, id).get("rarity", "common")) != "common":
			return false
	return true


# ---------------------------------------------------------------------------
# What the clerk knows


## Every key an entry has, in page order: a sign and a part each its own.
static func all_keys(def: Dictionary, book: String) -> Array[String]:
	var out: Array[String] = []
	for key: String in KEYS:
		match key:
			"hearsay":
				if not str(def.get("hearsay", "")).is_empty():
					out.append(key)
			"signs":
				for sign: Variant in def.get("signs", []):
					out.append(SIGN + str(sign))
			"parts":
				for part: Variant in parts_of(def, book):
					if part is Dictionary:
						out.append(PART + str(part.get("id", "")))
			"lore":
				if not str(def.get("lore", "")).is_empty():
					out.append(key)
			_:
				out.append(key)
	return out


## The keys a new copy prints for an entry: its own known_at_start, or its
## rarity's from books.known_at_start. "all" is every key; "signs:3" the
## first three signs; "signs" and "parts" all of them.
static func printed(def: Dictionary, book: String, tuning: Tuning) -> Array[String]:
	var listed: Variant = def.get("known_at_start")
	if not listed is Array:
		var by_rarity: Variant = tuning.value("books.known_at_start") if tuning.has("books.known_at_start") else {}
		listed = (by_rarity as Dictionary).get(str(def.get("rarity", "common")), ["all"]) if by_rarity is Dictionary else ["all"]
	var keys := all_keys(def, book)
	var out: Array[String] = []
	for entry: Variant in listed:
		var word := str(entry)
		if word == "all":
			return keys
		var signs := word.begins_with("signs")
		if signs or word == "parts" or word == "salvage":
			var how_many := int(word.get_slice(":", 1)) if word.contains(":") else 1 << 20
			var prefix := SIGN if signs else PART
			for key: String in keys:
				if key.begins_with(prefix) and how_many > 0 and not out.has(key):
					out.append(key)
					how_many -= 1
		elif word == "found_in":
			out.append("lives_in")
		elif word == "runs":
			out.append("group")
		elif keys.has(word) and not out.has(word):
			out.append(word)
	if not out.has("name"):
		out.push_front("name")
	return out


## Whether the clerk's copy shows a key of an entry: printed, or learned.
## With the books not learning, everything is printed.
static func knows(sim: Simulation, book: String, id: String, key: String) -> bool:
	if not on(sim.tuning):
		return true
	if not learned(sim, book, id, key).is_empty():
		return true
	return printed(def_of(sim.data, book, id), book, sim.tuning).has(key)


## How the clerk learned a key: {"day", "source", "from"?}, or {} if they
## did not (printed, or not known).
static func learned(sim: Simulation, book: String, id: String, key: String) -> Dictionary:
	var by_entry: Variant = (sim.books_known.get(book, {}) as Dictionary).get(id)
	if not by_entry is Dictionary:
		return {}
	var found: Variant = (by_entry as Dictionary).get(key)
	return found if found is Dictionary else {}


## True when the clerk's copy shows every key of the entry.
static func complete(sim: Simulation, book: String, id: String) -> bool:
	var def := def_of(sim.data, book, id)
	return all_keys(def, book).all(func(key: String) -> bool: return knows(sim, book, id, key))


## Writes keys of an entry into the clerk's copy, from a source on a day
## ("from": who, for the small writing, if anyone). Only keys the entry has
## and the copy does not show yet. Returns the keys written.
static func learn(sim: Simulation, book: String, id: String, keys: Array, source: String, from: String = "") -> Array[String]:
	var out: Array[String] = []
	if not on(sim.tuning):
		return out
	var def := def_of(sim.data, book, id)
	if def.is_empty():
		return out
	var has := all_keys(def, book)
	for key: Variant in keys:
		var word := str(key)
		if not has.has(word) or knows(sim, book, id, word) or out.has(word):
			continue
		if not sim.books_known.has(book):
			sim.books_known[book] = {}
		if not (sim.books_known[book] as Dictionary).has(id):
			sim.books_known[book][id] = {}
		var how := {"day": sim.calendar.day, "source": source}
		if not from.is_empty():
			how["from"] = from
		sim.books_known[book][id][word] = how
		out.append(word)
	return out


## The keys of an entry the copy does not show yet, in page order.
static func unknown(sim: Simulation, book: String, id: String) -> Array[String]:
	var out: Array[String] = []
	for key: String in all_keys(def_of(sim.data, book, id), book):
		if not knows(sim, book, id, key):
			out.append(key)
	return out


## What the save keeps: books_known, only once something is learned.
static func saved(sim: Simulation) -> Dictionary:
	return {"books_known": sim.books_known.duplicate(true)} if not sim.books_known.is_empty() else {}


static func loaded(sim: Simulation, saved_extra: Dictionary) -> void:
	var known: Variant = saved_extra.get("books_known")
	sim.books_known = (known as Dictionary).duplicate(true) if known is Dictionary else {}


# ---------------------------------------------------------------------------
# Checks


## The kinds of place an entry may name: the map's terrains and kinds of
## place, and anywhere.
static func place_kinds() -> Array[String]:
	var out: Array[String] = []
	out.append_array(Region.TERRAINS)
	for kind: String in Region.PLACE_KINDS:
		if kind != "exit" and not out.has(kind):
			out.append(kind)
	out.append(ANYWHERE)
	return out


## Every pair of entries in a book that share at least `least` signs, for a
## writer to see which need a deciding sign (bestiary 7): [[id, id, shared]].
static func sign_pairs(data: GameData, book: String, least: int = 3) -> Array:
	var out: Array = []
	var list := defs(data, book)
	for i: int in range(list.size()):
		for j: int in range(i + 1, list.size()):
			var shared: Array = (list[i].get("signs", []) as Array).filter(
				func(sign: Variant) -> bool: return (list[j].get("signs", []) as Array).has(sign))
			if shared.size() >= least:
				out.append([str(list[i]["id"]), str(list[j]["id"]), shared])
	return out


## The tuning, both books' records and their signs. Returns the problems found.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var tuning := data.tuning
	if tuning.has("books.learning") and not tuning.value("books.learning") is bool:
		problems.append("Tuning books.learning should be true or false.")
	for key: String in ["pack_adds", "many_adds", "through_adds", "everywhere_adds", "peril_stack_adds"]:
		if tuning.has("books." + key) and tuning.get_int("books." + key) < 0:
			problems.append("Tuning books.%s should be 0 or more." % key)
	if tuning.has("books.whole_rule") and not Puzzle.RULES.has(str(tuning.value("books.whole_rule"))):
		problems.append("Tuning books.whole_rule should be one of %s." % ", ".join(Puzzle.RULES))
	var by_rarity: Variant = tuning.value("books.known_at_start") if tuning.has("books.known_at_start") else {}
	if by_rarity is Dictionary:
		for rarity: String in RARITIES:
			if not (by_rarity as Dictionary).get(rarity) is Array:
				problems.append("Tuning books.known_at_start needs a list for %s." % rarity)
	for book: String in BOOKS:
		problems.append_array(_validate_book(data, book))
	return problems


static func _validate_book(data: GameData, book: String) -> Array[String]:
	var problems: Array[String] = []
	var top := data.tuning.get_int("skills.max_level")
	var words := words_of(data, book)
	var kinds: Dictionary = words.get("kinds", {}) if words.get("kinds") is Dictionary else {}
	var places := place_kinds()
	var signs: Dictionary = data.book_signs.get(book, {})
	var fields := CREATURE_FIELDS if book == BESTIARY else PERIL_FIELDS
	var seen := {}
	var used_signs := {}
	for def: Dictionary in defs(data, book):
		var id := str(def.get("id", ""))
		var label := "%s entry %s" % ["Bestiary" if book == BESTIARY else "Book of perils", id]
		if seen.has(id):
			problems.append("%s is written twice." % label)
		seen[id] = true
		for field: Variant in def:
			if not fields.has(str(field)):
				problems.append("%s has an unknown field, %s." % [label, field])
		for field: String in (CREATURE_NEEDED if book == BESTIARY else PERIL_NEEDED):
			if not def.has(field):
				problems.append("%s has no %s." % [label, field])
		if str(def.get("name", "")).is_empty():
			problems.append("%s has no name." % label)
		if not kinds.has(str(def.get("kind", ""))):
			problems.append("%s is of kind %s; the kinds are %s." % [label, def.get("kind", ""), ", ".join(PackedStringArray(kinds.keys()))])
		if not RARITIES.has(str(def.get("rarity", ""))):
			problems.append("%s has rarity %s; it is one of %s." % [label, def.get("rarity", ""), ", ".join(RARITIES)])
		if not _strings(def.get("folk_names", [])):
			problems.append("%s's folk_names should be a list of words." % label)
		var own_signs: Variant = def.get("signs")
		if not own_signs is Array or (own_signs as Array).is_empty():
			problems.append("%s needs signs: ids from its book's signs.json." % label)
		else:
			for sign: Variant in own_signs:
				if not signs.has(str(sign)):
					problems.append("%s gives the sign %s, which is not in its book's signs.json." % [label, sign])
				used_signs[str(sign)] = true
		var where := places_of(def, book)
		if where.is_empty():
			problems.append("%s needs %s: kinds of place from the map." % [label, "lives_in" if book == BESTIARY else "found_in"])
		for kind: Variant in where:
			if not places.has(str(kind)):
				problems.append("%s names %s, which is no kind of place the map has." % [label, kind])
		problems.append_array(_validate_calls(label, def, book, data, top))
		if book == BESTIARY:
			var group: Variant = def.get("group")
			if not group is Dictionary or not COUNTS.has(str((group as Dictionary).get("usual", ""))):
				problems.append("%s needs group: {\"usual\": one of %s}." % [label, ", ".join(COUNTS)])
			else:
				for count: Variant in group:
					if str(count) != "usual" and (not COUNTS.has(str(count)) or int(group[count]) < 0):
						problems.append("%s's group gives %s; each other key is a count, with the levels it adds." % [label, count])
		elif not RUNS.has(str(def.get("runs", ""))):
			problems.append("%s needs runs: one of %s." % [label, ", ".join(RUNS)])
		for other: Variant in def.get("look_alikes", []):
			if def_of(data, book, str(other)).is_empty() or str(other) == id:
				problems.append("%s names a look-alike, %s, that is not another entry in its book." % [label, other])
		for part: Variant in parts_of(def, book):
			if not part is Dictionary or str((part as Dictionary).get("id", "")).is_empty():
				problems.append("%s has a part with no id." % label)
				continue
			if not data.aspects.has(str(part.get("aspect", ""))):
				problems.append("%s's part %s has aspect %s, which is not one of the seven." % [label, part["id"], part.get("aspect", "")])
			if not FORMS.has(str(part.get("form", ""))):
				problems.append("%s's part %s has form %s; it is one of %s." % [label, part["id"], part.get("form", ""), ", ".join(FORMS)])
			var item := data.item_def(str(part["id"]))
			if item.is_empty() and str(part.get("name", "")).is_empty():
				problems.append("%s's part %s is no item, so it needs a name." % [label, part["id"]])
		var listed: Variant = def.get("known_at_start")
		if listed != null and not _strings(listed):
			problems.append("%s's known_at_start should be a list of keys." % label)
	for sign: String in signs:
		if not used_signs.has(sign):
			problems.append("The %s's signs.json has %s, which no entry gives." % [book, sign])
		if str(signs[sign]).is_empty():
			problems.append("The %s's sign %s has no words." % [book, sign])
	return problems


static func _validate_calls(label: String, def: Dictionary, book: String, data: GameData, top: int) -> Array[String]:
	var problems: Array[String] = []
	var ways: Array = []
	var calls_for: Variant = def.get("calls_for")
	if book == PERILS:
		ways = [calls_for]
	elif not calls_for is Dictionary or not (calls_for as Dictionary).has(FORCE):
		return ["%s needs calls_for: {\"by_force\": [lines], \"by_bargain\": [lines]?}." % label]
	else:
		for way: Variant in calls_for:
			if not WAYS.has(str(way)):
				problems.append("%s's calls_for has %s; the ways are %s." % [label, way, ", ".join(WAYS)])
			ways.append(calls_for[way])
	for lines: Variant in ways:
		if not lines is Array or (lines as Array).is_empty():
			problems.append("%s needs at least one line it calls for." % label)
			continue
		var tags := {}
		for line: Variant in lines:
			if not line is Dictionary or not data.tags.has(str((line as Dictionary).get("tag", ""))):
				problems.append("%s calls for an unknown tag: %s." % [label, line])
				continue
			var level := int(line.get("level", 0))
			if level < 0 or level > top:
				problems.append("%s has %s at level %d, outside 0 to %d." % [label, line["tag"], level, top])
			if not LINE_COUNTS.has(str(line.get("count", ""))):
				problems.append("%s counts %s as %s; it is %s." % [label, line["tag"], line.get("count", ""), " or ".join(LINE_COUNTS)])
			if not Puzzle.STAKES.has(str(line.get("stake", ""))):
				problems.append("%s stakes %s on %s; it is one of %s." % [label, line["tag"], line.get("stake", ""), ", ".join(Puzzle.STAKES)])
			if tags.has(str(line["tag"])):
				problems.append("%s calls for %s twice in one way." % [label, line["tag"]])
			tags[str(line["tag"])] = true
	return problems


static func _strings(value: Variant) -> bool:
	return value is Array and (value as Array).all(func(each: Variant) -> bool: return each is String and not (each as String).is_empty())


## A book's words (data/reports/books.json): heading, kinds and the rest.
static func words_of(data: GameData, book: String) -> Dictionary:
	var doc: Variant = data.reports.get("books", {})
	var out: Variant = (doc as Dictionary).get(book, {}) if doc is Dictionary else {}
	return out if out is Dictionary else {}
