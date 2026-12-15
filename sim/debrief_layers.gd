class_name DebriefLayers
extends RefCounted
## Three-part debriefs (quest resolution Q9: DEB-1 to DEB-5). With the layers
## on, a debrief tells the way there, the work and the way home, one part for
## each layer the party reached, and says in words when a skill, an item, a
## choice or the road made the difference, and on a way home that something
## followed, what it was and how the fight went. Words only: nothing here
## moves a draw or a dispatch.
##
## As each layer is decided, Resolver has record() write who made the
## difference on it: each skill note's "lead" (the top contributor to the
## pooled rating) and "decided" (true when, without that skill's points, the
## layer's tier would have been another; for Athletics, when it changed the
## days on the road; for Lore, when it kept spirits up), each found bundle of
## herbs' "by". Lore's notes are written as the road layer is done (Resolver.
## _lore), after record().
## Hazards.meet writes a seen hazard's "seen_by". Treatment already has its
## "by" (Medicine).
##
## Debrief.build has parts() write the parts on the report: [{"layer",
## "heading", "lines": [{"who" (a member id for a line in their own voice,
## "" for the lead's), "text"}], "told_hazard" (true when the lead told a
## hidden hazard of the job)}]. The debrief's opening tells them
## (DebriefTalk.eff_parts). A lead who would lie about the job (DebriefTalk.
## tells_true) leaves the job's hidden hazards out, seen or not, as they do
## when asked. The words are data/reports/debrief_layers.json's, drawn from a
## generator of the debrief's own.

const PARTS: Array[String] = [LayerFit.TRAVEL, LayerFit.MAIN, LayerFit.RETURN]
## What debrief_layers.json may hold.
const FIELDS: Array[String] = ["about", "draft", "headings", "road", "fought", "what", "seen", "seen_together", "turned_back",
	"lost_heart", "found_nothing", "found_other", "pushed_on", "split", "led", "held_back", "covered", "softened", "road_found",
	"morale", "slowed", "found", "treated", "soak", "gear_helped", "gear_unused", "answers"]
## The banks of plain lines, each a list of lines.
const LINE_BANKS: Array[String] = ["seen", "seen_together", "turned_back", "lost_heart", "found_nothing", "found_other", "pushed_on",
	"split", "led", "held_back", "covered", "softened", "road_found", "morale", "slowed", "found", "soak", "gear_helped", "gear_unused"]
## What the debrief's two questions answer from (answers).
const ANSWERS: Array[String] = ["road_blamed", "seen_self", "seen_other", "seen_none", "seen_nothing", "nothing_met"]
## Field treatment's effects, each with words (treated).
const TREATMENTS: Array[String] = [Medicine.DRESS, Medicine.HEAL_HURT, Medicine.EASE_BADLY, Medicine.HEAL_BADLY,
	Medicine.SAVE_LIFE]
## What each bank may fill in.
const PLACEHOLDERS: Array[String] = ["name", "skill", "what", "road", "on", "item", "led", "held", "where"]


# --- Recording, as each layer is decided --------------------------------------------


## Writes on a decided layer who made the difference (see the class notes).
## tiers: the table its tier came from.
static func record(layer: Dictionary, ctx: Dictionary, tiers: Array) -> void:
	var data: GameData = ctx["data"]
	var tuning := data.tuning
	var quest: Quest = ctx["quest"]
	var by_id := {}
	for adventurer: Adventurer in Resolver._members(ctx):
		by_id[adventurer.id] = adventurer
	var fit: Dictionary = layer["fit"]
	var pools: Dictionary = fit.get("pools", {})
	var forced := bool((layer["tier"] as Dictionary).get("hazard_turned_back", false))
	for note: Dictionary in layer["skill_notes"]:
		var skill_name := str(note["skill"])
		note["lead"] = top(note.get("who", []), skill_name, int(pools.get(skill_name, 0)), by_id, data)
		match str(note["did"]):
			"morale":
				note["decided"] = int(pools.get(skill_name, 0)) > 0
			"speed":
				var trip: Dictionary = ctx.get("trip", {})
				if trip.is_empty():
					var days := Resolver.road_days(quest.distance_days, layer, data)
					note["decided"] = days != quest.distance_days
					note["slowed"] = days > quest.distance_days
				else:
					# With navigation, the days walked against the same without Athletics.
					var way := "back" if str(layer["layer"]) == LayerFit.RETURN else "out"
					var walked := SimMath.round_half_up(float(trip[way + "_days"]))
					var unhurried := SimMath.round_half_up(float(trip[way + "_unhurried"]))
					note["decided"] = walked != unhurried
					note["slowed"] = walked > unhurried
			_:
				var points := _points(note, fit, by_id, data)
				note["decided"] = not forced and points != 0.0 and _changes_tier(layer, points, tiers, tuning)
	for found: Dictionary in layer["found"]:
		var skill_name := str(found.get("skill", ""))
		var who: Array = []
		for adventurer: Adventurer in by_id.values():
			if FieldSkills.for_quest(adventurer, skill_name, data) >= 1:
				who.append(adventurer.id)
		found["by"] = top(who, skill_name, 1, by_id, data)


