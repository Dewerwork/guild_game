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


## The open file's hidden side: the bond, patience, where morale settles,
## their view of the clerk, how they feel about everyone else and what each
## pair is, every memory as it sits today, and why each recent line was chosen.
static func file_lines(adventurer: Dictionary, trace: Array, pairs: Dictionary = {}, names: Dictionary = {}) -> Array[String]:
	var out: Array[String] = []
	out.append("OPEN FILE: %s" % adventurer["name"])
	out.append("    trust %d, liking %d, loyalty %d, patience %d of %d, morale %d settling at %d" % [
		adventurer.get("trust", 0), adventurer.get("liking", 0), adventurer["loyalty"], adventurer.get("patience_left", 0),
		adventurer.get("patience_allowance", 0), adventurer["morale"], adventurer.get("resting_point", 0)])
	if adventurer.has("clerk_view"):
		out.append("    view of the clerk %d" % int(adventurer["clerk_view"]))
	if int(adventurer.get("grieving_days", 0)) > 0:
		out.append("GRIEVING: %d days left, for %s" % [int(adventurer["grieving_days"]),
			names.get(str(adventurer.get("grieving_for", "")), str(adventurer.get("grieving_for", "")))])
	if bool(adventurer.get("retired", false)):
		out.append("RETIRED from the roster")
	out.append("FEELINGS TOWARD OTHERS (liking, trust, respect, attraction; what the pair is)")
	var relations: Dictionary = adventurer.get("relations", {})
	var others := relations.keys()
	others.sort()
	if others.is_empty():
		out.append("    none yet")
	for other_id: Variant in others:
		var feelings: Dictionary = relations[other_id]
		var pair: Dictionary = pairs.get(Chemistry.pair_key(str(adventurer["id"]), str(other_id)), {})
		var what := str(pair.get("kind", "none"))
		if not str(pair.get("romance", "")).is_empty():
			what += ", " + str(pair["romance"])
			if not str(pair.get("mode", "")).is_empty():
				what += " (%s)" % pair["mode"]
		if not str(pair.get("who", "")).is_empty():
			what += " (%s)" % names.get(pair["who"], pair["who"])
		out.append("    %s: %+d, %d, %d, %d; %s, compatibility %d" % [names.get(other_id, other_id), feelings["liking"],
			feelings["trust"], feelings["respect"], feelings["attraction"], what, int(pair.get("compatibility", 0))])
	out.append("MEMORIES (newest first)")
	var memories: Array = adventurer.get("memories", [])
	if memories.is_empty():
		out.append("    none")
	for memory: Dictionary in memories:
		out.append("    day %d %s as %s: valence %+d, strength %d now %.1f, half-life %d, floor %d%s%s" % [
			memory["day"], memory["type"], memory["part"], memory["valence"], memory["strength"], memory["effective"],
			memory["half_life"], memory["floor"], ", faded" if memory["faded"] else "", ", told" if memory["told_clerk"] else ""])
	out.append("LINES CHOSEN (newest last)")
	if trace.is_empty():
		out.append("    none yet")
	for entry: Dictionary in trace:
		out.append("    " + trace_line(entry))
	return out


## Why one line was chosen: the query, each candidate's score (and which were
## dropped for being heard this week), the winner, and the values filled in.
static func trace_line(entry: Dictionary) -> String:
	var query: Dictionary = entry.get("query", {})
	var facts: Dictionary = query.get("facts", {})
	var shown := PackedStringArray()
	for key: String in ["event_type", "role", "valence", "strength", "feeling", "condition", "morale_band", "patience_band"]:
		if facts.has(key):
			var value: Variant = facts[key]
			shown.append("%s %s" % [key, ("%.0f" % float(value)) if value is float else str(value)])
	var candidates := PackedStringArray()
	for candidate: Dictionary in entry.get("candidates", []):
		candidates.append("%s %d%s" % [candidate["id"], candidate["score"], " (heard)" if candidate["dropped"] else ""])
	var values := PackedStringArray()
	for key: Variant in entry.get("values", {}):
		if not str(entry["values"][key]).is_empty():
			values.append("%s=%s" % [key, entry["values"][key]])
	return "%s/%s %s [%s] -> %s; candidates: %s%s%s" % [
		query.get("kind", ""), query.get("topic", ""), query.get("approach", ""), ", ".join(shown),
		entry.get("winner", "") if not str(entry.get("winner", "")).is_empty() else "nothing",
		", ".join(candidates) if not candidates.is_empty() else "none",
		"; " + str(entry["note"]) if not str(entry.get("note", "")).is_empty() else "",
		"; filled " + ", ".join(values) if not values.is_empty() else ""]


