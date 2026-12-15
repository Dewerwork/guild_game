class_name Quest
extends RefCounted
## One quest, from the morning its slip lands in the intake tray.

enum Status { IN_TRAY, POSTED, AWAY, COMPLETED, FAILED, EXPIRED, REJECTED, WALKED_OUT }

const STATUS_NAMES: Array[String] = ["At the desk", "Posted", "Away", "Completed", "Failed", "Expired", "Turned away", "Walked out"]

## The fields every quest file has.
const FIELDS: Array[String] = ["id", "title", "client_text", "claimed_rank", "true_rank", "visible_tags",
	"hidden_hazards", "party_size", "distance_days", "work_days", "reward", "deadline_days"]
## The other fields a quest file may have: its client (the id of a
## townsperson who is a client, or for a client passing through, the block
## {"name", "about"}), the client's rumours (tag -> line), and the place it is set, the cause
## behind it and the season it comes in, each "" for none. The place is a
## town place, for a job in town; a job outside the walls names its
## region_place instead, a place on the region map (regional map M1, MB4),
## and with the map on its distance comes from the map (Routes.distance_days).
## Nothing reads the cause or the season yet. (The old "threat" is retired: quests made from plots are
## given their plot, beat and slip by the game, never in a file; see RETIRED.) Then the road (quest resolution
## 5.3): the road taken there and back (a road id, which a quest with a
## distance may leave out for the default), road_tags and return_tags (to
## override the road's own tags one way), road_hazards ([{"tag", "layer":
## "travel" | "return"}]), retrieve (true when the job is to bring something
## back, LAY-8) and road_draft (true while the road chosen awaits David).
## Then at_risk: true when someone's life hangs on the job (TMP-4). Last,
## patience: how badly the client needs the help, one of the words in
## interview.patience_words, "ordinary" when left out (INT-8; PB83). With
## the dispatch puzzle, a hand-written slip (puzzle, Puzzle; K1) and the
## debrief's own words for its tags (beat_lines, Beats; K4), and what the
## client says of the trouble, from which the clerk writes its lines (facts,
## FactsToTags; K5).
const OTHER_FIELDS: Array[String] = ["client", "rumours", "place", "region_place", "cause", "season", "road", "road_tags",
	"return_tags", "road_hazards", "retrieve", "road_draft", "at_risk", "patience", "puzzle", "beat_lines", "facts"]
## The words a client names their patience by (INT-8), as plot slips do;
## interview.patience_words gives each its number.
const PATIENCE_WORDS: Array[String] = ["desperate", "urgent", "ordinary", "brisk"]
## Fields a quest file once had, each with what to do instead (plot build
## brief 9.2, NAM-3).
const RETIRED := {"threat": "Quests made from plots are given their plot, beat and slip by the game."}
## Fields the game sets on quests made from plot slips (P3), never written in
## a quest file.
const SET_BY_GAME: Array[String] = ["plot", "beat", "slip"]
## Where a road hazard can wait.
const ROAD_LAYERS: Array[String] = ["travel", "return"]

## This run of the quest: its file id in month 1, then "<file id>-m<month>".
var id: String = ""
## The quest's id: its file name in data/quests/.
var def_id: String = ""
var title: String = ""
var client_text: String = ""
var claimed_rank: int = 0
var true_rank: int = 0
var visible_tags: Array[String] = []
var hidden_hazards: Array[String] = []
## The party the job really needs. Hidden until a debrief; the client only hints.
var party_size: int = 0
## Days out to the work: the file's, or with the map on, the map's (M1).
var distance_days: int = 0
## The place on the region map the job is at, or "" for a job in town or one
## not placed (regional map M1).
var region_place: String = ""
var work_days: int = 0
## The road there and back, a road id, or "" for the default by distance (Roads).
var road: String = ""
## What the quest file says in place of the road's own tags: "road_tags" for
## the way out, "return_tags" for the way home, each only if given.
var road_tag_overrides: Dictionary = {}
## Hazards on the road, hidden like the rest: [{"tag", "layer": "travel" | "return"}].
## With layers off they are counted with hidden_hazards (from_def), as before roads.
var road_hazards: Array[Dictionary] = []
## The job is to bring something back: it is done only if the way home goes well (LAY-8).
var retrieve: bool = false
## Someone's life hangs on the job: a missing child, a besieged farm, a party
## trapped (TMP-4). A heroic member will not turn back from it.
var at_risk: bool = false
## What the client means to pay at their own estimate of the rank: their opening offer.
var reward: int = 0
## Days from arrival to the deadline, or -1 for no deadline.
var deadline_days: int = -1
var arrived_day: int = 0
var status: Status = Status.IN_TRAY
## The player's rating as a rank number, or 0 before it is rated.
var player_rating: int = 0
## True once a debrief has revealed the true rank and hidden hazards.
var debriefed: bool = false
## The day of the last debrief, or 0.
var debriefed_day: int = 0
## True once a debrief has owned up to the hidden hazards. A party with
## nobody honest in it may leave them out.
var hazards_reported: bool = false
## What a debrief has told the clerk about the job, when asked: "rank",
## "size" and "hazards". Only these show on the board.
var told: Array[String] = []
var attempts: int = 0
## What the clerk wrote on the slip's empty lines (K5; FactsToTags): the
## line's index in Puzzle.of, as a string, -> {"tag", "level"}.
var written_lines: Dictionary = {}

