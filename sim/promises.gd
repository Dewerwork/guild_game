class_name Promises
extends RefCounted
## The promises the clerk can make (TLK-10), from data/talk/promises.json, and
## the checks the simulation runs against what the clerk then does. A promise
## is {"kind", "person", "tag", "until", "made", "words", "event"} on the
## Adventurer who was promised; its terms are hard facts, written once in the
## promise_made event and never misremembered (MEM-12).
##
## Kinds, their terms, and what keeps or breaks them:
##   send_with      a person, days   kept: sent out together in time; broken: sent out without them, or the days run out
##   keep_apart     a person, days   kept: the days run out; broken: sent out together
##   keep_together  their partner    kept: the days run out; broken: one sent without the other, unless hurt, away or dead
##   work_soon      days             kept: sent out in time; broken: the days run out
##   no_tag         a tag, days      kept: the days run out; broken: sent on a quest showing the tag
##   rest           days             kept: the days run out; broken: sent out before

const KINDS: Array[String] = ["send_with", "keep_apart", "keep_together", "work_soon", "no_tag", "rest"]
## What each kind's terms name besides days.
const TERMS := {"send_with": "person", "keep_apart": "person", "keep_together": "person", "work_soon": "", "no_tag": "tag", "rest": ""}
## Kinds kept by the days running out; the rest are broken by it.
const KEPT_BY_TIME: Array[String] = ["keep_apart", "keep_together", "no_tag", "rest"]
const DEF_KEYS: Array[String] = ["label", "clerk", "file", "warning", "days", "about"]


## Checks data/talk/promises.json: every kind, with its words and days between 7 and 28.
static func validate(json: Variant) -> Array[String]:
	var problems: Array[String] = []
	if not json is Dictionary or not (json as Dictionary).get("kinds") is Dictionary:
		return ["data/talk/promises.json has no kinds."]
	var kinds: Dictionary = (json as Dictionary)["kinds"]
	for kind: String in KINDS:
		if not kinds.has(kind):
			problems.append("promises.json has no entry for %s." % kind)
			continue
		var def: Dictionary = kinds[kind]
		for key: Variant in def:
			if not DEF_KEYS.has(str(key)):
				problems.append("promises.json: %s has an unknown field %s." % [kind, key])
		for key: String in ["label", "clerk", "file", "warning"]:
			if not def.get(key) is String:
				problems.append("promises.json: %s needs %s, in words." % [kind, key])
			elif str(def[key]).contains("—") or str(def[key]).contains("–"):
				problems.append("promises.json: %s's %s uses an em or en dash." % [kind, key])
		var days := int(def.get("days", 0))
		if days < 7 or days > 28:
			problems.append("promises.json: %s's days should be between 7 and 28." % kind)
	for kind: Variant in kinds:
		if not KINDS.has(str(kind)):
			problems.append("promises.json names unknown kind %s." % kind)
	return problems


## Fills one of a kind's wordings with the promise's terms.
static func words(def: Dictionary, key: String, values: Dictionary) -> String:
	var out := str(def.get(key, ""))
	for name: String in ["name", "person", "tag", "until"]:
		out = out.replace("{%s}" % name, str(values.get(name, "")))
	return out


## Whether this quest, sent with these members, keeps or breaks a promise
## held by `holder`. Returns "kept", "broken" or "" (nothing yet). `members`
## are the party; `shows_tag` says whether the quest shows the promise's tag.
static func on_dispatch(promise: Dictionary, holder: Adventurer, members: Array, shows_tag: bool, other: Adventurer) -> String:
	var going := members.has(holder)
	var other_going := other != null and members.has(other)
	match str(promise["kind"]):
		"send_with":
			if going:
				return "kept" if other_going else "broken"
			if other_going:
				return "broken"
		"keep_apart":
			if going and other_going:
				return "broken"
		"keep_together":
			if going and not other_going and other != null and _could_go(other):
				return "broken"
			if other_going and not going and _could_go(holder):
				return "broken"
		"work_soon":
			if going:
				return "kept"
		"no_tag":
			if going and shows_tag:
				return "broken"
		"rest":
			if going:
				return "broken"
	return ""


## Fit to go out today: in town, free, and unhurt.
static func _could_go(who: Adventurer) -> bool:
	return who.is_available() and who.condition == Adventurer.Condition.HEALTHY


## What the days running out does to a promise.
static func on_run_out(promise: Dictionary) -> String:
	return "kept" if KEPT_BY_TIME.has(str(promise["kind"])) else "broken"
