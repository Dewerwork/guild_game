class_name Conversation
extends RefCounted
## One conversation as it happens: where it is in its graph, what has been
## said, what the player has asked, and how much patience is left.
##
## The graph is data (DialogScript). Anything particular to one kind of
## conversation comes from a context object, which the caller passes in with
## each call. A context provides:
##   spec() -> Dictionary                      what the graph may use (see DialogScript.validate)
##   pred_<name>(arg) -> bool                  a condition
##   eff_<name>(arg) -> void                   an effect
##   lookup_<name>() -> Variant                a {value}, or an Array for an @list
##   patience_cost(name: String) -> int        only if the graph spends patience
##   note(text: String) -> void                only if the graph writes notes
##   speaker_name(role: String) -> String      the name shown beside a line
##   bank_line(kind: String) -> Dictionary     only if the graph draws lines from a bank:
##                                             {"text", "line_id", "aside", "refs"}, or {}
## A context whose hub offers topics also provides:
##   topic_choices() -> Array                  [{"id", "text", "heading", ...}], public state only
##   clerk_line(topic_id, approach) -> String  what the clerk says to raise it
##   answer(topic_id, approach) -> Array       the lines said in reply, like bank_line's
##   talked_out() -> bool                      true once they have no patience left
## and may provide offers(topic_id) -> bool, for topics built from a choice's
## picks rather than listed whole. A hub's "topics" is true for topics always,
## or "offered" for topics only while topic_choices() has some (a plot
## client's questions at the intake; plot P4 brief, 7.1). An empty clerk's
## line is not said. A context may also provide
##   more_choices(node_id) -> Array            choices built in code for a node,
##                                             shaped as the graph's, put before
##                                             the node's last choice
##
## Each conversation has its own random number generator, seeded from its
## key, so talking never moves the simulation's main rolls.

## Guards against a graph whose nodes chain into a loop.
const MAX_STEPS := 64
## A hub's "topics" for topics only while the context offers some.
const OFFERED := "offered"

var key: String = ""
var graph: DialogScript
var started: bool = false
## The node whose choices are showing.
var node_id: String = ""
## Every line said, in order: {"speaker": role, "name": shown name, "text": words},
## and, for a line from a line bank, "line_id", "aside" and "refs"; for a lie
## (Honesty), "lie": true, never shown, and "mark": how it shows, if caught.
var transcript: Array[Dictionary] = []
## Ids of the choices the player has picked, in order, without repeats.
var asked: Array[String] = []
var flags: Array[String] = []
## -1 for a conversation without patience.
var patience: int = -1
var patience_start: int = -1
var ended: bool = false
var end_reason: String = ""
var rng := RandomNumberGenerator.new()

## For tools only (tools/transcript_dump.gd): called with the conversation's
## key and each line as it is said. Never set in play; it is told what was
## said and changes nothing.
static var listener: Callable = Callable()


func _init(dialog: DialogScript, conversation_key: String, seed_text: String, starting_patience: int = -1) -> void:
	graph = dialog
	key = conversation_key
	rng.seed = seed_text.hash()
	patience = starting_patience
	patience_start = starting_patience


## Says the opening lines and stops at the first choices. start_at begins at
## another node than the graph's start.
func start(ctx: Object, start_at: String = "") -> void:
	if started:
		return
	started = true
	_run(graph.start if start_at.is_empty() else start_at, ctx, graph.hub)


func is_open() -> bool:
	return started and not ended


## The choices on offer now: [{"id", "text"}]. Uses public state only.
func choices(ctx: Object) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_open():
		return out
	for choice: Dictionary in _choice_defs(ctx):
		var choice_id := str(choice["id"])
		if choice.get("once", false) and asked.has(choice_id):
			continue
		if not _check(choice.get("requires", []), ctx, true):
			continue
		var shown := {"id": choice_id, "text": _fill(str(choice["text"]), ctx, true)}
		if choice.has("heading"):
			shown["heading"] = str(choice["heading"])
		out.append(shown)
	if has_topics(ctx):
		var topics: Array = ctx.call("topic_choices")
		var graph_choices := out.duplicate()
		out.clear()
		for topic: Variant in topics:
			out.append(topic)
		out.append_array(graph_choices)
	return out


## True if the choices showing now include the context's topics: always at
## a node whose topics is true, and while the context offers some at one whose
## topics is "offered".
func has_topics(ctx: Object = null) -> bool:
	if not is_open():
		return false
	var topics: Variant = graph.node(node_id).get("topics", false)
	if topics is String:
		return topics == OFFERED and ctx != null and not (ctx.call("topic_choices") as Array).is_empty()
	return topics is bool and topics


