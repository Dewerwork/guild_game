class_name LineBank
extends RefCounted
## Every line someone may say in a chat, and how one is chosen.
##
## Lines come from data/lines/generic.json (anyone may say them: the
## fallbacks), from each sheet's "lines" (theirs alone), and from the voice
## fields already on the sheets (greetings, goodbyes, voice.keeping and the
## like), which are read as lines with conditions so nothing written is lost.
##
## A line is {"id", "kind", "topic", "approach", "when", "text", "aside", "draft"}.
## "when" is a list of one-key conditions, all of which must hold; see
## CONDITIONS. "text" is a list of variants with {placeholders}.
##
## To choose: gather the lines whose kind and topic match, whose speaker is
## this person or anyone, whose approach suits, and whose conditions all hold.
## Drop any variant the clerk heard from this person within talk.repeat_days
## (if that leaves nothing, keep the one heard longest ago). Score each line:
## one point per condition, two for being their own, one for naming the
## approach. The highest wins; ties go to the line heard longest ago, then to
## the conversation's generator.

const KINDS: Array[String] = ["greeting", "opener", "answer", "decline", "excuse", "goodbye", "aside", "not_today", "wont_go",
	"rumour", "shifty", "overheard",
	# Hall gossip half-heard (Fragments): narration, with the teller as the speaker.
	"fragment",
	# What they say back when the clerk acknowledges what was on their mind (OnMind).
	"reply",
	# Something that happened, said plainly (data/facts/), then how they take
	# it (their stance: the topic is the stance's id), or the earlier job they
	# tie it to (the topic is the kind of link) (Stances, dialog D4).
	"fact", "stance", "link",
	# Asked again with nothing new since: something short and plain, its
	# topic the subject (SpentLines, dialog D5).
	"plain",
	# A question they ask the clerk, what they say back to the answer, and
	# what they say when it comes back; the topic is the question and part
	# (Questions, dialog D7).
	"question"]
## The reasons a refusal to go out may give, for wont_go lines (see Simulation._refusal).
const REFUSAL_REASONS: Array[String] = ["solo", "low_spirits", "dread", "rank", "grudge", "never_split", "grieving"]
## Refusals said from the bank rather than the sheet's voice: the ones that name someone.
const BANK_REASONS: Array[String] = ["grudge", "never_split", "grieving"]
## The topics a line may answer. "<topic>.<aspect>" is one part of a topic's answer.
const TOPICS: Array[String] = [
	"keeping", "yourself", "yourself.reminder", "yourself.nothing",
	"work.seek", "work.avoid", "work.dread", "work.open",
	# Asked what to keep them off, with nothing they will say (dialog.one_answer).
	"work.none",
	# A follow-up with nothing more behind it (Leads, dialog D3).
	"follow.none",
	"quest", "quest.incident", "person", "person.shared",
	"person.relation", "work.with", "work.not_with", "mediate", "promise", "talk", "talk.nothing",
	# Nothing to tell of the roads (regional map M6).
	"roads.nothing",
	# The clerk's advice on how they spend their free time (Advice).
	"advice",
	# The clerk passes on news (pass) or makes it up (invent): new to them,
	# already known, something they were at, or something they know is false.
	"pass.new", "pass.knew", "pass.there", "pass.false",
	# The clerk tries to quash a rumour they hold (Quash), worked or not.
	"quash.deny", "quash.correct", "quash.drop",
	# Changing the subject rather than answer (Honesty), by the kind of matter.
	"dodge.backstory", "dodge.relationship", "dodge.condition",
	# A lie of theirs put to them (Contradictions): owned up to, or held to.
	"contradiction.owned", "contradiction.held",
]
## Which kinds take a topic. The rest take none.
const TOPIC_KINDS: Array[String] = ["answer", "decline"]
const CONDITIONS: Array[String] = [
	"valence_at_least", "valence_at_most", "strength_at_least", "faded", "tier", "tag", "role", "person",
	"feeling_at_least", "feeling_at_most", "morale_band", "condition", "trust_at_least", "liking_at_least",
	"patience_band", "fact_kind", "told_before", "days_since_at_most", "event_type", "incident",
	"clerk_posted_below_true",
	# About what the pair are to each other (see Relations).
	"kind", "romance", "holds_grudge", "feud", "mentor_of", "pupil_of", "kin", "romance_guarded", "worked",
	# A romance they deny (Honesty): a lie.
	"romance_denied",
	# Why they will not go out (wont_go lines).
	"reason",
	# What the clerk has just promised them (the promise topic).
	"promise_kind",
	# Where the remembered event happened: its "where" fact (infirmary, exam,
	# town, desk and so on), or "quest" for an event on a job with none.
	"where",
	# A rumour (RumourWords): whether the speaker was there, whether their
	# version changed in the telling, whether it is about themselves, and
	# whether anyone is blamed in it, and whether they had it from someone
	# tied to them, named by the tie ("my mother says").
	"first_hand", "drifted", "about_self", "blamed", "source_tied",
	# A rumour they pass on though the clerk asked them to drop it (Quash).
	"urged",
	# How they hold the clerk (Reputation.band): warm, wary or cold.
	"clerk_view",
	# Which stretch of a road a sighting was on (MapNotes.SIGHTING): out or home.
	"stretch",
	# The clerk's advice (Advice): whether it was to do less of something,
	# and whether they mean to take it.
	"against", "heeded",
	# What the clerk caught of a half-heard rumour (Fragments.CAUGHT).
	"caught",
	# The voice type someone speaks shared lines in (Stances.voice_type).
	"voice",
]
const PLACEHOLDERS: Array[String] = ["name", "quest", "person", "tier", "days_ago", "share", "condition", "place",
	"fact", "tag", "item", "until", "title", "about", "source", "blamed", "reason", "activity", "road", "words",
	# Whom a half-heard rumour was told to (Fragments), and how a job ended,
	# in plain words rather than the file's (EventLog.tier_words).
	"listener", "outcome",
	# The earlier job a link ties this one to (Stances.link_for).
	"earlier"]
