class_name Rooms
extends RefCounted
## The guild's rooms day by day (R3; RM-3, WAT-1, WAT-4, R3-1, R3-2): where
## each person in town spends the day, a word for what they are doing there,
## and what the clerk sees on looking in. A simple daily choice stands in for
## downtime until conversation stage 5 (R3-1). Every draw is from a
## generator of its own, keyed by person and day, never the main one.
##
## Rooms are "hall", "yard", "magic", "infirmary", "testing" and "cellar",
## and "out" for someone out in Thornwick for the day (Downtime), which is in
## neither DAY_ROOMS nor LOOKABLE.
## The screen's door names ("training_yard", "magic_room", "testing_room")
## are accepted as well.

## Where someone can choose to spend the day. Nobody goes to the Testing
## Room or the Cellar unbooked (R3-2).
const DAY_ROOMS: Array[String] = ["hall", "yard", "magic"]
## The rooms the clerk can look in on.
const LOOKABLE: Array[String] = ["yard", "magic", "infirmary", "testing", "cellar"]
const ALIASES := {"training_yard": "yard", "magic_room": "magic", "testing_room": "testing"}
const NAMES := {"hall": "the hall", "yard": "the yard", "magic": "the Magic Room", "infirmary": "the Infirmary",
	"testing": "the Testing Room", "cellar": "the Cellar", "out": "out in town"}
const CASTERS: Array[String] = ["Sorcerer", "Warlock", "Wizard", "Cleric", "Druid", "Bard"]
## The post whose holder keeps each room, whose regard counts when someone
## is sent there or chooses where to spend the day (see StaffPosts).
const KEEPER_POSTS := {"infirmary": "infirmary_keeper", "yard": "yard_master", "testing": "examiner",
	"magic": "warden", "cellar": "examiner"}
## What people are seen doing in a room.
const DOING := {
	"yard": ["sparring", "lifting", "running the wall", "at the butts", "drilling"],
	"magic": ["reading", "copying a primer", "studying a ward", "at the circle"],
	"infirmary": ["in bed"],
	"testing": ["sitting an exam"],
	"cellar": ["sitting an exam"],
	"hall": [""],
}


## Where someone is, as words after their name: "in the yard", or "out in
## town" for someone out for the day (Downtime).
static func where_words(room: String) -> String:
	var name_of := str(NAMES.get(room, room))
	return name_of if room == "out" else "in " + name_of


static func canonical(room: String) -> String:
	return str(ALIASES.get(room, room))


## Where they choose to spend today: the hall, the yard or the Magic Room,
## weighed by temperament, class, tiredness, how they are, and their regard
## for the room's staff, on their own daily generator.
static func choose(adventurer: Adventurer, sim_seed: int, day: int, tuning: Tuning, keepers: Dictionary = {}) -> String:
	var weights := day_weights(adventurer, tuning, keepers)
	var total := 0
	for room: String in DAY_ROOMS:
		total += int(weights[room])
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|rooms:%s:%d" % [sim_seed, adventurer.id, day]).hash()
	var roll := picker.randi_range(1, maxi(1, total))
	for room: String in DAY_ROOMS:
		roll -= int(weights[room])
		if roll <= 0:
			return room
	return "hall"


## The weight of each room for the day's choice, each at least 1. keepers is
## room -> the id of whoever keeps it, whose regard counts.
static func day_weights(adventurer: Adventurer, tuning: Tuning, keepers: Dictionary = {}) -> Dictionary:
	var w := func(key: String) -> int: return tuning.get_int("rooms.weights.%s" % key)
	var hall: int = w.call("hall") + roundi(float(adventurer.temperament("sociability", tuning) - 50) * w.call("sociable_hall") / 50.0)
	var yard: int = w.call("yard")
	var magic: int = w.call("magic")
	if ClassRoles.is_martial(adventurer.adventurer_class):
		yard += w.call("class_lean")
	if CASTERS.has(adventurer.adventurer_class):
		magic += w.call("class_lean")
	var keen := roundi(float(adventurer.temperament("discipline", tuning) - 50) * w.call("discipline_rooms") / 50.0)
	yard += keen + roundi(float(adventurer.regard_for(str(keepers.get("yard", ""))) - 50) * w.call("regard") / 50.0)
	magic += keen + roundi(float(adventurer.regard_for(str(keepers.get("magic", ""))) - 50) * w.call("regard") / 50.0)
	if adventurer.fatigue_band(tuning) >= 2:
		hall += w.call("tired_hall")
		yard = yard / 2
	if adventurer.condition != Adventurer.Condition.HEALTHY or adventurer.resting:
		hall += w.call("hurt_hall")
		yard = yard / 3
	return {"hall": maxi(1, hall), "yard": maxi(1, yard), "magic": maxi(1, magic)}