## The player raises a topic with an approach: the clerk says it, and the
## context answers. Returns false if the topic is not on offer. If that left
## them with no patience, they excuse themselves (the graph's on_out_of_patience).
func ask(topic_id: String, approach: String, ctx: Object) -> bool:
	if not has_topics(ctx):
		return false
	var offered := false
	if ctx.has_method("offers"):
		offered = bool(ctx.call("offers", topic_id))
	else:
		for topic: Variant in ctx.call("topic_choices"):
			if str((topic as Dictionary)["id"]) == topic_id:
				offered = true
	if not offered:
		return false
	var raised := str(ctx.call("clerk_line", topic_id, approach))
	if not raised.is_empty():
		say(graph.player, raised, ctx)
	for line: Variant in ctx.call("answer", topic_id, approach):
		var said: Dictionary = line
		say(str(said.get("speaker", "")), str(said["text"]), ctx, said)
	if bool(ctx.call("talked_out")) and not graph.on_out_of_patience.is_empty():
		_run(graph.on_out_of_patience, ctx, node_id)
	return true


func has_choice(choice_id: String, ctx: Object) -> bool:
	for choice: Dictionary in choices(ctx):
		if choice["id"] == choice_id:
			return true
	return false


## The player says one of the choices on offer. Returns false if it is not on
## offer. Topics are raised through ask(), never here.
func choose(choice_id: String, ctx: Object) -> bool:
	if not has_choice(choice_id, ctx):
		return false
	var picked: Dictionary = {}
	for choice: Dictionary in _choice_defs(ctx):
		if str(choice["id"]) == choice_id:
			picked = choice
			break
	if picked.is_empty():
		return false
	if not asked.has(choice_id):
		asked.append(choice_id)
	if not bool(picked.get("silent", false)):
		say(graph.player, _fill(str(picked["text"]), ctx, true), ctx)
	_apply(picked.get("effects", []), ctx)
	if ended:
		return true
	_run(str(picked["next"]), ctx, graph.hub)
	return true


## Code steps in: runs a node, then comes back to the choices that were showing.
func interject(target: String, ctx: Object) -> void:
	if not is_open():
		return
	_run(target, ctx, node_id)


## Ends the conversation from code, with no more lines.
func finish(reason: String) -> void:
	ended = true
	end_reason = reason


func say(speaker: String, text: String, ctx: Object, extra: Dictionary = {}) -> void:
	var entry := {"speaker": speaker, "name": str(ctx.call("speaker_name", speaker)), "text": text}
	for key: String in ["line_id", "aside", "refs", "lie", "mark"]:
		if extra.has(key):
			entry[key] = extra[key].duplicate(true) if extra[key] is Dictionary else extra[key]
	transcript.append(entry)
	if listener.is_valid():
		listener.call(key, entry)


func has_patience() -> bool:
	return patience_start >= 0


func spend_patience(amount: int) -> void:
	if has_patience():
		patience = maxi(0, patience - amount)


## The mood word for the patience left, or "" for a conversation without patience.
## At or above restless_percent of the starting patience is the calmest word.
func mood(restless_percent: int, losing_percent: int) -> String:
	if not has_patience() or graph.moods.is_empty() or patience_start <= 0:
		return ""
	var percent := 100.0 * float(patience) / float(patience_start)
	var index := 2
	if percent >= restless_percent:
		index = 0
	elif percent >= losing_percent:
		index = 1
	return graph.moods[mini(index, graph.moods.size() - 1)]


## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"key": "meta", "graph": "content", "started": "temporary", "node_id": "temporary", "transcript": "clerk",
	"asked": "temporary", "flags": "temporary", "patience": "temporary", "patience_start": "temporary", "ended": "then",
	"end_reason": "then", "rng": "meta",
}
## The variables a save leaves out, and why (SaveState).
const SAVE_SKIP := {
	"graph": "content; saved by name as graph_id (save_extra)",
}
## The variables that hold other objects (SaveState).
const SAVE_OBJECTS := {"rng": "RandomNumberGenerator"}


func snapshot() -> Dictionary:
	return SaveState.write(self)


## Which dialogue it runs, by name: the graph itself is content.
func save_extra() -> Dictionary:
	return {"graph_id": graph.id if graph != null else ""}


# --- Walking the graph -------------------------------------------------------


func _choice_defs(ctx: Object = null) -> Array:
	var defs: Variant = graph.node(node_id).get("choices", [])
	var out: Array = defs if defs is Array else []
	if ctx == null or not ctx.has_method("more_choices") or out.is_empty():
		return out
	var more: Array = ctx.call("more_choices", node_id)
	if more.is_empty():
		return out
	var all := out.slice(0, out.size() - 1)
	all.append_array(more)
	all.append(out.back())
	return all


