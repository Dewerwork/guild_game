class_name Staff
extends RefCounted
## One member of the guild's staff, such as Sister Thole, and how they stand
## today. Their record lives in data/staff/<id>.json; what changes here is
## their spirits, their trust in the clerk, which of their bias rules their
## story has switched off (for everyone, or for some people only), skills it
## has raised, the beats of their story that have happened, and the scene
## waiting for the clerk in their room (R8). A successor taken on from the
## retired has a record built from their adventurer data (RM-8).

## The voice lines every staff record has.
const VOICE_KEYS: Array[String] = ["greeting", "report", "push", "stop", "overruled", "death", "goodbye", "signature"]
## The fields every staff record has from stage 1.
const FIELDS: Array[String] = ["id", "name", "short_name", "people", "age", "post", "room", "posts", "start",
	"proctor_skills", "bias", "voice", "moves"]
const ROOMS: Array[String] = ["infirmary", "testing", "yard", "magic", "away"]

var id: String = ""
var name: String = ""
var short_name: String = ""
var room: String = ""
## 0 to 100.
var loyalty: int = 50
var morale: int = 50
## Their trust in the clerk, 0 to 100.
var trust: int = 50
## How much they like the clerk, 0 to 100.
var liking: int = 50
var flags: Array[String] = []
## Ids of their bias rules their story has switched off.
var bias_off: Array[String] = []
## Their record, as loaded.
var def: Dictionary = {}
## Counters their story reads, such as "mind_eased_in_bed".
var counts: Dictionary = {}
## Their story's beats that have happened, by id, and the day each did.
var fired_beats: Array[String] = []
var beat_days: Dictionary = {}
## Bias rules their story has switched off for some people only:
## rule -> [adventurer ids].
var bias_off_for: Dictionary = {}
## Skills their story has raised: key -> 0 to 3.
var skill_overrides: Dictionary = {}
## The scene waiting for the clerk in their room: {"beat", "lines", "choices",
## "fill"}, or {} for none (R8).
var scene: Dictionary = {}
## The choice the clerk picked in the waiting scene, or -1.
var scene_pick: int = -1
## True once they have left the guild's staff (staff_leave).
var gone: bool = false
## What their story remembers in words: "dead_name", "died_on_visit".
var notes: Dictionary = {}


static func from_def(record: Dictionary) -> Staff:
	var staff := Staff.new()
	staff.def = record
	staff.id = str(record["id"])
	staff.name = str(record["name"])
	staff.short_name = str(record.get("short_name", record["name"]))
	staff.room = str(record.get("room", ""))
	var start: Dictionary = record.get("start", {})
	staff.loyalty = int(start.get("loyalty", 50))
	staff.morale = int(start.get("morale", 50))
	staff.trust = int(start.get("trust", 50))
	staff.liking = int(start.get("liking", 50))
	return staff


## Their skill, 0 to 3, at assessing or treating something, such as "wounds":
## their record's, or what their story has raised it to.
func skill(key: String) -> int:
	if skill_overrides.has(key):
		return int(skill_overrides[key])
	return int((def.get("proctor_skills", {}) as Dictionary).get(key, 0))


## Their skills, with their story's overrides.
func skills() -> Dictionary:
	var out: Dictionary = (def.get("proctor_skills", {}) as Dictionary).duplicate()
	out.merge(skill_overrides, true)
	return out


## Their regard, -5 to +10, for one of the cast or the staff, or 0.
func regard_for(id: String) -> int:
	if (def.get("regard", {}) as Dictionary).has(id):
		return int(def["regard"][id])
	return int((def.get("staff_regard", {}) as Dictionary).get(id, 0))


## The first of their lines for this key, with {blanks} filled from fill.
func line(key: String, fill: Dictionary = {}) -> String:
	var lines: Array = (def.get("voice", {}) as Dictionary).get(key, [])
	if lines.is_empty():
		return ""
	return str(lines[0]).format(fill)


## Something happened that moves them, as their record's "moves" says.
func move(event: String) -> void:
	var entry: Dictionary = (def.get("moves", {}) as Dictionary).get(event, {})
	loyalty = clampi(loyalty + int(entry.get("loyalty", 0)), 0, 100)
	morale = clampi(morale + int(entry.get("morale", 0)), 0, 100)
	trust = clampi(trust + int(entry.get("trust", 0)), 0, 100)
	liking = clampi(liking + int(entry.get("liking", 0)), 0, 100)


