class_name Honesty
extends RefCounted
## Lies, dodges and holding back (design 4, build brief section 9). Whenever
## someone is asked about something they might protect, the answer is one of
## four: "tell", "hold_back" (saying less), "dodge" (changing the subject) or
## "lie". The choice weighs a pressure to conceal against a pull to tell:
##
##   concealment: the matter's privacy (honesty.privacy), what they stand to
##     lose (its stake, set by the caller from honesty.stakes), being pressed
##     by someone who dislikes it, and low patience;
##   telling: trust in the clerk (up to honesty.trust_most), loyalty to the
##     guild (up to honesty.loyalty_most), a warm approach, a businesslike
##     one for matters of work, and pressing.
##
## They tell when telling is at least concealment. Otherwise an honest person
## (temperament.honest_at) holds back, or dodges when the gap is wide, and
## never lies; anyone else lies when the gap is honesty.lie_gap or more or the
## question is direct (holding back would give it away), and dodges otherwise.
## No dice: the same person, matter and moment always give the same answer.
##
## With honesty.enabled off, each kind of matter is decided as it was before
## this was built (as_before), so a campaign without it plays as it did.
##
## A lie is kept (keep_lie): an unreal event in Beliefs standing for the true
## one, which the liar finds and tells again next time (HON-4). Where the
## clerk holds another account of it, or a file record, the clerk can put it
## to them (Contradictions). A line said as a lie is marked when the clerk's
## rank lets them read the liar (mark_for).

## The kinds of matter, and those that are work, which a businesslike
## approach helps.
const KINDS: Array[String] = ["backstory", "condition", "quest", "relationship", "deed"]
const WORK_KINDS: Array[String] = ["quest", "deed"]
## The event type a denial is kept as: that the true event never happened.
const DENIAL := "nothing_happened"
## The flag on someone who held to a lie the clerk's file contradicts
## (Contradictions): a rumour they started can then always be corrected.
const CAUGHT_OUT := "caught_out"


## Their answer, asked in a chat with this approach. matter: {"kind",
## "privacy": "open" | "guarded" | "secret", "stake": 0 to 30, "direct": bool}.
## patience_low: whether they were nearly out of patience when asked, before
## the question took its share; null to read it now.
static func answer(sim: Simulation, person: Adventurer, the_matter: Dictionary, approach: String,
		patience_low: Variant = null) -> String:
	var low: bool = sim.patience_band(person) == "low" if patience_low == null else bool(patience_low)
	return choose(person, the_matter, approach, sim.approach_def(approach), sim.tuning, low)


## A matter of this kind and privacy, at the stake honesty.stakes gives its
## kind, plus any extra.
static func matter(kind: String, privacy: String, tuning: Tuning, direct: bool = false, extra_stake: int = 0) -> Dictionary:
	return {"kind": kind, "privacy": privacy, "stake": tuning.get_int("honesty.stakes." + kind) + extra_stake,
		"direct": direct}


## The answer, from what it rests on. approach_def is the approach's record
## ({} for none, as at a debrief); patience_low, whether they are nearly out
## of patience.
static func choose(person: Adventurer, the_matter: Dictionary, approach: String, approach_def: Dictionary,
		tuning: Tuning, patience_low: bool) -> String:
	if person == null or str(the_matter.get("privacy", "open")) == "open":
		return "tell"
	if not bool(tuning.value("honesty.enabled")):
		return as_before(person, the_matter, approach_def, tuning)
	var gap := concealment(person, the_matter, approach, tuning, patience_low) - telling(person, the_matter, approach, tuning)
	if gap <= 0.0:
		return "tell"
	var wide := gap >= tuning.get_float("honesty.lie_gap")
	if is_honest(person, tuning):
		return "dodge" if wide else "hold_back"
	return "lie" if wide or bool(the_matter.get("direct", false)) else "dodge"


static func concealment(person: Adventurer, the_matter: Dictionary, approach: String, tuning: Tuning,
		patience_low: bool) -> float:
	var total := tuning.get_float("honesty.privacy." + str(the_matter.get("privacy", "open"))) + float(the_matter.get("stake", 0))
	if approach == "pressing" and person.temperament("courage", tuning) < tuning.get_int("honesty.dislikes_pressing_below"):
		total += tuning.get_float("honesty.pressed_dislike")
	if patience_low:
		total += tuning.get_float("honesty.low_patience")
	return total


static func telling(person: Adventurer, the_matter: Dictionary, approach: String, tuning: Tuning) -> float:
	var total := clampf(person.trust, 0.0, 100.0) * tuning.get_float("honesty.trust_most") / 100.0 \
		+ clampf(person.loyalty, 0.0, 100.0) * tuning.get_float("honesty.loyalty_most") / 100.0
	match approach:
		"warm":
			total += tuning.get_float("honesty.warm")
		"businesslike":
			if WORK_KINDS.has(str(the_matter.get("kind", ""))):
				total += tuning.get_float("honesty.businesslike_work")
		"pressing":
			total += tuning.get_float("honesty.pressed")
	return total


static func is_honest(person: Adventurer, tuning: Tuning) -> bool:
	return person != null and person.temperament("honesty", tuning) >= tuning.get_int("temperament.honest_at")


## The answer as each caller decided it before honesty: a guarded fact on
## talk.guarded_trust_at (less for pressing), never a secret; a romance on
## talk.romance_trust_at; a hidden condition kept quiet; and a job told
## straight only by the honest.
static func as_before(person: Adventurer, the_matter: Dictionary, approach_def: Dictionary, tuning: Tuning) -> String:
	var privacy := str(the_matter.get("privacy", "open"))
	match str(the_matter.get("kind", "")):
		"backstory":
			if privacy == "secret":
				return "hold_back"
			var needed := tuning.get_int("talk.guarded_trust_at")
			if bool(approach_def.get("guarded_discount", false)):
				needed -= tuning.get_int("talk.pressing_trust_discount")
			return "tell" if person.trust >= needed else "hold_back"
		"relationship":
			return "tell" if person.trust >= tuning.get_int("talk.romance_trust_at") else "hold_back"
		"condition":
			return "hold_back"
	return "tell" if is_honest(person, tuning) else "lie"


