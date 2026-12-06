class_name TownMaker
extends RefCounted
## Makes the town once, when a campaign starts (town-build-brief 7.4), on its
## own generator ("%d|town"). It reads only the content and the seed, so the
## same seed gives the same town, and a save from before the town (SaveFile,
## version 8) gains the town a new campaign on its seed has.
##
## 1. The written townspeople, from data/townsfolk/. A client who lives in
##    the country is in the town's list, to remember and be found, but is no
##    anchor and does not count toward town.size.
## 2. Each adventurer with nobody in town who would come to the desk for them
##    (no kin, spouse, sweetheart or friend) gains one made tie: a drinking
##    friend, a landlady or a sweetheart (town design 6).
## 3. The people the quests mention: the cooper and his sons, a client's
##    grandmother, the sexton, an orchard keeper's son (town design 1.2).
## 4. Households round the anchors, in that order, until the town holds
##    town.size people. A written person may name their household, or none.
##    Steps 2 and 3 are made whatever the size, so a world with many
##    adventurers (the scale world) holds more.
## 5. Each tie gives both sides a starting liking by its kind.
##
## The templates and names are in data/town/. A made person takes a first
## name that nobody in the content and nobody made before them has, while the
## lists last (rule 6), an age, a temperament drawn about temperament.default
## by town.temperament_spread, a home and workplace from their anchor's or the
## template's, and a tie to their anchor. The record they were made from is
## saved with them (Townsperson.made).

## The ties that would bring someone to the desk at a death (town design 6).
const CLOSE: Array[String] = ["kin", "spouse", "sweetheart", "friend"]
## What a template may say about a made person's gender: one, either, the
## other one from the anchor's, or one the anchor is drawn to.
const GENDERS: Array[String] = ["man", "woman", "any", "other", "drawn"]
## Where a template may say they live or work, besides a place id: with the
## anchor (their home, or their workplace), at their own home (works only),
## or nowhere in particular.
const WITH := "with"
const HOME := "home"

var _sim: Simulation
var _data: GameData
var _rng := RandomNumberGenerator.new()
## First names a made person may not take.
var _taken: Dictionary = {}
var _next := 1
## How many in the town's list live in town: who town.size counts.
var _in_town := 0


## Fills sim.town and gives every tie its feelings.
static func make(sim: Simulation) -> void:
	var maker := TownMaker.new()
	maker._sim = sim
	maker._data = sim.data
	maker._rng.seed = ("%d|town" % sim.rng_seed).hash()
	maker._run()


func _run() -> void:
	for record: Dictionary in _data.townsfolk:
		_add(Townsperson.from_def(record))
	_take_content_names()
	var anchors: Array[Dictionary] = []
	for person: Townsperson in _sim.town.values():
		if person.reach == "town":
			anchors.append(_anchor_of(person))
	var doc := _data.town_households
	for sheet: Dictionary in _data.adventurers:
		var id := str(sheet.get("id", ""))
		if _has_tie(id, CLOSE):
			continue
		var anchor := _anchor_of_sheet(sheet)
		var suited := (doc.get("for_adventurers", []) as Array).filter(func(spec: Dictionary) -> bool: return _suits(spec, anchor))
		if suited.is_empty():
			continue
		var made := _make(anchor, suited[_rng.randi_range(0, suited.size() - 1)], ["family"])
		if made != null:
			anchors.append(_anchor_of(made))
	for entry: Dictionary in doc.get("named_in_quests", []):
		var at: Townsperson = _sim.town.get(str(entry.get("anchor", "")))
		var made := _make(_anchor_of(at), entry, []) if at != null else null
		if made == null:
			continue
		anchors.append(_anchor_of(made))
		for spec: Dictionary in entry.get("with", []):
			for i: int in range(int(spec.get("count", 1))):
				_make(_anchor_of(made), spec, [])
	_fill(anchors, _sim.tuning.get_int("town.size"))
	for person: Townsperson in _sim.town.values():
		for tie: Dictionary in person.ties:
			_tie(_sim, person, tie)