## What a placeholder says when the line is about nothing that fills it.
const PLACEHOLDER_DEFAULTS := {
	"name": "They", "quest": "that job", "person": "someone", "tier": "done", "days_ago": "a while back",
	"share": "my share", "condition": "hurt", "place": "home", "fact": "that", "tag": "that kind of",
	"item": "kit", "title": "the exam", "about": "someone", "source": "someone", "blamed": "someone",
	"reason": "had their reasons", "activity": "that", "road": "the road", "words": "Nothing to speak of",
	"listener": "the other", "outcome": "in the end", "earlier": "the last one",
}
const LINE_KEYS: Array[String] = ["id", "kind", "topic", "approach", "when", "text", "aside", "draft",
	# Said over and over by nature, so never spent for long (SpentLines).
	"repeatable"]
const VALENCE_BANDS := {"bad": -60, "mixed": 0, "good": 60}
## What _turn_fits reads when a query has no turning points. Never written to.
const NO_TURNS := {}

## Every line, compiled: the fields above plus "speaker" ("" for anyone) and
## "source" ("generic", "sheet" or "voice").
var lines: Array[Dictionary] = []
## "kind|topic" -> indexes into lines.
var _by_key: Dictionary = {}
## Approach ids, for validation.
var approaches: Array[String] = []
## Speaker id -> their turning points' lines (_add_turns).
var _turn_lines: Dictionary = {}


func _init(data: GameData = null) -> void:
	if data == null:
		return
	approaches.assign((data.talk_approaches.get("approaches", {}) as Dictionary).keys())
	for line: Variant in data.lines_generic.get("lines", []):
		if line is Dictionary:
			_add(line, "", "generic")
	_add_voice("", data.default_voice, data.injury_lines, [], [])
	for sheet: Dictionary in data.adventurers:
		var sid := str(sheet.get("id", ""))
		for line: Variant in sheet.get("lines", []):
			if line is Dictionary:
				_add(line, sid, "sheet")
	# The shared stance lines, by voice type, and the fact lines, by event
	# type (Stances).
	for record: Dictionary in data.stances:
		for line: Variant in record.get("lines", []):
			if line is Dictionary:
				var def: Dictionary = (line as Dictionary).duplicate(true)
				def["kind"] = "stance"
				def["topic"] = str(record["id"])
				def["draft"] = bool(def.get("draft", record.get("draft", false)))
				_add(def, "", "generic")
	for record: Dictionary in data.facts:
		for line: Variant in record.get("lines", []):
			if line is Dictionary:
				var def: Dictionary = (line as Dictionary).duplicate(true)
				def["kind"] = "fact"
				def["when"] = [{"event_type": str(record["id"])}] + (def.get("when", []) as Array)
				def["draft"] = bool(def.get("draft", record.get("draft", false)))
				_add(def, "", "generic")
	_add_turns(data)
	# The questions people ask the clerk: the cast's in their own voice, the
	# rest shared, by voice type (Questions).
	for record: Dictionary in data.questions:
		for def: Dictionary in Questions.lines_of(record):
			_add(def, str(record.get("who", "")), "sheet" if record.has("who") else "generic")


