extends RefCounted
## The layout record (SIM-1, SIM-2): everything that is only looks, kept
## beside the simulation and never read by it. Main owns one.
##
## Keys so far:
## - `folders`: shelf section ("roster", "away", "closed") to an ordered list
##   of file ids, as the clerk has arranged them.
## - `stamps`: a lasting paper's key ("file:<id>", "tracking:<party id>") to
##   the marks pressed on it, each {stamp, x, y, tilt}, x and y in the
##   paper's own pixels. They are drawn again when the paper is opened.
##
## Anything without an entry gets a place worked out from what it is, never a
## random draw: a folder nobody has moved sits in the order the shelf gives
## (by name). So a first-time player, the random player and the tests all see
## a sensible layout without placing anything. Nothing under sim/ may import,
## read or be passed a Layout.

var folders: Dictionary = {}
var stamps: Dictionary = {}


## The ids in a section, in the clerk's order: those placed by hand first, in
## their order, then the rest in the order given. Ids not in `ids` are left out.
func folder_order(section: String, ids: Array) -> Array[String]:
	var wanted := {}
	for id: Variant in ids:
		wanted[str(id)] = true
	var out: Array[String] = []
	for id: Variant in folders.get(section, []):
		if wanted.has(str(id)) and not out.has(str(id)):
			out.append(str(id))
	for id: Variant in ids:
		if not out.has(str(id)):
			out.append(str(id))
	return out


## Moves a folder to a new place within its section. The rest keep their order.
func move_folder(section: String, ids: Array, id: String, to_index: int) -> void:
	var order := folder_order(section, ids)
	order.erase(id)
	order.insert(clampi(to_index, 0, order.size()), id)
	folders[section] = order


## Keeps a mark pressed on a lasting paper. Its tilt comes from the paper and
## how many marks it already has, never from a random draw.
func add_stamp(paper: String, stamp: String, at: Vector2) -> Dictionary:
	var marks: Array = stamps.get(paper, [])
	var mark := {"stamp": stamp, "x": roundf(at.x), "y": roundf(at.y),
		"tilt": float((("%s#%d" % [paper, marks.size()]).hash() & 0xff) % 15) - 7.0}
	marks.append(mark)
	stamps[paper] = marks
	return mark


## The marks pressed on a paper, oldest first.
func stamps_on(paper: String) -> Array:
	return (stamps.get(paper, []) as Array).duplicate(true)


func to_dict() -> Dictionary:
	return {"folders": folders.duplicate(true), "stamps": stamps.duplicate(true)}


func from_dict(data: Dictionary) -> void:
	folders = (data.get("folders", {}) as Dictionary).duplicate(true)
	stamps = (data.get("stamps", {}) as Dictionary).duplicate(true)