# --- A lie is kept ------------------------------------------------------------------


## Keeps a lie told to the listener about the true event: the liar's own
## unreal event standing for it, made the first time (with a "lie" row for
## the liar) and found again after, so the same lie is told next time, and a
## row for the listener from the liar. false_facts are the soft facts as the
## liar tells them; none means they deny it happened (DENIAL). truth is what
## those facts really are, kept on the rows beside the lie, for facts the true
## event does not carry itself (a party's bands are kept on the party). The
## unreal event carries "lie_by", "said" (the facts the lie speaks to) and
## "matter" (the kind and privacy of what it hides, for when it is put to
## them); a fact told again keeps the value it was first told with. Returns
## the event.
static func keep_lie(beliefs: Beliefs, liar_id: String, listener_id: String, true_event: Dictionary,
		false_facts: Dictionary, day: int, the_matter: Dictionary, truth: Dictionary = {}) -> Dictionary:
	var made := own_lie(beliefs, liar_id, int(true_event["id"]), false_facts.is_empty())
	if made.is_empty():
		var denial := false_facts.is_empty()
		var facts: Dictionary = {} if denial else (true_event["facts"] as Dictionary).duplicate(true)
		made = beliefs.add_unreal(day, DENIAL if denial else str(true_event["type"]),
			{liar_id: "denied"} if denial else true_event["people"], facts, int(true_event["id"]),
			int(true_event.get("size", 2)), str(true_event.get("quest", "")),
			{"lie_by": liar_id, "said": [], "said_parts": {},
				"matter": {"kind": str(the_matter.get("kind", "")), "privacy": str(the_matter.get("privacy", "guarded"))}})
	_say(made, false_facts)
	_beside(beliefs, liar_id, made, "lie", "", day, truth)
	_beside(beliefs, listener_id, made, "told", liar_id, day, truth)
	return made


## Their row for the lie, made once; the truth of anything it now says is
## kept beside it.
static func _beside(beliefs: Beliefs, knower: String, made: Dictionary, how: String, from: String, day: int,
		truth: Dictionary) -> void:
	for row: Dictionary in beliefs.about(int(made["id"])):
		if row["knower"] == knower and row["how"] == how and row["from"] == from:
			var kept: Dictionary = row["truth"]
			for key: String in truth:
				if truth[key] is Dictionary and kept.get(key) is Dictionary:
					(kept[key] as Dictionary).merge(truth[key])
				elif not kept.has(key):
					kept[key] = str_to_var(var_to_str(truth[key]))
			return
	beliefs.add(knower, made, how, from, day, {}, truth)


## The liar's own lie standing for this event, a denial or one that changes
## its facts, that they still tell; {} if none.
static func own_lie(beliefs: Beliefs, liar_id: String, true_id: int, denial: bool) -> Dictionary:
	for row: Dictionary in beliefs.of(liar_id):
		if row["how"] != "lie" or row.has("dropped"):
			continue
		var event := beliefs.unreal_event(int(row["event"]))
		if int(event.get("stands_for", 0)) == true_id and (str(event["type"]) == DENIAL) == denial:
			return event
	return {}


## Adds what the lie now says to it, keeping anything it already said: a
## fact, or for a fact that is a table (a party's bands), each entry of it.
static func _say(made: Dictionary, false_facts: Dictionary) -> void:
	var facts: Dictionary = made["facts"]
	var said: Array = made["said"]
	var parts: Dictionary = made["said_parts"]
	for key: String in false_facts:
		var value: Variant = false_facts[key]
		if value is Dictionary:
			if not facts.get(key) is Dictionary:
				facts[key] = {}
			var told: Array = parts.get(key, [])
			for part: Variant in value:
				if not told.has(part):
					(facts[key] as Dictionary)[part] = value[part]
					told.append(part)
			parts[key] = told
		elif not said.has(key):
			facts[key] = str_to_var(var_to_str(value))
		if not said.has(key):
			said.append(key)


# --- Catching a lie by rank ----------------------------------------------------------


## The clerk's read score at the clerk's rank (clerk.read_scores): 0, which
## catches nobody, until the first promotion.
static func read_score(sim: Simulation) -> int:
	var scores: Array = sim.tuning.value("clerk.read_scores")
	return int(scores[clampi(sim.clerk_rank, 0, scores.size() - 1)]) if not scores.is_empty() else 0


## How a deliberate lie from this person shows, as the clerk's rank allows:
## "italics" from clerk.italics_from_rank, "aside" from clerk.aside_from_rank,
## or "" when the clerk cannot read them (a read score below their charisma).
## Charisma is hidden; this is the one place it shows, and only on a lie.
static func mark_for(sim: Simulation, liar: Adventurer) -> String:
	if liar == null:
		return ""
	return mark_at(sim, liar.attribute("charisma", sim.tuning))


## How a lie shows from a liar of this charisma (mark_for). A plot client's
## lie is read against interview.liar_charisma (plot P4 brief, 8.3; PB79).
static func mark_at(sim: Simulation, charisma: int) -> String:
	if read_score(sim) < charisma:
		return ""
	if sim.clerk_rank >= sim.tuning.get_int("clerk.italics_from_rank"):
		return "italics"
	if sim.clerk_rank >= sim.tuning.get_int("clerk.aside_from_rank"):
		return "aside"
	return ""