## The lines this person has in their voice now, read from their sheet and
## any milestone that changed it. Built for each query, so a changed voice is heard.
static func voice_lines_of(adventurer: Adventurer) -> Array[Dictionary]:
	var bank := LineBank.new()
	var voice := {}
	for key: String in ["keeping", "keeping_low", "hurt", "badly_hurt", "ask_work"]:
		var found := adventurer.voice_lines(key)
		if not found.is_empty():
			voice[key] = found
	bank._add_voice(adventurer.id, voice, {}, adventurer.greetings, adventurer.goodbyes)
	return bank.lines


## Chooses a line. query: {"speaker": id, "kind", "topic", "approach", "facts": {...},
## "need_condition": bool}. extra: lines to consider beside the bank's (their
## voice). heard: "<line id>#<variant>" -> the day the clerk last heard it.
## spent: SpentLines.terms(), for spending their own lines for long (dialog
## D5): then a wording of theirs never heard beats one that has come back.
## Returns {"line", "variant", "text", "trace"}, or {} if nothing fits.
func choose(query: Dictionary, extra: Array[Dictionary], heard: Dictionary, day: int, repeat_days: int,
		rng: RandomNumberGenerator, spent: Dictionary = {}) -> Dictionary:
	var trace := {"query": query.duplicate(true), "candidates": [], "winner": "", "note": ""}
	var candidates: Array[Dictionary] = []
	for line: Dictionary in _matching(query) + extra.filter(func(l: Dictionary) -> bool: return _fits(l, query)):
		candidates.append(line)
	if candidates.is_empty():
		trace["note"] = "nothing fits"
		return {"trace": trace}
	var fresh: Array[Dictionary] = []
	var oldest_line: Dictionary = {}
	var oldest_variant := -1
	var oldest_day := 1 << 30
	# With long gaps, a line said again for want of any other is a shared
	# one if any fits, not one of theirs still spent.
	var any_short := not spent.is_empty() and candidates.any(func(line: Dictionary) -> bool:
		return not SpentLines.long_gap(line))
	for line: Dictionary in candidates:
		var score := score_of(line, query)
		var fresh_variants: Array[int] = []
		var long := SpentLines.long_gap(line)
		for i: int in range((line["text"] as Array).size()):
			var key := "%s#%d" % [line["id"], i]
			var last := int(heard.get(key, -100000))
			if SpentLines.is_fresh(key, last, day, repeat_days, spent, long):
				fresh_variants.append(i)
			if last < oldest_day and not (any_short and long):
				oldest_day = last
				oldest_line = line
				oldest_variant = i
		(trace["candidates"] as Array).append({"id": line["id"], "score": score, "dropped": fresh_variants.is_empty()})
		if not fresh_variants.is_empty():
			fresh.append({"line": line, "score": score, "variants": fresh_variants, "last": _last_heard(line, heard),
				"long": long})
	# Spent for long, a wording of theirs never heard beats one come back.
	if not spent.is_empty():
		var unheard := func(entry: Dictionary) -> bool:
			return bool(entry["long"]) and (entry["variants"] as Array).any(func(i: int) -> bool:
				return not heard.has("%s#%d" % [entry["line"]["id"], i]))
		if fresh.any(unheard):
			fresh.assign(fresh.filter(func(entry: Dictionary) -> bool: return not bool(entry["long"]) or unheard.call(entry)))
			for entry: Dictionary in fresh:
				if bool(entry["long"]):
					var kept: Array[int] = []
					kept.assign((entry["variants"] as Array).filter(func(i: int) -> bool:
						return not heard.has("%s#%d" % [entry["line"]["id"], i])))
					entry["variants"] = kept
	if fresh.is_empty():
		trace["note"] = "every line heard within %d days: the one heard longest ago" % repeat_days
		trace["winner"] = oldest_line["id"]
		return {"line": oldest_line, "variant": oldest_variant, "text": str(oldest_line["text"][oldest_variant]), "trace": trace}
	var best := -1
	for entry: Dictionary in fresh:
		best = maxi(best, int(entry["score"]))
	var top := fresh.filter(func(entry: Dictionary) -> bool: return int(entry["score"]) == best)
	var least := 1 << 30
	for entry: Dictionary in top:
		least = mini(least, int(entry["last"]))
	top = top.filter(func(entry: Dictionary) -> bool: return int(entry["last"]) == least)
	var picked: Dictionary = top[rng.randi_range(0, top.size() - 1)] if top.size() > 1 else top[0]
	var variants: Array[int] = picked["variants"]
	var variant: int = variants[rng.randi_range(0, variants.size() - 1)] if variants.size() > 1 else variants[0]
	trace["winner"] = picked["line"]["id"]
	return {"line": picked["line"], "variant": variant, "text": str(picked["line"]["text"][variant]), "trace": trace}


