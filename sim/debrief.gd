class_name Debrief
extends RefCounted
## The paperwork of a debrief: what a returning quest party settles at the
## stamp, the words for what the job really was, and the report of a news run
## or a rescue.

const RESULT_LINES := {
	"completed": "The client paid %d copper. The guild's fee is %d.",
	"late": "We were back after the deadline, so the client paid nothing.",
	"back_on_board": "The client still wants it done. The quest is back on the board.",
	"failed": "The deadline has passed, so the client has given up on the guild.",
	"written_off": "You had already marked us dead, so this job was settled without us.",
	"word_came": "The client sent word the job was done, so the guild has been paid.",
	"fell_through": "The job was off before we got there, so there's nothing to pay.",
	"plot_closed": "The client won't be asking the guild again.",
	"own_request": "It was the guild's own request, so nobody pays.",
}


## The settlement of a quest party's debrief, for the paperwork: everything
## the desk knows the moment the debrief is stamped, and nothing it has not
## been told. What the job really was comes out in the talk that follows (see
## DebriefTalk); "text" is filled in with the minutes of its opening.
## outcome: {"result": one of RESULT_LINES' keys, "payment": int, "guild_fee": int,
## "commission": int, "share": int, "injuries": [{"name", "condition"}], "deaths": [names],
## "rescued": [names]}.
## voices: [{"name", "text"}], one line each from members with something of their own to say.
## With the layers, "parts" tells the trip a part for each layer reached
## (quest resolution Q9, DebriefLayers.parts), and a trip without them has
## none, so its report is as it always was: members, everyone sent; seed,
## the debrief's own for the draws. With the beats (K4, Beats), each line the
## party met is told in its layer's part, and the report keeps them as
## "beats".
static func build(quest: Quest, party: Party, outcome: Dictionary, data: GameData,
		voices: Array[Dictionary] = [], members: Array = [], seed: String = "") -> Dictionary:
	var result := str(outcome["result"])
	var result_line := str(RESULT_LINES.get(result, ""))
	if result == "completed":
		result_line = result_line % [outcome["payment"], outcome["guild_fee"]]
	var report := {
		"party_id": party.id,
		"quest_id": quest.id,
		"quest_title": quest.title,
		"outcome": party.outcome_name(),
		"text": "",
		"claimed_rank": data.rank_letter(quest.claimed_rank),
		"injuries": (outcome["injuries"] as Array).duplicate(true),
		"deaths": (outcome["deaths"] as Array).duplicate(),
		"rescued": (outcome.get("rescued", []) as Array).duplicate(),
		"result": result,
		"result_text": result_line,
		"payment": outcome["payment"],
		"guild_fee": outcome["guild_fee"],
		"commission": outcome["commission"],
		"kind": Party.KIND_QUEST,
		"loot": loot_words(party.loot, data),
		"loot_price": party.loot_price,
		"share": int(outcome.get("share", 0)),
		"voices": voices.duplicate(true),
	}
	var beats := Beats.build(party, quest, members, data, seed)
	var parts := DebriefLayers.parts(party, quest, members, data, seed, beats)
	if not parts.is_empty():
		report["parts"] = parts
	if not beats.is_empty():
		report["beats"] = beats
	return report


## What the job really was, in words: "a D-rank job", "an E-rank job".
static func true_job(quest: Quest, data: GameData) -> String:
	var letter := data.rank_letter(quest.true_rank)
	return "%s %s-rank job" % [_article(letter), letter]


## The party's words for each hidden hazard.
static func hazard_lines(quest: Quest, data: GameData) -> Array[String]:
	var out: Array[String] = []
	for hazard: String in quest.hidden_hazards:
		out.append(str(data.hazard_lines.get(hazard, "Nobody warned us about %s." % data.tag_label(hazard))))
	return out


## What each piece of kit the party carried did: earned its keep, was never
## needed, or saved someone a worse wound. Each kind once.
static func kit_lines(quest: Quest, party: Party, data: GameData) -> Array[String]:
	var demands: Array = quest.visible_tags + quest.hidden_hazards
	var told: Array[String] = []
	var out: Array[String] = []
	for item_id: String in party.kit:
		if told.has(item_id):
			continue
		told.append(item_id)
		var item := data.item_def(item_id)
		var name := str(item["name"]).to_lower()
		if int(item.get("bonus", 0)) > 0 and Loot.helps_with(item_id, demands, data):
			out.append("The %s earned its keep." % name)
		elif int(item.get("bonus", 0)) > 0:
			out.append("We never needed the %s." % name)
		elif int(item.get("soak", 0)) > 0 and party.soaked > 0:
			out.append("The %s saved someone a worse wound." % name)
		elif int(item.get("soak", 0)) > 0:
			out.append("We never had to open the %s." % name)
	return out


## A conversation's transcript as minutes: "Name: “words”" for each line, and
## a narrator's lines as they are.
static func minutes(transcript: Array) -> String:
	var lines: Array[String] = []
	for line: Dictionary in transcript:
		var name := str(line.get("name", ""))
		if str(line.get("speaker", "")) == "narrator" or name.is_empty():
			lines.append(str(line["text"]))
		else:
			lines.append("%s: “%s”" % [name, line["text"]])
	return "\n".join(PackedStringArray(lines))


