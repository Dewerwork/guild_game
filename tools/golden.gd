extends RefCounted
## The golden master's campaigns: whole campaigns played by the random player
## with every feature switched on, and what is recorded of how each ended.
## tools/record_golden.gd writes the fixtures from these, and the golden tests
## check the game still plays them out exactly the same. Both read this file,
## so they can never disagree on the settings.
##
## Two things are recorded for each campaign:
## - digests: a SHA-256 of each part of the final snapshot. A failure names the
##   parts of the game that ended differently. They depend on how the snapshot
##   is laid out, so restructuring the simulation's storage changes them.
## - trace: replaying the campaign's action log, a SHA-256 for each day of every
##   action's result and of the view at the day's end. It depends only on what
##   the game does and shows, so it survives restructuring, and a failure names
##   the first day that went differently.
##
## The everyday campaigns (FIXTURE) last two months on today's content. The
## campaign at scale (SCALE_FIXTURE) is the first two months of a year in the
## world of about 100 people (tools/scale_world.gd). It is slower, and its
## test lives in tests_slow/, outside the everyday suite.
##
## Both use the tests' fixed tuning (tests/fixtures/tuning_brief.json), so a
## change to the balance in data/tuning.json does not touch them. A change to
## the content (the cast, quests, staff and the like) or to the random player
## does, and then the fixtures are recorded again.

const H := preload("res://tests/helpers.gd")
const RandomPlayer := preload("res://tools/random_player.gd")
const ScaleWorld := preload("res://tools/scale_world.gd")

const FIXTURE := "res://tests/fixtures/golden_campaigns.json"
const SCALE_FIXTURE := "res://tests/fixtures/golden_at_scale.json"

## Every feature on, over enough of a campaign for each room to be used.
const SETTINGS := {
	"tests.enabled": true,
	"training.enabled": true,
	"drills.enabled": true,
	"magic.enabled": true,
	"living.enabled": true,
	"gossip.enabled": true,
	"honesty.enabled": true,
	# The tests' tuning has everyone honest; at the game's own mark, some of
	# the cast lie (Honesty).
	"temperament.honest_at": 50,
	"career.enabled": true,
	"clients.enabled": true,
	"town.downtime": true,
	"town.gossip": true,
	"gossip.staff": true,
	"advice.enabled": true,
	"town.kin_visits": true,
	"repute.enabled": true,
	"town.week_end_talk_percent": 0,
	"gossip.small_news.juice_below": 4,
	"reputation.heard_by_closeness": true,
	# Quests resolve in three layers, and a roll of 100 drops a tier (quest
	# resolution Q2); field skills and attributes are pooled (Q3); hidden
	# hazards can be seen coming, and parties push on or turn back (Q4);
	# something can follow a party home (Q5); parties treat their own, and
	# healing items are lent (Q6); misfiling costs growth, not fit (Q8).
	"resolution.layers": true,
	"roll.max_drops_tier": true,
	"resolution.pooling": true,
	"resolution.hazards": true,
	"resolution.return": true,
	"resolution.medicine": true,
	"resolution.misfiled": true,
	# Each party meets its slip's lines, tag by tag, with no fit and no roll
	# (dispatch puzzle K1); the Q2 to Q5 rules above are off under it.
	"resolution.puzzle": true,
	# Items grant and improve skills on the slip's lines, and may carry a
	# curse (dispatch puzzle K2).
	"items.enchant": true,
	# The day is three segments and only a dispatch spends one (dispatch
	# puzzle K7).
	"calendar.segments": true,
	"calendar.slots_per_day": 3,
	# The debrief tells the trip a beat for each line, and the guild card
	# proves the skills it showed (dispatch puzzle K4).
	"debrief.beats": true,
	# A found piece comes home unread, and is read under the glass at the
	# desk with reagents (dispatch puzzle K3).
	"items.reading": true,
	# Materials in the stores are worked at the alchemy bench into stocks,
	# and the stocks into reagents (dispatch puzzle K10).
	"items.alchemy": true,
	# Clients give facts; the creature's lines come from the bestiary, blank,
	# for the clerk to write (dispatch puzzle K5).
	"interview.facts": true,
	# The stones read attributes onto the file, and the bout, trials and the
	# guild card prove skills (dispatch puzzle K6).
	"sheet.knowledge": true,
	# A new copy of the two books prints each entry by its rarity, and the
	# clerk learns the rest (dispatch puzzle K5a).
	"books.learning": true,
	"sheet.field_min": -3,
	# The rooms run themselves: the infirmary sees to the hurt on file, the
	# temple at the counter halves the days, and training a skill is one
	# choice (dispatch puzzle K8).
	"rooms.automatic": true,
	# Quests are placed on the region map and their distances come from it
	# (regional map M1); routes are planned at dispatch, and a party may take
	# its own (M2).
	"region.enabled": true,
	"route.enabled": true,
	# Trips are walked cell by cell, and a party can lose its way (M3); the
	# clerk's map fills in from the trips debriefed (M4); parties notice what
	# is near the road (M7); the jobs' causes are seeded on the true map (M8).
	"nav.enabled": true,
	"map.enabled": true,
	"notice.enabled": true,
	"seed.enabled": true,
	"mission.enabled": true,
	# Gossip in the hall is half-heard; a question gets the one answer it
	# asked for; an aside only when something about them has changed; a
	# memory is hazy only when it is long past (dialog D1).
	"dialog.fragments": true,
	"dialog.one_answer": true,
	"dialog.asides_on_change": true,
	"dialog.hazy_rule": true,
	# Someone brings the clerk one thing a day, and a memory they open with
	# is answered (dialog D2).
	"dialog.one_thing": true,
	# The question sheet is leads, follow-ups and the index (dialog D3).
	"dialog.leads": true,
	"dialog.follow_ups": true,
	# News of others is on their mind, said as a plain fact and how they
	# take it, or tied to an earlier job (dialog D4).
	"dialog.stances": true,
	"dialog.links": true,
	# People misremember what they were at, by temperament (MEM-7).
	"memory.misremember": true,
	# Their own lines are spent for a long gap, and what has nothing new
	# drops off the sheet; the hall is glimpsed, and a pair's own scene gets
	# first call (dialog D5).
	"dialog.long_gaps": true,
	"dialog.glimpses": true,
	# The cast change for good when their turning points come (dialog D6).
	"dialog.turns": true,
	# People ask the clerk things, and some answers come back (dialog D7).
	"dialog.questions": true,
	# The generated people answer in their voice types (dialog D8).
	"dialog.voiced_answers": true,
	"calendar.months_in_campaign": 2,
}

