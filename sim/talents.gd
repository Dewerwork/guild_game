class_name Talents
extends RefCounted
## What each member's talents do for a party, from data/talents.json.
##
## A talent is a set of effects. combine() gathers every effect of everyone in
## a party into one Dictionary, which the fit, the outcome and the debrief read:
##   loot_percent: int             shares grow by this much, summed across the party
##   tag_fit: {tag: int}           fit added when the quest shows the tag (best in the party)
##   hazard_relief: {tag: int}     percent off a hidden hazard's cost (best in the party)
##   costly_pays_full: bool        a Costly success is paid in full
##   party_morale_cushion: int     percent off every morale loss at the debrief (best)
##   work_multiplier_cap: float    work never runs past this multiple of the slip (lowest), or -1
##   days_away_less: int           days sooner home (best)
##   takes_one_hurt: String        id of a member who takes a "one hurt" injury, or ""
##   prevents_one_death: String    id of a member who saves one life, or ""
##   injury_guards: [{"id", "tags"}]   members who each spare one ally an injury,
##                                  on any quest, or only one showing or hiding a listed tag
##   fit_by_work_days: [{"max_work_days", "fit"}]   fit added on short jobs
##   warm_up: {id: float}          how fast each member's pairs warm up
##   cohesion_by_trait: {id: [{"trait", "at_least", "above", "below"}]}

## Every effect a talent may have.
const EFFECTS: Array[String] = [
	"loot_percent", "tag_fit", "hazard_relief", "costly_pays_full", "party_morale_cushion",
	"work_multiplier_cap", "days_away_less", "takes_one_hurt", "prevents_one_death", "prevents_one_injury",
	"fit_by_work_days", "cohesion_by_trait", "warm_up_multiplier", "growth",
]


## The effects of one adventurer's talents, each as {effect name: value}.
static func effects_of(adventurer: Adventurer, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for talent_id: String in adventurer.talent_ids():
		var talent: Variant = data.talents.get(talent_id)
		if talent is Dictionary and (talent as Dictionary).get("effects") is Dictionary:
			out.append(talent["effects"])
	return out


static func empty() -> Dictionary:
	return {
		"loot_percent": 0,
		"tag_fit": {},
		"hazard_relief": {},
		"costly_pays_full": false,
		"party_morale_cushion": 0,
		"work_multiplier_cap": -1.0,
		"days_away_less": 0,
		"takes_one_hurt": "",
		"prevents_one_death": "",
		"injury_guards": [],
		"fit_by_work_days": [],
		"warm_up": {},
		"cohesion_by_trait": {},
	}


## Every member's talents, combined.
static func combine(members: Array[Adventurer], data: GameData) -> Dictionary:
	var out := empty()
	for adventurer: Adventurer in members:
		for effects: Dictionary in effects_of(adventurer, data):
			for effect: String in effects:
				var value: Variant = effects[effect]
				match effect:
					"loot_percent":
						out["loot_percent"] += int(value)
					"tag_fit":
						for tag: Variant in value:
							out["tag_fit"][str(tag)] = maxi(int(out["tag_fit"].get(str(tag), 0)), int(value[tag]))
					"hazard_relief":
						for tag: Variant in value.get("tags", []):
							out["hazard_relief"][str(tag)] = maxi(int(out["hazard_relief"].get(str(tag), 0)), int(value.get("percent", 0)))
					"costly_pays_full":
						out["costly_pays_full"] = out["costly_pays_full"] or bool(value)
					"party_morale_cushion":
						out["party_morale_cushion"] = maxi(int(out["party_morale_cushion"]), int(value))
					"work_multiplier_cap":
						var cap := float(value)
						if float(out["work_multiplier_cap"]) < 0.0 or cap < float(out["work_multiplier_cap"]):
							out["work_multiplier_cap"] = cap
					"days_away_less":
						out["days_away_less"] = maxi(int(out["days_away_less"]), int(value))
					"takes_one_hurt", "prevents_one_death":
						if bool(value) and str(out[effect]).is_empty():
							out[effect] = adventurer.id
					"prevents_one_injury":
						var tags: Array = (value as Dictionary).get("tags", []) if value is Dictionary else []
						if value is Dictionary or bool(value):
							(out["injury_guards"] as Array).append({"id": adventurer.id, "tags": tags.duplicate()})
					"fit_by_work_days":
						(out["fit_by_work_days"] as Array).append(value)
					"warm_up_multiplier":
						out["warm_up"][adventurer.id] = maxf(float(out["warm_up"].get(adventurer.id, 1.0)), float(value))
					"cohesion_by_trait":
						if not out["cohesion_by_trait"].has(adventurer.id):
							out["cohesion_by_trait"][adventurer.id] = []
						(out["cohesion_by_trait"][adventurer.id] as Array).append(value)
	return out


## The fit talents add on this quest: the best tag bonus for each tag it
## shows, and any bonus for a short job.
static func fit_bonus(combined: Dictionary, visible_tags: Array, work_days: int) -> float:
	var total := 0.0
	for tag: Variant in visible_tags:
		total += float(combined["tag_fit"].get(str(tag), 0))
	for bonus: Dictionary in combined["fit_by_work_days"]:
		if work_days <= int(bonus.get("max_work_days", 0)):
			total += float(bonus.get("fit", 0))
	return total


## Checks a talents.json document. Returns the problems found.
static func validate(talents: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	for talent_id: Variant in talents:
		var talent: Variant = talents[talent_id]
		if not talent is Dictionary or not (talent as Dictionary).get("effects") is Dictionary:
			problems.append("Talent %s needs an effects object." % talent_id)
			continue
		if str((talent as Dictionary).get("label", "")).is_empty():
			problems.append("Talent %s needs a label." % talent_id)
		for effect: Variant in talent["effects"]:
			if not EFFECTS.has(str(effect)):
				problems.append("Talent %s has unknown effect %s." % [talent_id, effect])
	return problems