## Whether any line in the bank fits the query; with own_only, any of the
## speaker's own.
func fits_any(query: Dictionary, own_only: bool = false) -> bool:
	for line: Dictionary in _matching(query):
		if not own_only or str(line["speaker"]) == str(query.get("speaker", "")):
			return true
	return false


## One point per condition, two for being their own, one for naming the approach.
static func score_of(line: Dictionary, query: Dictionary) -> int:
	var score := (line["when"] as Array).size()
	if not str(line["speaker"]).is_empty() and line["speaker"] == query.get("speaker", ""):
		score += 2
	if not (line["approach"] as Array).is_empty():
		score += 1
	return score


## Fills the {placeholders} from values, with a neutral word for any missing,
## and starts the line with a capital.
static func fill(text: String, values: Dictionary) -> String:
	var out := text
	for name: String in PLACEHOLDERS:
		var key := "{%s}" % name
		if out.contains(key):
			var value := str(values.get(name, ""))
			out = out.replace(key, value if not value.is_empty() else str(PLACEHOLDER_DEFAULTS[name]))
	if not out.is_empty() and not out.begins_with("("):
		out = out[0].to_upper() + out.substr(1)
	elif out.begins_with("(") and out.length() > 1:
		out = "(" + out[1].to_upper() + out.substr(2)
	return out


## True if the condition holds for these facts. A fact the query does not
## carry never holds.
static func holds(name: String, arg: Variant, facts: Dictionary) -> bool:
	match name:
		"valence_at_least":
			return facts.has("valence") and float(facts["valence"]) >= float(arg)
		"valence_at_most":
			return facts.has("valence") and float(facts["valence"]) <= float(arg)
		"strength_at_least":
			return facts.has("strength") and float(facts["strength"]) >= float(arg)
		"faded":
			return facts.has("faded") and bool(facts["faded"]) == bool(arg)
		"tier", "role", "person", "morale_band", "condition", "patience_band", "fact_kind", "event_type", "kind", "romance", "reason", "promise_kind", "where", \
				"clerk_view", "stretch", "caught", "voice":
			var key := "role" if name == "role" else name
			return facts.has(key) and _one_of(arg).has(str(facts[key]))
		"holds_grudge", "feud", "mentor_of", "pupil_of", "kin", "romance_guarded", "worked", "first_hand", "drifted", \
				"about_self", "blamed", "urged", "romance_denied", "source_tied", "against", "heeded":
			return facts.has(name) and bool(facts[name]) == bool(arg)
		"tag":
			return _one_of(arg).any(func(tag: String) -> bool: return (facts.get("tags", []) as Array).has(tag))
		"incident":
			return _one_of(arg).any(func(type: String) -> bool: return (facts.get("incidents", []) as Array).has(type))
		"feeling_at_least":
			return facts.has("feeling") and float(facts["feeling"]) >= float(arg)
		"feeling_at_most":
			return facts.has("feeling") and float(facts["feeling"]) <= float(arg)
		"trust_at_least":
			return facts.has("trust") and int(facts["trust"]) >= int(arg)
		"liking_at_least":
			return facts.has("liking") and int(facts["liking"]) >= int(arg)
		"told_before":
			return facts.has("told_before") and bool(facts["told_before"]) == bool(arg)
		"days_since_at_most":
			return facts.has("days_since") and int(facts["days_since"]) <= int(arg)
		"clerk_posted_below_true":
			return facts.has("clerk_posted_below_true") and bool(facts["clerk_posted_below_true"]) == bool(arg)
	return false


