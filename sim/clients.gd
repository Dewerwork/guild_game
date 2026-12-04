class_name Clients
extends RefCounted
## Clients as people (town design 7, town-build-brief section 8). Every quest
## but those passing through names its client by id: a townsperson with the
## role client, who lives in town or in the country, and whose record says
## how the desk knows them (Quest.client_block).

## The bands a client greets the clerk in, by their view of the guild, as a
## tradesperson greets by standing.
const BANDS: Array[String] = ["warm", "friendly", "cool", "wary"]
## The part a quest's client plays in its quest_returned and marked_dead.
const PART := "client"


## With clients on: the quest's client joins an event about how their job
## went, as PART, so they learn of it the day the clerk does, wherever they
## live. Not a client passing through, nor one who has died.
static func join(sim: Simulation, people: Dictionary, quest_id: String) -> void:
	if not bool(sim.tuning.value("clients.enabled")):
		return
	var quest: Quest = sim.quests.get(quest_id)
	if quest == null or quest.client_id.is_empty():
		return
	var client: Townsperson = sim.town.get(quest.client_id)
	if client != null and client.alive:
		people[client.id] = PART


## With clients on, after Interview.draw_client has drawn the client as ever:
## their view of the guild (Repute) moves their patience and the most they
## will pay, by up to clients.patience_percent and clients.ceiling_percent
## either way at repute.cap, and sets how they greet the clerk. A client with
## no history with the guild is exactly as the draw made them.
static func at_intake(sim: Simulation, quest: Quest) -> void:
	if not bool(sim.tuning.value("clients.enabled")) or quest.client_id.is_empty():
		return
	var client: Townsperson = sim.town.get(quest.client_id)
	if client == null or not Repute.has_history(client):
		return
	var tuning := sim.tuning
	var view := Repute.of(sim, client)
	var share := float(view) / float(tuning.get_int("repute.cap"))
	quest.client_patience = maxi(1, quest.client_patience
		+ roundi(quest.client_patience * share * tuning.get_float("clients.patience_percent") / 100.0))
	quest.ceiling_percent = maxi(100, quest.ceiling_percent
		+ roundi(quest.ceiling_percent * share * tuning.get_float("clients.ceiling_percent") / 100.0))
	quest.client_greeting = greeting(sim.data, client, band(view, tuning), "%d|greeting:%s" % [sim.rng_seed, quest.id])


## How a client with this view greets the clerk, as a word: "warm" from
## clients.warm_from, "friendly" from clients.friendly_from, "cool" from
## clients.cool_from, and "wary" below.
static func band(view: int, tuning: Tuning) -> String:
	if view >= tuning.get_int("clients.warm_from"):
		return "warm"
	if view >= tuning.get_int("clients.friendly_from"):
		return "friendly"
	if view >= tuning.get_int("clients.cool_from"):
		return "cool"
	return "wary"


## A greeting in this band, on a generator of its own keyed by seed_text: the
## client's own from their record's client block if it has the band, or else
## one from client_greetings in data/lines/generic.json.
static func greeting(data: GameData, client: Townsperson, in_band: String, seed_text: String) -> String:
	var own: Variant = (client.sheet.get("client", {}) as Dictionary).get("greetings", {})
	var lines: Array = (own as Dictionary).get(in_band, []) if own is Dictionary else []
	if lines.is_empty():
		lines = (data.lines_generic.get("client_greetings", {}) as Dictionary).get(in_band, [])
	if lines.is_empty():
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_text.hash()
	return str(lines[rng.randi_range(0, lines.size() - 1)])


## Every problem with the clients' content past their records (which
## Townsfolk.validate checks): generic.json's client_greetings, with lines
## in every band.
static func validate(data: GameData) -> Array[String]:
	var where := "generic.json's client_greetings"
	var greetings: Variant = data.lines_generic.get("client_greetings")
	if greetings == null:
		return ["%s are missing: a greeting at the desk for each band, %s." % [where, ", ".join(BANDS)]]
	var problems := greeting_problems(greetings, where)
	if greetings is Dictionary:
		for in_band: String in BANDS:
			if not (greetings as Dictionary).has(in_band):
				problems.append("%s have no lines for %s." % [where, in_band])
	return problems


## Every problem with a set of greetings by band: an object of band -> a list
## of lines, each band one of BANDS, each list with lines in it.
static func greeting_problems(greetings: Variant, where: String) -> Array[String]:
	var problems: Array[String] = []
	if not greetings is Dictionary:
		return ["%s must be an object of band -> lines." % where]
	for band: Variant in greetings:
		if not BANDS.has(str(band)):
			problems.append("%s have an unknown band, %s; a band is one of %s." % [where, band, ", ".join(BANDS)])
			continue
		var lines: Variant = greetings[band]
		if not lines is Array or (lines as Array).is_empty() \
				or (lines as Array).any(func(line: Variant) -> bool: return str(line).strip_edges().is_empty()):
			problems.append("%s for %s must be a list of lines." % [where, band])
	return problems