## The everyday campaigns, as {"sim_seed", "player_seed"}.
const CAMPAIGNS: Array[Dictionary] = [
	{"sim_seed": 1234, "player_seed": 99},
	{"sim_seed": 7, "player_seed": 3},
	{"sim_seed": 2026, "player_seed": 1},
]

## The campaign at scale: a year of twelve months with about 100 people,
## played to SCALE_DAYS. Until 15 December 2026 the whole year was played
## (README, "The slow test"). Its calendar stays a year's, as the length of
## a campaign changes how its days play.
const SCALE_CAMPAIGNS: Array[Dictionary] = [
	{"sim_seed": 1234, "player_seed": 99, "scale": true},
]
const SCALE_DAYS := 56

## The kinds of run every recording must include somewhere.
const RUN_KINDS: Array[String] = ["exam", "test", "drill", "party_exam", "reading"]


static func data() -> GameData:
	return H.content_data(SETTINGS)


## The data a campaign is played on: today's content, or the world at scale.
static func data_for(campaign: Dictionary) -> GameData:
	return ScaleWorld.data(SETTINGS) if bool(campaign.get("scale", false)) else data()


## The settings a fixture records, so a change to them is noticed.
static func settings_for(scale: bool) -> Dictionary:
	if not scale:
		return SETTINGS
	var all := SETTINGS.duplicate()
	all["calendar.months_in_campaign"] = ScaleWorld.MONTHS
	all["days_played"] = SCALE_DAYS
	all["career.warnings_to_dismiss"] = ScaleWorld.WARNINGS_TO_DISMISS
	all["people"] = ScaleWorld.PEOPLE
	return all


## The settings the save fixtures (tests/fixtures/save_v1.save to
## save_v14.save) were written with: these, before gossip, honesty, the
## career, the clients, downtime, the town's talk, advice, the family at
## the desk, the town's regard, quests in layers, pooling, hidden hazards,
## trouble on the way home, medicine and the kit and misfiled growth, and
## the region map, the eight stages of the dialog rework and
## misremembering, and the dispatch puzzle, and with the examiner's visit, her seniority weights and
## the clerk's rent and food as they were before 3 December. They are real
## saves from older versions, so they cannot be written again.
static func old_save_settings() -> Dictionary:
	var settings := SETTINGS.duplicate()
	settings["gossip.enabled"] = false
	settings.erase("honesty.enabled")
	settings.erase("temperament.honest_at")
	settings.erase("career.enabled")
	settings.erase("clients.enabled")
	settings.erase("town.downtime")
	settings.erase("town.gossip")
	settings.erase("gossip.staff")
	settings.erase("advice.enabled")
	settings.erase("town.kin_visits")
	settings.erase("repute.enabled")
	settings.erase("resolution.layers")
	settings.erase("roll.max_drops_tier")
	settings.erase("resolution.pooling")
	settings.erase("resolution.hazards")
	settings.erase("resolution.return")
	settings.erase("resolution.medicine")
	settings.erase("resolution.misfiled")
	settings.erase("sheet.field_min")
	settings.erase("region.enabled")
	settings.erase("route.enabled")
	settings.erase("nav.enabled")
	settings.erase("map.enabled")
	settings.erase("notice.enabled")
	settings.erase("seed.enabled")
	settings.erase("mission.enabled")
	settings.erase("dialog.fragments")
	settings.erase("dialog.one_answer")
	settings.erase("dialog.asides_on_change")
	settings.erase("dialog.hazy_rule")
	settings.erase("dialog.one_thing")
	settings.erase("dialog.leads")
	settings.erase("dialog.follow_ups")
	settings.erase("dialog.stances")
	settings.erase("dialog.links")
	settings.erase("memory.misremember")
	settings.erase("dialog.long_gaps")
	settings.erase("dialog.glimpses")
	settings.erase("dialog.turns")
	settings.erase("dialog.questions")
	settings.erase("dialog.voiced_answers")
	settings.erase("resolution.puzzle")
	settings.erase("items.enchant")
	settings.erase("calendar.segments")
	settings.erase("calendar.slots_per_day")
	settings.erase("debrief.beats")
	settings.erase("items.reading")
	settings.erase("items.alchemy")
	settings.erase("interview.facts")
	settings.erase("sheet.knowledge")
	settings.erase("books.learning")
	settings.erase("rooms.automatic")
	settings.merge(BEFORE_3_DECEMBER, true)
	return settings


