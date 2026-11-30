extends RefCounted
## Turns the simulation's hidden values into text for the F3 overlay.


static func fit_line(fit: Dictionary) -> String:
	if fit.is_empty():
		return ""
	# Adding 0.0 turns -0.0 (from 0 times a negative adjustment) into a plain 0.
	return "fit %d  (raw %.1f: rank gap %+.1f, tags %+.0f, size %+.0f, conditions %+.0f, hazards %+.0f, misfiled %+.0f, morale %+.0f, cohesion %+.1f, talents %+.0f, discipline %+.0f, attributes %+.0f, kit %+.0f, armoury %+.0f, other %+.0f)" % [
		fit["fit"], float(fit["raw"]) + 0.0, float(fit["rank_gap"]) + 0.0, float(fit["coverage"]) + 0.0,
		float(fit["size"]) + 0.0, float(fit["condition"]) + 0.0, float(fit["surprise"]) + 0.0,
		float(fit.get("misfiled", 0.0)) + 0.0, float(fit.get("morale", 0.0)) + 0.0, float(fit.get("cohesion", 0.0)) + 0.0,
		float(fit.get("talents", 0.0)) + 0.0, float(fit.get("discipline", 0.0)) + 0.0,
		float(fit.get("attributes", 0.0)) + 0.0, float(fit.get("kit", 0.0)) + 0.0,
		float(fit.get("armoury", 0.0)) + 0.0, float(fit.get("bonus", 0.0)) + 0.0]


## A waiting client's hidden temper, purse and beliefs.
static func client_line(client: Dictionary) -> String:
	var rumour := str(client["rumour_tag"])
	return "patience %d of %d, will pay up to %d%% (offering %d%%), rumour %s, difficulty %s, party %d" % [
		client["patience"], client["patience_start"], client["ceiling_percent"], client["offer_percent"],
		rumour if not rumour.is_empty() else "none", client["difficulty"], client["party"]]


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
		elif not adventurer["on_roster"] and state != "applying" and state != "left":
			state += ", off the roster"
		if int(adventurer["patience"]) >= 0:
			state += ", patience %d" % adventurer["patience"]
		var condition := str(adventurer["condition"])
		if int(adventurer["heal_days_left"]) > 0:
			condition += " (%d to heal)" % adventurer["heal_days_left"]
		if not str(adventurer.get("departed", "")).is_empty():
			state += ", %s" % adventurer["departed"]
		lines.append("%s: true %s, claims %s, %s, %s" % [
			adventurer["name"], adventurer["true_rank"], adventurer["claimed_rank"], condition, state])
		var skill_words := PackedStringArray()
		for tag: String in adventurer["skills"]:
			skill_words.append("%s %d" % [tag, adventurer["skills"][tag]])
		var spirits := "    best %s%s, loyalty %d, morale %d, earned %d, idle %d days, skills: %s" % [
			adventurer["class_best"], " (filed %s)" % adventurer["class"] if adventurer["class"] != adventurer["class_best"] else "",
			adventurer["loyalty"], adventurer["morale"], adventurer["earned"], adventurer.get("idle_days", 0), ", ".join(skill_words)]
		for fund: String in adventurer["funds"]:
			spirits += ", %s %d" % [fund, adventurer["funds"][fund]]
		spirits += ", xp %d (potential %s)" % [adventurer["xp"], adventurer["potential"]]
		if int(adventurer["kit_fit"]) != 0:
			spirits += ", kit %+d" % adventurer["kit_fit"]
		lines.append(spirits)
		var health := "    fatigue %d, coin %d" % [adventurer.get("fatigue", 0), adventurer.get("coin", 0)]
		if adventurer.get("in_bed", false):
			health += ", in bed"
		if adventurer.get("held", false):
			health += ", held by Thole until day %d" % adventurer["clear_day"]
		if adventurer.get("signed_fit", false):
			health += ", signed fit by you"
		for cond: Dictionary in adventurer.get("conditions", []):
			var flags := PackedStringArray()
			flags.append("known" if cond["known"] else ("hidden" if cond["hidden"] else ("unfelt" if not cond["aware"] else "unadmitted")))
			if not (cond["treated"] as Array).is_empty():
				flags.append("treated: " + ", ".join(PackedStringArray(cond["treated"])))
			health += "; %s (%s) sev %d, %s, %s" % [cond["name"], cond["place"], cond["severity"],
				"for good" if int(cond["heal_left"]) < 0 else "%d to heal" % cond["heal_left"], " ".join(flags)]
		lines.append(health)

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
		var kind := str(party.get("kind", "quest"))
		var label := "\"%s\"" % party["quest_title"]
		if kind != "quest":
			label = "%s after \"%s\"" % [kind, party["quest_title"]]
		lines.append("%s: %s" % [label, fit_line(party["fit"])])
		var kit: Array = party.get("kit", [])
		if not kit.is_empty():
			lines.append("    kit: " + ", ".join(PackedStringArray(kit)))
		var finding: Dictionary = party.get("finding", {})
		if not finding.is_empty():
			lines.append("    finds: %s, rescue %s" % [finding.get("seen", "?"),
				str(finding.get("rescue", "")) if not str(finding.get("rescue", "")).is_empty() else "none"])
		lines.append("    roll %d, margin %+d: %s, %s%s" % [
			party["roll"], party["margin"], party["tier"], when, ", marked dead" if party["marked_dead"] else ""])
		var fates: Array[String] = []
		for member_id: Variant in party["fates"]:
			fates.append("%s %s" % [names.get(member_id, member_id), str(party["fates"][member_id]).replace("_", " ")])
		lines.append("    " + ", ".join(PackedStringArray(fates)))

	var traders: Array = debug.get("traders", [])
	if not traders.is_empty():
		lines.append("")
		lines.append("TRADERS")
		for trader: Dictionary in traders:
			lines.append("%s: standing %d%s" % [trader["name"], trader["standing"], ", at the desk" if trader["visiting"] else ""])

	var staff: Array = debug.get("staff", [])
	if not staff.is_empty():
		lines.append("")
		lines.append("STAFF")
		for member: Dictionary in staff:
			var off: Array = member.get("bias_off", [])
			lines.append("%s: loyalty %d, morale %d, trust %d, liking %d%s" % [member["name"], member["loyalty"],
				member["morale"], member["trust"], member["liking"],
				", bias off: " + ", ".join(PackedStringArray(off)) if not off.is_empty() else ""])
		lines.append("Infirmary: beds %s; %d bed-nights, %d deaths in town, %d hidden at debrief; %d in the inquiry record" % [
			", ".join(PackedStringArray(debug.get("beds", []))) if not (debug.get("beds", []) as Array).is_empty() else "empty",
			debug.get("bed_nights", 0), debug.get("deaths_in_town", 0), debug.get("hidden_at_debrief", 0),
			(debug.get("inquiry_record", []) as Array).size()])

	lines.append("")
	lines.append("DESK AND BOARD")
	if (debug["quests"] as Array).is_empty():
		lines.append("empty")
	for quest: Dictionary in debug["quests"]:
		var hazards: Array = quest["hidden_hazards"]
		lines.append("%s\"%s\": true %s, claims %s, needs %d%s" % [
			"(desk) " if quest["in_tray"] else "",
			quest["title"], quest["true_rank"], quest["claimed_rank"], quest["party_size"],
			", hazard " + ", ".join(PackedStringArray(hazards)) if not hazards.is_empty() else ""])
		if quest["in_tray"]:
			lines.append("    " + client_line(quest["client"]))
	return "\n".join(PackedStringArray(lines))