func count(key: String) -> int:
	return int(counts.get(key, 0))


func add_count(key: String) -> void:
	counts[key] = count(key) + 1


## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"id": "meta", "name": "content", "short_name": "content", "room": "content", "loyalty": "now", "morale": "now",
	"trust": "now", "liking": "now", "flags": "now", "bias_off": "now", "def": "content", "counts": "derived",
	"fired_beats": "then", "beat_days": "then", "bias_off_for": "now", "skill_overrides": "now", "scene": "temporary",
	"scene_pick": "temporary", "gone": "now", "notes": "then",
}
## The variables a save leaves out, and why (SaveState).
const SAVE_SKIP := {
	"name": SaveState.FROM_DATA,
	"short_name": SaveState.FROM_DATA,
	"room": SaveState.FROM_DATA,
	"def": "content, or for a successor saved as record (save_extra)",
}


func snapshot() -> Dictionary:
	return SaveState.write(self)


## A successor's record was built when they were taken on, from the
## adventurer they were then, so it is saved; anyone else's is content.
func save_extra() -> Dictionary:
	return {"record": def.duplicate(true)} if def.has("successor_of") else {}


## Checks every staff record. Returns the problems found.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var seen := {}
	for record: Dictionary in data.staff_defs:
		var label := str(record.get("id", "?"))
		if seen.has(label):
			problems.append("Staff id %s is used twice." % label)
		seen[label] = true
		for field: String in FIELDS:
			if not record.has(field):
				problems.append("Staff %s is missing %s." % [label, field])
		if not ROOMS.has(str(record.get("room", ""))):
			problems.append("Staff %s works in an unknown room." % label)
		if record.has("counts_partly_martial") and not record["counts_partly_martial"] is bool:
			problems.append("Staff %s's counts_partly_martial must be true or false." % label)
		var voice: Variant = record.get("voice", {})
		for key: String in VOICE_KEYS:
			if not voice is Dictionary or not (voice as Dictionary).get(key) is Array or (voice[key] as Array).is_empty():
				problems.append("Staff %s has no %s line." % [label, key])
		var skills: Variant = record.get("proctor_skills", {})
		if skills is Dictionary:
			for key: Variant in skills:
				if int(skills[key]) < 0 or int(skills[key]) > 3:
					problems.append("Staff %s rates %s outside 0 to 3." % [label, key])
		for entry: Variant in record.get("bias", []):
			if not entry is Dictionary or not Bias.RULES.has(str((entry as Dictionary).get("rule", ""))):
				problems.append("Staff %s has an unknown bias rule." % label)
		var weakness: Variant = record.get("bout_weakness", {})
		if not weakness is Dictionary or (not (weakness as Dictionary).is_empty() and (int((weakness as Dictionary).get("after_round", -1)) < 0
				or str((weakness as Dictionary).get("gives_up", "")).is_empty() or str((weakness as Dictionary).get("cannot_pull", "")).is_empty())):
			problems.append("Staff %s's bout_weakness needs after_round, and the gives_up and cannot_pull lines." % label)
		var moves: Variant = record.get("moves", {})
		if moves is Dictionary:
			for event: Variant in moves:
				for key: Variant in (moves[event] as Dictionary):
					if not ["loyalty", "morale", "trust", "liking"].has(str(key)):
						problems.append("Staff %s's %s moves unknown %s." % [label, event, key])
	for record: Dictionary in data.staff_defs:
		var label := str(record.get("id", "?"))
		problems.append_array(StaffStory.validate(data, record))
		var moves: Dictionary = record.get("moves", {})
		for row: Variant in record.get("what_moves", []):
			var move := str((row as Dictionary).get("move", ""))
			if move.is_empty() or (not moves.has(move) and not moves.has(move + "_low")):
				problems.append("Staff %s's sheet row \"%s\" has no move." % [label, (row as Dictionary).get("event", "?")])
	problems.append_array(StaffPosts.validate(data))
	problems.append_array(StaffReactions.validate(data))
	return problems
