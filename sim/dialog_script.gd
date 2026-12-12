class_name DialogScript
extends RefCounted
## One conversation graph, loaded from a JSON file in data/dialog/.
##
## A graph is a set of nodes. Entering a node says its lines, applies its
## effects, then either follows "next" or waits at its "choices". A node with
## neither returns to where the conversation was (the hub, or the node that
## was showing when code interjected). "next" may be "end:<reason>".
##
##   {"start": "greeting", "hub": "hub", "on_out_of_patience": "walk_out",
##    "player": "clerk", "moods": ["Patient", "Restless", "Losing patience"],
##    "nodes": {"<id>": {"say": [<line>], "effects": [<effect>],
##                       "next": "<id>", "choices": [<choice>]}}}
##
## A line is {"speaker", "text", "note"}, {"speaker", "one_of": [{"when", "text", "note"}]},
## or {"speaker", "bank": "<kind>"}: a line the context draws from its line
## bank (see LineBank), for contexts whose SPEC lists the kind under "banks".
## The first one_of entry whose conditions all hold is said; if none hold, nothing is.
## "text" is a string or a list of variants, picked at random. A text of "@name"
## is a list the context looks up. "{name}" is replaced with a looked-up value.
## "note": true means the clerk writes the line down.
##
## A choice is {"id", "text", "once", "requires", "effects", "next", "heading", "silent"}.
## A silent choice is not said aloud: its text is only how the sheet shows it
## ("[Say nothing.]").
## Its text is what the player says; its optional heading groups it on screen.
## Choice ids are unique across the whole graph.
##
## A hub may declare "topics": true, for a context whose SPEC allows topics,
## or "offered" for topics only while the context has some.
## Its choices then also include the context's topics, which the player
## raises with an approach through Conversation.ask(), never choose().
##
## Conditions and effects are single-key dictionaries, such as {"asked": "ask_hands"}
## or {"spend_patience": "question"}.
##
## The hidden-information rule: what the player is offered (a choice's requires
## and its text) may depend only on public state. Only what the other person
## says may depend on private state. validate() checks this.

## Conditions every graph may use. All are public.
const BUILTIN_PREDICATES: Array[String] = ["asked", "not_asked", "flag", "not_flag"]
## Effects every graph may use.
const BUILTIN_EFFECTS: Array[String] = ["flag", "spend_patience"]
const NODE_KEYS: Array[String] = ["say", "effects", "next", "choices", "topics"]
const LINE_KEYS: Array[String] = ["speaker", "text", "one_of", "note", "bank"]
const ENTRY_KEYS: Array[String] = ["when", "text", "note"]
const CHOICE_KEYS: Array[String] = ["id", "text", "once", "requires", "effects", "next", "heading", "silent"]

var id: String = ""
var start: String = ""
var hub: String = ""
## The node entered when patience runs out, or "" if the graph has none.
var on_out_of_patience: String = ""
## The speaker whose lines are the player's choices.
var player: String = "clerk"
## Mood words, calmest first.
var moods: Array[String] = []
## Node id -> the node's Dictionary, as written in the file.
var nodes: Dictionary = {}

var _placeholder := RegEx.create_from_string("\\{([a-z_]+)\\}")


static func from_file(path: String) -> DialogScript:
	var doc: Variant = GameData.read_json(path)
	if not doc is Dictionary:
		push_error("Dialog file %s must hold a JSON object." % path)
		return DialogScript.new()
	return from_dict(doc, path.get_file().get_basename())


static func from_dict(doc: Dictionary, graph_id: String) -> DialogScript:
	var graph := DialogScript.new()
	graph.id = graph_id
	graph.start = str(doc.get("start", ""))
	graph.hub = str(doc.get("hub", ""))
	graph.on_out_of_patience = str(doc.get("on_out_of_patience", ""))
	graph.player = str(doc.get("player", "clerk"))
	var mood_list: Variant = doc.get("moods", [])
	if mood_list is Array:
		for word: Variant in mood_list:
			graph.moods.append(str(word))
	var node_doc: Variant = doc.get("nodes", {})
	if node_doc is Dictionary:
		graph.nodes = node_doc
	return graph


func has_node_id(node_id: String) -> bool:
	return nodes.has(node_id)


func node(node_id: String) -> Dictionary:
	var found: Variant = nodes.get(node_id, {})
	return found if found is Dictionary else {}


## The names of the {placeholders} in a piece of text.
func placeholders(text: String) -> Array[String]:
	var out: Array[String] = []
	for found: RegExMatch in _placeholder.search_all(text):
		out.append(found.get_string(1))
	return out


