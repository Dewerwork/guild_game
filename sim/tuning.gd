class_name Tuning
extends RefCounted
## Every number the simulation uses, read from tuning.json by a dotted path
## such as "fit.base" or "tiers.0.min_margin". A missing key is reported as an
## error rather than replaced with a guess.

var _root: Dictionary = {}
## Values already found, by dotted path. A Tuning never changes once made
## (with_overrides makes a new one), so they stay right, and each path is
## split and walked once instead of on every read.
var _found: Dictionary = {}


func _init(root: Dictionary = {}) -> void:
	_root = root


static func from_file(path: String) -> Tuning:
	var parsed: Variant = GameData.read_json(path)
	if not parsed is Dictionary:
		push_error("Tuning file %s must hold a JSON object." % path)
		return Tuning.new()
	return Tuning.new(parsed)


## Returns the value at a dotted path, or null with an error if it is missing.
func value(path: String) -> Variant:
	var known: Variant = _found.get(path)
	if known != null:
		return known
	var node: Variant = _root
	for part: String in path.split("."):
		if node is Dictionary and (node as Dictionary).has(part):
			node = (node as Dictionary)[part]
		elif node is Array and part.is_valid_int() and int(part) >= 0 and int(part) < (node as Array).size():
			node = (node as Array)[int(part)]
		else:
			push_error("Missing tuning value: %s" % path)
			return null
	_found[path] = node
	return node


## True if a value exists at the dotted path. Reports nothing either way.
func has(path: String) -> bool:
	var node: Variant = _root
	for part: String in path.split("."):
		if node is Dictionary and (node as Dictionary).has(part):
			node = (node as Dictionary)[part]
		elif node is Array and part.is_valid_int() and int(part) >= 0 and int(part) < (node as Array).size():
			node = (node as Array)[int(part)]
		else:
			return false
	return true


func get_int(path: String) -> int:
	var found: Variant = value(path)
	if found is int or found is float:
		return int(found)
	push_error("Tuning value %s should be a number." % path)
	return 0


func get_float(path: String) -> float:
	var found: Variant = value(path)
	if found is int or found is float:
		return float(found)
	push_error("Tuning value %s should be a number." % path)
	return 0.0


func get_list(path: String) -> Array:
	var found: Variant = value(path)
	if found is Array:
		return found
	push_error("Tuning value %s should be a list." % path)
	return []


## The outcome tiers, best first.
func tiers() -> Array:
	return get_list("tiers")


## A copy with some values replaced, keyed by dotted path. Used by tests.
func with_overrides(overrides: Dictionary) -> Tuning:
	var copy: Dictionary = _root.duplicate(true)
	for path: String in overrides:
		_set_path(copy, path, overrides[path])
	return Tuning.new(copy)


## Every dotted path that leads to a single value, such as "fit.base". A
## list of plain values is one value, whatever its length.
func leaf_paths() -> Array[String]:
	var out: Array[String] = []
	_collect_paths(_root, "", out)
	return out


static func _collect_paths(node: Variant, prefix: String, out: Array[String]) -> void:
	if node is Dictionary:
		for key: Variant in node:
			_collect_paths(node[key], _join(prefix, str(key)), out)
	elif node is Array and (node as Array).all(func(item: Variant) -> bool: return not (item is Dictionary or item is Array)):
		out.append(prefix)
	elif node is Array:
		for i: int in range((node as Array).size()):
			_collect_paths(node[i], _join(prefix, str(i)), out)
	else:
		out.append(prefix)


static func _join(prefix: String, key: String) -> String:
	return key if prefix.is_empty() else prefix + "." + key


static func _set_path(root: Dictionary, path: String, new_value: Variant) -> void:
	var parts := path.split(".")
	var node: Variant = root
	for i: int in range(parts.size() - 1):
		node = node[int(parts[i])] if node is Array else node[parts[i]]
	var last := parts[parts.size() - 1]
	if node is Array:
		node[int(last)] = new_value
	else:
		node[last] = new_value