## A word for what they are doing in a room today, the same all day.
static func doing(adventurer: Adventurer, room: String, sim_seed: int, day: int) -> String:
	var words: Array = DOING.get(room, [""])
	if room == "yard" and not ClassRoles.is_martial(adventurer.adventurer_class):
		words = ["walking the yard", "stretching", "watching the bouts"]
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|doing:%s:%s:%d" % [sim_seed, adventurer.id, room, day]).hash()
	return str(words[picker.randi_range(0, words.size() - 1)])


## What the clerk sees on looking in (WAT-1, WAT-4): a sentence built from
## the truth of them (their attributes, tiredness, spirits, what ails them),
## never a band or a number. The same words all day.
static func observe(adventurer: Adventurer, room: String, sim_seed: int, day: int, tuning: Tuning,
		file: ClerkKnowledge, yard_master: String = "the Yardmaster") -> String:
	var who := HallTalk.short_name(adventurer.name)
	var base := tuning.get_int("attributes.baseline")
	var high := func(name_of: String) -> bool: return adventurer.attribute(name_of, tuning) >= base + 3
	var low := func(name_of: String) -> bool: return adventurer.attribute(name_of, tuning) <= base - 3
	var tired := adventurer.fatigue_band(tuning) >= 2
	var hidden := adventurer.conditions.any(func(cond: Dictionary) -> bool: return not file.knows_condition(cond))
	var lines: Array[String] = []
	match room:
		"yard":
			if high.call("constitution") and not tired:
				lines.append("%s sparred three at once and did not tire.")
			if high.call("strength"):
				lines.append("%s lifted the heaviest stone on the rack, twice over.")
			if high.call("dexterity"):
				lines.append("%s put every arrow in the straw at forty paces.")
			if low.call("constitution") or tired:
				lines.append("%s stopped often, and leaned on the fence to get their breath.")
			if hidden:
				lines.append("%s favoured one side, and would not say why.")
			if adventurer.temperament("courage", tuning) >= 70:
				lines.append("%s took on " + yard_master + " himself, lost, and asked for another go.")
			if lines.is_empty():
				lines.append("%s went through the drills and kept at them.")
		"magic":
			if high.call("intelligence"):
				lines.append("%s finished a primer before the candle had burned an inch.")
			if high.call("wisdom"):
				lines.append("%s sat a long while over one page, then nodded and moved on.")
			if low.call("intelligence"):
				lines.append("%s turned the same page back and forth.")
			if adventurer.skill("arcane") >= 2:
				lines.append("%s chalked a ward without looking at the book.")
			if hidden:
				lines.append("%s kept rubbing at something under their sleeve.")
			if lines.is_empty():
				lines.append("%s read quietly.")
		"infirmary":
			var band := Reactions.morale_band(adventurer.morale, tuning)
			if band == "low":
				lines.append("%s lay facing the wall.")
			elif band == "high":
				lines.append("%s was awake and asking for news.")
			if adventurer.condition == Adventurer.Condition.BADLY_HURT:
				lines.append("%s winced at every turn.")
			if lines.is_empty():
				lines.append("%s slept.")
		_:
			lines.append("%s was sitting an exam.")
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|seen:%s:%s:%d" % [sim_seed, adventurer.id, room, day]).hash()
	return lines[picker.randi_range(0, lines.size() - 1)] % who
