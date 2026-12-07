class_name Townsfolk
extends RefCounted
## The people of the town who are neither adventurers nor staff (TWN-1): the
## innkeeper, a rival's sweetheart, an adventurer's mother. One record per
## file in data/townsfolk/, named by its id:
##
##   {"id": "...", "name": "...", "people": "Human", "age": 40,
##    "work": "goatherd", "lives_at": "", "works_at": "",
##    "ties": [{"to": "<who>", "kind": "kin", "words": "his nephew", "called": "my uncle"}],
##    "temperament": {"courage": 50, ...}, "roles": ["family"],
##    "reach": "town", "about": "..."}
##
## Everyone in town is tied to at least one adventurer, member of staff,
## trader or other townsperson (TWN-2); a client in the country needs no
## tie. lives_at and works_at are places, or "". roles are what they are to
## the guild (Townsperson.ROLES); reach is town, or country for a client who
## lives outside Thornwick. A tradesperson names their trader record. A
## client has a client block, how the desk knows them: {"about": "goatherd
## from Upper Hennet"}, with "name" if the desk knows them by another name
## and "greetings" of their own by band (Clients.BANDS). gender and
## drawn_to may be given as on a character sheet (PPL-7). The game makes
## each one a Townsperson (TownMaker).

## The fields every townsperson has.
const FIELDS: Array[String] = ["id", "name", "people", "age", "work", "lives_at", "works_at", "ties", "temperament",
	"roles", "reach", "about"]
## Fields a townsperson may have. household names the household the town
## maker makes around them (TownMaker), or "none". client is how the desk
## knows a client. draft marks words still to be reviewed.
const OPTIONAL: Array[String] = ["gender", "drawn_to", "trader", "household", "client", "draft"]
## The fields a client block may have.
const CLIENT_FIELDS: Array[String] = ["name", "about", "greetings"]
## The fields every tie has. A tie may also say how the one it is to speaks
## of them ("called": "my mother"), for a rumour they had from them
## (RumourWords.source_name).
const TIE_FIELDS: Array[String] = ["to", "kind", "words"]
## The kinds of tie there are, each with its starting liking
## (town.tie_liking.*). A creditor tie is to the one they owe.
const TIE_KINDS: Array[String] = ["kin", "spouse", "sweetheart", "friend", "workmate", "employer", "creditor", "rival"]
## Words a name may start with that are not a first name, besides
## HallTalk.TITLES.
const MORE_TITLES: Array[String] = ["Magister", "Constable"]


## Every problem with the townsfolk, in plain words for whoever wrote them.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var seen := {}
	var traders := {}
	for person: Dictionary in data.townsfolk:
		var label := str(person.get("id", "?"))
		for field: String in FIELDS:
			if not person.has(field):
				problems.append("Townsperson %s is missing %s." % [label, field])
		for field: Variant in person:
			if not FIELDS.has(str(field)) and not OPTIONAL.has(str(field)):
				problems.append("Townsperson %s has an unknown field, %s." % [label, field])
		if seen.has(label):
			problems.append("Townsperson id %s is used twice." % label)
		seen[label] = true
		if not data.adventurer_def(label).is_empty() or not data.staff_def(label).is_empty():
			problems.append("Townsperson %s has the id of an adventurer or a member of staff." % label)
		for field: String in ["name", "people", "work"]:
			if person.has(field) and str(person[field]).is_empty():
				problems.append("Townsperson %s needs a %s." % [label, field])
		var age: Variant = person.get("age", 0)
		if not (age is int or age is float) or float(age) < 0.0:
			problems.append("Townsperson %s: age must be a number of years." % label)
		for field: String in ["lives_at", "works_at"]:
			var place := str(person.get(field, ""))
			if not place.is_empty() and data.place_def(place).is_empty():
				problems.append("Townsperson %s %s %s, which is not a place." % [label,
					"lives at" if field == "lives_at" else "works at", place])
		problems.append_array(_tie_problems(data, person, label))
		problems.append_array(_temperament_problems(person, label))
		problems.append_array(_role_problems(data, person, label, traders))
		if person.has("gender") and str(person["gender"]).is_empty():
			problems.append("Townsperson %s: gender, if given, must not be empty." % label)
		if person.has("drawn_to") and not person["drawn_to"] is Array:
			problems.append("Townsperson %s: drawn_to must be a list." % label)
		if person.has("draft") and not person["draft"] is bool:
			problems.append("Townsperson %s: draft must be true or false." % label)
	problems.append_array(first_name_problems(data))
	return problems


