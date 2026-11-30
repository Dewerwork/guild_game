extends RefCounted
## Turns the simulation's hidden values into text for the F3 overlay.


static func fit_line(fit: Dictionary) -> String:
	if fit.is_empty():
		return ""
	# Adding 0.0 turns -0.0 (from 0 times a negative adjustment) into a plain 0.
	return "fit %d  (raw %.1f: rank gap %+.1f, tags %+.0f, size %+.0f, hurt %+.0f, hazards %+.0f)" % [
		fit["fit"], float(fit["raw"]) + 0.0, float(fit["rank_gap"]) + 0.0, float(fit["coverage"]) + 0.0,
		float(fit["size"]) + 0.0, float(fit["condition"]) + 0.0, float(fit["surprise"]) + 0.0]


static func overlay_text(debug: Dictionary) -> String:
	var names := {}
	var lines: Array[String] = []
	lines.append("DEBUG   F3 to hide   seed %d" % debug["seed"])
	lines.append("")
	lines.append("ADVENTURERS")
	for adventurer: Dictionary in debug["adventurers"]:
		names[adventurer["id"]] = adventurer["name"]
		var state := str(adventurer["place"])
		if not adventurer["alive"]:
			state = "dead"
		elif not adventurer["on_roster"]:
			state += ", off the roster"
		var condition := str(adventurer["condition"])
		if int(adventurer["heal_days_left"]) > 0:
			condition += " (%d to heal)" % adventurer["heal_days_left"]
		lines.append("%s: true %s, claims %s, %s, %s" % [
			adventurer["name"], adventurer["true_rank"], adventurer["claimed_rank"], condition, state])

	lines.append("")
	lines.append("PARTIES")
	if (debug["parties"] as Array).is_empty():
		lines.append("none out")
	for party: Dictionary in debug["parties"]:
		var when := "never returns"
		if party["returns"]:
			when = "back day %d (expected %d)" % [party["return_day"], party["expected_return_day"]]
		if party["waiting_debrief"]:
			when = "waiting for debrief"
		lines.append("\"%s\": %s" % [party["quest_title"], fit_line(party["fit"])])
		lines.append("    roll %d, margin %+d: %s, %s%s" % [
			party["roll"], party["margin"], party["tier"], when, ", marked dead" if party["marked_dead"] else ""])
		var fates: Array[String] = []
		for member_id: Variant in party["fates"]:
			fates.append("%s %s" % [names.get(member_id, member_id), str(party["fates"][member_id]).replace("_", " ")])
		lines.append("    " + ", ".join(PackedStringArray(fates)))

	lines.append("")
	lines.append("TRAY AND BOARD")
	if (debug["quests"] as Array).is_empty():
		lines.append("empty")
	for quest: Dictionary in debug["quests"]:
		var hazards: Array = quest["hidden_hazards"]
		lines.append("%s\"%s\": true %s, claims %s%s" % [
			"(tray) " if quest["in_tray"] else "",
			quest["title"], quest["true_rank"], quest["claimed_rank"],
			", hazard " + ", ".join(PackedStringArray(hazards)) if not hazards.is_empty() else ""])
	return "\n".join(PackedStringArray(lines))
