class_name Beats
extends RefCounted
## The debrief as beats (dispatch puzzle K4; brief 9; redesign 6). With
## debrief.beats on, the party's lead tells the trip one beat for each line
## the party met, in layer order (out, at the job, home), from the
## resolver's per-line result (Resolver._puzzle's "rolled"):
##
##   covered:   who covered it, and the piece that helped where one did;
##   near miss: a line short that still passed its roll;
##   failed:    a line that failed its roll, then what its stake cost.
##
## The words are each skill's own (data/reports/beats/<skill>.json: a
## covered, a near_miss and a failed line, each a list to draw from) for the
## skill the line was counted in, and the words every beat shares
## (data/reports/debrief_beats.json): the piece that helped, the stakes, and
## a line nobody in the party could even try, by tag. A quest record may
## carry its own "beat_lines", {tag: {"covered", "near_miss", "failed"}},
## each a line or a list, which win over the skill's for a line someone
## tried; a line nobody could try is told from the shared words all the same.
## {name} is who was counted on the line (the one telling it is "I", last),
## {item} the piece, {tag} the tag. A death is said first, before the
## opening's ending (data/dialog/debrief.json, told_in_beats), in the shared
## wording.
##
## Each beat is {"layer", "tag", "how" (one of HOWS), "by" (the member ids
## named), "skill" ("" for a line nobody could try), "blank" (true for a line
## the slip did not show), "text"}. Debrief.build has DebriefLayers.parts say
## them in their layer's part, and keeps them as the report's "beats".
##
## After the debrief the guild card (card) moves skills to proven, and the
## slip shows the job as the party found it: every line, at its true level
## (as_known).

const COVERED := "covered"
const NEAR_MISS := "near_miss"
const FAILED := "failed"
const HOWS: Array[String] = [COVERED, NEAR_MISS, FAILED]
## What a beat's words may fill in.
const PLACEHOLDERS: Array[String] = ["name", "item", "tag"]
## The shared words' banks of plain lines.
const STAKE_BANKS: Array[String] = ["time", "reward"]


## True when the debrief tells beats (K4's switch), which needs the puzzle.
static func on(tuning: Tuning) -> bool:
	return Puzzle.on(tuning) and bool(tuning.value("debrief.beats"))


