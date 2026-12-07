class_name Activities
extends RefCounted
## What adventurers do with free time (town design 3.2, town-build-brief 9.3):
## one record per activity in data/town/activities.json, checked here.
## Downtime draws them and applies them. An activity's own numbers live in
## its record; only the terms every activity shares are tuning.
##
##   {"id", "name", "about", "stay_in", "at": [place ids or kinds],
##    "when": ["day", "evening"], "chosen": bool, "needs": {need: value},
##    "with": "kin" | "sweetheart" | "worker",
##    "weights": {...}, "effects": {...}, "outcomes": [{"id", "event",
##    "chance"}], "advice": {"for", "against", "hard"}}
##
## A lean on a temperament trait adds roundi((trait - 50) * lean / 50), as
## Rooms.day_weights reads sociability; a lean on a state adds its number
## while the state holds. Every weight is at least 1.

## Every field an activity may have, and those it must.
const FIELDS: Array[String] = ["id", "name", "about", "stay_in", "at", "when", "chosen", "needs", "with",
	"weights", "effects", "outcomes", "advice"]
const REQUIRED: Array[String] = ["id", "name", "at", "when", "chosen", "needs", "weights", "effects", "outcomes"]
const WHEN: Array[String] = ["day", "evening"]
## What an activity may need: coin to at least its value; kin or a spouse
## in town; a sweetheart; a recent loss of someone they liked; to be well.
const NEEDS: Array[String] = ["coin", "kin_in_town", "sweetheart", "loss", "well"]
## Whom it is done with, besides others there doing the same: kin or a
## spouse in town, a sweetheart, or someone who works where it is done.
const WITH: Array[String] = ["kin", "sweetheart", "worker"]
const TRAITS: Array[String] = ["ambition", "courage", "discipline", "empathy", "honesty", "sociability"]
## The states a weight may lean on, besides traits and classes.
const STATES: Array[String] = ["low_morale", "thin_purse", "full_purse", "loss", "flawed_kit", "debt"]
## The groups of class a weight may lean on, besides a class's own name.
const CLASS_GROUPS: Array[String] = ["martial", "caster"]
## What an activity does every time: coin and morale (more with a loss);
## fatigue as a number, or "work" (town.work_fatigue) or "rest" (less
## town.rest_fatigue); time with company; training toward the yard or the
## Magic Room; rest toward healing; gear tended.
const EFFECTS: Array[String] = ["coin", "morale", "loss_morale", "fatigue", "company", "train", "rest", "tend_kit"]
## The events an outcome may write.
const OUTCOME_EVENTS: Array[String] = ["town_brawl", "dice_turn", "family_visit", "good_catch", "heard_in_town",
	"new_taste", "helped_out"]


static func all(data: GameData) -> Array:
	var list: Variant = data.town_activities.get("activities", [])
	return list if list is Array else []


static func def(data: GameData, id: String) -> Dictionary:
	for record: Variant in all(data):
		if record is Dictionary and str((record as Dictionary).get("id", "")) == id:
			return record
	return {}


## The activity that is staying in for the evening, or {}.
static func stay_in(data: GameData) -> Dictionary:
	for record: Dictionary in all(data):
		if bool(record.get("stay_in", false)):
			return record
	return {}


## Whether the activity can be done at that time of day.
static func is_for(record: Dictionary, time: String) -> bool:
	return bool(record.get("chosen", false)) and (record.get("when", []) as Array).has(time)


