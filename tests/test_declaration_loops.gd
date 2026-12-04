extends GutTest
## No loop of declarations reaches Simulation (architecture.md, section 6).
##
## When Godot compiles a script, it parses every script that the first one's
## declarations name, to learn their types, and keeps those parses in a
## cache. A parse holds on to the parses it needed in turn. If the names go
## round in a loop (A's declarations name B, and B's name A), the parses
## hold each other and are never let go, with everything they reach. Once
## Simulation is in such a loop, or a loop reaches it, that is most of sim/.
## Gossip and lies gave ClerkKnowledge two functions taking
## "sim: Simulation", while Simulation holds a ClerkKnowledge, and loading
## Simulation's script took 58 MB where it takes 26, every time the game ran.
##
## Declarations are what other scripts can see: member variables and
## constants with their values, function and signal signatures with their
## defaults, extends lines and inner classes' members. What a function does
## inside does not count. So a function that needs the simulation is fine in
## a script Simulation's declarations never name, and a script that they do
## name (ClerkKnowledge, Adventurer, EventLog and the rest) takes the parts
## it needs instead: the beliefs, the Journal, Simulation.find_adventurer.
##
## The scan errs on the safe side: any name of a class in a declaration is
## counted, even where Godot might not need it.

const ROOTS := ["res://sim", "res://ui", "res://tools", "res://tests", "res://tests_slow"]


func test_no_loop_of_declarations_reaches_simulation() -> void:
	var graph := _graph()
	var names: Dictionary = graph["names"]
	var edges: Dictionary = graph["edges"]
	assert_true(names.has("Simulation"), "the scan finds Simulation")
	assert_gt(edges.size(), 50, "the scan finds the project's scripts")
	var caught: Array[String] = []
	for script: String in edges:
		var loop := _path(edges, script, script)
		if loop.is_empty():
			continue
		var to_sim := [script] if script == "Simulation" else _path(edges, script, "Simulation")
		if to_sim.is_empty():
			continue
		if caught.is_empty():
			fail_test(("%s is in a loop: %s. And the loop reaches Simulation: %s. Pass the parts needed instead of"
				+ " naming the class in a declaration.") % [script, _words(edges, loop), _words(edges, to_sim)])
		caught.append(script)
	assert_eq(caught, [] as Array[String], "no script in a loop of declarations reaches Simulation")


## The scan counts the classes a script's declarations name, and none that
## only its functions' bodies, its comments or its strings name.
func test_the_scan_sees_names_in_declarations_and_not_in_bodies() -> void:
	var known := {}
	for class_id: String in ["Person", "Tuning", "ClerkKnowledge", "Party", "Adventurer", "Simulation", "Quest", "Market",
			"Bargain", "Staff", "Calendar", "EventLog", "Beliefs", "Money", "Vector2"]:
		known[class_id] = true
	var refs := _references("\n".join([
		"class_name Probe",
		"extends Person",
		"const KIND := Tuning.FOO",
		"var file := ClerkKnowledge.new()",
		"## Not a declaration: Party.",
		"signal heard(teller: Adventurer)",
		"static func long(sim: Simulation, at := Vector2(0, 0),",
		"\t\tquest: Quest = null) -> Array[Party]:",
		"\tvar inside := Market.new()",
		"\treturn [Bargain.new()]",
		"func short() -> Staff: return Calendar.new()",
		"func text() -> String:",
		"\treturn \"EventLog\"",
		"class Inner:",
		"\tvar beliefs: Beliefs",
		"\tfunc body() -> void:",
		"\t\tvar money := Money.new()",
	]), known)
	assert_eq_deep(refs.keys().map(func(class_id: Variant) -> String: return str(class_id)),
		["Person", "Tuning", "ClerkKnowledge", "Adventurer", "Simulation", "Vector2", "Quest", "Party", "Staff", "Beliefs"])


## Every script with a class name, and the class names its declarations use:
## {"names": {class name: path}, "edges": {class name: {named: line}}}.
func _graph() -> Dictionary:
	var paths: Array[String] = []
	for root: String in ROOTS:
		_collect(root, paths)
	var names := {}
	var sources := {}
	for path: String in paths:
		var source := FileAccess.get_file_as_string(path)
		var found := RegEx.create_from_string("(?m)^class_name\\s+(\\w+)").search(source)
		if found != null:
			names[found.get_string(1)] = path
			sources[found.get_string(1)] = source
	var edges := {}
	for class_id: String in names:
		var refs := _references(sources[class_id], names)
		refs.erase(class_id)
		edges[class_id] = refs
	return {"names": names, "edges": edges}