# --- The client ---------------------------------------------------------------
## The townsperson who posts it, or "" for a client passing through.
var client_id: String = ""
var client_name: String = ""
## Their trade or place, such as "goatherd, Upper Hennet".
var client_about: String = ""
## Tag -> what this client says if they know about that tag. From the quest file.
var rumour_lines: Dictionary = {}

# --- The posting form ----------------------------------------------------------
## True once the client has given their pitch and the basics are on the form.
var form_open: bool = false
var recommended_party_size: int = 0
## The fee shaken on, in copper, or 0 before. The client pays this, times the tier.
var agreed_reward: int = 0
## What the clerk wrote down from the client's own words.
var notes: Array[String] = []
var fee_open: bool = false
## The client's current offer, as a percent of their opening at the rated rank.
var offer_percent: int = 100
## The copper the clerk last asked for.
var last_ask: int = 0
## How the client took the last push: "deal", "counter", "refused" or "final".
var haggle_result: String = ""
## The most rank steps above the client's estimate already argued over.
var argued_steps: int = 0

## How the client greeted the clerk, by their view of the guild when they
## came in (Clients.at_intake), or "" for a client with no history with it.
var client_greeting: String = ""

# --- Hidden: the client's purse, temper and beliefs ------------------------------
## The most they will pay, as a percent of their opening at the rated rank.
var ceiling_percent: int = 100
var client_patience: int = 0
## The rumour they will pass on, in their words, or "" if they know of none.
var belief_rumour: String = ""
## The tag the rumour is about, true or false, for the F3 overlay.
var belief_rumour_tag: String = ""
## What they think of the job's difficulty: "harder", "easier", "same" or "unsure".
var belief_difficulty: String = ""
## The party size they think it needs.
var belief_party: int = 0


## The id of a quest's run in a given month. A quest can come in once a month.
static func instance_id(file_id: String, month: int) -> String:
	return file_id if month <= 1 else "%s-m%d" % [file_id, month]


