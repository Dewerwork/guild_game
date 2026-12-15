extends SceneTree
## The relation report (stage 2 of the conversation system): plays random
## campaigns and reports what the relationships did. Run from the project
## folder:
##   godot --headless -s tools/relation_report.gd --path . -- --first=21 --seeds=40 --months=3
## --months overrides the campaign's length from tuning.json. It prints, over all the campaigns: parties sent with their average fit and
## cohesion; refusals by reason; departures by reason; deaths and completed
## quests; what every pair came to be (kinds and romances at the end, and how
## many of each formed along the way); weddings, break-ups and jealousy;
## grief; promises made, kept and broken; farewells and how many stayed;
## exchanges the clerk listened in on; patching up tried and worked. The same
## seeds always print the same report. Compare with the numbers in the pull
## request: fit and departures before stage 2 are the measure.

const RandomPlayer := preload("res://tools/random_player.gd")


## A simulation that counts what the dispatch form saw.
class Counting extends Simulation:
	var refusals := {}
	var fit_sum := 0.0
	var cohesion_sum := 0.0
	var parties_sent := 0
	var warned := 0

	func _init(game_data: GameData, new_seed: int) -> void:
		super(game_data, new_seed)

	func dispatch(quest_id: String, member_ids: Array, kit_uids: Array = []) -> Dictionary:
		if not promise_warnings(quest_id, member_ids).is_empty():
			warned += 1
		var out := super(quest_id, member_ids, kit_uids)
		if out.has("refused_by"):
			var cause := str(out.get("reason", "other"))
			refusals[cause] = int(refusals.get(cause, 0)) + 1
		elif out.get("ok", false):
			var party := find_party(int(out["party_id"]))
			fit_sum += float(party.fit.get("fit", 0.0))
			cohesion_sum += float(party.fit.get("cohesion", 0.0))
			parties_sent += 1
		return out


func _init() -> void:
	var seeds := 40
	var first := 21
	var months := -1
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			seeds = int(arg.trim_prefix("--seeds="))
		elif arg.begins_with("--first="):
			first = int(arg.trim_prefix("--first="))
		elif arg.begins_with("--months="):
			months = int(arg.trim_prefix("--months="))
	var data := GameData.load_default()
	if months > 0:
		data.tuning = data.tuning.with_overrides({"calendar.months_in_campaign": months})
	var totals := {"parties": 0, "fit": 0.0, "cohesion": 0.0, "deaths": 0, "completed": 0, "people": 0, "morale": 0.0,
		"warned": 0}
	var refusals := {}
	var departures := {}
	var kinds_at_end := {}
	var kinds_formed := {}
	var romances_at_end := {}
	var events := {}
	var modes := {}
	var grieved := 0
	var overheard := 0
	var mediations := {"tried": 0, "worked": 0}
	var farewells := {"visits": 0, "stayed": 0}
	var promises := {"made": 0, "kept": 0, "broken": 0}
	var promise_kinds := {}
	for s: int in range(first, first + seeds):
		var sim := Counting.new(data, s)
		RandomPlayer.new(s).play_campaign(sim)
		for notice: Dictionary in sim.notices:
			if notice["type"] == "departure":
				departures[notice["reason"]] = int(departures.get(notice["reason"], 0)) + 1
		for key: String in sim.refusals:
			refusals[key] = int(refusals.get(key, 0)) + int(sim.refusals[key])
		totals["fit"] += sim.fit_sum
		totals["cohesion"] += sim.cohesion_sum
		totals["parties"] += sim.parties_sent
		totals["warned"] += sim.warned
		for week: WeekStats in sim.weeks:
			totals["deaths"] += week.deaths
			totals["completed"] += week.completed
		for adventurer: Adventurer in sim.adventurers:
			if adventurer.on_roster and adventurer.alive:
				totals["people"] += 1
				totals["morale"] += adventurer.morale
			if adventurer.grieving_until > 0:
				grieved += 1
		for key: Variant in sim.relations.pairs:
			var pair: Dictionary = sim.relations.pairs[key]
			var kind := str(pair["kind"])
			kinds_at_end[kind] = int(kinds_at_end.get(kind, 0)) + 1
			var romance := str(pair.get("romance", ""))
			if not romance.is_empty():
				romances_at_end[romance] = int(romances_at_end.get(romance, 0)) + 1
		for event: Dictionary in sim.events.events:
			var type := str(event["type"])
			var facts: Dictionary = event["facts"]
			match type:
				"relation_changed":
					var to := str(facts.get("to", ""))
					kinds_formed[to] = int(kinds_formed.get(to, 0)) + 1
				"courting", "became_couple", "married", "broke_up", "jealous", "retired":
					events[type] = int(events.get(type, 0)) + 1
					if type == "married":
						modes[str(facts.get("mode", ""))] = int(modes.get(str(facts.get("mode", "")), 0)) + 1
				"mediated":
					mediations["tried"] += 1
					if bool(facts.get("worked", false)):
						mediations["worked"] += 1
				"farewell":
					farewells["visits"] += 1
					if bool(facts.get("stayed", false)):
						farewells["stayed"] += 1
				"promise_made", "promise_kept", "promise_broken":
					promises[type.trim_prefix("promise_")] += 1
					if type == "promise_made":
						promise_kinds[str(facts.get("kind", ""))] = int(promise_kinds.get(str(facts.get("kind", "")), 0)) + 1
		overheard += sim.overheard.size()
	var parties := maxf(1.0, float(totals["parties"]))
	print("Relation report: seeds %d to %d, %d campaigns of %d months" % [first, first + seeds - 1, seeds,
		data.tuning.get_int("calendar.months_in_campaign")])
	print("Parties sent %d: average fit %.2f, average cohesion %.3f; the form warned of a promise %d times" % [
		totals["parties"], float(totals["fit"]) / parties, float(totals["cohesion"]) / parties, totals["warned"]])
	print("Refusals by reason: %s" % _sorted(refusals))
	print("Departures by reason: %s" % _sorted(departures))
	print("Deaths %d, completed %d, end-of-campaign average morale %.1f over %d people still on the rosters" % [
		totals["deaths"], totals["completed"], float(totals["morale"]) / maxf(1.0, float(totals["people"])), totals["people"]])
	print("Pairs at the end, by kind: %s" % _sorted(kinds_at_end))
	print("Kinds formed along the way (relation_changed, by what they became): %s" % _sorted(kinds_formed))
	print("Romance: %s; at the end %s; marriage modes %s" % [_sorted(events), _sorted(romances_at_end), _sorted(modes)])
	print("Grieved at some point: %d people. Exchanges listened in on: %d. Patching up tried %d, worked %d." % [
		grieved, overheard, mediations["tried"], mediations["worked"]])
	print("Promises made %d (%s), kept %d, broken %d. Farewell visits %d, stayed %d." % [
		promises["made"], _sorted(promise_kinds), promises["kept"], promises["broken"], farewells["visits"], farewells["stayed"]])
	quit(0)


static func _sorted(counts: Dictionary) -> String:
	var keys := counts.keys()
	keys.sort()
	var parts := PackedStringArray()
	for key: Variant in keys:
		parts.append("%s %d" % [key, counts[key]])
	return ", ".join(parts) if not parts.is_empty() else "none"
