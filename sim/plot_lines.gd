class_name PlotLines
extends RefCounted
## A written line of a plot and its variants (plot P3 brief, 6.1; VAR-1).
##
## A line is a string, or an object:
##
##   {"text": "", "variants": [{"requires": [], "excludes": [], "text": ""}]}
##
## The first variant whose flags hold is said; otherwise its text. Every
## field PlotContent.SHAPES marks "line" or "lines" is one.


## The words a line says now: the first variant whose requires are all set
## and whose excludes are all unset in world (null: no flag is set), else its
## text. "" for anything that is not a line.
static func say(line: Variant, world: PlotWorld) -> String:
	if line is String:
		return line
	if not line is Dictionary:
		return ""
	for variant: Variant in (line as Dictionary).get("variants", []):
		if variant is Dictionary and _holds(variant, world):
			return str((variant as Dictionary).get("text", ""))
	return str((line as Dictionary).get("text", ""))


## Every text a line can say, its own first, then each variant's: for the
## checks.
static func texts(line: Variant) -> Array[String]:
	var out: Array[String] = []
	if line is String:
		out.append(line)
	elif line is Dictionary:
		out.append(str((line as Dictionary).get("text", "")))
		for variant: Variant in (line as Dictionary).get("variants", []):
			if variant is Dictionary:
				out.append(str((variant as Dictionary).get("text", "")))
	return out


## Whether a line says nothing when no variant holds: "" or no text.
static func is_blank(line: Variant) -> bool:
	if line is Dictionary:
		return str((line as Dictionary).get("text", "")).strip_edges().is_empty()
	return not line is String or (line as String).strip_edges().is_empty()


## Every flag a line's variants read.
static func flags(line: Variant) -> Array[String]:
	var out: Array[String] = []
	if not line is Dictionary:
		return out
	for variant: Variant in (line as Dictionary).get("variants", []):
		if not variant is Dictionary:
			continue
		for key: String in ["requires", "excludes"]:
			var list: Variant = (variant as Dictionary).get(key, [])
			if list is Array:
				for flag: Variant in list:
					out.append(str(flag))
	return out


static func _holds(variant: Dictionary, world: PlotWorld) -> bool:
	for flag: Variant in variant.get("requires", []):
		if world == null or not world.has_flag(str(flag)):
			return false
	for flag: Variant in variant.get("excludes", []):
		if world != null and world.has_flag(str(flag)):
			return false
	return true
