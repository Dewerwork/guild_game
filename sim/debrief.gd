class_name Debrief
extends RefCounted
## Builds the report a returning party gives at the desk, in their own voice.

const OPENINGS := {
	"triumph": "Smoothest job we've had. We were done ahead of time.",
	"clean_success": "Job's done, near enough the way the slip told it.",
	"costly_success": "We got it done, but it took longer than it should have, and it cost us.",
	"retreat": "We had to pull back before it finished us. The job isn't done.",
	"bad_failure": "It went badly. We were lucky to get out at all.",
	"disaster": "It was a slaughter. We're what's left.",
	"wipe_out": "None of us should have come back from that.",
}

const RESULT_LINES := {
	"completed": "The client paid %d copper. The guild's fee is %d.",
	"late": "We were back after the deadline, so the client paid nothing.",
	"back_on_board": "The client still wants it done. The quest is back on the board.",
	"failed": "The deadline has passed, so the client has given up on the guild.",
	"written_off": "You had already marked us dead, so this job was settled without us.",
}


## outcome: {"result": one of RESULT_LINES' keys, "payment": int, "guild_fee": int,
## "commission": int, "share": int, "injuries": [{"name", "condition", "words"?}], "deaths": [names]}.
## Injuries are what each survivor owned up to, by name and place where they
## have names ("words": "came back with cracked ribs (torso)").
## voices: [{"name", "text"}], one line each from members with something of
## their own to say. hazards_reported: false if nobody who came back owned up
## to the hidden hazards. pressed_on: the name of whoever would not let the
## party turn back, or "".
static func build(quest: Quest, party: Party, outcome: Dictionary, data: GameData,
		voices: Array[Dictionary] = [], hazards_reported: bool = true, pressed_on: String = "") -> Dictionary:
	var tier_id := str(party.tier["id"])
	var lines: Array[String] = []
	lines.append(str(OPENINGS.get(tier_id, "")))
	if not pressed_on.is_empty():
		lines.append("We'd have turned back, but %s wouldn't hear of it." % pressed_on)

	var true_letter := data.rank_letter(quest.true_rank)
	var claimed_letter := data.rank_letter(quest.claimed_rank)
	var true_job := "%s %s-rank job" % [_article(true_letter), true_letter]
	if quest.true_rank == quest.claimed_rank:
		lines.append("The slip had it right: %s." % true_job)
	elif quest.true_rank > quest.claimed_rank:
		lines.append("The slip said %s-rank. It was %s, and then some." % [claimed_letter, true_job])
	else:
		lines.append("The slip said %s-rank. It was only ever %s." % [claimed_letter, true_job])

	if quest.recommended_party_size == quest.party_size:
		lines.append("A party of %d was the right call." % quest.party_size)
	elif quest.recommended_party_size > 0:
		lines.append("It was a job for %d of us. You had it down for %d." % [quest.party_size, quest.recommended_party_size])

	var hazard_labels: Array[String] = []
	if hazards_reported:
		for hazard: String in quest.hidden_hazards:
			hazard_labels.append(data.tag_label(hazard))
			lines.append(str(data.hazard_lines.get(hazard, "Nobody warned us about %s." % data.tag_label(hazard))))

	var demands: Array = quest.visible_tags + quest.hidden_hazards
	var told: Array[String] = []
	for item_id: String in party.kit:
		if told.has(item_id):
			continue
		told.append(item_id)
		var item := data.item_def(item_id)
		if int(item.get("bonus", 0)) > 0 and Loot.helps_with(item_id, demands, data):
			lines.append("The %s earned its keep." % str(item["name"]).to_lower())
		elif int(item.get("bonus", 0)) > 0:
			lines.append("We never needed the %s." % str(item["name"]).to_lower())
		elif int(item.get("soak", 0)) > 0 and party.soaked > 0:
			lines.append("The %s saved someone a worse wound." % str(item["name"]).to_lower())

	for injury: Dictionary in outcome["injuries"]:
		lines.append(injury_line(injury))
	var deaths: Array = outcome["deaths"]
	if not deaths.is_empty():
		lines.append("We lost %s." % _join_names(deaths))
	var rescued: Array = outcome.get("rescued", [])
	if not rescued.is_empty():
		lines.append("If the rescue hadn't come, %s would be dead." % _join_names(rescued))

	var share := int(outcome.get("share", 0))
	if share > 0:
		lines.append("That comes to %d copper each for us." % share)

	var loot_names := loot_words(party.loot, data)
	if not loot_names.is_empty():
		lines.append("We brought back %s. The guild can have the lot for %d copper, today." % [
			_join_names(loot_names), party.loot_price])
	for voice: Dictionary in voices:
		lines.append("%s: “%s”" % [voice["name"], voice["text"]])

	var result := str(outcome["result"])
	var result_line := str(RESULT_LINES.get(result, ""))
	if result == "completed":
		result_line = result_line % [outcome["payment"], outcome["guild_fee"]]

	return {
		"party_id": party.id,
		"quest_id": quest.id,
		"quest_title": quest.title,
		"outcome": str(party.tier["name"]),
		"text": "\n".join(PackedStringArray(lines)),
		"true_rank": true_letter,
		"claimed_rank": claimed_letter,
		"hidden_hazards": hazard_labels,
		"party_size": quest.party_size,
		"injuries": (outcome["injuries"] as Array).duplicate(true),
		"deaths": deaths.duplicate(),
		"result": result,
		"result_text": result_line,
		"payment": outcome["payment"],
		"guild_fee": outcome["guild_fee"],
		"commission": outcome["commission"],
		"kind": Party.KIND_QUEST,
		"loot": loot_names,
		"loot_price": party.loot_price,
		"share": share,
		"voices": voices.duplicate(true),
		"hazards_reported": hazards_reported,
	}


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