## The lines in the bank, generic and their own sheet's, that fit the query.
func _matching(query: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for index: int in _by_key.get("%s|%s" % [query.get("kind", ""), query.get("topic", "")], []):
		var line: Dictionary = lines[index]
		if _fits(line, query):
			out.append(line)
	return out


static func _fits(line: Dictionary, query: Dictionary) -> bool:
	if line["kind"] != query.get("kind", "") or line["topic"] != query.get("topic", ""):
		return false
	if (line.has("turn") or query.has("replaced")) and not _turn_fits(line, query):
		return false
	if not str(line["speaker"]).is_empty() and line["speaker"] != query.get("speaker", ""):
		return false
	var named: Array = line["approach"]
	if not named.is_empty() and not named.has(query.get("approach", "")):
		return false
	if bool(query.get("need_condition", false)) and (line["when"] as Array).is_empty():
		return false
	var facts: Dictionary = query.get("facts", {})
	for condition: Dictionary in line["when"]:
		var name := str(condition.keys()[0])
		if not holds(name, condition[name], facts):
			return false
	return true


static func _last_heard(line: Dictionary, heard: Dictionary) -> int:
	var last := -100000
	for i: int in range((line["text"] as Array).size()):
		last = maxi(last, int(heard.get("%s#%d" % [line["id"], i], -100000)))
	return last


static func _one_of(arg: Variant) -> Array:
	var out: Array = []
	for item: Variant in (arg if arg is Array else [arg]):
		out.append(str(item))
	return out


## A turning point's line only once it has happened (query "turned"), and
## no line a turning point has replaced (query "replaced"; Turns.for_query).
static func _turn_fits(line: Dictionary, query: Dictionary) -> bool:
	if line.has("turn") and not (query.get("turned", NO_TURNS) as Dictionary).has(line["turn"]):
		return false
	return not (query.get("replaced", NO_TURNS) as Dictionary).has(line["id"])


func _add(def: Dictionary, speaker: String, source: String) -> Dictionary:
	var text: Variant = def.get("text", [])
	var line := {
		"id": str(def.get("id", "")),
		"speaker": speaker,
		"kind": str(def.get("kind", "")),
		"topic": str(def.get("topic", "")),
		"approach": (def.get("approach", []) as Array).duplicate() if def.get("approach") is Array else [],
		"when": (def.get("when", []) as Array).duplicate(true) if def.get("when") is Array else [],
		"text": (text as Array).duplicate() if text is Array else [str(text)],
		"aside": str(def.get("aside", "")),
		"draft": bool(def.get("draft", false)),
		"repeatable": bool(def.get("repeatable", false)),
		"source": source,
	}
	lines.append(line)
	var key := "%s|%s" % [line["kind"], line["topic"]]
	if not _by_key.has(key):
		_by_key[key] = []
	(_by_key[key] as Array).append(lines.size() - 1)
	return line


## The voice fields as lines. speaker "" reads adventurers.json's
## default_voice and injury_lines.
func _add_voice(speaker: String, voice: Dictionary, injury: Dictionary, greetings: Array, goodbyes: Array) -> void:
	var prefix := (speaker if not speaker.is_empty() else "generic") + ".voice."
	var healthy := [{"condition": "healthy"}, {"morale_band": ["steady", "high"]}]
	var table := [
		["keeping", "answer", "keeping", healthy],
		["keeping_low", "answer", "keeping", [{"morale_band": "low"}]],
		["hurt", "answer", "keeping", [{"condition": "hurt"}]],
		["badly_hurt", "answer", "keeping", [{"condition": "badly_hurt"}]],
	]
	if not speaker.is_empty():
		table.append(["ask_work", "answer", "work.seek", []])
	for row: Array in table:
		var found: Variant = voice.get(row[0], injury.get(row[0], []))
		if found is Array and not (found as Array).is_empty():
			_add({"id": prefix + str(row[0]), "kind": row[1], "topic": row[2], "when": row[3], "text": found}, speaker, "voice")
	if not greetings.is_empty():
		_add({"id": prefix + "greetings", "kind": "greeting", "text": greetings}, speaker, "voice")
	if not goodbyes.is_empty():
		_add({"id": prefix + "goodbyes", "kind": "goodbye", "text": goodbyes}, speaker, "voice")


## The lines of the turning points (Turns), each with its "turn" and, for
## one said in place of a line of theirs, "replaces". A changed voice field
## replaces that field's line.
func _add_turns(data: GameData) -> void:
	var own := {}
	for line: Dictionary in lines:
		if not str(line["speaker"]).is_empty():
			own[line["id"]] = line
	for turn: Dictionary in data.turns:
		var who := str(turn.get("who", ""))
		var short := str(turn.get("id", "")).get_slice(".", 1)
		var draft := bool(turn.get("draft", false))
		var made: Array[Dictionary] = []
		for def: Dictionary in Turns.lines_of(turn, own):
			var said := _add(def, who, "sheet")
			if not str(def.get("replaces", "")).is_empty():
				said["replaces"] = str(def["replaces"])
			made.append(said)
		var voice: Dictionary = turn.get("voice", {}) if turn.get("voice") is Dictionary else {}
		var spoken := LineBank.new()
		spoken._add_voice(who, voice, {}, voice.get("greetings", []), voice.get("goodbyes", []))
		for compiled: Dictionary in spoken.lines:
			var line := _add(compiled, who, "voice")
			line["replaces"] = compiled["id"]
			line["id"] = "%s@%s" % [compiled["id"], short]
			line["draft"] = draft
			made.append(line)
		for line: Dictionary in made:
			line["turn"] = str(turn.get("id", ""))
			if not _turn_lines.has(who):
				_turn_lines[who] = []
			(_turn_lines[who] as Array).append(line)


## Their turning points' lines (Turns.for_query).
func turn_lines(who_id: String) -> Array:
	return _turn_lines.get(who_id, [])


# --- Checks --------------------------------------------------------------------


## Lines marked as drafts awaiting review. Reported, never a failure.
func draft_count() -> int:
	return lines.filter(func(line: Dictionary) -> bool: return bool(line["draft"])).size()


## Checks every line, and that the fallbacks cover everything the simulation
## can ask for, so nothing is ever unsayable.
func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var ids := {}
	for line: Dictionary in lines:
		var where := "Line %s" % line["id"]
		if str(line["id"]).is_empty():
			problems.append("A line from %s has no id." % (line["speaker"] if not str(line["speaker"]).is_empty() else "generic.json"))
		elif ids.has(line["id"]) and line["source"] != "voice":
			problems.append("Line id %s is used twice." % line["id"])
		ids[line["id"]] = true
		if not KINDS.has(line["kind"]):
			problems.append("%s has unknown kind %s." % [where, line["kind"]])
		if TOPIC_KINDS.has(line["kind"]):
			if not TOPICS.has(line["topic"]):
				problems.append("%s has unknown topic \"%s\"." % [where, line["topic"]])
		elif line["kind"] == "stance":
			if not data.stances.any(func(record: Dictionary) -> bool: return str(record["id"]) == str(line["topic"])):
				problems.append("%s is for stance \"%s\", which data/stances/ does not have." % [where, line["topic"]])
		elif line["kind"] == "plain":
			if not SpentLines.PLAIN_SUBJECTS.has(str(line["topic"])):
				problems.append("%s is plain for \"%s\"; a plain line is for %s." % [where, line["topic"],
					", ".join(PackedStringArray(SpentLines.PLAIN_SUBJECTS))])
		elif line["kind"] == "link":
			if not Stances.LINKS.has(str(line["topic"])):
				problems.append("%s is a link by \"%s\"; a link is by %s." % [where, line["topic"], ", ".join(PackedStringArray(Stances.LINKS))])
		elif line["kind"] == Questions.KIND:
			# Made from a question's record, so its topic is right (Questions.validate).
			pass
		elif not str(line["topic"]).is_empty():
			problems.append("%s is a %s, which takes no topic." % [where, line["kind"]])
		for approach: Variant in line["approach"]:
			if not approaches.has(str(approach)):
				problems.append("%s names unknown approach %s." % [where, approach])
		var bounds := {}
		for condition: Variant in line["when"]:
			if not condition is Dictionary or (condition as Dictionary).size() != 1:
				problems.append("%s has a condition that is not a one-key object." % where)
				continue
			var name := str((condition as Dictionary).keys()[0])
			if not CONDITIONS.has(name):
				problems.append("%s uses unknown condition %s." % [where, name])
			bounds[name] = condition[name]
			if name == "event_type":
				for type: String in _one_of(condition[name]):
					if not EventLog.TYPES.has(type):
						problems.append("%s asks for the event type %s, which the game does not have (see data/events/)." % [where, type])
		for pair: Array in [["valence_at_least", "valence_at_most"], ["feeling_at_least", "feeling_at_most"]]:
			if bounds.has(pair[0]) and bounds.has(pair[1]) and float(bounds[pair[0]]) > float(bounds[pair[1]]):
				problems.append("%s can never be said: %s is above %s." % [where, pair[0], pair[1]])
		if bounds.has("faded") and bool(bounds["faded"]) and bounds.has("strength_at_least") \
				and float(bounds["strength_at_least"]) >= data.tuning.get_float("memory.faded_below"):
			problems.append("%s can never be said: faded, yet at least %s strong." % [where, bounds["strength_at_least"]])
		if (line["text"] as Array).is_empty():
			problems.append("%s has no text." % where)
		for text: Variant in (line["text"] as Array) + [line["aside"]]:
			for found: RegExMatch in RegEx.create_from_string("\\{([a-z_]+)\\}").search_all(str(text)):
				if not PLACEHOLDERS.has(found.get_string(1)):
					problems.append("%s uses unknown placeholder {%s}." % [where, found.get_string(1)])
			if str(text).contains("[i]") or str(text).contains("*"):
				problems.append("%s uses italics, which are kept for caught lies." % where)
	problems.append_array(_validate_coverage(data))
	return problems


## The fallback rule: for every topic and valence band, and every event type
## someone can remember, a generic line fits.
func _validate_coverage(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var approach_ids: Array = approaches if not approaches.is_empty() else [""]
	for probe: Dictionary in coverage_probes():
		for approach: Variant in approach_ids:
			var query: Dictionary = probe.duplicate(true)
			query["approach"] = str(approach)
			query["speaker"] = "__probe__"
			if _matching(query).is_empty():
				problems.append("generic.json has no %s line for %s%s (%s)." % [
					query["kind"], query["topic"] if not str(query["topic"]).is_empty() else "anyone",
					" taken %s" % approach if not str(approach).is_empty() else "", JSON.stringify(query["facts"])])
				break
	return problems


## The queries the simulation can make, each of which a generic line must fit.
static func coverage_probes() -> Array[Dictionary]:
	var self_facts := {"condition": "healthy", "morale_band": "steady", "trust": 50, "liking": 50, "patience_band": "steady"}
	var out: Array[Dictionary] = []
	var add := func(kind: String, topic: String, facts: Dictionary) -> void:
		var merged := self_facts.duplicate()
		merged.merge(facts, true)
		out.append({"kind": kind, "topic": topic, "facts": merged})
	for kind: String in ["greeting", "goodbye", "excuse", "not_today"]:
		add.call(kind, "", {})
	for condition: String in ["healthy", "hurt", "badly_hurt"]:
		for band: String in ["low", "steady", "high"]:
			add.call("answer", "keeping", {"condition": condition, "morale_band": band})
	for topic: String in ["yourself.reminder", "yourself.nothing", "work.seek", "work.avoid", "work.dread", "work.open",
			"work.none", "follow.none"]:
		add.call("answer", topic, {})
	add.call("decline", "yourself", {"fact_kind": "secret"})
	# Asked again with nothing new since (SpentLines, dialog D5).
	for subject: String in SpentLines.PLAIN_SUBJECTS:
		add.call("plain", subject, {})
	# How they hold the clerk (Reputation.band), and the cold who will not
	# say what the talk is.
	for view: String in ["warm", "wary", "cold"]:
		add.call("greeting", "", {"clerk_view": view})
	add.call("decline", "talk", {"clerk_view": "cold"})
	for type: String in EventLog.TYPES:
		for part: String in EventLog.TYPES[type]:
			if EventLog.CLERK_PARTS.has(part) or EventLog.UNREMEMBERED_PARTS.has(part) or not EventLog.can_open(type, part):
				continue
			for band: String in VALENCE_BANDS:
				add.call("opener", "", {"event_type": type, "role": part, "valence": VALENCE_BANDS[band],
					"strength": 60, "faded": false, "days_since": 1})
			add.call("answer", "person.shared", {"event_type": type, "role": part, "valence": 0, "strength": 60,
				"faded": false, "feeling": 0})
	for band: String in VALENCE_BANDS:
		add.call("answer", "quest", {"event_type": "quest_returned", "role": "member", "valence": VALENCE_BANDS[band],
			"strength": 60, "faded": false, "days_since": 3})
	add.call("answer", "quest", {"event_type": "quest_returned", "role": "member", "strength": 10,
		"faded": true, "days_since": 40})
	for type: String in EventLog.INCIDENTS:
		for part: String in EventLog.TYPES[type]:
			if not EventLog.CLERK_PARTS.has(part) and not EventLog.UNREMEMBERED_PARTS.has(part) and part != "in_hall":
				add.call("answer", "quest.incident", {"event_type": type, "role": part, "valence": 0, "strength": 60, "faded": false})
	for feeling: int in [-3, 0, 5]:
		add.call("answer", "person", {"feeling": feeling})
	for kind: String in ["friends", "close_friends", "grudge", "feud", "mentor", "rivals", "kin", "like_kin"]:
		var about := {"kind": kind, "feeling": 0, "person": "x", "holds_grudge": kind == "grudge", "feud": kind == "feud",
			"mentor_of": kind == "mentor", "pupil_of": false, "kin": kind == "kin" or kind == "like_kin"}
		add.call("answer", "person.relation", about)
		if kind == "grudge":
			add.call("answer", "person.relation", about.merged({"holds_grudge": false}, true))
		if kind == "mentor":
			add.call("answer", "person.relation", about.merged({"mentor_of": false, "pupil_of": true}, true))
	for romance: String in ["courting", "couple", "married"]:
		add.call("answer", "person.relation", {"kind": "none", "romance": romance, "feeling": 0, "person": "x"})
	add.call("answer", "person.relation", {"kind": "none", "romance_guarded": true, "feeling": 0, "person": "x"})
	add.call("answer", "person.relation", {"kind": "none", "romance_denied": true, "feeling": 0, "person": "x"})
	# Honesty: a dodge for each kind of matter asked about in the hall, a lie
	# put to them owned or held to, and the aside on a lie the clerk reads.
	for topic: String in ["dodge.backstory", "dodge.relationship", "dodge.condition", "contradiction.owned",
			"contradiction.held"]:
		add.call("answer", topic, {})
	add.call("answer", "dodge.backstory", {"fact_kind": "secret"})
	add.call("shifty", "", {})
	# Who is talking at the counter end, for a plot's ripple heard in the hall
	# that names nobody (Ripples; plot P5 brief, PB99).
	add.call("overheard", "", {})
	# A rumour half-heard in the hall (Fragments), whatever was caught of it
	# and however the listener took it.
	for caught: String in Fragments.CAUGHT:
		for band: String in VALENCE_BANDS:
			add.call("fragment", "", {"caught": caught, "valence": VALENCE_BANDS[band], "about_self": false})
	# Their answer to the clerk acknowledging what was on their mind (OnMind),
	# however it sits with them.
	for band: String in VALENCE_BANDS:
		add.call("reply", "", {"valence": VALENCE_BANDS[band]})
	add.call("answer", "work.with", {"feeling": 5, "person": "x"})
	add.call("answer", "work.not_with", {"feeling": -5, "person": "x"})
	for worked: bool in [true, false]:
		add.call("answer", "mediate", {"worked": worked, "feeling": 0, "person": "x"})
	for reason: String in BANK_REASONS:
		add.call("wont_go", "", {"reason": reason, "person": "x"})
	for kind: String in Promises.KINDS:
		add.call("answer", "promise", {"promise_kind": kind, "person": "x"})
	for against: bool in [false, true]:
		for heeded: bool in [false, true]:
			add.call("answer", "advice", {"against": against, "heeded": heeded})
	# What they make of the clerk's news, and of the clerk's quashing it.
	for band: String in VALENCE_BANDS:
		add.call("answer", "pass.new", {"event_type": "hurt", "valence": VALENCE_BANDS[band]})
	for topic: String in ["pass.knew", "pass.there", "pass.false", "quash.correct"]:
		add.call("answer", topic, {"event_type": "hurt", "worked": true})
	for worked: bool in [true, false]:
		add.call("answer", "quash.deny", {"event_type": "hurt", "worked": worked})
		add.call("answer", "quash.drop", {"event_type": "hurt", "worked": worked})
	# A rumour, for every tellable type, as told by each part that remembers
	# it and by someone told of it, in each valence band.
	add.call("answer", "talk.nothing", {})
	add.call("answer", "roads.nothing", {})
	for type: String in EventLog.TYPES:
		if not EventLog.is_tellable(type):
			continue
		var parts: Array = (EventLog.TYPES[type] as Array).duplicate()
		parts.append(EventLog.HEARD_PART)
		for part: String in parts:
			if EventLog.CLERK_PARTS.has(part) or EventLog.UNREMEMBERED_PARTS.has(part):
				continue
			var first_hand := part != EventLog.HEARD_PART
			for band: String in VALENCE_BANDS:
				add.call("rumour", "", {"event_type": type, "role": part, "valence": VALENCE_BANDS[band],
					"first_hand": first_hand, "drifted": false, "blamed": false, "days_since": 1,
					"about_self": first_hand and str(EventLog.MAIN_PART.get(type, "")) == part})
	return out
