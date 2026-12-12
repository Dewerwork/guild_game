class_name Story
extends RefCounted
## One character's story beat, played at the desk. Runs data/dialog/story.json.
##
## A beat lives in its character's sheet, under "arc":
##   {"id", "title", "text" (the beat in words, for the design sheet),
##    "when": {condition: value, ...}      all must hold for it to happen
##    "with": "<other id>"                 someone else in the scene, optional
##    "opening": [line, ...]               what is said first
##    "branches": [{"when", "lines", "effects"}, ...]   the first that holds plays
##    "choices": [{"text", "reply": [line, ...], "effects"}, ...]   up to three
##    "effects": {...}}                    applied when the beat happens
## A line is {"speaker": "self" | "other" | "narrator", "text"}.
##
## A beat with choices brings them to the desk to have a word; the clerk
## answers in their file's chat. A beat without choices arrives as a notice.
## The Simulation decides when a beat happens and applies its effects; this
## context only says the lines and records the choice.

## What a beat may wait for. See Simulation._beat_holds().
const CONDITIONS: Array[String] = [
	"fund_at_least", "completed_quests_at_least", "loyalty_at_least", "loyalty_below", "morale_at_least",
	"morale_below", "rank_at_least", "filed_as", "not_filed_as", "days_signed_at_least", "after_beat",
	"quests_with", "in_hall_with", "debrief_tag", "debrief_hidden", "debrief_completed", "debrief_self_hurt",
	"debrief_others_hurt", "debrief_badly_hurt", "debrief_with", "roster_death", "board_quest", "flag", "not_flag",
	"kit_unfixed",
	# How they stand with someone (see Relations): {"with": id, "kind"}, {"with", "romance"}, {"with", "value"}.
	"kind_with", "romance_with", "liking_at_least_for", "liking_below_for", "married", "in_feud", "grieving",
]
## What a beat may do. See Simulation._apply_story_effects().
const EFFECTS: Array[String] = [
	"loyalty", "morale", "trust", "liking", "flag", "clear_flag", "rest_days", "leave", "fix_kit", "refile", "fund",
	"sends_home_percent", "fund_closed", "fund_add", "desk_pays", "chemistry", "temperament", "masks_morale",
	"dreads_remove", "other",
	# {"with": id, "liking", "trust", "respect", "attraction"}: how they feel about someone, one way or both.
	"relation", "relation_both",
]
## Flags the game itself reads.
##   solo_only    they refuse to go out with anyone else
##   kit_willing  they agree to have their kit seen to, whatever their loyalty
const GAME_FLAGS: Array[String] = ["solo_only", "kit_willing"]
const SPEAKERS: Array[String] = ["self", "other", "narrator"]
const MAX_CHOICES := 3

const SPEC := {
	"public": ["has_choice"],
	"private": [],
	"effects": ["play", "pick"],
	"lookups": ["first_choice", "second_choice", "third_choice"],
	"public_lookups": ["first_choice", "second_choice", "third_choice"],
	"speakers": ["clerk", "adventurer", "other", "narrator"],
	"end_reasons": ["done"],
	"required_choices": ["choice_1"],
	"notes": false,
	"patience_costs": "",
}

var data: GameData
var adventurer: Adventurer
var other: Adventurer
var beat: Dictionary
var conversation: Conversation


func _init(game_data: GameData, who: Adventurer, beat_def: Dictionary, talk: Conversation, with_who: Adventurer = null) -> void:
	data = game_data
	adventurer = who
	beat = beat_def
	conversation = talk
	other = with_who


func spec() -> Dictionary:
	return SPEC


func speaker_name(role: String) -> String:
	match role:
		"clerk":
			return "You"
		"adventurer":
			return adventurer.name
		"other":
			return other.name if other != null else ""
	return ""


## A beat from a sheet's arc by its id, or {}. With turns (GameData.turns),
## one of their turning points too.
static func beat_of(sheet: Dictionary, beat_id: String, turns: Array[Dictionary] = []) -> Dictionary:
	for entry: Variant in sheet.get("arc", []):
		if entry is Dictionary and str((entry as Dictionary).get("id", "")) == beat_id:
			return entry
	for turn: Dictionary in turns:
		if str(turn.get("id", "")) == beat_id and str(turn.get("who", "")) == str(sheet.get("id", "")):
			return turn
	return {}


## The lines a beat opens with, then those of the branch it took.
static func opening_lines(beat_def: Dictionary, branch: int) -> Array:
	var out: Array = (beat_def.get("opening", []) as Array).duplicate()
	var branches: Array = beat_def.get("branches", [])
	if branch >= 0 and branch < branches.size():
		out.append_array((branches[branch] as Dictionary).get("lines", []))
	return out