## Checks the graph against a context's SPEC:
##   {"public": [...], "private": [...], "effects": [...], "lookups": [...],
##    "public_lookups": [...], "speakers": [...], "end_reasons": [...],
##    "required_choices": [...], "notes": bool, "patience_costs": "tuning.path"}
## Returns the problems found, in words.
func validate(spec: Dictionary, tuning: Tuning = null) -> Array[String]:
	var problems: Array[String] = []
	var where := "Dialog %s" % id
	if nodes.is_empty():
		problems.append("%s has no nodes." % where)
		return problems
	for field: String in ["start", "hub"]:
		var target: String = start if field == "start" else hub
		if not nodes.has(target):
			problems.append("%s: %s node \"%s\" does not exist." % [where, field, target])
	if not on_out_of_patience.is_empty() and not nodes.has(on_out_of_patience):
		problems.append("%s: on_out_of_patience node \"%s\" does not exist." % [where, on_out_of_patience])
	var speakers: Array = spec.get("speakers", [])
	if not speakers.has(player):
		problems.append("%s: the player speaker \"%s\" is not a known speaker." % [where, player])

	var choice_ids: Dictionary = {}
	for node_id: Variant in nodes:
		var here := "%s node %s" % [where, node_id]
		var value: Variant = nodes[node_id]
		if not value is Dictionary:
			problems.append("%s is not an object." % here)
			continue
		var node_dict: Dictionary = value
		for key: Variant in node_dict:
			if not NODE_KEYS.has(str(key)):
				problems.append("%s has an unknown field \"%s\"." % [here, key])
		if node_dict.has("next") and node_dict.has("choices"):
			problems.append("%s has both next and choices." % here)
		if node_dict.has("topics"):
			if not spec.get("topics", false):
				problems.append("%s offers topics, but this kind of conversation has none." % here)
			if not node_dict.has("choices"):
				problems.append("%s offers topics but has no choices of its own." % here)
			var topics: Variant = node_dict["topics"]
			if not (topics is bool or (topics is String and topics == Conversation.OFFERED)):
				problems.append("%s has topics \"%s\"; it is true, or \"%s\" for topics only while the client has some." % [
					here, topics, Conversation.OFFERED])
		if node_dict.has("next"):
			_check_next(str(node_dict["next"]), here, spec, problems)
		_check_lines(node_dict.get("say", []), here, spec, problems)
		_check_effects(node_dict.get("effects", []), here, spec, tuning, problems)
		var choices: Variant = node_dict.get("choices", [])
		if not choices is Array:
			problems.append("%s: choices must be a list." % here)
			continue
		for choice: Variant in choices:
			if not choice is Dictionary:
				problems.append("%s has a choice that is not an object." % here)
				continue
			var choice_dict: Dictionary = choice
			var choice_id := str(choice_dict.get("id", ""))
			var at := "%s choice %s" % [here, choice_id]
			if choice_id.is_empty():
				problems.append("%s has a choice with no id." % here)
			elif choice_ids.has(choice_id):
				problems.append("%s: choice id %s is used twice." % [where, choice_id])
			choice_ids[choice_id] = true
			for key: Variant in choice_dict:
				if not CHOICE_KEYS.has(str(key)):
					problems.append("%s has an unknown field \"%s\"." % [at, key])
			if choice_dict.has("heading") and not choice_dict["heading"] is String:
				problems.append("%s has a heading that is not a string." % at)
			if not choice_dict.get("text") is String or str(choice_dict["text"]).is_empty():
				problems.append("%s needs its text as one string." % at)
			else:
				for name: String in placeholders(str(choice_dict["text"])):
					if not (spec.get("public_lookups", []) as Array).has(name):
						problems.append("%s shows {%s}, which is not a public value." % [at, name])
			_check_conditions(choice_dict.get("requires", []), at, spec, true, problems)
			_check_effects(choice_dict.get("effects", []), at, spec, tuning, problems)
			if not choice_dict.has("next"):
				problems.append("%s has no next." % at)
			else:
				_check_next(str(choice_dict["next"]), at, spec, problems)
	for required: Variant in spec.get("required_choices", []):
		if not choice_ids.has(str(required)):
			problems.append("%s is missing the choice %s, which the game relies on." % [where, required])
	return problems


func _check_next(target: String, here: String, spec: Dictionary, problems: Array[String]) -> void:
	if target.begins_with("end:"):
		var reason := target.trim_prefix("end:")
		if not (spec.get("end_reasons", []) as Array).has(reason):
			problems.append("%s ends with unknown reason \"%s\"." % [here, reason])
	elif not nodes.has(target):
		problems.append("%s goes to \"%s\", which does not exist." % [here, target])