static func from_def(def: Dictionary, data: GameData, day: int, run_id: String = "") -> Quest:
	var quest := Quest.new()
	quest.def_id = str(def["id"])
	quest.id = run_id if not run_id.is_empty() else quest.def_id
	quest.title = str(def["title"])
	quest.client_text = FactsToTags.opener(def, data, day)
	quest.claimed_rank = data.rank_value(str(def["claimed_rank"]))
	quest.true_rank = data.rank_value(str(def["true_rank"]))
	quest.visible_tags.assign(def["visible_tags"])
	quest.hidden_hazards.assign(def["hidden_hazards"])
	quest.party_size = int(def["party_size"])
	quest.region_place = str(def.get("region_place", ""))
	quest.distance_days = Routes.distance_days(data, quest.region_place, str(def.get("place", "")), int(def["distance_days"]))
	quest.work_days = int(def["work_days"])
	quest.road = str(def.get("road", ""))
	for key: String in ["road_tags", "return_tags"]:
		if def.get(key) is Array:
			var tags: Array[String] = []
			tags.assign(def[key])
			quest.road_tag_overrides[key] = tags
	for entry: Variant in def.get("road_hazards", []):
		if entry is Dictionary:
			quest.road_hazards.append({"tag": str(entry.get("tag", "")), "layer": str(entry.get("layer", "travel"))})
	quest.retrieve = bool(def.get("retrieve", false))
	quest.at_risk = bool(def.get("at_risk", false))
	# With one roll for the whole trip, a hazard on the road is met like any
	# other hidden one, as it was before roads.
	if not Resolver.layers_on(data.tuning):
		for entry: Dictionary in quest.road_hazards:
			if not quest.hidden_hazards.has(str(entry["tag"])):
				quest.hidden_hazards.append(str(entry["tag"]))
	quest.reward = int(def["reward"])
	var deadline: Variant = def.get("deadline_days")
	quest.deadline_days = -1 if deadline == null else int(deadline)
	quest.arrived_day = day
	var client: Variant = def.get("client", {})
	if client is String:
		quest.client_id = str(client)
		client = client_block(data, quest.client_id)
	if client is Dictionary:
		quest.client_name = str((client as Dictionary).get("name", ""))
		quest.client_about = str((client as Dictionary).get("about", ""))
	if quest.client_name.is_empty():
		quest.client_name = "A client"
	var rumours: Variant = def.get("rumours", {})
	if rumours is Dictionary:
		quest.rumour_lines = rumours
	return quest


## Where a plot quest's def_id begins: "plot:<plot>:<beat>:<slip>" (plot P3
## brief, 7.1; PB49). Nothing else about a plot quest is saved on it.
const PLOT_PREFIX := "plot:"


## A plot slip as a quest (plot P3 brief, 7.1): its plot, beat and slip in
## its def_id and id, everything else from the slip, said as the world stands
## (null: no flag set). It pays the going rate for the rank the client
## claims (PB48). Rebuilt the same way on load, so nothing of it is saved.
static func from_slip(plot_id: String, beat_id: String, slip: Dictionary, data: GameData, day: int,
		world: PlotWorld = null) -> Quest:
	var quest := Quest.new()
	quest.def_id = slip_def_id(plot_id, beat_id, str(slip["id"]))
	quest.id = quest.def_id
	quest.title = str(slip["title"])
	quest.client_text = PlotLines.say(slip["client_text"], world)
	quest.claimed_rank = data.rank_value(str(slip["claimed_rank"]))
	var truth: Dictionary = slip["truth"]
	quest.true_rank = data.rank_value(str(truth["rank"]))
	for hazard: Dictionary in truth["hazards"]:
		if str(hazard["layer"]) == "main":
			if not quest.hidden_hazards.has(str(hazard["tag"])):
				quest.hidden_hazards.append(str(hazard["tag"]))
		else:
			quest.road_hazards.append({"tag": str(hazard["tag"]), "layer": str(hazard["layer"])})
	if not (truth["visible_tags"] as Array).is_empty():
		quest.visible_tags.assign(truth["visible_tags"])
	else:
		var hazard_tags: Array = (truth["hazards"] as Array).map(func(hazard: Dictionary) -> String: return str(hazard["tag"]))
		for tag: Variant in truth["tags"]:
			if not hazard_tags.has(str(tag)):
				quest.visible_tags.append(str(tag))
	quest.party_size = int(slip["party_asked"])
	quest.region_place = str(slip.get("region_place", ""))
	# A slip in town keeps the distance its writer gave (MB6).
	quest.distance_days = Routes.distance_days(data, quest.region_place, "", int(slip["distance_days"]))
	quest.work_days = int(truth["work_days"])
	quest.road = str(truth["road"])
	if not (truth["return_tags"] as Array).is_empty():
		var tags: Array[String] = []
		tags.assign(truth["return_tags"])
		quest.road_tag_overrides["return_tags"] = tags
	quest.retrieve = bool(truth["retrieve"])
	if not Resolver.layers_on(data.tuning):
		for entry: Dictionary in quest.road_hazards:
			if not quest.hidden_hazards.has(str(entry["tag"])):
				quest.hidden_hazards.append(str(entry["tag"]))
	quest.reward = going_rate(data, str(slip["claimed_rank"]))
	quest.deadline_days = int(slip["deadline_days"]) if int(slip["deadline_days"]) > 0 else -1
	quest.arrived_day = day
	var client: Variant = slip["client"]
	if client is String:
		if not data.townsperson_def(str(client)).is_empty():
			quest.client_id = str(client)
			client = client_block(data, quest.client_id)
		else:
			client = staff_block(data, str(client))
	if client is Dictionary:
		quest.client_name = str((client as Dictionary).get("name", ""))
		quest.client_about = str((client as Dictionary).get("about", ""))
	if quest.client_name.is_empty():
		quest.client_name = "A client"
	quest.rumour_lines = (slip["rumours"] as Dictionary).duplicate()
	return quest