## Of the members a skill note is owed to, the one who did most: the best
## rated when the pool is above 0, the worst when it is below; the first
## sent, on a tie. "" for nobody.
static func top(who: Array, skill_name: String, pool: int, by_id: Dictionary, data: GameData) -> String:
	var best := ""
	var best_rating := 0
	for member_id: Variant in who:
		var adventurer: Adventurer = by_id.get(str(member_id))
		if adventurer == null:
			continue
		var rating := FieldSkills.for_quest(adventurer, skill_name, data)
		if best.is_empty() or (pool >= 0 and rating > best_rating) or (pool < 0 and rating < best_rating):
			best = adventurer.id
			best_rating = rating
	return best


## Who saw a hazard coming (Hazards.meet): whoever covers its tag best, or
## else whoever rates best in the skills that notice it; the first of them on
## a tie. "" when it was nobody's doing (a talent's, or the party's luck).
static func seer(tag: String, standing: Array[Adventurer], data: GameData) -> String:
	var best: Adventurer = null
	for adventurer: Adventurer in standing:
		if adventurer.skill(tag) >= 1 and (best == null or adventurer.skill(tag) > best.skill(tag)):
			best = adventurer
	if best != null:
		return best.id
	var best_rating := 0
	for skill_name: String in FieldSkills.ALL:
		var def := FieldSkills.def_of(skill_name, data)
		var discovers: Array = def.get("discovers", [])
		if not (discovers.has(tag) or discovers.has(FieldSkills.ANY)):
			continue
		for adventurer: Adventurer in standing:
			var rating := FieldSkills.for_quest(adventurer, skill_name, data)
			if rating > best_rating:
				best = adventurer
				best_rating = rating
	return best.id if best != null else ""


## What a skill note's skill added to the layer's fit: to a covered tag, the
## points its field bonus added to the best member's strength; to a gap, what
## it softened; on the road, Survival's fit.
static func _points(note: Dictionary, fit: Dictionary, by_id: Dictionary, data: GameData) -> float:
	var tuning := data.tuning
	var tag := str(note.get("tag", ""))
	match str(note["did"]):
		"covered":
			var best := 0
			for adventurer: Adventurer in by_id.values():
				best = maxi(best, adventurer.skill(tag))
			var bonus := int((fit.get("field_bonus", {}) as Dictionary).get(tag, 0))
			return float(maxi(1, best + bonus) - best) * tuning.get_float("fit.per_extra_skill_point")
		"softened":
			var percent := float((fit.get("softened", {}) as Dictionary).get(tag, 0))
			return -tuning.get_float("fit.per_uncovered_tag") * percent / 100.0
		"road":
			var key: Variant = FieldSkills.def_of(str(note["skill"]), data).get("road_fit_per_point")
			var pool := int((fit.get("pools", {}) as Dictionary).get(str(note["skill"]), 0))
			return float(pool) * tuning.get_float(str(key)) if key is String else 0.0
	return 0.0