static func role_of(speaker: String) -> String:
	return "adventurer" if speaker == "self" else speaker


# --- Conditions --------------------------------------------------------------


## {"has_choice": n}: true if the beat has an nth choice.
func pred_has_choice(arg: Variant) -> bool:
	return (beat.get("choices", []) as Array).size() >= int(arg)


# --- Effects -------------------------------------------------------------------


## {"play": "opening" | "reply"}: says the opening (and branch) lines, or the
## reply to the choice picked.
func eff_play(arg: Variant) -> void:
	var lines: Array = []
	if str(arg) == "opening":
		lines = opening_lines(beat, adventurer.story_branch)
	elif adventurer.story_pick >= 0:
		lines = ((beat.get("choices", []) as Array)[adventurer.story_pick] as Dictionary).get("reply", [])
	for line: Variant in lines:
		conversation.say(role_of(str(line["speaker"])), str(line["text"]), self)


## {"pick": n}: the clerk said the nth choice.
func eff_pick(arg: Variant) -> void:
	adventurer.story_pick = int(arg) - 1


# --- Values ------------------------------------------------------------------------


func lookup_first_choice() -> String:
	return _choice_text(0)


func lookup_second_choice() -> String:
	return _choice_text(1)


func lookup_third_choice() -> String:
	return _choice_text(2)


func _choice_text(index: int) -> String:
	var choices: Array = beat.get("choices", [])
	return str((choices[index] as Dictionary).get("text", "")) if index < choices.size() else ""


# --- Checking a sheet's arc -------------------------------------------------------


