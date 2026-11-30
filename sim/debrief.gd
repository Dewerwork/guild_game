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
	"wipe_out": "",
}

const RESULT_LINES := {
	"completed": "The client paid %d copper. The guild's fee is %d.",
	"late": "We were back after the deadline, so the client paid nothing.",
	"back_on_board": "The client still wants it done. The quest is back on the board.",
	"failed": "The deadline has passed, so the client has given up on the guild.",
	"written_off": "You had already marked us dead, so this job was settled without us.",
}


## outcome: {"result": one of RESULT_LINES' keys, "payment": int, "guild_fee": int,
## "commission": int, "share": int, "injuries": [{"name", "condition"}], "deaths": [names]}.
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

	for injury: Dictionary in outcome["injuries"]:
		lines.append("%s is %s." % [injury["name"], str(injury["condition"]).to_lower()])
	var deaths: Array = outcome["deaths"]
	if not deaths.is_empty():
		lines.append("We lost %s." % _join_names(deaths))
	var share := int(outcome.get("share", 0))
	if share > 0:
		lines.append("That comes to %d copper each for us." % share)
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
		"share": share,
		"voices": voices.duplicate(true),
		"hazards_reported": hazards_reported,
	}


## "an F-rank job" but "a D-rank job": the letters F, E, A, and S start with a vowel sound.
static func _article(letter: String) -> String:
	return "an" if "FEAS".contains(letter) else "a"


static func _join_names(names: Array) -> String:
	if names.size() == 1:
		return str(names[0])
	var head := PackedStringArray(names.slice(0, names.size() - 1))
	return "%s and %s" % [", ".join(head), names[names.size() - 1]]