func _collect(dir: String, out: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			out.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(sub), out)


## The known class names a script's declarations use, each with the first
## line it is on. A line inside a function is skipped without being read: a
## statement that goes on over several lines is read from its first.
func _references(source: String, known: Dictionary) -> Dictionary:
	var refs := {}
	var lines := source.split("\n")
	var word := RegEx.create_from_string("\\b[A-Z]\\w*\\b")
	var in_class := false
	var i := 0
	while i < lines.size():
		var start := i
		var line := lines[i]
		var indent := line.length() - line.lstrip("\t").length()
		i += 1
		if indent >= 2 or (indent == 1 and not in_class):
			continue
		var text := _code(line)
		if text.strip_edges().is_empty():
			continue
		var depth := _depth(text)
		while (depth > 0 or text.ends_with("\\")) and i < lines.size():
			var more := _code(lines[i])
			i += 1
			depth += _depth(more)
			text += " " + more.strip_edges()
		var stripped := text.strip_edges()
		if indent == 0:
			in_class = stripped.begins_with("class ")
		var declaration := _declaration(stripped)
		if declaration.is_empty():
			continue
		for found: RegExMatch in word.search_all(declaration):
			var class_id := found.get_string()
			if known.has(class_id) and not refs.has(class_id):
				refs[class_id] = start + 1
	return refs


## The part of a statement other scripts see, or "" if it is not a
## declaration. A function's is its signature, up to the colon.
func _declaration(statement: String) -> String:
	var text := RegEx.create_from_string("^(@\\w+(\\([^)]*\\))?\\s+)*").sub(statement, "")
	if text.begins_with("class_name "):
		text = text.substr(text.find(" extends ") + 1) if text.contains(" extends ") else ""
	if text.begins_with("static "):
		text = text.substr(7)
	for keyword: String in ["var ", "const ", "signal ", "enum ", "extends ", "class "]:
		if text.begins_with(keyword):
			return text
	if not text.begins_with("func "):
		return ""
	# The signature ends at the colon after the bracket that closes its list.
	var depth := 0
	for i: int in range(text.length()):
		if text[i] == "(":
			depth += 1
		elif text[i] == ")":
			depth -= 1
			if depth == 0:
				var colon := text.find(":", i)
				return text.substr(0, colon) if colon >= 0 else text
	return text


## A line without its comment, and with every string emptied.
func _code(line: String) -> String:
	var out := ""
	var quote := ""
	var i := 0
	while i < line.length():
		var c := line[i]
		if not quote.is_empty():
			if c == "\\":
				i += 1
			elif c == quote:
				quote = ""
				out += c
		elif c == "\"" or c == "'":
			quote = c
			out += c
		elif c == "#":
			break
		else:
			out += c
		i += 1
	return out.strip_edges(false, true)


func _depth(code: String) -> int:
	return code.count("(") + code.count("[") + code.count("{") - code.count(")") - code.count("]") - code.count("}")


## A shortest way from one class to another through declarations, as the
## list of classes on it, or [] if there is none. From a class to itself, a
## loop.
func _path(edges: Dictionary, from: String, to: String) -> Array:
	var came := {}
	var todo := [from]
	var at := 0
	while at < todo.size():
		var here: String = todo[at]
		at += 1
		for next: String in edges.get(here, {}):
			if came.has(next):
				continue
			came[next] = here
			if next == to:
				var path := [to]
				var back := here
				while back != from:
					path.push_front(back)
					back = came[back]
				path.push_front(from)
				return path
			todo.append(next)
	return []


## A path in words, with the line of each declaration on it.
func _words(edges: Dictionary, path: Array) -> String:
	var parts: Array[String] = [str(path[0])]
	for i: int in range(1, path.size()):
		parts.append("%s (line %d)" % [path[i], int(edges[path[i - 1]][path[i]])])
	return " names ".join(parts)