## The beats of a party's debrief, in layer order (see the class notes). []
## with the switch off or for a trip without the puzzle's lines. members:
## everyone sent, the dead included. seed: the debrief's own, for the draws.
static func build(party: Party, quest: Quest, members: Array, data: GameData, seed: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not on(data.tuning):
		return out
	var by_id := {}
	for member: Variant in members:
		if member != null:
			by_id[(member as Adventurer).id] = member
	var rng := RandomNumberGenerator.new()
	rng.seed = (seed + "|beats").hash()
	var own := own_lines(quest, data)
	for layer: Dictionary in party.layers:
		for line: Dictionary in layer.get("rolled", []):
			var beat := _beat(line, party, layer, own, by_id, data, rng)
			if not beat.is_empty():
				out.append(beat)
	return out


## A quest record's own beat lines, {tag: {how: line or [lines]}}; {} for
## none. A plot slip has none yet.
static func own_lines(quest: Quest, data: GameData) -> Dictionary:
	if Quest.is_plot_def(quest.def_id):
		return {}
	var own: Variant = data.quest_def(quest.def_id).get("beat_lines", {})
	return own if own is Dictionary else {}


## One line's beat. {} for a line with nobody to name that cost nothing (a
## line asking for nothing).
static func _beat(line: Dictionary, party: Party, layer: Dictionary, own: Dictionary, by_id: Dictionary,
		data: GameData, rng: RandomNumberGenerator) -> Dictionary:
	var how := COVERED
	if bool(line.get("failed", false)):
		how = FAILED
	elif int(line.get("short", 0)) > 0:
		how = NEAR_MISS
	var tag := str(line["tag"])
	var gap := bool(line.get("gap", false))
	var named := _named(line, how, data, by_id)
	var skill := "" if gap else _skill_of(line, named)
	if not gap and (skill.is_empty() or named.is_empty()):
		return {}
	var words := _shared(data)
	var bank: Variant
	if gap:
		bank = ((words.get("nobody", {}) as Dictionary).get(tag, {}) as Dictionary).get(how, [])
	elif own.get(tag) is Dictionary and (own[tag] as Dictionary).has(how):
		bank = own[tag][how]
	else:
		bank = ((data.reports.get("beats", {}) as Dictionary).get(skill, {}) as Dictionary).get(how, [])
	var item := _item_name(line, data)
	var fill := {"name": names(named, party.lead_id, by_id), "item": item, "tag": data.tag_label(tag).to_lower()}
	var said: Array[String] = [draw(bank, rng).format(fill)]
	if how == COVERED and not item.is_empty():
		said.append(draw(words.get("with_item", []), rng).format(fill))
	if how == FAILED:
		said.append(draw(_stake_bank(str(line["stake"]), layer, words), rng).format(fill))
	var text := " ".join(PackedStringArray(said.filter(func(each: String) -> bool: return not each.is_empty())))
	if text.is_empty():
		return {}
	return {"layer": str(layer["layer"]), "tag": tag, "how": how, "by": named, "skill": skill,
		"blank": str(line.get("shown", "full")) == Puzzle.BLANK, "text": text}


## Who a beat names: whoever was counted on the line; on a line every member
## must meet ("everyone") that came up short, those below it (all of them
## when an item or a curse is what made the difference).
static func _named(line: Dictionary, how: String, data: GameData, by_id: Dictionary) -> Array[String]:
	var by: Array[String] = []
	by.assign(line.get("by", []))
	if how == COVERED or str(line.get("rule", "")) != Cover.EVERYONE:
		return by
	var skills: Array = line.get("skills", [])
	var below: Array[String] = []
	for i: int in by.size():
		var skill := str(skills[i]) if i < skills.size() else ""
		var who: Adventurer = by_id.get(by[i])
		if skill.is_empty() or who == null or Skills.level(who, skill) < int(line["level"]):
			below.append(by[i])
	return below if not below.is_empty() else by


## The skill a beat is told in: the first named member's, or else the
## first counted on the line. "" for none.
static func _skill_of(line: Dictionary, named: Array[String]) -> String:
	var by: Array = line.get("by", [])
	var skills: Array = line.get("skills", [])
	for i: int in mini(by.size(), skills.size()):
		if named.has(str(by[i])) and not str(skills[i]).is_empty():
			return str(skills[i])
	for skill: Variant in skills:
		if not str(skill).is_empty():
			return str(skill)
	return ""


## The first piece a line used, by name, lower case. "" for none.
static func _item_name(line: Dictionary, data: GameData) -> String:
	var items: Array = line.get("items", [])
	if items.is_empty():
		return ""
	return str(data.item_def(str(items[0])).get("name", items[0])).to_lower()


## What a failed line's stake cost, in the shared words: the job's by the
## layer it was met in; blood's by whether anyone in the layer came to harm.
static func _stake_bank(stake: String, layer: Dictionary, words: Dictionary) -> Variant:
	var stakes: Dictionary = words.get("stakes", {})
	match stake:
		Puzzle.JOB:
			return (stakes.get("job", {}) as Dictionary).get(str(layer["layer"]), [])
		"blood":
			var harm: Dictionary = layer.get("harm", {})
			var hurt := harm.values().any(func(fate: Variant) -> bool: return str(fate) != Outcome.FATE_NONE)
			return (stakes.get("blood", {}) as Dictionary).get("hurt" if hurt else "spared", [])
	return stakes.get(stake, [])


## The names a beat gives, as the lead says them: first names, and the lead
## "I", last ("Hal and I").
static func names(ids: Array, lead_id: String, by_id: Dictionary) -> String:
	var out: Array = []
	var lead := false
	for member_id: Variant in ids:
		if str(member_id) == lead_id and not lead_id.is_empty():
			lead = true
		elif by_id.has(str(member_id)):
			out.append(DebriefTalk._first_name(by_id[str(member_id)]))
	if lead:
		out.append("I")
	return Debrief._join_names(out)


## One line from a bank: a line, or a list to draw from. "" for none.
static func draw(bank: Variant, rng: RandomNumberGenerator) -> String:
	if bank is String:
		return str(bank)
	if not bank is Array or (bank as Array).is_empty():
		return ""
	return str(bank[rng.randi_range(0, (bank as Array).size() - 1)])


static func _shared(data: GameData) -> Dictionary:
	return data.reports.get("debrief_beats", {})


# ---------------------------------------------------------------------------
# After the debrief


## The guild card (brief 9; redesign 6): what the debrief showed of the
## members who came home. Each skill counted on a line the party covered
## becomes proven at its true level; so does each claim the clerk leaned on
## at dispatch (the party record's "seen", unproven) where the line it was
## leaned on came up short. By "card", on the day.
static func card(party: Party, survivors: Array[Adventurer], data: GameData, day: int) -> void:
	if not on(data.tuning) or party.puzzle.is_empty():
		return
	var home := {}
	for adventurer: Adventurer in survivors:
		home[adventurer.id] = adventurer
	var shown := {}
	for line: Dictionary in party.puzzle.get("rolled", []):
		if int(line.get("short", 0)) == 0:
			_mark(shown, line)
	for seen: Dictionary in party.puzzle.get("seen", []):
		if bool(seen.get("unproven", false)) and _came_up_short(seen, party.puzzle.get("rolled", [])):
			_mark(shown, seen)
	for member_id: String in shown:
		var who: Adventurer = home.get(member_id)
		if who == null:
			continue
		for skill_id: String in shown[member_id]:
			if Skills.state_of(who, skill_id) != Skills.PROVEN or int(who.skill_knowledge[skill_id]["level"]) != Skills.level(who, skill_id):
				who.skill_knowledge[skill_id] = Skills.entry(Skills.PROVEN, Skills.level(who, skill_id), day, "card")


## Notes each member counted on a line, with the skill they were counted in.
static func _mark(shown: Dictionary, line: Dictionary) -> void:
	var by: Array = line.get("by", [])
	var skills: Array = line.get("skills", [])
	for i: int in mini(by.size(), skills.size()):
		if str(skills[i]).is_empty():
			continue
		if not shown.has(str(by[i])):
			shown[str(by[i])] = []
		if not (shown[str(by[i])] as Array).has(str(skills[i])):
			(shown[str(by[i])] as Array).append(str(skills[i]))


## True when the slip line the clerk saw came up short as the party met it
## (the same tag in the same layer; a road's own lines are not the slip's).
static func _came_up_short(seen: Dictionary, rolled: Array) -> bool:
	for line: Dictionary in rolled:
		if bool(line.get("route", false)) or str(line["tag"]) != str(seen["tag"]) or str(line["layer"]) != str(seen["layer"]):
			continue
		if int(line.get("short", 0)) > 0:
			return true
	return false


## The lines as the clerk knows them (the slip, the dispatch form's cover,
## what the clerk saw at dispatch): once a party has debriefed the job with
## the switch on, every line at its truth, shown in full; before, as the
## slip asks them (Puzzle.as_asked), with what the clerk wrote on the empty
## ones (FactsToTags.written_in, K5).
static func as_known(quest: Quest, lines: Array, data: GameData) -> Array[Dictionary]:
	if not found(quest, data):
		return Puzzle.as_asked(FactsToTags.written_in(quest, lines, data))
	var out: Array[Dictionary] = []
	for each: Dictionary in lines:
		var copy := each.duplicate()
		copy.erase(Puzzle.ASKED)
		copy["shown"] = "full"
		out.append(copy)
	return out


## True when the slip shows the job as a party found it: after a debrief,
## with the beats or the facts (K5) on.
static func found(quest: Quest, data: GameData) -> bool:
	return quest != null and quest.debriefed and (on(data.tuning) or FactsToTags.on(data.tuning))


# ---------------------------------------------------------------------------
# Checks


## The beats' words: a file for each skill, its three banks of lines; the
## shared words, a nobody line for each tag; every quest's own beat lines,
## known tags and banks; and in all of them, only the placeholders a beat
## fills. Returns the problems found.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var files: Dictionary = data.reports.get("beats", {})
	for skill_id: String in data.skill_order:
		if not files.has(skill_id):
			problems.append("reports/beats/ has no file for the skill %s." % skill_id)
			continue
		var doc: Dictionary = files[skill_id]
		if str(doc.get("skill", "")) != skill_id:
			problems.append("reports/beats/%s.json names the skill %s." % [skill_id, doc.get("skill", "")])
		for how: String in HOWS:
			problems.append_array(_check_bank("reports/beats/%s.json's %s" % [skill_id, how], doc.get(how), true))
	for name: Variant in files:
		if not data.skill_order.has(str(name)):
			problems.append("reports/beats/%s.json is for no skill." % name)
	var words := _shared(data)
	var at := "reports/debrief_beats.json"
	problems.append_array(_check_bank(at + "'s with_item", words.get("with_item"), true))
	var stakes: Variant = words.get("stakes", {})
	if not stakes is Dictionary:
		problems.append(at + "'s stakes should be an object.")
		stakes = {}
	for stake: String in STAKE_BANKS:
		problems.append_array(_check_bank(at + "'s stakes.%s" % stake, stakes.get(stake), true))
	for key: String in ["hurt", "spared"]:
		problems.append_array(_check_bank(at + "'s stakes.blood.%s" % key, _inside(stakes.get("blood"), key), true))
	for layer: String in Puzzle.LAYERS:
		problems.append_array(_check_bank(at + "'s stakes.job.%s" % layer, _inside(stakes.get("job"), layer), true))
	for tag: String in data.tags:
		for how: String in [NEAR_MISS, FAILED]:
			problems.append_array(_check_bank(at + "'s nobody.%s.%s" % [tag, how], _inside(words.get("nobody"), tag, how), true))
	for def: Dictionary in data.quests:
		if def.has("beat_lines"):
			problems.append_array(validate_own("Quest %s" % def.get("id", "?"), def["beat_lines"], data))
	return problems


## A quest's own beat lines: {tag: {how: line or [lines]}}, each tag known
## and each how one of HOWS.
static func validate_own(label: String, own: Variant, data: GameData) -> Array[String]:
	if not own is Dictionary:
		return ["%s's beat_lines should be an object of tags." % label]
	var problems: Array[String] = []
	for tag: Variant in own:
		if not data.tags.has(str(tag)):
			problems.append("%s's beat_lines names an unknown tag: %s." % [label, tag])
		if not own[tag] is Dictionary:
			problems.append("%s's beat_lines.%s should be an object." % [label, tag])
			continue
		for how: Variant in own[tag]:
			if not HOWS.has(str(how)):
				problems.append("%s's beat_lines.%s has %s; it should be one of %s." % [label, tag, how, ", ".join(PackedStringArray(HOWS))])
			problems.append_array(_check_bank("%s's beat_lines.%s.%s" % [label, tag, how], own[tag][how], false))
	return problems


## A bank: a line or a list of lines, none empty, with only known
## placeholders. list: true when it must be a list.
static func _check_bank(label: String, bank: Variant, list: bool) -> Array[String]:
	var lines: Array = []
	if bank is String and not list:
		lines = [bank]
	elif bank is Array:
		lines = bank
	if lines.is_empty():
		return ["%s should be %s." % [label, "a list of lines" if list else "a line or a list of lines"]]
	var problems: Array[String] = []
	var token := RegEx.create_from_string("\\{([^}]*)\\}")
	for line: Variant in lines:
		if not line is String or str(line).strip_edges().is_empty():
			problems.append("%s has an empty line." % label)
			continue
		for found_token: RegExMatch in token.search_all(str(line)):
			if not PLACEHOLDERS.has(found_token.get_string(1)):
				problems.append("%s fills in {%s}, which a beat does not have." % [label, found_token.get_string(1)])
	return problems


static func _inside(doc: Variant, key: String, inner: String = "") -> Variant:
	if not doc is Dictionary:
		return null
	var value: Variant = (doc as Dictionary).get(key)
	if inner.is_empty():
		return value
	return (value as Dictionary).get(inner) if value is Dictionary else null