const COUNT_WORDS: Array[String] = ["no", "one", "two", "three", "four", "five", "six"]

const SEARCH_OPENINGS := {
	Party.KIND_NEWS: "I went out to see how they were getting on.",
	Party.KIND_RESCUE: "We went out after them, ready to bring them home.",
}


## The report of a news run or a rescue, in the searchers' voice.
## finding: from Search.assess, with "rescue" and "saved_ids" filled in.
## names: adventurer id -> name. outcome: {"injuries": [...], "deaths": [...]}
## for the searchers themselves.
static func build_search(search: Party, target_title: String, finding: Dictionary, names: Dictionary,
		outcome: Dictionary) -> Dictionary:
	var lines: Array[String] = []
	lines.append(str(SEARCH_OPENINGS.get(search.kind, "")))
	var dead: Array = finding["dead_ids"]
	var home := int(finding["home_day"])
	var rescue := str(finding["rescue"])
	match rescue:
		"saved":
			lines.append("We got there in time and got them out. %s would be dead if we hadn't." % _names(finding["saved_ids"], names))
			lines.append("They're home with us.")
		"too_late":
			lines.append("We were too late for %s." % _names(dead, names))
		"failed":
			lines.append("We couldn't get through to them. It was all we could do to get ourselves out.")
		"not_needed":
			lines.append("Turned out they didn't need us.")
	if rescue != "saved":
		match str(finding["seen"]):
			Search.SEEN_GONE_HOME:
				lines.append("They'd already gone when we got there. We must have passed them on the road.")
			Search.SEEN_AT_WORK:
				if finding["going"] == "well":
					lines.append("They were hard at it, and it was going their way. Expect them about day %d." % home)
				else:
					lines.append("It was going badly for them when we left. I didn't like what I saw.")
			Search.SEEN_AFTER_WORK:
				if dead.is_empty():
					lines.append("The work was over and they were on the road home. About day %d, I'd say." % home)
				elif rescue != "too_late":
					lines.append("We found them holed up. %s didn't make it. The rest are limping home, about day %d." % [
						_names(dead, names), home])
				else:
					lines.append("The rest are limping home, about day %d." % home)
			Search.SEEN_NO_TRACE:
				lines.append("We went the way you marked, there and back. Nobody we asked had seen them, and we found no sign.")
			Search.SEEN_ALL_DEAD:
				if rescue != "too_late":
					lines.append("We found them. None of them made it. We buried what we could.")
	for injury: Dictionary in outcome["injuries"]:
		lines.append(injury_line(injury))
	var deaths: Array = outcome["deaths"]
	if not deaths.is_empty():
		lines.append("We lost %s." % _join_names(deaths))
	var saved: Array = finding["saved_ids"]
	var result_text := "The tracking book has the news."
	if not saved.is_empty():
		result_text = "%d saved." % saved.size()
	return {
		"party_id": search.id,
		"quest_id": search.quest_id,
		"quest_title": target_title,
		"outcome": "News run" if search.kind == Party.KIND_NEWS else "Rescue",
		"text": "\n".join(PackedStringArray(lines)),
		"injuries": (outcome["injuries"] as Array).duplicate(true),
		"deaths": deaths.duplicate(),
		"result": rescue if not rescue.is_empty() else "news",
		"result_text": result_text,
		"payment": 0,
		"guild_fee": 0,
		"commission": 0,
		"kind": search.kind,
		"loot": [],
		"loot_price": 0,
	}


static func _names(ids: Array, names: Dictionary) -> String:
	var parts: Array = []
	for member_id: Variant in ids:
		parts.append(str(names.get(member_id, member_id)))
	return _join_names(parts)


## "an F-rank job" but "a D-rank job": the letters F, E, A, and S start with a vowel sound.
static func _article(letter: String) -> String:
	return "an" if "FEAS".contains(letter) else "a"


## What a party brought back, in words: each kind once, with how many lots
## when there is more than one, such as "bandit steel (two lots)".
static func loot_words(item_ids: Array, data: GameData) -> Array[String]:
	var counts := {}
	for item_id: Variant in item_ids:
		counts[str(item_id)] = int(counts.get(str(item_id), 0)) + 1
	var out: Array[String] = []
	for item_id: String in counts:
		var name := data.item_name(item_id).to_lower()
		var count := int(counts[item_id])
		if count > 1:
			name += " (%s lots)" % (COUNT_WORDS[count] if count < COUNT_WORDS.size() else str(count))
		out.append(name)
	return out


static func _join_names(names: Array) -> String:
	if names.is_empty():
		return ""
	if names.size() == 1:
		return str(names[0])
	var head := PackedStringArray(names.slice(0, names.size() - 1))
	return "%s and %s" % [", ".join(head), names[names.size() - 1]]


## "Hal Dray came back with cracked ribs (torso)." or, for the general
## injuries from before conditions had names, "Hal Dray is hurt."
static func injury_line(injury: Dictionary) -> String:
	if injury.has("words"):
		return "%s %s." % [injury["name"], injury["words"]]
	return "%s is %s." % [injury["name"], str(injury["condition"]).to_lower()]