## The places that offer it, in the places' order.
static func places_for(data: GameData, record: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for place: Dictionary in data.places:
		if (place.get("offers", []) as Array).has(str(record["id"])):
			out.append(str(place["id"]))
	return out


## How much they lean toward it, at least 1. state holds what is true of
## them now: "low_morale", "thin_purse", "full_purse", "loss", "flawed_kit"
## and "debt" as bools.
static func weight(adventurer: Adventurer, record: Dictionary, tuning: Tuning, state: Dictionary) -> int:
	var weights: Dictionary = record.get("weights", {})
	var total := int(weights.get("base", 0))
	var traits: Dictionary = weights.get("traits", {})
	for trait_name: Variant in traits:
		total += roundi(float(adventurer.temperament(str(trait_name), tuning) - 50) * float(traits[trait_name]) / 50.0)
	var classes: Dictionary = weights.get("classes", {})
	for cls: Variant in classes:
		if is_of_class(adventurer.adventurer_class, str(cls)):
			total += int(classes[cls])
	for key: String in STATES:
		if weights.has(key) and bool(state.get(key, false)):
			total += int(weights[key])
	return maxi(1, total)


## Whether a class is of the name a weight leans on: the class itself, or
## "martial" or "caster".
static func is_of_class(cls: String, named: String) -> bool:
	match named:
		"martial":
			return ClassRoles.is_martial(cls)
		"caster":
			return Rooms.CASTERS.has(cls)
	return cls == named


# --- Checking the records ------------------------------------------------------------


## Every problem with data/town/activities.json and the places' offers, in
## plain words for whoever wrote them.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	if data.town_activities.is_empty():
		return problems
	var seen := {}
	var staying := 0
	for record: Variant in all(data):
		if not record is Dictionary:
			problems.append("activities.json lists something that is not an activity.")
			continue
		var label := str((record as Dictionary).get("id", "?"))
		if seen.has(label):
			problems.append("Activity id %s is used twice." % label)
		seen[label] = true
		if bool(record.get("stay_in", false)):
			staying += 1
		problems.append_array(_record_problems(data, record, label))
	if staying != 1:
		problems.append("Exactly one activity must be staying in (\"stay_in\": true); %d are." % staying)
	problems.append_array(_offer_problems(data, seen))
	for sheet: Dictionary in data.adventurers:
		problems.append_array(taste_problems(sheet.get("downtime", {}), seen, "Adventurer %s" % sheet.get("id", "?")))
	return problems


## A sheet's "downtime": {"likes": [activity ids], "avoids": [...]}, each an
## activity that is chosen.
static func taste_problems(tastes: Variant, known: Dictionary, label: String) -> Array[String]:
	var problems: Array[String] = []
	if not tastes is Dictionary:
		return ["%s's downtime is {\"likes\", \"avoids\"}." % label]
	for key: Variant in tastes:
		if not ["likes", "avoids"].has(str(key)) or not tastes[key] is Array:
			problems.append("%s's downtime is {\"likes\", \"avoids\"}, each a list of activities." % label)
			continue
		for activity: Variant in tastes[key]:
			if not known.has(str(activity)):
				problems.append("%s %s %s, which is no activity." % [label, key, activity])
	return problems


static func _record_problems(data: GameData, record: Dictionary, label: String) -> Array[String]:
	var problems: Array[String] = []
	for field: String in REQUIRED:
		if not record.has(field):
			problems.append("Activity %s is missing %s." % [label, field])
	for field: Variant in record:
		if not FIELDS.has(str(field)):
			problems.append("Activity %s has an unknown field, %s." % [label, field])
	if str(record.get("name", "")).is_empty():
		problems.append("Activity %s needs a name." % label)
	for at: Variant in record.get("at", []):
		if data.place_def(str(at)).is_empty() and not Places.KINDS.has(str(at)):
			problems.append("Activity %s is done at %s, which is neither a place nor a kind of place." % [label, at])
	for time: Variant in record.get("when", []):
		if not WHEN.has(str(time)):
			problems.append("Activity %s is done at %s; an activity is done by day, of an evening, or both." % [label, time])
	if bool(record.get("chosen", false)) and ((record.get("when", []) as Array).is_empty() or (record.get("at", []) as Array).is_empty()):
		problems.append("Activity %s is chosen, so it needs a time and a place." % label)
	var needs: Variant = record.get("needs", {})
	if needs is Dictionary:
		for need: Variant in needs:
			if not NEEDS.has(str(need)):
				problems.append("Activity %s needs %s; a need is one of %s." % [label, need, ", ".join(NEEDS)])
			elif str(need) == "coin" and (not needs[need] is float or int(needs[need]) < 1):
				problems.append("Activity %s needs coin: a number of copper, at least 1." % label)
		var cost := -int((record.get("effects", {}) as Dictionary).get("coin", 0))
		if (needs as Dictionary).has("coin") and int(needs["coin"]) < cost:
			problems.append("Activity %s spends %d copper but needs only %d." % [label, cost, int(needs["coin"])])
	if record.has("with") and not WITH.has(str(record["with"])):
		problems.append("Activity %s is done with %s; with is one of %s." % [label, record["with"], ", ".join(WITH)])
	problems.append_array(_weight_problems(data, record, label))
	problems.append_array(_effect_problems(record, label))
	problems.append_array(_outcome_problems(data, record, label))
	var advice: Variant = record.get("advice", {})
	if not advice is Dictionary:
		problems.append("Activity %s: advice is {\"for\", \"against\", \"hard\"}." % label)
	else:
		for key: Variant in advice:
			if not ["for", "against", "hard"].has(str(key)) or not advice[key] is bool:
				problems.append("Activity %s: advice is {\"for\", \"against\", \"hard\"}, each true or false." % label)
	return problems


static func _weight_problems(data: GameData, record: Dictionary, label: String) -> Array[String]:
	var problems: Array[String] = []
	var weights: Variant = record.get("weights", {})
	if not weights is Dictionary or not (weights as Dictionary).has("base"):
		problems.append("Activity %s needs weights with a base." % label)
		return problems
	for key: Variant in weights:
		if key == "traits":
			for trait_name: Variant in weights[key]:
				if not TRAITS.has(str(trait_name)):
					problems.append("Activity %s leans on %s, which is no trait of temperament." % [label, trait_name])
		elif key == "classes":
			for cls: Variant in weights[key]:
				if not CLASS_GROUPS.has(str(cls)) and not data.classes.has(str(cls)):
					problems.append("Activity %s leans on %s, which is no class." % [label, cls])
		elif key != "base" and not STATES.has(str(key)):
			problems.append("Activity %s's weights lean on %s; a weight leans on base, traits, classes or %s." % [
				label, key, ", ".join(STATES)])
	return problems


static func _effect_problems(record: Dictionary, label: String) -> Array[String]:
	var problems: Array[String] = []
	var effects: Variant = record.get("effects", {})
	if not effects is Dictionary:
		return ["Activity %s: effects is an object." % label]
	for key: Variant in effects:
		if not EFFECTS.has(str(key)):
			problems.append("Activity %s has an effect %s; an effect is one of %s." % [label, key, ", ".join(EFFECTS)])
	var fatigue: Variant = (effects as Dictionary).get("fatigue", 0)
	if not (fatigue is float or fatigue is int) and not ["work", "rest"].has(str(fatigue)):
		problems.append("Activity %s: fatigue is a number, \"work\" or \"rest\"." % label)
	if (effects as Dictionary).has("train") and not ["yard", "magic"].has(str(effects["train"])):
		problems.append("Activity %s trains toward the yard or the Magic Room." % label)
	return problems


static func _outcome_problems(data: GameData, record: Dictionary, label: String) -> Array[String]:
	var problems: Array[String] = []
	for outcome: Variant in record.get("outcomes", []):
		if not outcome is Dictionary:
			problems.append("Activity %s has an outcome that is not {\"id\", \"event\", \"chance\"}." % label)
			continue
		var event := str((outcome as Dictionary).get("event", ""))
		if not OUTCOME_EVENTS.has(event) or not EventLog.TYPES.has(event):
			problems.append("Activity %s has an outcome %s, which no outcome writes." % [label, event])
		var chance: Variant = (outcome as Dictionary).get("chance", 0)
		if not chance is float or float(chance) <= 0.0:
			problems.append("Activity %s's outcome %s needs a chance above 0." % [label, event])
		if (outcome as Dictionary).has("condition") and data.condition_def(str(outcome["condition"])).is_empty():
			problems.append("Activity %s's outcome %s hurts with %s, which is no condition." % [label, event, outcome["condition"]])
	return problems


## Every place's offers name an activity, and a place offers exactly the
## activities whose "at" names it or its kind.
static func _offer_problems(data: GameData, known: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	for place: Dictionary in data.places:
		var offers: Array = place.get("offers", [])
		for offered: Variant in offers:
			if not known.has(str(offered)):
				problems.append("Place %s offers %s, which is no activity." % [place["id"], offered])
		for record: Dictionary in all(data):
			var at: Array = record.get("at", [])
			var named := at.has(str(place["id"])) or at.has(str(place["kind"]))
			if named != offers.has(str(record["id"])):
				problems.append("Place %s %s %s, but the activity's \"at\" %s." % [place["id"],
					"does not offer" if named else "offers", record["id"], "names it" if named else "does not"])
	return problems