## Roles, reach, and the trader a tradesperson is. traders is trader id ->
## the townsperson already found naming it.
static func _role_problems(data: GameData, person: Dictionary, label: String, traders: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var roles: Variant = person.get("roles", [])
	if not roles is Array:
		problems.append("Townsperson %s: roles must be a list." % label)
		roles = []
	for role: Variant in roles:
		if not Townsperson.ROLES.has(str(role)):
			problems.append("Townsperson %s has an unknown role, %s; a role is one of %s." % [label, role, ", ".join(Townsperson.ROLES)])
	var reach := str(person.get("reach", "town"))
	if not Townsperson.REACHES.has(reach):
		problems.append("Townsperson %s reaches %s; reach is town or country." % [label, reach])
	elif reach == "country":
		if not (roles as Array).has("client"):
			problems.append("Townsperson %s lives in the country, so is a client: give them the role client." % label)
		var home := str(data.home_place().get("id", ""))
		var lives := str(person.get("lives_at", ""))
		if not lives.is_empty() and not home.is_empty() and Places.lies_in(data, lives, home):
			problems.append("Townsperson %s lives in the country, but at %s, which is in town." % [label, lives])
	var trader := str(person.get("trader", ""))
	if (roles as Array).has("tradesperson"):
		if trader.is_empty():
			problems.append("Townsperson %s is a tradesperson, so names their trader record." % label)
		elif data.trader_def(trader).is_empty():
			problems.append("Townsperson %s is the trader %s, who is not in traders.json." % [label, trader])
		elif traders.has(trader):
			problems.append("Townsperson %s and %s are both the trader %s." % [traders[trader], label, trader])
		else:
			traders[trader] = label
	elif person.has("trader"):
		problems.append("Townsperson %s names a trader, so has the role tradesperson." % label)
	problems.append_array(_client_problems(person, label, (roles as Array).has("client")))
	return problems


## A client's block: how the desk knows them. Only a client has one, and
## every client does.
static func _client_problems(person: Dictionary, label: String, is_client: bool) -> Array[String]:
	var problems: Array[String] = []
	if not person.has("client"):
		if is_client:
			problems.append("Townsperson %s is a client, so needs a client block with an about: how the desk knows them." % label)
		return problems
	if not is_client:
		problems.append("Townsperson %s has a client block, so has the role client." % label)
	var block: Variant = person["client"]
	if not block is Dictionary:
		problems.append("Townsperson %s: client must be an object." % label)
		return problems
	for field: Variant in block:
		if not CLIENT_FIELDS.has(str(field)):
			problems.append("Townsperson %s's client block has an unknown field, %s." % [label, field])
	if str((block as Dictionary).get("about", "")).is_empty():
		problems.append("Townsperson %s's client block needs an about, such as \"goatherd from Upper Hennet\"." % label)
	if block.has("name") and str(block["name"]).is_empty():
		problems.append("Townsperson %s's client block has an empty name: leave it out to use theirs." % label)
	if block.has("greetings"):
		problems.append_array(Clients.greeting_problems(block["greetings"], "Townsperson %s's client greetings" % label))
	return problems


## The first name a rumour would know someone by: the first word of their
## name that is not a title. "Sister Margery Thole" is Margery.
static func first_name(full: String) -> String:
	var words := full.split(" ", false)
	var i := 0
	while i < words.size() - 1 and (HallTalk.TITLES.has(words[i]) or MORE_TITLES.has(words[i])):
		i += 1
	return words[i] if not words.is_empty() else ""


## No two people who can be a rumour's source share a first name (town
## design 1.2): adventurers, staff and townspeople in town. A rumour names
## its source by first name alone, so "Mags says" must mean one Mags.
static func first_name_problems(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var named := {}
	var sources: Array[String] = []
	for sheet: Dictionary in data.adventurers:
		sources.append(str(sheet.get("name", "")))
	for record: Dictionary in data.staff_defs:
		sources.append(str(record.get("name", "")))
		var returning: Variant = record.get("returning", {})
		if returning is Dictionary and (returning as Dictionary).has("name"):
			sources.append(str(returning["name"]))
	for person: Dictionary in data.townsfolk:
		if str(person.get("reach", "town")) == "town":
			sources.append(str(person.get("name", "")))
	for full: String in sources:
		var first := first_name(full)
		if first.is_empty():
			continue
		if named.has(first) and str(named[first]) != full:
			problems.append("%s and %s share the first name %s, and a rumour names its source by first name alone." % [
				named[first], full, first])
		named[first] = full
	return problems


static func _tie_problems(data: GameData, person: Dictionary, label: String) -> Array[String]:
	var problems: Array[String] = []
	var ties: Variant = person.get("ties", [])
	if ties is Array and (ties as Array).is_empty() and str(person.get("reach", "town")) == "country":
		return problems
	if not ties is Array or (ties as Array).is_empty():
		problems.append("Townsperson %s needs at least one tie to an adventurer, a member of staff, a trader or another townsperson (TWN-2)." % label)
		return problems
	for tie: Variant in ties:
		if not tie is Dictionary:
			problems.append("Townsperson %s has a tie that is not an object." % label)
			continue
		for field: String in TIE_FIELDS:
			if str((tie as Dictionary).get(field, "")).is_empty():
				problems.append("Townsperson %s has a tie without %s." % [label, field])
		var kind := str((tie as Dictionary).get("kind", ""))
		if not kind.is_empty() and not TIE_KINDS.has(kind):
			problems.append("Townsperson %s has a tie of kind %s; a tie is one of %s." % [label, kind, ", ".join(TIE_KINDS)])
		var to := str((tie as Dictionary).get("to", ""))
		if to.is_empty():
			continue
		var called: Variant = (tie as Dictionary).get("called", "my")
		if not called is String or not (called as String).begins_with("my"):
			problems.append("Townsperson %s's tie to %s has called \"%s\": how %s speaks of them, such as \"my mother\"." \
				% [label, to, str(called), to])
		if to == label:
			problems.append("Townsperson %s is tied to themselves." % label)
		elif not is_known_person(data, to):
			problems.append("Townsperson %s is tied to %s, who is nobody the game knows." % [label, to])
	return problems


static func _temperament_problems(person: Dictionary, label: String) -> Array[String]:
	var problems: Array[String] = []
	var scores: Variant = person.get("temperament", {})
	if not scores is Dictionary:
		problems.append("Townsperson %s: temperament must be an object of trait -> score." % label)
		return problems
	for trait_name: String in GameData.TEMPERAMENT:
		var score: Variant = (scores as Dictionary).get(trait_name)
		if not (score is int or score is float) or float(score) < 0.0 or float(score) > 100.0:
			problems.append("Townsperson %s needs a %s score from 0 to 100." % [label, trait_name])
	for trait_name: Variant in scores:
		if not GameData.TEMPERAMENT.has(str(trait_name)):
			problems.append("Townsperson %s has an unknown temperament trait, %s." % [label, trait_name])
	return problems


## Whether an id names someone a townsperson can be tied to: an adventurer,
## a member of staff, a trader, or another townsperson. A client is a
## townsperson now, so a quest is no longer someone (town design 10).
static func is_known_person(data: GameData, id: String) -> bool:
	return not data.adventurer_def(id).is_empty() or not data.staff_def(id).is_empty() \
		or not data.trader_def(id).is_empty() or not data.townsperson_def(id).is_empty()