## Households round the anchors, in order, a pass at a time, until the town
## holds size people or a pass makes nobody.
func _fill(anchors: Array[Dictionary], size: int) -> void:
	var made := true
	while _in_town < size and made:
		made = false
		for anchor: Dictionary in anchors:
			var household := _household_for(anchor)
			for spec: Dictionary in household.get("members", []):
				for i: int in range(int(spec.get("count", 1))):
					if _in_town >= size:
						return
					if _rng.randi_range(1, 100) > int(spec.get("chance", 100)):
						continue
					if str(spec["kind"]) == "spouse" and _has_tie(str(anchor["id"]), ["spouse"]):
						continue
					if _make(anchor, spec, []) != null:
						made = true


## The household made round an anchor: the one their record names, none, or
## one of those that suit their age, by the dice.
func _household_for(anchor: Dictionary) -> Dictionary:
	var named := str(anchor["household"])
	var templates: Array = _data.town_households.get("households", [])
	if named == "none":
		return {}
	for template: Dictionary in templates:
		if not named.is_empty() and str(template["id"]) == named:
			return template
	var suited := templates.filter(func(template: Dictionary) -> bool: return _age_fits(template, anchor))
	return suited[_rng.randi_range(0, suited.size() - 1)] if not suited.is_empty() else {}


## Makes one person round an anchor by a template's member, or null when
## the anchor is too young for them.
func _make(anchor: Dictionary, spec: Dictionary, roles: Array[String]) -> Townsperson:
	var gender := _gender(str(spec.get("gender", "any")), anchor)
	var age := _age(spec, int(anchor["age"]))
	if age < 1:
		return null
	var people := str(spec.get("people", "anchor"))
	if people == "anchor":
		people = str(anchor["people"])
	var lives := _place(str(spec.get("lives", "")), str(anchor["lives_at"]), "")
	var record := {
		"id": "made_%d" % _next, "name": _name(people, gender, _family_name(str(anchor["name"])) if spec.get("family", false) else ""),
		"people": people, "age": age, "gender": gender, "work": _one_of(spec.get("work", "")), "lives_at": lives,
		"works_at": _place(str(spec.get("works", "")), str(anchor["works_at"]), lives),
		"ties": [{"to": str(anchor["id"]), "kind": str(spec["kind"]), "words": _words(spec.get("words", ""), str(anchor["gender"]), gender)}],
		"temperament": _temperament(), "roles": roles, "reach": "town", "about": str(spec.get("as", "")),
	}
	_next += 1
	var person := Townsperson.from_made(record)
	_add(person)
	return person


func _add(person: Townsperson) -> void:
	_sim.town[person.id] = person
	if person.reach == "town":
		_in_town += 1


## Whether a template member for an adventurer suits them: a sweetheart
## needs someone they are drawn to, and an adult.
func _suits(spec: Dictionary, anchor: Dictionary) -> bool:
	if str(spec.get("gender", "")) == "drawn" and (_drawn_genders(anchor).is_empty() or int(anchor["age"]) < 18):
		return false
	return true


func _age_fits(template: Dictionary, anchor: Dictionary) -> bool:
	var ages: Array = template.get("anchor_age", [0, 1000])
	return int(anchor["age"]) >= int(ages[0]) and int(anchor["age"]) <= int(ages[1])


## Whether anyone in town is tied to or from this id by one of these kinds.
func _has_tie(id: String, kinds: Array[String]) -> bool:
	for person: Townsperson in _sim.town.values():
		for tie: Dictionary in person.ties:
			if kinds.has(str(tie["kind"])) and (person.id == id or str(tie["to"]) == id):
				return true
	return false


## What a made person needs to know of the one they are made round.
func _anchor_of(person: Townsperson) -> Dictionary:
	return {"id": person.id, "name": person.name, "people": person.people, "age": person.age,
		"gender": str(person.sheet.get("gender", "")), "drawn_to": person.sheet.get("drawn_to", []),
		"lives_at": person.lives_at, "works_at": person.works_at, "household": str(person.sheet.get("household", ""))}