static func validate(label: String, def: Dictionary, game_data: GameData, ids: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var seen := {}
	for entry: Variant in def.get("arc", []):
		if not entry is Dictionary or str((entry as Dictionary).get("id", "")).is_empty():
			problems.append("Cast member %s has a story beat with no id." % label)
			continue
		var beat_def := entry as Dictionary
		var where := "Cast member %s's beat %s" % [label, beat_def["id"]]
		if seen.has(beat_def["id"]):
			problems.append("%s is listed twice." % where)
		seen[beat_def["id"]] = true
		var with_id := str(beat_def.get("with", ""))
		if not with_id.is_empty() and not ids.has(with_id):
			problems.append("%s is with unknown adventurer %s." % [where, with_id])
		problems.append_array(_validate_conditions(where, beat_def.get("when", {}), game_data, ids, def))
		problems.append_array(_validate_lines(where, beat_def.get("opening", []), with_id))
		problems.append_array(_validate_effects(where, beat_def.get("effects", {}), game_data, ids, with_id))
		for branch: Variant in beat_def.get("branches", []):
			if not branch is Dictionary:
				problems.append("%s has a branch that is not an object." % where)
				continue
			problems.append_array(_validate_conditions(where, (branch as Dictionary).get("when", {}), game_data, ids, def))
			problems.append_array(_validate_lines(where, branch.get("lines", []), with_id))
			problems.append_array(_validate_effects(where, branch.get("effects", {}), game_data, ids, with_id))
		var choices: Variant = beat_def.get("choices", [])
		if not choices is Array or (choices as Array).size() > MAX_CHOICES:
			problems.append("%s may have at most %d choices." % [where, MAX_CHOICES])
			continue
		for choice: Variant in choices:
			if not choice is Dictionary or str((choice as Dictionary).get("text", "")).strip_edges().is_empty():
				problems.append("%s has a choice with no text." % where)
				continue
			if str(choice["text"]).contains("{"):
				problems.append("%s has a choice with a {placeholder} in it." % where)
			problems.append_array(_validate_lines(where, choice.get("reply", []), with_id))
			problems.append_array(_validate_effects(where, choice.get("effects", {}), game_data, ids, with_id))
		var playable: bool = beat_def.has("when") and str(beat_def["id"]) != "sign_up"
		if playable and (beat_def.get("opening", []) as Array).is_empty():
			problems.append("%s has no opening lines." % where)
	return problems


static func _validate_conditions(where: String, conditions: Variant, game_data: GameData, ids: Dictionary, def: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	if not conditions is Dictionary:
		problems.append("%s has conditions that are not an object." % where)
		return problems
	for key: Variant in conditions:
		var value: Variant = conditions[key]
		match str(key):
			"rank_at_least":
				if not game_data.ranks.has(str(value)):
					problems.append("%s waits for unknown rank %s." % [where, value])
			"filed_as", "not_filed_as":
				if not game_data.classes.has(str(value)):
					problems.append("%s names unknown class %s." % [where, value])
			"debrief_tag", "debrief_hidden":
				if not game_data.tags.has(str(value)):
					problems.append("%s names unknown tag %s." % [where, value])
			"in_hall_with", "debrief_badly_hurt", "debrief_with":
				if not ids.has(str(value)):
					problems.append("%s names unknown adventurer %s." % [where, value])
			"kind_with":
				if not value is Dictionary or not ids.has(str((value as Dictionary).get("with", ""))) \
						or not Relations.KINDS.has(str((value as Dictionary).get("kind", ""))):
					problems.append("%s needs kind_with {\"with\", \"kind\"} naming someone real and a known kind." % where)
			"romance_with":
				if not value is Dictionary or not ids.has(str((value as Dictionary).get("with", ""))) \
						or not Relations.ROMANCES.has(str((value as Dictionary).get("romance", ""))):
					problems.append("%s needs romance_with {\"with\", \"romance\"} naming someone real." % where)
			"liking_at_least_for", "liking_below_for":
				if not value is Dictionary or not ids.has(str((value as Dictionary).get("with", ""))) or not (value as Dictionary).has("value"):
					problems.append("%s needs %s {\"with\", \"value\"} naming someone real." % [where, key])
			"quests_with":
				if not value is Dictionary or not ids.has(str((value as Dictionary).get("id", ""))):
					problems.append("%s needs quests_with {\"id\", \"at_least\"} naming someone real." % where)
			"board_quest":
				if not value is Dictionary or not game_data.tags.has(str((value as Dictionary).get("tag", ""))):
					problems.append("%s needs board_quest {\"tag\", \"distance_at_least\"} with a real tag." % where)
			"after_beat":
				if Story.beat_of(def, str(value)).is_empty():
					problems.append("%s follows unknown beat %s." % [where, value])
			_:
				if not CONDITIONS.has(str(key)):
					problems.append("%s waits for unknown condition %s." % [where, key])
	return problems


static func _validate_lines(where: String, lines: Variant, with_id: String) -> Array[String]:
	var problems: Array[String] = []
	if not lines is Array:
		problems.append("%s has lines that are not a list." % where)
		return problems
	for line: Variant in lines:
		if not line is Dictionary or str((line as Dictionary).get("text", "")).strip_edges().is_empty():
			problems.append("%s has an empty line." % where)
			continue
		var speaker := str(line.get("speaker", ""))
		if not SPEAKERS.has(speaker):
			problems.append("%s has a line from unknown speaker %s." % [where, speaker])
		elif speaker == "other" and with_id.is_empty():
			problems.append("%s has a line from \"other\" but no \"with\"." % where)
		if str(line["text"]).contains("{"):
			problems.append("%s has a line with a {placeholder} in it." % where)
	return problems


static func _validate_effects(where: String, effects: Variant, game_data: GameData, ids: Dictionary, with_id: String) -> Array[String]:
	var problems: Array[String] = []
	if not effects is Dictionary:
		problems.append("%s has effects that are not an object." % where)
		return problems
	for key: Variant in effects:
		var value: Variant = effects[key]
		match str(key):
			"refile":
				if not game_data.classes.has(str(value)):
					problems.append("%s re-files into unknown class %s." % [where, value])
			"chemistry":
				for other_id: Variant in (value as Dictionary if value is Dictionary else {}):
					if not ids.has(str(other_id)):
						problems.append("%s changes chemistry with unknown adventurer %s." % [where, other_id])
			"dreads_remove":
				for tag: Variant in (value as Array if value is Array else []):
					if not game_data.tags.has(str(tag)):
						problems.append("%s removes unknown dread %s." % [where, tag])
			"relation", "relation_both":
				if not value is Dictionary or not ids.has(str((value as Dictionary).get("with", ""))):
					problems.append("%s needs %s {\"with\", ...} naming someone real." % [where, key])
				else:
					for field: Variant in value:
						if str(field) != "with" and not Relations.FIELDS.has(str(field)):
							problems.append("%s moves unknown feeling %s." % [where, field])
			"other":
				if with_id.is_empty():
					problems.append("%s has effects for \"other\" but no \"with\"." % where)
				problems.append_array(_validate_effects(where, value, game_data, ids, ""))
			_:
				if not EFFECTS.has(str(key)):
					problems.append("%s has unknown effect %s." % [where, key])
	return problems
