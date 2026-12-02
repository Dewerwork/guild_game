class_name SaveState
extends RefCounted
## Writes any piece of the game's state as plain data, and reads it back
## (architecture 2.7). One rule for every class: all of an object's script
## variables are saved under their own names, unless its class excuses them.
##
## A class that holds state says two things about itself:
##
##   const SAVE_SKIP := {"sheet": "set once from the data ..."}
##       the variables it does not save, each with the reason;
##   const SAVE_OBJECTS := {"bargain": "Bargain", "parties": "[Party]",
##       "quests": "{Quest}", "rng": "RandomNumberGenerator"}
##       the variables that hold other objects: one, a list, or a dictionary
##       of them by key.
##
## Everything else is plain values, lists and dictionaries, copied whole.
## A class may also give save_extra() -> Dictionary, merged into what is
## written, and load_extra(saved), called after it is read.
##
## Reading fills in an object that already exists. Objects it has to make
## come from makers: class name -> Callable(saved record, key) -> the new
## object, ready to be read into. Classes made with no arguments need none.

## Why a variable may be left out of a save.
const FROM_DATA := "set once from the data and never changed afterwards"
const SETTINGS := "content or settings loaded from the data"
const NOT_STATE := "not part of the game's state, as its own doc comment says"
const BETWEEN_STEPS := "set and cleared inside one step, so empty between actions"
const DERIVED := "worked out from the rest of the state, and rebuilt when needed"
const COMPUTED := "computed from other variables each time it is read"

static var _names: Dictionary = {}
## [script, table name] -> the table merged up the classes it extends.
static var _tables: Dictionary = {}


## An object's state as plain data.
static func write(object: Object) -> Dictionary:
	var out := {}
	var objects := objects_of(object)
	for name: String in saved_names(object):
		var value: Variant = object.get(name)
		if not objects.has(name):
			out[name] = value.duplicate(true) if value is Array or value is Dictionary else value
		elif value == null:
			out[name] = null
		elif value is RandomNumberGenerator:
			out[name] = str((value as RandomNumberGenerator).state)
		elif value is Array:
			var rows: Array = []
			for item: Object in value:
				rows.append(write(item))
			out[name] = rows
		elif value is Dictionary:
			var rows := {}
			for key: Variant in value:
				rows[key] = write(value[key])
			out[name] = rows
		else:
			out[name] = write(value)
	if object.has_method("save_extra"):
		out.merge(object.call("save_extra"))
	return out


## Fills an object in from what write() gave. Variables the save does not
## have keep what they are; entries the object does not have are passed by.
static func read(object: Object, saved: Dictionary, makers: Dictionary = {}) -> void:
	var objects := objects_of(object)
	for name: String in saved_names(object):
		if not saved.has(name):
			continue
		var value: Variant = saved[name]
		var current: Variant = object.get(name)
		if not objects.has(name):
			if current is Array:
				(current as Array).assign((value as Array).duplicate(true))
			else:
				object.set(name, value.duplicate(true) if value is Dictionary or value is Array else value)
			continue
		var kind := str(objects[name])
		if kind == "RandomNumberGenerator":
			(current as RandomNumberGenerator).state = int(str(value))
		elif kind.begins_with("["):
			var made: Array = []
			for record: Dictionary in value:
				made.append(_made(kind.trim_prefix("[").trim_suffix("]"), record, null, makers))
			(current as Array).assign(made)
		elif kind.begins_with("{"):
			(current as Dictionary).clear()
			for key: Variant in value:
				current[key] = _made(kind.trim_prefix("{").trim_suffix("}"), value[key], key, makers)
		elif value == null:
			object.set(name, null)
		elif current != null:
			read(current, value, makers)
		else:
			object.set(name, _made(kind, value, null, makers))
	if object.has_method("load_extra"):
		object.call("load_extra", saved)


## The names of the variables an object saves.
static func saved_names(object: Object) -> Array:
	var script: Script = object.get_script()
	if not _names.has(script):
		var skip := skipped_of(object)
		var names: Array[String] = []
		for name: String in script_variables(object):
			if not skip.has(name):
				names.append(name)
		_names[script] = names
	return _names[script]


## The names of every script variable an object has.
static func script_variables(object: Object) -> Array[String]:
	var out: Array[String] = []
	for property: Dictionary in object.get_property_list():
		if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			out.append(str(property["name"]))
	return out


## An object's class's SAVE_SKIP: variable -> why it is not saved.
static func skipped_of(object: Object) -> Dictionary:
	return table_of(object, "SAVE_SKIP")


## An object's class's SAVE_OBJECTS: variable -> what it holds.
static func objects_of(object: Object) -> Dictionary:
	return table_of(object, "SAVE_OBJECTS")


## One of an object's class's tables, together with those of the classes it
## extends. A base class names its own with a prefix, as PERSON_SAVE_SKIP,
## because a class cannot declare a constant its base already has.
static func table_of(object: Object, table: String) -> Dictionary:
	var script: Script = object.get_script()
	var key := [script, table]
	if not _tables.has(key):
		var out := {}
		var from := script
		while from != null:
			var constants := from.get_script_constant_map()
			for constant: StringName in constants:
				if (str(constant) == table or str(constant).ends_with("_" + table)) and constants[constant] is Dictionary:
					out.merge(constants[constant])
			from = from.get_base_script()
		_tables[key] = out
	return _tables[key]


static func _made(cls: String, record: Dictionary, key: Variant, makers: Dictionary) -> Object:
	var made: Object = null
	if makers.has(cls):
		made = (makers[cls] as Callable).call(record, key)
	else:
		match cls:
			"Bargain":
				made = Bargain.new()
			"Party":
				made = Party.new()
			"TestRun":
				made = TestRun.new()
			"WeekStats":
				made = WeekStats.new(0)
	if made == null:
		push_error("SaveState has no way to make a %s." % cls)
		return null
	read(made, record, makers)
	return made