## The tuning of before 3 December (decisions-2026-12-03.md, 2.1 and 2.3).
const BEFORE_3_DECEMBER := {
	"examiner.visit_days": 5,
	"examiner.seniority.per_quest": 3,
	"examiner.seniority.per_year_before": 4,
	"living.rent_per_week": 6,
	"living.food_per_week": 4,
}


## Plays one campaign to its end, the campaign at scale to SCALE_DAYS, and
## returns the simulation, on data_for(campaign) unless given other data.
static func play(campaign: Dictionary, data: GameData = null) -> Simulation:
	var sim := Simulation.new(data if data != null else data_for(campaign), int(campaign["sim_seed"]))
	var player := RandomPlayer.new(int(campaign["player_seed"]))
	if bool(campaign.get("scale", false)):
		while not sim.campaign_over and sim.calendar.day <= SCALE_DAYS:
			player.play_day(sim)
	else:
		player.play_campaign(sim)
	return sim


## A digest of each part of the snapshot, by its key, so a change names the
## parts it touched. Keys are sorted inside each part, so the order a
## dictionary was built in never matters.
static func digests(sim: Simulation) -> Dictionary:
	var out := {}
	var snapshot := sim.snapshot()
	for key: String in snapshot:
		out[key] = JSON.stringify(snapshot[key], "", true).sha256_text()
	return out


## Replays the action log on a fresh simulation and returns {"days": one
## digest a day of that day's action results and the view at its end, and
## "digests": the replay's final snapshot digests}. data is the campaign's
## own when not given.
static func trace(campaign: Dictionary, action_log: Array, data: GameData = null) -> Dictionary:
	var sim := Simulation.new(data if data != null else data_for(campaign), int(campaign["sim_seed"]))
	var days: Array[String] = []
	var day := HashingContext.new()
	day.start(HashingContext.HASH_SHA256)
	for action: Dictionary in action_log:
		day.update(JSON.stringify(sim.apply_action(action), "", true).to_utf8_buffer())
		if str(action["action"]) == "end_day":
			day.update(JSON.stringify(sim.view(), "", true).to_utf8_buffer())
			days.append(day.finish().hex_encode())
			day = HashingContext.new()
			day.start(HashingContext.HASH_SHA256)
	return {"days": days, "digests": digests(sim)}


## A few figures a person can read, to see at a glance what changed.
static func headline(sim: Simulation) -> Dictionary:
	var runs := {}
	for kind: String in RUN_KINDS:
		runs[kind] = 0
	for run: TestRun in sim.runs:
		runs[run.kind] = int(runs.get(run.kind, 0)) + 1
	var alive := 0
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.alive:
			alive += 1
	return {
		"day": sim.calendar.day,
		"desk_budget": sim.money.desk_budget,
		"purse": sim.money.purse,
		"actions": sim.action_log.size(),
		"alive": alive,
		"events": sim.events.events.size(),
		"runs": runs,
		"yard_log_lines": JournalLookups.yard_lines(sim).size(),
	}


## What the fixture holds for one campaign.
static func record(campaign: Dictionary, sim: Simulation) -> Dictionary:
	return {
		"sim_seed": int(campaign["sim_seed"]),
		"player_seed": int(campaign["player_seed"]),
		"scale": bool(campaign.get("scale", false)),
		"headline": headline(sim),
		"digests": digests(sim),
		"trace": trace(campaign, sim.action_log)["days"],
	}


## The parts of the snapshot whose digest differs from the recording.
static func changed_parts(was: Dictionary, now: Dictionary) -> Array[String]:
	var changed: Array[String] = []
	for key: String in was:
		if str(now.get(key, "")) != str(was[key]):
			changed.append(key)
	for key: String in now:
		if not was.has(key):
			changed.append(key)
	return changed


## The first day (1-based) whose trace differs from the recording, or 0.
static func first_different_day(was: Array, now: Array) -> int:
	for i: int in range(maxi(was.size(), now.size())):
		if i >= was.size() or i >= now.size() or str(was[i]) != str(now[i]):
			return i + 1
	return 0


## The headline as the fixture would hold it, so the two print alike.
static func as_recorded(value: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(value)))