func _check_lines(lines: Variant, here: String, spec: Dictionary, problems: Array[String]) -> void:
	if not lines is Array:
		problems.append("%s: say must be a list." % here)
		return
	for line: Variant in lines:
		if not line is Dictionary:
			problems.append("%s has a line that is not an object." % here)
			continue
		var line_dict: Dictionary = line
		for key: Variant in line_dict:
			if not LINE_KEYS.has(str(key)):
				problems.append("%s has a line with an unknown field \"%s\". Lines carry no effects." % [here, key])
		var speaker := str(line_dict.get("speaker", ""))
		if not (spec.get("speakers", []) as Array).has(speaker):
			problems.append("%s has a line for unknown speaker \"%s\"." % [here, speaker])
		var sources := int(line_dict.has("text")) + int(line_dict.has("one_of")) + int(line_dict.has("bank"))
		if sources != 1:
			problems.append("%s has a line that needs exactly one of text, one_of and bank." % here)
		if line_dict.has("bank") and not (spec.get("banks", []) as Array).has(str(line_dict["bank"])):
			problems.append("%s draws a line from \"%s\", which this conversation's bank does not have." % [here, line_dict["bank"]])
		if line_dict.has("note"):
			_check_note(here, spec, problems)
		if line_dict.has("text"):
			_check_text(line_dict["text"], here, spec, problems)
		if line_dict.has("one_of"):
			var entries: Variant = line_dict["one_of"]
			if not entries is Array or (entries as Array).is_empty():
				problems.append("%s has a one_of that is not a list of entries." % here)
				continue
			for entry: Variant in entries:
				if not entry is Dictionary:
					problems.append("%s has a one_of entry that is not an object." % here)
					continue
				var entry_dict: Dictionary = entry
				for key: Variant in entry_dict:
					if not ENTRY_KEYS.has(str(key)):
						problems.append("%s has a one_of entry with an unknown field \"%s\"." % [here, key])
				if entry_dict.has("note"):
					_check_note(here, spec, problems)
				_check_conditions(entry_dict.get("when", []), here, spec, false, problems)
				if not entry_dict.has("text"):
					problems.append("%s has a one_of entry with no text." % here)
				else:
					_check_text(entry_dict["text"], here, spec, problems)


func _check_note(here: String, spec: Dictionary, problems: Array[String]) -> void:
	if not spec.get("notes", false):
		problems.append("%s writes a note, but this kind of conversation keeps none." % here)


func _check_text(text: Variant, here: String, spec: Dictionary, problems: Array[String]) -> void:
	var variants: Array = []
	if text is String:
		variants = [text]
	elif text is Array:
		variants = text
	else:
		problems.append("%s has text that is neither a string nor a list." % here)
		return
	if variants.is_empty():
		problems.append("%s has an empty list of text." % here)
	var lookups: Array = spec.get("lookups", [])
	for variant: Variant in variants:
		var words := str(variant)
		if words.strip_edges().is_empty():
			problems.append("%s has an empty line." % here)
		if words.begins_with("@") and not lookups.has(words.trim_prefix("@")):
			problems.append("%s says \"%s\", which is not a known list." % [here, words])
		for name: String in placeholders(words):
			if not lookups.has(name):
				problems.append("%s uses {%s}, which is not a known value." % [here, name])


func _check_conditions(conditions: Variant, here: String, spec: Dictionary, public_only: bool, problems: Array[String]) -> void:
	if not conditions is Array:
		problems.append("%s: conditions must be a list." % here)
		return
	var public: Array = spec.get("public", [])
	var private: Array = spec.get("private", [])
	for condition: Variant in conditions:
		if not condition is Dictionary or (condition as Dictionary).size() != 1:
			problems.append("%s has a condition that is not a one-key object." % here)
			continue
		var name := str((condition as Dictionary).keys()[0])
		if BUILTIN_PREDICATES.has(name) or public.has(name):
			continue
		if private.has(name):
			if public_only:
				problems.append("%s requires \"%s\", which is private. What the player is offered may depend only on public state." % [here, name])
			continue
		problems.append("%s uses unknown condition \"%s\"." % [here, name])


func _check_effects(effects: Variant, here: String, spec: Dictionary, tuning: Tuning, problems: Array[String]) -> void:
	if not effects is Array:
		problems.append("%s: effects must be a list." % here)
		return
	var known: Array = spec.get("effects", [])
	for effect: Variant in effects:
		if not effect is Dictionary or (effect as Dictionary).size() != 1:
			problems.append("%s has an effect that is not a one-key object." % here)
			continue
		var name := str((effect as Dictionary).keys()[0])
		if name == "spend_patience":
			var cost_path := "%s.%s" % [spec.get("patience_costs", ""), (effect as Dictionary)[name]]
			if str(spec.get("patience_costs", "")).is_empty():
				problems.append("%s spends patience, but this kind of conversation has none." % here)
			elif tuning != null and not tuning.has(cost_path):
				problems.append("%s spends patience on \"%s\", but tuning has no %s." % [here, (effect as Dictionary)[name], cost_path])
		elif not BUILTIN_EFFECTS.has(name) and not known.has(name):
			problems.append("%s uses unknown effect \"%s\"." % [here, name])