## A waiting client's hidden temper, purse and beliefs.
static func client_line(client: Dictionary) -> String:
	var rumour := str(client["rumour_tag"])
	return "patience %d of %d, will pay up to %d%% (offering %d%%), rumour %s, difficulty %s, party %d" % [
		client["patience"], client["patience_start"], client["ceiling_percent"], client["offer_percent"],
		rumour if not rumour.is_empty() else "none", client["difficulty"], client["party"]]


static func overlay_text(debug: Dictionary, focus_id: String = "") -> String:
	var names := {}
	var lines: Array[String] = []
	var plots := not (debug.get("plot", {}) as Dictionary).is_empty()
	lines.append("DEBUG%s   F3 %s   seed %d   %d draft lines" % [": today" if plots else "",
		"for the plot page" if plots else "to hide", debug["seed"], int(debug.get("draft_lines", 0))])
	lines.append("")
	var all_names := {}
	for adventurer: Dictionary in debug["adventurers"]:
		all_names[adventurer["id"]] = adventurer["name"]
	for adventurer: Dictionary in debug["adventurers"]:
		if adventurer["id"] == focus_id:
			lines.append_array(file_lines(adventurer, debug.get("talk_trace", {}).get("adventurer:" + focus_id, []),
				debug.get("pairs", {}), all_names))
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
			health += ", held in the Infirmary until day %d" % adventurer["clear_day"]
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
		for layer: Variant in party.get("layers", []):
			lines.append("    " + str(layer))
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
			# Their story (R8): beats so far, the scene waiting, counts, and anything off for some people.
			var fired: Array = member.get("fired_beats", [])
			var scene: Dictionary = member.get("scene", {})
			var for_some: Dictionary = member.get("bias_off_for", {})
			var counts: Dictionary = member.get("counts", {})
			lines.append("    story: %s%s%s%s%s" % [", ".join(PackedStringArray(fired)) if not fired.is_empty() else "nothing yet",
				"; waiting: " + str(scene.get("beat", "")) if not scene.is_empty() else "",
				"; counts " + ", ".join(PackedStringArray(counts.keys().map(func(key: Variant) -> String: return "%s %d" % [key, int(counts[key])])))
					if not counts.is_empty() else "",
				"; off for some: " + str(for_some) if not for_some.is_empty() else "",
				"; GONE" if bool(member.get("gone", false)) else ""])
		lines.append("Infirmary: beds %s; %d bed-nights, %d deaths in town, %d hidden at debrief; %d in the inquiry record" % [
			", ".join(PackedStringArray(debug.get("beds", []))) if not (debug.get("beds", []) as Array).is_empty() else "empty",
			debug.get("bed_nights", 0), debug.get("deaths_in_town", 0), debug.get("hidden_at_debrief", 0),
			(debug.get("inquiry_record", []) as Array).size()])

	var bargains: Array = debug.get("bargains", [])
	if not bargains.is_empty():
		lines.append("")
		lines.append("HAGGLES")
		for bargain: Dictionary in bargains:
			var wear: Array = bargain["wear"]
			lines.append("%s: %d%% of %d%% at most, temper %d/%d%s%s" % [bargain["label"], bargain["terms"], bargain["limit"],
				bargain["temper"], bargain["temper_start"],
				", last case " + str(bargain["strength"]) if not str(bargain["strength"]).is_empty() else "",
				", really " + ", ".join(PackedStringArray(wear)) if not wear.is_empty() else ""])

	lines.append_array(exam_lines(debug, names))

	var wards: Dictionary = debug.get("wards", {})
	if bool(wards.get("enabled", false)):
		lines.append("")
		lines.append("WARDS: %s, the Warden's purse %d, desk share %d, accidents %.1f%%" % [wards["state"],
			int(wards["warden_purse"]), int(wards["share"]), float(wards["accident_percent"])])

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


