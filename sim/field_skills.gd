class_name FieldSkills
extends RefCounted
## What an expert's field skills do. Someone rated field_skills.expert_at or
## more in a field skill prepares the party for hidden hazards on its tags,
## which then cost field_skills.relief_percent less. An expert in Medicine
## gets the party's injuries healed a day sooner. Stealth does nothing yet.

## Field skill -> the tags whose hidden hazards it prepares the party for.
const TAGS := {
	"locks_and_devices": ["traps"],
	"survival": ["wilderness"],
	"animal_handling": ["beasts"],
	"lore": ["arcane", "undead"],
	"persuasion": ["negotiation"],
	"deception": ["negotiation"],
	"athletics": ["heavy_combat"],
	"perception": ["flying"],
}
## Every field skill a sheet scores.
const ALL: Array[String] = [
	"athletics", "animal_handling", "locks_and_devices", "survival", "medicine",
	"perception", "persuasion", "stealth", "lore", "deception",
]


## A field skill's rating: the sheet's, and any gained by training (R5), up to 3.
static func rating(adventurer: Adventurer, skill_name: String) -> int:
	var scores: Variant = adventurer.sheet.get("field_skills", {})
	var base := int((scores as Dictionary).get(skill_name, 0)) if scores is Dictionary else 0
	return mini(3, base + int(adventurer.trained_skills.get(skill_name, 0)))


## Tag -> percent relief on hidden hazards, from the party's experts.
static func relief(members: Array[Adventurer], tuning: Tuning) -> Dictionary:
	var out := {}
	var expert := tuning.get_int("field_skills.expert_at")
	for adventurer: Adventurer in members:
		for skill_name: String in TAGS:
			if rating(adventurer, skill_name) < expert:
				continue
			for tag: String in TAGS[skill_name]:
				out[tag] = tuning.get_int("field_skills.relief_percent")
	return out


## True if anyone in the party is an expert in Medicine.
static func has_medic(members: Array[Adventurer], tuning: Tuning) -> bool:
	for adventurer: Adventurer in members:
		if rating(adventurer, "medicine") >= tuning.get_int("field_skills.expert_at"):
			return true
	return false
