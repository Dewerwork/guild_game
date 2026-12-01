class_name ClassRoles
extends RefCounted
## Which classes are martial: one list for the whole game, in
## data/class_roles.json. Some are only partly martial (a Rogue fights, but as
## a skill hand who can hold a blade more than a front-liner). Where people
## spend the day counts them; a member of staff may not, if their sheet says
## "counts_partly_martial": false (see Bias.is_martial). Jory Brask does not.

const FILE := "res://data/class_roles.json"
const KEYS: Array[String] = ["martial", "partly_martial"]

## The file, read once and kept.
static var _roles: Dictionary = {}


static func _all() -> Dictionary:
	if _roles.is_empty():
		_roles = GameData.read_json(FILE)
	return _roles


## True if the class is martial. A partly martial class counts only when
## counts_partly is true.
static func is_martial(class_id: String, counts_partly: bool = true) -> bool:
	if (_all().get("martial", []) as Array).has(class_id):
		return true
	return counts_partly and (_all().get("partly_martial", []) as Array).has(class_id)


## The checks on data/class_roles.json, against the classes in classes.json.
static func validate(data: GameData) -> Array[String]:
	return validate_doc(GameData.read_json(FILE), data.classes)


static func validate_doc(doc: Variant, classes: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	if not doc is Dictionary:
		problems.append("class_roles.json must hold an object.")
		return problems
	var seen := {}
	for key: Variant in doc:
		if not KEYS.has(str(key)):
			problems.append("class_roles.json has an unknown list, %s." % key)
	for key: String in KEYS:
		if not doc.get(key) is Array:
			problems.append("class_roles.json needs a %s list." % key)
			continue
		for class_id: Variant in doc[key]:
			if not classes.has(str(class_id)):
				problems.append("class_roles.json's %s list names an unknown class, %s." % [key, class_id])
			if seen.has(str(class_id)):
				problems.append("class_roles.json lists %s as both %s and %s." % [class_id, seen[str(class_id)], key])
			seen[str(class_id)] = key
	return problems