## Each exam: who sat it, where, who ran and signed it, every round's chance
## and roll (and harm roll), and the result's margins and reasons. Then each
## visit of the examiner: nominations with seniority, the other desks'
## nominees, the seats, and who waits.
## An attribute test's steps (R4): each threshold, the score the format
## saw and its noise, any harm roll against the risk, and the reading with
## its reasons and what it caught.
static func _test_lines(run: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var steps := PackedStringArray()
	for entry: Dictionary in run["log"]:
		if not entry.has("threshold"):
			continue
		var text := "%s %d%s: %d vs %d (noise %+d) %s" % [entry["format"], entry["round"], " held" if entry.get("hold", false) else "",
			int(entry["score"]), int(entry["threshold"]), int(entry["noise"]), "passed" if entry["won"] else "failed"]
		if entry.has("harm_roll"):
			text += " (harm %d/%d%s)" % [entry["harm_roll"], entry["risk"], ": " + str(entry["harm"]) if not str(entry["harm"]).is_empty() else ""]
		steps.append(text)
	if not steps.is_empty():
		lines.append("    " + ", ".join(steps))
	var result: Dictionary = run["result"]
	if not result.is_empty():
		var reasons: Array = result.get("reasons", [])
		var found: Array = (result.get("found", []) as Array).map(func(target: Dictionary) -> String: return str(target["words"]))
		lines.append("    %s: %s%s%s%s" % [str(run.get("attribute", "")).capitalize(), result["reading"],
			", stopped by %s" % run["called_by"] if not str(run["called_by"]).is_empty() else "",
			"; " + "; ".join(PackedStringArray(reasons)) if not reasons.is_empty() else "",
			"; caught " + ", ".join(PackedStringArray(found)) if not found.is_empty() else ""])
	return lines


static func exam_lines(debug: Dictionary, names: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var runs: Array = debug.get("runs", [])
	var visits: Dictionary = debug.get("visits", {})
	if runs.is_empty() and visits.is_empty():
		return lines
	lines.append("")
	lines.append("EXAMS AND TESTS")
	for run: Dictionary in runs:
		var who := str(names.get(str(run["candidates"][0]), run["candidates"][0])) if not (run["candidates"] as Array).is_empty() else "?"
		lines.append("#%d %s (%s): %s, %s, run by %s, signed by %s%s" % [run["id"], run["def_id"], run["venue"], who,
			run["state"], run["proctor"], run["signer"] if not str(run["signer"]).is_empty() else "nobody yet",
			", paid by %s" % run["paid_by"] if run["paid_by"] != "desk" else ""])
		if str(run.get("kind", "")) == "test":
			lines.append_array(_test_lines(run))
			continue
		if str(run.get("kind", "")) == "reading":
			# A reading (R7): what it showed, Mirabel's reasons, any accident.
			var read: Dictionary = run["result"]
			if not read.is_empty():
				var accident: Dictionary = read.get("accident", {})
				var reasons: Array = read.get("reasons", [])
				lines.append("    %s%s%s" % ["; ".join(PackedStringArray(read.get("shown", []))),
					"; " + "; ".join(PackedStringArray(reasons)) if not reasons.is_empty() else "",
					"" if accident.is_empty() else "; accident: %s" % ("died" if bool(accident.get("died", false)) else str(accident.get("condition", "")))])
			continue
		if str(run.get("kind", "")) in ["drill", "party_exam"]:
			var drill: Dictionary = run.get("drill", {})
			var seen := PackedStringArray((drill.get("incidents", []) as Array).map(func(incident: Dictionary) -> String:
				return "%s %s%s" % [incident["kind"], incident["a"], " " + str(incident["b"]) if not str(incident["b"]).is_empty() else ""]))
			lines.append("    twists %s; %s" % [", ".join(PackedStringArray(drill.get("twists", []))) if not (drill.get("twists", []) as Array).is_empty() else "none",
				", ".join(seen) if not seen.is_empty() else "nothing yet"])
			var drilled: Dictionary = run["result"]
			if drilled.has("marks"):
				lines.append("    marks %d, %s at %d" % [int(drilled["marks"]), "passed" if bool(drilled["passed"]) else "not passed", int(drilled["rank"])])
			continue
		var rounds := PackedStringArray()
		for entry: Dictionary in run["log"]:
			if not entry.has("won"):
				continue
			var part := str(entry["part"])
			var text := "%s %d%s %d/%d %s" % [part.get_slice(" ", part.get_slice_count(" ") - 1), entry["round"], "+" if entry.get("extra", false) else "", entry.get("roll", 0), entry.get("chance", 0),
				"won" if entry["won"] else "lost"]
			if entry.has("harm_roll"):
				text += " (harm %d%s)" % [entry["harm_roll"], ": " + str(entry["harm"]) if not str(entry["harm"]).is_empty() else ""]
			rounds.append(text)
		if not rounds.is_empty():
			lines.append("    " + ", ".join(rounds))
		var result: Dictionary = run["result"]
		if not result.is_empty():
			var reasons: Array = result.get("reasons", [])
			lines.append("    margin %+d (parts %s) %s%s%s" % [result["margin"], ", ".join(PackedStringArray(
				(result["part_margins"] as Array).map(func(m: Variant) -> String: return "%+d" % int(m)))),
				result["band"], ", called by %s" % run["called_by"] if not str(run["called_by"]).is_empty() else "",
				"; " + "; ".join(PackedStringArray(reasons)) if not reasons.is_empty() else ""])
	var seniority: Dictionary = debug.get("seniority", {})
	for start: Variant in visits:
		var visit: Dictionary = visits[start]
		lines.append("Visit days %d to %d%s:" % [visit["start_day"], visit["end_day"], ", over" if visit["over"] else ""])
		var mine := PackedStringArray()
		for entry: Dictionary in visit["nominations"]:
			mine.append("%s %s (seniority %d, by %s)" % [entry["name"], entry["rank"],
				int(seniority.get(str(entry["id"]), 0)), entry["by"]])
		lines.append("    yours: " + (", ".join(mine) if not mine.is_empty() else "none"))
		var theirs := PackedStringArray()
		for entry: Dictionary in visit["desk_nominees"]:
			theirs.append("%s %s (%d, %s)" % [entry["name"], entry["rank"], entry["seniority"], entry["desk"]])
		if not theirs.is_empty():
			lines.append("    other desks: " + ", ".join(theirs))
		var seats: Dictionary = visit["seats"]
		for day: Variant in seats:
			lines.append("    day %d: %s" % [int(day), ", ".join(PackedStringArray((seats[day] as Array).map(
				func(row: Dictionary) -> String: return "%s %s" % [row["name"], row["rank"]])))])
		var waiting: Array = visit["waiting"]
		if not waiting.is_empty():
			lines.append("    waiting: " + ", ".join(PackedStringArray(waiting.map(
				func(row: Dictionary) -> String: return "%s %s" % [row["name"], row["rank"]]))))
	var petitions: Array = debug.get("petitions", [])
	if not petitions.is_empty():
		lines.append("Petitions for S: " + ", ".join(PackedStringArray(petitions.map(
			func(id: Variant) -> String: return str(names.get(str(id), id))))))
	return lines


## The plot page (plot build brief, 13.4): the villain's plot as it runs,
## unseen, from DebugView's "plot".
static func plot_text(debug: Dictionary) -> String:
	var page: Dictionary = debug.get("plot", {})
	var lines: Array[String] = ["DEBUG: the plot page   F3 to hide   day %d" % int(page.get("day", 0)), ""]
	if page.is_empty():
		lines.append("No plots in the data.")
		return "\n".join(lines)
	lines.append("PLOTS %s" % ("on" if page["enabled"] else "off (plots.enabled): nothing moves"))
	var plot: Dictionary = page["plot"]
	if plot.is_empty():
		lines.append("No plot running.")
	else:
		lines.append_array(_running_plot_lines(plot))
	lines.append("")
	var flags: Array[String] = []
	for flag: String in page["flags"]:
		flags.append("%s (day %d)" % [flag, page["flags"][flag]])
	lines.append("FLAGS %s" % (", ".join(flags) if not flags.is_empty() else "none"))
	var reactions: Array[String] = []
	for reaction: Dictionary in page["reactions"]:
		reactions.append("%d%% %s: %s" % [reaction["level"], "fired" if reaction["fired"] else "not yet", reaction["text"]])
	lines.append("VILLAIN %s: awareness %d%%, hunt %s" % [page["villain"], page["awareness"], page["hunt"]])
	for line: String in reactions:
		lines.append("  " + line)
	var agents: Array[String] = []
	for agent: String in page["agents"]:
		agents.append("%s %s" % [agent, page["agents"][agent]])
	lines.append("AGENTS %s" % (", ".join(agents) if not agents.is_empty() else "none"))
	var next: Dictionary = page["next"]
	lines.append("NEXT %s" % ("%s on day %d, %d%% worse" % [next["plot"], next["day"], next["worse_percent"]]
		if not next.is_empty() else "none"))
	if not (page["history"] as Array).is_empty():
		lines.append("HISTORY")
		for ended: Dictionary in page["history"]:
			lines.append("  %s: days %d to %d, %s; lost %s; flags %s; lessons %s" % [ended["plot"], ended["start_day"],
				ended["end_day"], ended["result"], _list(ended["places_lost"]), _list(ended["flags"]), _list(ended.get("lessons", []))])
	var fallen: Array[String] = []
	for place: String in page["fallen_places"]:
		fallen.append("%s (%s, day %d)" % [place, page["fallen_places"][place]["plot"], page["fallen_places"][place]["day"]])
	lines.append("FALLEN PLACES %s" % (", ".join(fallen) if not fallen.is_empty() else "none"))
	var effects: Array = page.get("effects", [])
	lines.append("WORLD EFFECTS none" if effects.is_empty() else "WORLD EFFECTS")
	for line: Variant in effects:
		lines.append("  " + str(line))
	lines.append("Facts the clerk knows: none until P3.")
	return "\n".join(lines)


static func _running_plot_lines(plot: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var deadline := int(plot["deadline_day"])
	lines.append("%s \"%s\": plot day %d (began day %d, %d%% worse), %s" % [plot["id"], plot["name"], plot["plot_day"],
		plot["start_day"], plot["worse_percent"], "deadline plot day %d" % deadline if deadline > 0 else "no deadline"])
	lines.append("Progress %d%% (best %d%%), stage %s \"%s\" since day %d" % [plot["progress"], plot["best_progress"],
		plot["stage"], plot["stage_name"], plot["stage_day"]])
	if not str(plot["stage_world"]).is_empty():
		lines.append("  The world: %s" % plot["stage_world"])
	lines.append("Tells: %s" % _list(plot["tells"]))
	var finale: Dictionary = plot["finale"]
	if not finale.is_empty():
		lines.append("FINALE set on day %d for the night of day %d" % [finale["set_day"], finale["night"]])
	lines.append("TRACKS")
	for track: Dictionary in plot["tracks"]:
		var amounts: Array[String] = []
		for pair: Array in track["by_route"]:
			amounts.append("%s %d" % [pair[0], pair[1]])
		lines.append("  %s: %d of %d, on %s since day %d; by route %s" % [track["id"], track["value"], track["threshold"],
			track["route"], track["route_day"], ", ".join(amounts)])
	lines.append("BEATS")
	for beat: Dictionary in plot["beats"]:
		lines.append("  " + _beat_line(beat))
		for slip: Dictionary in beat["slips"]:
			var said := "%s: %s" % [slip["id"], "%s on day %d" % [slip["band"], slip["day"]]
				if not str(slip["band"]).is_empty() else "open"]
			for key: String in ["aftermath", "world"]:
				if not str(slip[key]).is_empty():
					said += "; %s: %s" % [key, slip[key]]
			lines.append("    " + said)
	var groups: Array[String] = []
	for group: String in plot["groups"]:
		groups.append("%s to %s" % [group, plot["groups"][group]])
	lines.append("GROUPS %s" % (", ".join(groups) if not groups.is_empty() else "none used"))
	var ripples: Dictionary = plot.get("ripples", {})
	if not (ripples.get("ripples", []) as Array).is_empty():
		lines.append("RIPPLES (cap %d this stage)" % int(ripples["cap"]))
		for ripple: Dictionary in ripples["ripples"]:
			lines.append("  %s (%s): %s, surfaced %d time%s%s" % [ripple["id"], ripple["attach"],
				"active" if bool(ripple["active"]) else "not active", int(ripple["times"]),
				"" if int(ripple["times"]) == 1 else "s",
				", last on day %d" % int(ripple["last_day"]) if int(ripple["last_day"]) >= 0 else ""])
		for waiting: Dictionary in ripples["waiting"]:
			lines.append("  waiting: %s, %s, placed day %d for %s" % [waiting["ripple"], waiting["clarity"],
				int(waiting["day"]), waiting["attach"]])
		for quest_id: String in ripples["on"]:
			var on: Dictionary = ripples["on"][quest_id]
			lines.append("  on %s: %s, %s%s" % [quest_id, on["ripple"], on["clarity"],
				", told at the debrief" if bool(on["settled"]) else ""])
	var visits: Dictionary = plot.get("visits", {})
	if not (visits.get("at_desk", {}) as Dictionary).is_empty() or not (visits.get("held", {}) as Dictionary).is_empty():
		lines.append("VISITS")
		for id: String in visits["at_desk"]:
			var visit: Dictionary = visits["at_desk"][id]
			lines.append("  at the desk: %s (%s), since day %d" % [visit["visitor"], id, int(visit["day"])])
		for agent: String in visits["held"]:
			var held: Dictionary = visits["held"][agent]
			lines.append("  held: %s, caught day %d%s" % [agent, int(held["day"]),
				", questioned" if bool(held["questioned"]) else ""])
	return lines


static func _beat_line(beat: Dictionary) -> String:
	var kind := str(beat["kind"]) + (", " + str(beat["entry"]) if not str(beat["entry"]).is_empty() else "")
	var line := "%s (%s): " % [beat["id"], kind]
	if int(beat["day"]) >= 0:
		line += "day %d (from %d to %d)" % [beat["day"], beat["range"][0], beat["range"][1]]
	else:
		line += "no day yet"
	if int(beat["appeared"]) >= 0:
		line += ", out since day %d" % beat["appeared"]
		if int(beat["window_closes"]) >= 0:
			line += ", window closes day %d" % beat["window_closes"]
	elif not str(beat["waiting"]).is_empty():
		line += ", waiting: %s" % beat["waiting"]
	return line


static func _list(values: Variant) -> String:
	var words: Array[String] = []
	for value: Variant in values:
		words.append(str(value))
	return ", ".join(words) if not words.is_empty() else "none"