## Enters target, follows "next" until it reaches choices, an end, or a node
## with neither (which returns to resume).
func _run(target: String, ctx: Object, resume: String) -> void:
	var current := target
	for step: int in range(MAX_STEPS):
		if current.begins_with("end:"):
			finish(current.trim_prefix("end:"))
			return
		var here := graph.node(current)
		if here.is_empty():
			push_error("Dialog %s has no node %s." % [graph.id, current])
			node_id = resume
			return
		_say(here.get("say", []), ctx)
		_apply(here.get("effects", []), ctx)
		if ended:
			return
		if _out_of_patience() and current != graph.on_out_of_patience and not graph.on_out_of_patience.is_empty():
			current = graph.on_out_of_patience
			continue
		if here.has("next"):
			current = str(here["next"])
			continue
		node_id = current if here.has("choices") else resume
		return
	push_error("Dialog %s went round more than %d nodes without stopping." % [graph.id, MAX_STEPS])


func _out_of_patience() -> bool:
	return has_patience() and patience <= 0


func _say(lines: Variant, ctx: Object) -> void:
	if not lines is Array:
		return
	for line: Variant in lines:
		var line_dict: Dictionary = line
		var speaker := str(line_dict.get("speaker", ""))
		if line_dict.has("bank"):
			var drawn: Dictionary = ctx.call("bank_line", str(line_dict["bank"]))
			if not drawn.is_empty() and not str(drawn.get("text", "")).is_empty():
				say(speaker, str(drawn["text"]), ctx, drawn)
			continue
		var note := bool(line_dict.get("note", false))
		var text_value: Variant = line_dict.get("text", "")
		if line_dict.has("one_of"):
			var picked: Dictionary = {}
			for entry: Variant in line_dict["one_of"]:
				if _check((entry as Dictionary).get("when", []), ctx, false):
					picked = entry
					break
			if picked.is_empty():
				continue
			text_value = picked.get("text", "")
			note = note or bool(picked.get("note", false))
		var text := _resolve(text_value, ctx)
		if text.is_empty():
			continue
		say(speaker, text, ctx)
		if note:
			ctx.call("note", text)


## Picks a variant, looks up an @list, and fills the {placeholders}.
func _resolve(text_value: Variant, ctx: Object) -> String:
	var text := ""
	if text_value is Array:
		var variants: Array = text_value
		if variants.is_empty():
			return ""
		text = str(variants[rng.randi_range(0, variants.size() - 1)])
	else:
		text = str(text_value)
	if text.begins_with("@"):
		var found: Variant = ctx.call("lookup_" + text.trim_prefix("@"))
		var pool: Array = found if found is Array else []
		if pool.is_empty():
			return ""
		text = str(pool[rng.randi_range(0, pool.size() - 1)])
	return _fill(text, ctx, false)


func _fill(text: String, ctx: Object, public_only: bool) -> String:
	var names := graph.placeholders(text)
	if names.is_empty():
		return text
	var spec: Dictionary = ctx.call("spec")
	var out := text
	for name: String in names:
		var value := "?"
		if public_only and not (spec.get("public_lookups", []) as Array).has(name):
			push_error("Dialog %s shows {%s} to the player, which is not public." % [graph.id, name])
		else:
			value = str(ctx.call("lookup_" + name))
		out = out.replace("{%s}" % name, value)
	return out


func _check(conditions: Variant, ctx: Object, public_only: bool) -> bool:
	if not conditions is Array:
		return true
	var spec: Dictionary = {}
	for condition: Variant in conditions:
		var condition_dict: Dictionary = condition
		var name := str(condition_dict.keys()[0])
		var arg: Variant = condition_dict[name]
		var ok := false
		match name:
			"asked":
				ok = asked.has(str(arg))
			"not_asked":
				ok = not asked.has(str(arg))
			"flag":
				ok = flags.has(str(arg))
			"not_flag":
				ok = not flags.has(str(arg))
			_:
				if public_only:
					if spec.is_empty():
						spec = ctx.call("spec")
					if not (spec.get("public", []) as Array).has(name):
						push_error("Dialog %s offers a choice on private condition %s." % [graph.id, name])
						return false
				ok = bool(ctx.call("pred_" + name, arg))
		if not ok:
			return false
	return true


func _apply(effects: Variant, ctx: Object) -> void:
	if not effects is Array:
		return
	for effect: Variant in effects:
		var effect_dict: Dictionary = effect
		var name := str(effect_dict.keys()[0])
		var arg: Variant = effect_dict[name]
		match name:
			"flag":
				if not flags.has(str(arg)):
					flags.append(str(arg))
			"spend_patience":
				spend_patience(int(ctx.call("patience_cost", str(arg))))
			_:
				ctx.call("eff_" + name, arg)