## The def_id (and id) of a plot slip's quest.
static func slip_def_id(plot_id: String, beat_id: String, slip_id: String) -> String:
	return "%s%s:%s:%s" % [PLOT_PREFIX, plot_id, beat_id, slip_id]


## Whether a def_id names a plot slip.
static func is_plot_def(def_id: String) -> bool:
	return def_id.begins_with(PLOT_PREFIX)


## The plot, beat and slip a plot quest's def_id names, or [] for any other.
static func slip_of(def_id: String) -> Array[String]:
	var out: Array[String] = []
	if not is_plot_def(def_id):
		return out
	var parts := def_id.trim_prefix(PLOT_PREFIX).split(":")
	if parts.size() == 3:
		out.assign(parts)
	return out


## What a quest pays at a rank: the going rate (quests.going_rate; QST-6, PB48).
static func going_rate(data: GameData, letter: String) -> int:
	return int((data.tuning.value("quests.going_rate") as Dictionary).get(letter, 0))


## How the desk knows a member of staff who brings a job: their name, and
## their post as what they are (PB62). {} for nobody.
static func staff_block(data: GameData, staff_id: String) -> Dictionary:
	var record := data.staff_def(staff_id)
	if record.is_empty():
		return {}
	return {"name": str(record.get("name", "")), "about": str(record.get("post", ""))}


## How the desk knows a client who is a townsperson: {"name", "about"}, from
## the client block on their record (the name, if it gives none, is theirs).
## {} for nobody.
static func client_block(data: GameData, person_id: String) -> Dictionary:
	var record := data.townsperson_def(person_id)
	if record.is_empty():
		return {}
	var block: Dictionary = record.get("client", {})
	return {"name": str(block.get("name", record.get("name", ""))), "about": str(block.get("about", ""))}


func has_deadline() -> bool:
	return deadline_days >= 0


## The last day the quest can be done on, or -1 if it has no deadline.
func deadline_day() -> int:
	return arrived_day + deadline_days if has_deadline() else -1


## The deadline as a view gives it: the last day, or null for none.
func deadline_shown() -> Variant:
	return deadline_day() if has_deadline() else null


func is_past_deadline(day: int) -> bool:
	return has_deadline() and day > deadline_day()


func status_name() -> String:
	return STATUS_NAMES[status]


## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"id": "meta", "def_id": "meta", "title": "content", "client_text": "content", "claimed_rank": "content",
	"true_rank": "content", "visible_tags": "content", "hidden_hazards": "content", "party_size": "content",
	"distance_days": "content", "region_place": "content", "work_days": "content", "reward": "content",
	"deadline_days": "content", "road": "content", "road_tag_overrides": "content", "road_hazards": "content", "retrieve": "content",
	"at_risk": "content",
	"arrived_day": "then", "status": "now", "player_rating": "clerk", "debriefed": "clerk", "debriefed_day": "then",
	"hazards_reported": "clerk", "told": "clerk", "attempts": "derived", "client_name": "content",
	"client_id": "content", "client_about": "content", "rumour_lines": "content", "form_open": "temporary", "recommended_party_size": "clerk",
	"agreed_reward": "now", "notes": "clerk", "fee_open": "temporary", "offer_percent": "temporary",
	"last_ask": "temporary", "haggle_result": "temporary", "argued_steps": "temporary", "ceiling_percent": "now",
	"client_patience": "temporary", "belief_rumour": "now", "belief_rumour_tag": "now", "belief_difficulty": "now",
	"belief_party": "now", "client_greeting": "now", "written_lines": "clerk",
}
## Variables whose records mix two kinds, and what they mix. They are split
## when knowledge is built (architecture, phase 5).
const MIXED := {
	"status": "where the quest stands, on one object with the client's claim, the truth and the clerk's rating",
	"agreed_reward": "the deal struck, which is also the slip's paperwork",
}
## The variables a save leaves out, and why (SaveState).
const SAVE_SKIP := {
	"title": SaveState.FROM_DATA,
	"client_text": SaveState.FROM_DATA,
	"claimed_rank": SaveState.FROM_DATA,
	"true_rank": SaveState.FROM_DATA,
	"visible_tags": SaveState.FROM_DATA,
	"hidden_hazards": SaveState.FROM_DATA,
	"party_size": SaveState.FROM_DATA,
	"distance_days": SaveState.FROM_DATA,
	"region_place": SaveState.FROM_DATA,
	"work_days": SaveState.FROM_DATA,
	"reward": SaveState.FROM_DATA,
	"deadline_days": SaveState.FROM_DATA,
	"road": SaveState.FROM_DATA,
	"road_tag_overrides": SaveState.FROM_DATA,
	"road_hazards": SaveState.FROM_DATA,
	"retrieve": SaveState.FROM_DATA,
	"at_risk": SaveState.FROM_DATA,
	"client_id": SaveState.FROM_DATA,
	"client_name": SaveState.FROM_DATA,
	"client_about": SaveState.FROM_DATA,
	"rumour_lines": SaveState.FROM_DATA,
	"written_lines": "the clerk's own lines on a slip's empty ones, saved as lines_written only when there are any (save_extra)",
}


func snapshot() -> Dictionary:
	return SaveState.write(self)


## The clerk's lines on the empty ones (K5), only where there are any, so a
## quest without them saves as it did before.
func save_extra() -> Dictionary:
	return {"lines_written": written_lines.duplicate(true)} if not written_lines.is_empty() else {}


func load_extra(saved: Dictionary) -> void:
	var lines: Variant = saved.get("lines_written", {})
	written_lines = (lines as Dictionary).duplicate(true) if lines is Dictionary else {}


## Every problem with the quests in data/quests/, in plain words for whoever
## wrote them.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var seen_ids: Dictionary = {}
	for quest: Dictionary in data.quests:
		var label := str(quest.get("id", "?"))
		for field: String in FIELDS:
			if not quest.has(field):
				problems.append("Quest %s is missing %s." % [label, field])
		if seen_ids.has(label):
			problems.append("Quest id %s is used twice." % label)
		seen_ids[label] = true
		for field: Variant in quest:
			if RETIRED.has(str(field)):
				problems.append("Quest %s has a %s field, which is retired; take it out. %s" % [label, field, RETIRED[field]])
			elif SET_BY_GAME.has(str(field)):
				problems.append("Quest %s names a %s; plot, beat and slip are set by the game on quests made from plot slips, and never written in a quest file." % [label, field])
			elif not FIELDS.has(str(field)) and not OTHER_FIELDS.has(str(field)):
				problems.append("Quest %s has an unknown field, %s." % [label, field])
		var place := str(quest.get("place", ""))
		if not place.is_empty() and data.place_def(place).is_empty():
			problems.append("Quest %s is set at %s, which is not a place." % [label, place])
		var region_place := str(quest.get("region_place", ""))
		if not place.is_empty() and not region_place.is_empty():
			problems.append("Quest %s names both a town place and a region place; a job is in town or outside it, not both." % label)
		problems.append_array(_validate_trip(quest, label, data))
		var season := str(quest.get("season", ""))
		if not season.is_empty() and not Calendar.SEASONS.has(season):
			problems.append("Quest %s has season %s; a season is one of %s, or \"\" for any." % [label, season,
				", ".join(Calendar.SEASONS)])
		if not str(quest.get("cause", "")).is_empty():
			problems.append("Quest %s names a cause, %s, but there are no causes yet: leave it \"\"." % [label, quest["cause"]])
		if quest.has("patience") and not PATIENCE_WORDS.has(str(quest["patience"])):
			problems.append("Quest %s: patience is \"%s\"; it is %s or %s." % [label, quest["patience"],
				", ".join(PackedStringArray(PATIENCE_WORDS.slice(0, PATIENCE_WORDS.size() - 1))), PATIENCE_WORDS.back()])
		for field: String in ["claimed_rank", "true_rank"]:
			if not data.ranks.has(str(quest.get(field, ""))):
				problems.append("Quest %s has an unknown %s." % [label, field])
		for field: String in ["visible_tags", "hidden_hazards"]:
			for tag: Variant in quest.get(field, []):
				if not data.tags.has(str(tag)):
					problems.append("Quest %s lists unknown tag %s in %s." % [label, tag, field])
		for tag: Variant in quest.get("hidden_hazards", []):
			if (quest.get("visible_tags", []) as Array).has(tag):
				problems.append("Quest %s lists %s as both visible and hidden." % [label, tag])
		problems.append_array(_validate_road(quest, label, data))
		var client: Variant = quest.get("client")
		if client is String:
			var record := data.townsperson_def(str(client))
			if record.is_empty() or not (record.get("roles", []) as Array).has("client"):
				problems.append("Quest %s is posted by %s, who is no townsperson with the role client." % [label, client])
		elif not client is Dictionary or str((client as Dictionary).get("name", "")).is_empty() \
				or str((client as Dictionary).get("about", "")).is_empty():
			problems.append("Quest %s needs a client: the id of a townsperson who is a client, or, for a client passing through, a name and an about." % label)
		var rumours: Variant = quest.get("rumours", {})
		if not rumours is Dictionary:
			problems.append("Quest %s: rumours must be an object of tag -> line." % label)
		else:
			for tag: Variant in rumours:
				if not data.tags.has(str(tag)):
					problems.append("Quest %s has a rumour about unknown tag %s." % [label, tag])
				elif (quest.get("visible_tags", []) as Array).has(tag):
					problems.append("Quest %s has a rumour about %s, which the slip already shows." % [label, tag])
	return problems