## True when the layer's tier, from the same roll, would have been another
## had its fit been `points` less. Only the roll's own tier counts: the
## layer's may have been set some other way since (pressing on, the week-one
## rail).
static func _changes_tier(layer: Dictionary, points: float, tiers: Array, tuning: Tuning) -> bool:
	var fit: Dictionary = layer["fit"]
	var without := maxi(tuning.get_int("fit.min"), SimMath.round_half_up(float(fit["raw"]) - points))
	var roll := int(layer["roll"])
	var had := Outcome.tier_after_roll(tiers, int(layer["margin"]), roll, tuning)
	var would := Outcome.tier_after_roll(tiers, Outcome.margin(without, roll), roll, tuning)
	return str(would.get("id", "")) != str(had.get("id", ""))


# --- Telling ---------------------------------------------------------------------------


## The parts of a party's debrief, one for each layer reached (see the class
## notes). [] for a trip without layers. members: everyone sent, the dead
## included. seed: the debrief's own, for the draws. beats: the debrief's
## beats (K4, Beats.build), each told in its layer's part after the road; a
## beat of a line the slip did not show, at the work, tells a hidden hazard
## of the job.
static func parts(party: Party, quest: Quest, members: Array, data: GameData, seed: String,
		beats: Array[Dictionary] = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if party.layers.is_empty():
		return out
	var words := data.debrief_layers
	var rng := RandomNumberGenerator.new()
	rng.seed = seed.hash()
	var teller := Teller.new(party, quest, members, data, rng)
	var headings: Dictionary = words.get("headings", {})
	for i: int in range(party.layers.size()):
		var layer: Dictionary = party.layers[i]
		var name := str(layer["layer"])
		var part := {"layer": name, "heading": str(headings.get(name, "")), "lines": [], "told_hazard": false}
		teller.part = part
		if name != LayerFit.MAIN:
			teller.road_line(layer)
		teller.nav_line(layer)
		teller.hazard_lines(layer)
		teller.skill_lines(layer)
		for beat: Dictionary in beats:
			if str(beat["layer"]) == name:
				(part["lines"] as Array).append({"who": "", "text": str(beat["text"])})
				part["told_hazard"] = bool(part["told_hazard"]) or (name == LayerFit.MAIN and bool(beat["blank"]))
		teller.found_lines(layer)
		teller.treated_lines(layer)
		teller.gear_lines(layer, i == party.layers.size() - 1)
		out.append(part)
	return out


## Tells one debrief's parts: the party, its words and its draws.
class Teller:
	extends RefCounted

	var party: Party
	var quest: Quest
	var data: GameData
	var rng: RandomNumberGenerator
	var words: Dictionary
	var honest: bool
	var by_id := {}
	var part: Dictionary = {}
	var _said := {}
	var _drawn := {}

	func _init(who: Party, job: Quest, members: Array, game_data: GameData, generator: RandomNumberGenerator) -> void:
		party = who
		quest = job
		data = game_data
		rng = generator
		words = data.debrief_layers
		for member: Variant in members:
			if member != null:
				by_id[(member as Adventurer).id] = member
		honest = DebriefTalk.tells_true(by_id.get(party.lead_id), data.tuning)

	## The road, by the layer's tier: "The north road was kind to us." On a
	## way home that something followed, what it was, who saw it coming, and
	## how the fight went (fought) in place of the road's line.
	func road_line(layer: Dictionary) -> void:
		var tier_id := str((layer["tier"] as Dictionary).get("id", ""))
		var road := RoadNotes.road_name(party.road_id, data)
		var followed := followed_home(layer)
		if followed.is_empty():
			var bank: Array = ((words.get("road", {}) as Dictionary).get(str(layer["layer"]), {}) as Dictionary).get(tier_id, [])
			say("", draw(bank), {"road": road})
			return
		say("", str((layer["encounter"] as Dictionary).get("line", "")))
		if bool(followed["discovered"]):
			seen_line(followed)
		say("", draw((words.get("fought", {}) as Dictionary).get(tier_id, [])), {"road": road})

	## A way out that never reached the work for the walk itself (regional
	## map M3): they lost heart, or found nothing where they thought it was,
	## or something other than the job (the trip's "found", M8, ARR-3), which
	## the one who saw it then tells (RoadSights).
	func nav_line(layer: Dictionary) -> void:
		match str(layer.get("nav", "")):
			Navigation.TURNED_BACK:
				say("", line("lost_heart"))
			Navigation.WRONG_PLACE:
				say("", line("found_other" if not str(party.trip.get("found", "")).is_empty() else "found_nothing"))

	## The hazard that followed the party home, as the road home met it: the
	## last of its hazards, with the encounter's tag. {} for none.
	func followed_home(layer: Dictionary) -> Dictionary:
		var encounter: Dictionary = layer.get("encounter", {})
		var hazards: Array = layer.get("hazards", [])
		if str(layer["layer"]) != LayerFit.RETURN or encounter.is_empty() or hazards.is_empty():
			return {}
		var last: Dictionary = hazards[hazards.size() - 1]
		return last if str(last["tag"]) == str(encounter.get("tag", "")) else {}

	## Who saw a hazard coming, or that the party saw it together.
	func seen_line(one: Dictionary) -> void:
		var tag := str(one["tag"])
		var what := str((words.get("what", {}) as Dictionary).get(tag, data.tag_label(tag).to_lower()))
		var seen_by := str(one.get("seen_by", ""))
		if seen_by.is_empty():
			say("", line("seen_together"), {"what": what})
		else:
			say("", own_or(seen_by, "seen"), {"name": seen_by, "what": what})

	## Each hazard met: seen (by whom) or a surprise, and what the party
	## chose. What followed them home the road's line told. The job's are left
	## out by a lead who would lie.
	func hazard_lines(layer: Dictionary) -> void:
		var of_the_job := str(layer["layer"]) == LayerFit.MAIN
		var followed := followed_home(layer)
		for one: Dictionary in layer.get("hazards", []):
			if of_the_job and not honest:
				continue
			if one != followed:
				if bool(one["discovered"]):
					seen_line(one)
				else:
					say("", str(data.hazard_lines.get(str(one["tag"]), "")))
			part["told_hazard"] = bool(part["told_hazard"]) or of_the_job
			choice_lines(one)

	## What the party chose before a hazard it saw and could not deal with:
	## the lead's account, then whoever led on and whoever held back, each
	## in their own voice.
	func choice_lines(one: Dictionary) -> void:
		var held: Array = one.get("held_back", [])
		var led := str(one.get("led", ""))
		match str(one.get("choice", "")):
			Hazards.TURNED_BACK:
				say("", line("turned_back"))
			Hazards.PUSHED_ON:
				var names: Array = []
				for member_id: Variant in held:
					names.append(str(member_id) if str(member_id) == party.lead_id else full(str(member_id)))
				say("", line("split" if not held.is_empty() else "pushed_on"),
					{"led": led, "held": Debrief._join_names(names)})
				# The lead has told their own part already.
				if by_id.has(led) and led != party.lead_id:
					say(led, own_or(led, "led"))
				for member_id: Variant in held:
					if by_id.has(str(member_id)) and str(member_id) != party.lead_id:
						say(str(member_id), own_or(str(member_id), "held_back"))

	## The skills that made the difference, once each for each member.
	func skill_lines(layer: Dictionary) -> void:
		for note: Dictionary in layer.get("skill_notes", []):
			var lead := str(note.get("lead", ""))
			if not bool(note.get("decided", false)) or lead.is_empty():
				continue
			var bank := ""
			match str(note["did"]):
				"covered", "softened", "morale":
					bank = str(note["did"])
				"road":
					bank = "road_found"
				"speed":
					bank = "slowed" if bool(note.get("slowed", false)) else ""
			var once := "%s:%s:%s" % ["" if bank == "morale" else str(layer["layer"]), bank, lead]
			if bank.is_empty() or _said.has(once):
				continue
			_said[once] = true
			var tag := str(note.get("tag", ""))
			if not tag.is_empty() and str(layer["layer"]) == LayerFit.MAIN and quest.hidden_hazards.has(tag) and not honest:
				continue
			say("", own_or(lead, bank), {"name": lead, "skill": str(note["skill"]).replace("_", " "),
				"what": str((words.get("what", {}) as Dictionary).get(tag, data.tag_label(tag).to_lower()))})

	## Herbs found by the road, and who found them.
	func found_lines(layer: Dictionary) -> void:
		for found: Dictionary in layer.get("found", []):
			var by := str(found.get("by", ""))
			say("", own_or(by, "found"), {"name": by})

	## Field treatment, in words, then each healing item used (MED-9), in this
	## layer only.
	func treated_lines(layer: Dictionary) -> void:
		var name := str(layer["layer"])
		var treated: Dictionary = words.get("treated", {})
		for entry: Dictionary in party.medicine.get("treated", []):
			if str(entry.get("layer", "")) != name or str(entry.get("item", "")) != Medicine.FIELD:
				continue
			var by := str(entry.get("by", ""))
			say("", draw(treated.get(str(entry["did"]), [])), {"name": by, "on": str(entry["on"])})
		# The lead names themselves with a mark, said as "I", "me" or "my".
		var mark := "\u0001"
		var name_of := func(member_id: String) -> String: return mark if member_id == party.lead_id else first(member_id)
		for text: String in Medicine.used_lines(party, data, name_of, name):
			if text.begins_with(mark + "'s"):
				text = "My" + text.substr(3)
			elif text.begins_with(mark):
				text = "I" + text.substr(1)
			say("", text.replace(mark + "'s", "my").replace(mark, "me"))

	## Gear in words: what earned its keep here, armour that took a blow, and
	## at the end of the trip what was never needed.
	func gear_lines(layer: Dictionary, last: bool) -> void:
		var told := {}
		for used: Dictionary in layer.get("gear_used", []):
			match str(used.get("did", "")):
				"bonus":
					var item_id := str(used["item"])
					if told.has(item_id):
						continue
					told[item_id] = true
					say("", line("gear_helped"), {"item": data.item_name(item_id).to_lower()})
				"soak":
					var member_id := str(used.get("id", ""))
					if told.has("soak:" + member_id):
						continue
					told["soak:" + member_id] = true
					say("", line("soak"), {"name": member_id})
		if not last:
			return
		var used_ever := {}
		for each: Dictionary in party.layers:
			for used: Dictionary in each.get("gear_used", []):
				used_ever[str(used.get("item", ""))] = true
		for entry: Dictionary in party.medicine.get("treated", []):
			used_ever[str(entry.get("item", ""))] = true
		var unused := {}
		for item_id: String in party.kit:
			var item := data.item_def(item_id)
			if used_ever.has(item_id) or unused.has(item_id) or int(item.get("bonus", 0)) <= 0:
				continue
			unused[item_id] = true
			say("", line("gear_unused"), {"item": data.item_name(item_id).to_lower()})

	# --- Words ---

	## Adds a line to the part: who says it ("" for the lead), filled in.
	## {name}, {on} and {led} are member ids, said as the speaker would say
	## them: "I" and "my" for themselves, "themselves" and "their own" for
	## someone who did it to themselves, or else their first name; {led} by
	## their full name.
	func say(who: String, text: String, fill: Dictionary = {}) -> void:
		if text.strip_edges().is_empty():
			return
		var speaker := who if not who.is_empty() else party.lead_id
		var people := {}
		for key: String in ["name", "on", "led"]:
			if fill.has(key):
				people[key] = str(fill[key])
		var filled := text
		for key: String in people:
			var member_id: String = people[key]
			var plain := full(member_id) if key == "led" else first(member_id)
			var owner := plain + "'s"
			if member_id.is_empty():
				plain = "one of us"
				owner = "one of our"
			elif member_id == speaker:
				plain = "me" if key == "on" else "I"
				owner = "my"
			elif key == "on" and member_id == str(people.get("name", "")):
				plain = "themselves"
				owner = "their own"
			filled = filled.replace("{%s}'s" % key, owner).replace("{%s}" % key, plain)
		filled = filled.format(fill)
		filled = filled.substr(0, 1).to_upper() + filled.substr(1)
		(part["lines"] as Array).append({"who": who, "text": filled})

	func line(bank: String) -> String:
		return draw(words.get(bank, []))

	## Their sheet's own words for a bank (its voice's "debrief_<bank>"),
	## where the writer gave some, or the bank's.
	func own_or(member_id: String, bank: String) -> String:
		var who: Adventurer = by_id.get(member_id)
		if who != null:
			var own := who.voice_lines("debrief_" + bank)
			if not own.is_empty():
				return draw(own)
		return line(bank)

	## One of a bank's lines, never one already said in this debrief while
	## the bank has others.
	func draw(bank: Variant) -> String:
		if bank is String:
			return bank
		if not bank is Array or (bank as Array).is_empty():
			return ""
		var fresh: Array = (bank as Array).filter(func(text: Variant) -> bool: return not _drawn.has(str(text)))
		var pick := fresh if not fresh.is_empty() else (bank as Array)
		var text := str(pick[rng.randi_range(0, pick.size() - 1)])
		_drawn[text] = true
		return text

	func first(member_id: String) -> String:
		return DebriefTalk._first_name(by_id.get(member_id))

	func full(member_id: String) -> String:
		var who: Adventurer = by_id.get(member_id)
		return who.name if who != null else ""


# --- The two questions -----------------------------------------------------------------


## "How was the road?": the road's line for each stretch walked, as the
## parts told it; a teller who would lie about a job that went wrong blames
## the road. "" for a job in town.
static func road_answer(party: Party, quest: Quest, members: Array, data: GameData, rng: RandomNumberGenerator,
		teller: Adventurer) -> String:
	if party.road_id.is_empty():
		return ""
	if not DebriefTalk.tells_true(teller, data.tuning) and party.reached_work and not bool(party.tier.get("completed", true)):
		return _answer("road_blamed", rng, data, {"road": RoadNotes.road_name(party.road_id, data)})
	var said := Teller.new(party, quest, members, data, rng)
	said.part = {"lines": []}
	for layer: Dictionary in party.layers:
		if str(layer["layer"]) != LayerFit.MAIN:
			said.road_line(layer)
	var texts: Array[String] = []
	for each: Dictionary in said.part["lines"]:
		texts.append(str(each["text"]))
	return " ".join(PackedStringArray(texts))


## "Did anyone see it coming?": the first hazard the party saw, by whoever saw
## it, or else the first that took them by surprise. {"answerer" (a member
## id), "text", "of_the_job" (true when it was a hidden hazard of the job,
## which the answer tells or lies about)}. honest: whether the answerer would
## tell the job as it was.
static func seen_answer(party: Party, members: Array, data: GameData, rng: RandomNumberGenerator,
		survivors: Array) -> Dictionary:
	var by_id := {}
	for member: Variant in members:
		if member != null:
			by_id[(member as Adventurer).id] = member
	var first_seen := {}
	var first_unseen := {}
	for layer: Dictionary in party.layers:
		for one: Dictionary in layer.get("hazards", []):
			var entry := {"one": one, "layer": str(layer["layer"])}
			if bool(one["discovered"]) and first_seen.is_empty():
				first_seen = entry
			elif not bool(one["discovered"]) and first_unseen.is_empty():
				first_unseen = entry
	var picked := first_seen if not first_seen.is_empty() else first_unseen
	var honest_one: Adventurer = DebriefTalk.most(survivors, "honesty", data.tuning)
	if picked.is_empty():
		return {"answerer": honest_one.id if honest_one != null else "", "text": _answer("nothing_met", rng, data, {}),
			"of_the_job": false}
	var one: Dictionary = picked["one"]
	var tag := str(one["tag"])
	var of_the_job := str(picked["layer"]) == LayerFit.MAIN
	var where := str(Medicine.WHERE.get(str(picked["layer"]), ""))
	var what := str((data.debrief_layers.get("what", {}) as Dictionary).get(tag, data.tag_label(tag).to_lower()))
	var seen_by := str(one.get("seen_by", ""))
	var answerer: Adventurer = honest_one
	if bool(one["discovered"]) and survivors.has(by_id.get(seen_by)):
		answerer = by_id[seen_by]
	var out := {"answerer": answerer.id if answerer != null else "", "of_the_job": of_the_job}
	if of_the_job and not DebriefTalk.tells_true(answerer, data.tuning):
		out["text"] = _answer("seen_nothing", rng, data, {})
	elif not bool(one["discovered"]):
		out["text"] = "%s %s" % [_answer("seen_none", rng, data, {}), str(data.hazard_lines.get(tag, ""))]
	elif answerer != null and answerer.id == seen_by:
		out["text"] = _answer("seen_self", rng, data, {"what": what, "where": where})
	else:
		var name := DebriefTalk._first_name(by_id.get(seen_by)) if not seen_by.is_empty() else "We"
		out["text"] = _answer("seen_other", rng, data, {"name": name, "what": what, "where": where})
	return out


static func _answer(kind: String, rng: RandomNumberGenerator, data: GameData, fill: Dictionary) -> String:
	var bank: Variant = (data.debrief_layers.get("answers", {}) as Dictionary).get(kind, [])
	if not bank is Array or (bank as Array).is_empty():
		return ""
	var text := str(bank[rng.randi_range(0, (bank as Array).size() - 1)]).format(fill)
	return text.substr(0, 1).to_upper() + text.substr(1)


# --- Validation ------------------------------------------------------------------------


## Every problem with debrief_layers.json, in plain words: a heading for each
## part; lines for every road tier each way, and for every way home that
## something followed; words for every tag; lines in
## every bank, every treatment and every answer; and no placeholder the
## telling cannot fill.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var said := data.debrief_layers
	for field: Variant in said:
		if not FIELDS.has(str(field)):
			problems.append("debrief_layers.json has an unknown field, %s." % field)
	var headings: Variant = said.get("headings", {})
	for name: String in PARTS:
		if not headings is Dictionary or str((headings as Dictionary).get(name, "")).strip_edges().is_empty():
			problems.append("debrief_layers.json has no heading for %s." % name)
	var road: Variant = said.get("road", {})
	var tiers := {LayerFit.TRAVEL: data.tuning.get_list("tiers_travel"), LayerFit.RETURN: data.tuning.tiers()}
	for name: String in tiers:
		for tier: Variant in tiers[name]:
			var tier_id := str((tier as Dictionary).get("id", ""))
			var bank: Variant = ((road as Dictionary).get(name, {}) as Dictionary).get(tier_id, []) if road is Dictionary else []
			problems.append_array(_lines("road.%s.%s" % [name, tier_id], bank))
	var fought: Variant = said.get("fought", {})
	for tier: Variant in tiers[LayerFit.RETURN]:
		var tier_id := str((tier as Dictionary).get("id", ""))
		problems.append_array(_lines("fought." + tier_id, (fought as Dictionary).get(tier_id, []) if fought is Dictionary else []))
	var what: Variant = said.get("what", {})
	for tag: String in data.tags:
		if not what is Dictionary or str((what as Dictionary).get(tag, "")).strip_edges().is_empty():
			problems.append("debrief_layers.json's what has no words for %s." % tag)
	for bank: String in LINE_BANKS:
		problems.append_array(_lines(bank, said.get(bank, [])))
	var treated: Variant = said.get("treated", {})
	for did: String in TREATMENTS:
		problems.append_array(_lines("treated." + did, (treated as Dictionary).get(did, []) if treated is Dictionary else []))
	var answers: Variant = said.get("answers", {})
	for kind: String in ANSWERS:
		problems.append_array(_lines("answers." + kind, (answers as Dictionary).get(kind, []) if answers is Dictionary else []))
	return problems


static func _lines(label: String, bank: Variant) -> Array[String]:
	var problems: Array[String] = []
	if not bank is Array or (bank as Array).is_empty():
		return ["debrief_layers.json's %s has no lines." % label]
	for text: Variant in bank:
		if str(text).strip_edges().is_empty():
			problems.append("debrief_layers.json's %s has an empty line." % label)
		for key: String in Medicine._placeholders(str(text)):
			if not PLACEHOLDERS.has(key):
				problems.append("debrief_layers.json's %s names {%s}; it may name %s." % [label, key, ", ".join(PLACEHOLDERS)])
	return problems