func _anchor_of_sheet(sheet: Dictionary) -> Dictionary:
	return {"id": str(sheet["id"]), "name": str(sheet.get("name", "")), "people": str(sheet.get("people", "Human")),
		"age": int(sheet.get("age", 25)), "gender": str(sheet.get("gender", "")), "drawn_to": sheet.get("drawn_to", []),
		"lives_at": "", "works_at": "", "household": ""}


func _gender(how: String, anchor: Dictionary) -> String:
	var options: Array[String] = ["man", "woman"]
	match how:
		"man", "woman":
			return how
		"other":
			if str(anchor["gender"]) == "man":
				return "woman"
			if str(anchor["gender"]) == "woman":
				return "man"
		"drawn":
			if not _drawn_genders(anchor).is_empty():
				options = _drawn_genders(anchor)
	return options[_rng.randi_range(0, options.size() - 1)]


## The genders someone is drawn to, as the sheets write them ("women").
func _drawn_genders(anchor: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var drawn: Variant = anchor.get("drawn_to", [])
	for pair: Array in [["men", "man"], ["women", "woman"]]:
		if drawn is Array and ((drawn as Array).has(pair[0]) or (drawn as Array).has(pair[1])):
			out.append(pair[1])
	return out


## Years, from the template or from the anchor's age; 0 when that is no age.
func _age(spec: Dictionary, anchor_age: int) -> int:
	if spec.has("age"):
		return _rng.randi_range(int(spec["age"][0]), int(spec["age"][1]))
	var by: Array = spec.get("age_by_anchor", [0, 0])
	var most := anchor_age + int(by[1])
	if most < 1:
		return 0
	return _rng.randi_range(maxi(1, anchor_age + int(by[0])), most)


## A place a template names: with the anchor, at home, or a place id the
## content has; "" for anything else.
func _place(how: String, anchors: String, home: String) -> String:
	if how == WITH:
		return anchors
	if how == HOME:
		return home
	return how if not how.is_empty() and not _data.place_def(how).is_empty() else ""


func _one_of(value: Variant) -> String:
	if value is Array:
		return str(value[_rng.randi_range(0, (value as Array).size() - 1)]) if not (value as Array).is_empty() else ""
	return str(value)


## Who the anchor is to them, in words: by the anchor's gender when the
## template gives a choice, with {their} and {they} theirs.
func _words(words: Variant, anchor_gender: String, gender: String) -> String:
	var text := str(words)
	if words is Dictionary:
		text = str((words as Dictionary).get(anchor_gender, (words as Dictionary).get("", "")))
	var woman := gender == "woman"
	return text.format({"their": "her" if woman else "his", "they": "she" if woman else "he"})


func _temperament() -> Dictionary:
	var middle := _sim.tuning.get_int("temperament.default")
	var spread := _sim.tuning.get_int("town.temperament_spread")
	var scores := {}
	for trait_name: String in GameData.TEMPERAMENT:
		scores[trait_name] = clampi(middle + _rng.randi_range(-spread, spread), 0, 100)
	return scores


## A first name nobody has, from their people's lists or the Human ones,
## and the family name given or one from the lists. When every first name is
## taken, as in the scale world, one is used again.
func _name(people: String, gender: String, family: String) -> String:
	var peoples: Dictionary = _data.town_names.get("peoples", {})
	var lists: Dictionary = peoples.get(people, peoples.get("Human", {}))
	var free: Array = []
	for list: Dictionary in [lists, peoples.get("Human", {})]:
		free = (list.get(gender, []) as Array).filter(func(first: Variant) -> bool: return not _taken.has(str(first)))
		if not free.is_empty():
			break
	if free.is_empty():
		free = lists.get(gender, [])
	if free.is_empty():
		return "Someone"
	var first := str(free[_rng.randi_range(0, free.size() - 1)])
	_taken[first] = true
	var surname := family if not family.is_empty() else _one_of(lists.get("family", (peoples.get("Human", {}) as Dictionary).get("family", [])))
	return first if surname.is_empty() else "%s %s" % [first, surname]


## The family name in a full name, or "": the last word, when there is a
## first name before it. "Brother Anselm" has none.
static func _family_name(full: String) -> String:
	var words := Array(full.split(" ", false))
	while words.size() > 1 and (HallTalk.TITLES.has(words[0]) or Townsfolk.MORE_TITLES.has(words[0])):
		words.pop_front()
	return str(words.back()) if words.size() > 1 else ""


## Every first name the content gives anyone: the roster, the staff, the
## town's written people, the tradespeople, the clients and everyone a
## backstory names in words (one it names by id is among the others).
func _take_content_names() -> void:
	var names: Array[String] = []
	for sheet: Dictionary in _data.adventurers:
		names.append(str(sheet.get("name", "")))
		for fact: Variant in sheet.get("facts", []):
			if fact is Dictionary:
				for named: Variant in (fact as Dictionary).get("people", []):
					if _data.townsperson_def(str(named)).is_empty() and _data.adventurer_def(str(named)).is_empty():
						names.append(str(named))
	for record: Dictionary in _data.staff_defs:
		names.append(str(record.get("name", "")))
		names.append(str((record.get("returning", {}) as Dictionary).get("name", "")) if record.get("returning") is Dictionary else "")
	for list: Array in [_data.townsfolk, _data.traders]:
		for record: Dictionary in list:
			names.append(str(record.get("name", "")))
	for quest: Dictionary in _data.quests:
		if quest.get("client") is Dictionary:
			names.append(str((quest["client"] as Dictionary).get("name", "")))
	for full: String in names:
		if not full.is_empty():
			_taken[Townsfolk.first_name(full)] = true


## A saved town gains each written townsperson the content has added since
## it was saved, such as the country clients (town-build-brief section 8), as
## a new campaign has them: in the content's order ahead of the people made,
## with their ties' feelings. A town with everyone already is left as it is.
static func gain_written(sim: Simulation) -> void:
	var gained: Array[Townsperson] = []
	var ordered := {}
	for record: Dictionary in sim.data.townsfolk:
		var id := str(record["id"])
		if not sim.town.has(id):
			gained.append(Townsperson.from_def(record))
		ordered[id] = sim.town[id] if sim.town.has(id) else gained.back()
	if gained.is_empty():
		return
	for id: Variant in sim.town:
		if not ordered.has(id):
			ordered[id] = sim.town[id]
	sim.town = ordered
	for person: Townsperson in gained:
		for tie: Dictionary in person.ties:
			_tie(sim, person, tie)


## A tie gives both sides a starting liking by its kind (town.tie_liking.*,
## town design 1.3): the townsperson toward whoever they are tied to, and
## back. Neither side's liking drifts from it (liking_start). A tie to a
## trader or to a quest's client gives none: neither is a person yet. A
## feeling already there is kept, so a pair tied twice keeps the first.
static func _tie(sim: Simulation, person: Townsperson, tie: Dictionary) -> void:
	var other := People.find(sim, str(tie["to"]))
	if other == null or other == person:
		return
	var liking := sim.tuning.get_int("town.tie_liking." + str(tie["kind"]))
	_feel(person, other.id, liking, sim.tuning)
	_feel(other, person.id, liking, sim.tuning)


static func _feel(from: Person, to_id: String, liking: int, tuning: Tuning) -> void:
	if from.relations.has(to_id):
		return
	from.relations[to_id] = {"liking": liking, "trust": tuning.get_int("relations.trust_start"),
		"respect": tuning.get_int("relations.respect_start"), "attraction": 0}
	from.liking_start[to_id] = liking


# --- Checking the templates ------------------------------------------------------


## Every problem with data/town/households.json, data/town/names.json and
## the households the written townspeople name, in plain words.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var doc := data.town_households
	if doc.is_empty():
		return problems
	var ids := {}
	for template: Variant in doc.get("households", []):
		var id := str((template as Dictionary).get("id", "")) if template is Dictionary else ""
		if id.is_empty() or ids.has(id):
			problems.append("Every household in households.json needs an id of its own.")
			continue
		ids[id] = true
		var ages: Variant = template.get("anchor_age")
		if not _is_range(ages):
			problems.append("Household %s needs anchor_age, the anchor's least and greatest age." % id)
		var members: Variant = template.get("members", [])
		if not members is Array or (members as Array).is_empty():
			problems.append("Household %s has no members." % id)
			continue
		for spec: Variant in members:
			problems.append_array(_spec_problems(data, spec, "Household %s" % id))
	var for_anyone := false
	for spec: Variant in doc.get("for_adventurers", []):
		problems.append_array(_spec_problems(data, spec, "A tie for an adventurer"))
		if spec is Dictionary and str((spec as Dictionary).get("gender", "")) != "drawn":
			for_anyone = true
	if not for_anyone:
		problems.append("households.json needs a tie for an adventurer that suits anyone, not only a sweetheart.")
	for entry: Variant in doc.get("named_in_quests", []):
		if not entry is Dictionary:
			problems.append("Everyone in named_in_quests must be an object.")
			continue
		var where := "The person quest %s mentions" % entry.get("quest", "?")
		if data.quest_def(str(entry.get("quest", ""))).is_empty():
			problems.append("%s: there is no such quest." % where)
		if data.townsperson_def(str(entry.get("anchor", ""))).is_empty():
			problems.append("%s is made round %s, who is no townsperson." % [where, entry.get("anchor", "")])
		problems.append_array(_spec_problems(data, entry, where))
		for spec: Variant in entry.get("with", []):
			problems.append_array(_spec_problems(data, spec, where + "'s household"))
	for person: Dictionary in data.townsfolk:
		var household := str(person.get("household", "none"))
		if household != "none" and not ids.has(household):
			problems.append("Townsperson %s's household is %s, which households.json does not have." % [person.get("id", "?"), household])
	var human: Variant = (data.town_names.get("peoples", {}) as Dictionary).get("Human")
	for key: String in ["man", "woman", "family"]:
		if not human is Dictionary or not (human as Dictionary).get(key) is Array or (human[key] as Array).is_empty():
			problems.append("names.json needs Human names for %s." % key)
	return problems


static func _spec_problems(data: GameData, spec: Variant, where: String) -> Array[String]:
	var problems: Array[String] = []
	if not spec is Dictionary:
		return ["%s has a member that is not an object." % where]
	var kind := str(spec.get("kind", ""))
	if not Townsfolk.TIE_KINDS.has(kind):
		problems.append("%s: the tie's kind is %s; a tie is one of %s." % [where, kind, ", ".join(Townsfolk.TIE_KINDS)])
	var words: Variant = spec.get("words", "")
	if (words is String and str(words).is_empty()) or not (words is String or words is Dictionary):
		problems.append("%s needs words: who the anchor is to them." % where)
	if not GENDERS.has(str(spec.get("gender", "any"))):
		problems.append("%s: gender is one of %s." % [where, ", ".join(GENDERS)])
	if not _is_range(spec.get("age", spec.get("age_by_anchor"))):
		problems.append("%s needs an age, or an age_by_anchor: the least and greatest." % where)
	if int(spec.get("chance", 100)) < 0 or int(spec.get("chance", 100)) > 100 or int(spec.get("count", 1)) < 1:
		problems.append("%s: chance is 0 to 100, and count at least 1." % where)
	for key: String in ["lives", "works"]:
		var place := str(spec.get(key, ""))
		if not place.is_empty() and place != WITH and not (key == "works" and place == HOME) and data.place_def(place).is_empty():
			problems.append("%s %s at %s, which is not a place." % [where, key, place])
	var work: Variant = spec.get("work", "")
	if (work is String and str(work).is_empty()) or (work is Array and (work as Array).is_empty()):
		problems.append("%s needs work." % where)
	return problems


static func _is_range(value: Variant) -> bool:
	return value is Array and (value as Array).size() == 2 and int(value[0]) <= int(value[1])