## The road fields: a road that exists, known tags, and road hazards on the
## way out or the way home.
## With the map on, a deadline must leave time for the trip there, at the
## map's distance, and the work (regional map MB8).
static func _validate_trip(quest: Dictionary, label: String, data: GameData) -> Array[String]:
	var deadline: Variant = quest.get("deadline_days")
	if not Routes.on(data.tuning) or deadline == null or int(deadline) <= 0:
		return []
	var distance := Routes.distance_days(data, str(quest.get("region_place", "")), str(quest.get("place", "")),
		int(quest.get("distance_days", 0)))
	if int(deadline) < distance + int(quest.get("work_days", 0)):
		return ["Quest %s's deadline of %d days is shorter than the trip there on the region map (%d days) and the work (%d)." % [
			label, int(deadline), distance, int(quest.get("work_days", 0))]]
	return []


static func _validate_road(quest: Dictionary, label: String, data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var road_id := str(quest.get("road", ""))
	if not road_id.is_empty() and data.road_def(road_id).is_empty():
		problems.append("Quest %s takes the road %s, which is not a road in data/roads/." % [label, road_id])
	for field: String in ["road_tags", "return_tags"]:
		if not quest.has(field):
			continue
		if not quest[field] is Array:
			problems.append("Quest %s: %s must be a list of tags." % [label, field])
			continue
		for tag: Variant in quest[field]:
			if not data.tags.has(str(tag)):
				problems.append("Quest %s lists unknown tag %s in %s." % [label, tag, field])
	var hazards: Variant = quest.get("road_hazards", [])
	if not hazards is Array:
		problems.append("Quest %s: road_hazards must be a list of {\"tag\", \"layer\"}." % label)
		return problems
	for entry: Variant in hazards:
		if not entry is Dictionary:
			problems.append("Quest %s: each road hazard needs a tag and a layer." % label)
			continue
		if not data.tags.has(str(entry.get("tag", ""))):
			problems.append("Quest %s has a road hazard with unknown tag %s." % [label, entry.get("tag", "")])
		if not ROAD_LAYERS.has(str(entry.get("layer", ""))):
			problems.append("Quest %s has a road hazard on layer %s; it must be travel or return." % [label, entry.get("layer", "")])
	for field: String in ["retrieve", "road_draft", "at_risk"]:
		if quest.has(field) and not quest[field] is bool:
			problems.append("Quest %s: %s must be true or false." % [label, field])
	return problems
