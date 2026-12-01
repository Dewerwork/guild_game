extends RefCounted
## The layout record (SIM-1, SIM-2): everything that is only looks, kept
## beside the simulation and never read by it. Main owns one.
##
## Keys so far:
## - `folders`: shelf section ("roster", "away", "closed") to an ordered list
##   of file ids, as the clerk has arranged them.
##
## Anything without an entry gets a place worked out from what it is, never a
## random draw: a folder nobody has moved sits in the order the shelf gives
## (by name). So a first-time player, the random player and the tests all see
## a sensible layout without placing anything. Nothing under sim/ may import,
## read or be passed a Layout.

var folders: Dictionary = {}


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


func to_dict() -> Dictionary:
	return {"folders": folders.duplicate(true)}


func from_dict(data: Dictionary) -> void:
	folders = (data.get("folders", {}) as Dictionary).duplicate(true)
