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
## - `slips`: a quest's slip, or a notice on the board ("notice:<id>"), to
##   {x, y, tilt, pin, order, state}: where it is pinned on the cork (x and y
##   from the cork's corner), its tilt, its pin's colour, its place in the
##   pile, and its state: "desk" (posted, not pinned), "live" (pinned),
##   "taken" (an adventurer has it, its place kept), "lapsed" (grey, left on
##   the board), "clipped" (dispatched, clipped in the tracking book) or
##   "spiked" (debriefed this week, on the spike).
## - `items`: an armoury uid (as text) to {spot, slot}: where the thing is
##   kept in a store, the spot named "<store>:<spot>" ("armoury:rack"). A
##   thing lent out or carried off keeps its entry, so its place shows as a
##   faint outline until something else is put there (ARM-5).
## - `labels`: a store's spot ("armoury:shelf_1") to the words on its brass
##   plate, at most LABEL_LENGTH characters (ARM-4).
## - `ribbons`: each of the clerk's two books ("bestiary", "perils") to where
##   its two ribbons lie, each the name of the block its pages start with,
##   "" for one not in the book (dispatch puzzle K5b).
##
## Anything without an entry gets a place worked out from what it is, never a
## random draw: a folder nobody has moved sits in the order the shelf gives
## (by name). So a first-time player, the random player and the tests all see
## a sensible layout without placing anything. Nothing under sim/ may import,
## read or be passed a Layout.

var folders: Dictionary = {}
var stamps: Dictionary = {}
var slips: Dictionary = {}
var items: Dictionary = {}
var labels: Dictionary = {}
var ribbons: Dictionary = {}
## Each furnishing's spot in your room, by uid (L7).
var furnishings: Dictionary = {}

## The most a shelf's label may say (ARM-4).
const LABEL_LENGTH := 24

## The cork's size, in pixels, and a slip's: what default places fit.
const CORK_SIZE := Vector2(1650, 885)
const SLIP_SIZE := Vector2(135, 180)
const PIN_COLOURS := 5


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


## A slip's entry, made from its id if it has none: a place on the cork, a
## tilt of up to four degrees either way and a pin colour, all from a hash of
## the id, never a random draw. It starts on top of the pile.
func slip(id: String) -> Dictionary:
	if not slips.has(id):
		var h := id.hash() & 0x7fffffff
		var room := CORK_SIZE - SLIP_SIZE
		slips[id] = {"x": float(h % int(room.x)), "y": float((h / 7) % int(room.y)), "tilt": tilt_of(id),
			"pin": (h / 13) % PIN_COLOURS, "order": top_order() + 1, "state": "desk"}
	return slips[id]


## The tilt a slip gets from its id: up to four degrees either way.
static func tilt_of(id: String) -> float:
	return float(((id + "#tilt").hash() & 0xffff) % 81) / 10.0 - 4.0


## Pins a slip at a place on the cork (its middle), kept wholly on the cork,
## and puts it on top of the pile.
func pin_slip(id: String, centre: Vector2) -> Dictionary:
	var entry := slip(id)
	var at := centre - SLIP_SIZE / 2.0
	entry["x"] = clampf(at.x, 0.0, CORK_SIZE.x - SLIP_SIZE.x)
	entry["y"] = clampf(at.y, 0.0, CORK_SIZE.y - SLIP_SIZE.y)
	entry["order"] = top_order() + 1
	entry["state"] = "live"
	return entry


## Moves a slip already on the cork, keeping it wholly on it, to the top.
func move_slip(id: String, corner: Vector2) -> void:
	var entry := slip(id)
	entry["x"] = clampf(corner.x, 0.0, CORK_SIZE.x - SLIP_SIZE.x)
	entry["y"] = clampf(corner.y, 0.0, CORK_SIZE.y - SLIP_SIZE.y)
	entry["order"] = top_order() + 1


## Sends a slip to the back of the pile.
func send_to_back(id: String) -> void:
	var bottom := 0
	for other: Dictionary in slips.values():
		bottom = mini(bottom, int(other["order"]))
	slip(id)["order"] = bottom - 1


## Brings a slip to the top of the pile on the cork.
func bring_to_front(id: String) -> void:
	if int(slip(id)["order"]) < top_order():
		slip(id)["order"] = top_order() + 1


## Steps a slip's pin to the next colour.
func next_pin(id: String) -> void:
	var entry := slip(id)
	entry["pin"] = (int(entry["pin"]) + 1) % PIN_COLOURS


## The middle of a bare place on the cork, in the cork's own pixels: the
## first, row by row, that no pinned slip lies over. The middle of the cork
## if there is none.
func bare_place() -> Vector2:
	var step := SLIP_SIZE + Vector2(12, 12)
	var y := 0.0
	while y + SLIP_SIZE.y <= CORK_SIZE.y:
		var x := 0.0
		while x + SLIP_SIZE.x <= CORK_SIZE.x:
			var here := Rect2(Vector2(x, y), SLIP_SIZE)
			var free := true
			for other: Dictionary in slips.values():
				if str(other.get("state", "")) == "live" \
						and Rect2(Vector2(float(other["x"]), float(other["y"])), SLIP_SIZE).intersects(here):
					free = false
					break
			if free:
				return here.get_center()
			x += step.x
		y += step.y
	return CORK_SIZE / 2.0


func top_order() -> int:
	var top := 0
	for other: Dictionary in slips.values():
		top = maxi(top, int(other["order"]))
	return top


## The ids of the slips in a state, bottom of the pile first.
func slips_in(state: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in slips:
		if str(slips[id]["state"]) == state:
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool: return int(slips[a]["order"]) < int(slips[b]["order"]))
	return out


## Where a thing is kept in a store: {spot, slot}, or {} if it has no place.
func item_place(uid: int) -> Dictionary:
	return items.get(str(uid), {})


## Keeps a thing in a store's spot and slot.
func place_item(uid: int, spot: String, slot: int) -> void:
	items[str(uid)] = {"spot": spot, "slot": slot}


## The thing kept in a spot and slot, or -1.
func item_at(spot: String, slot: int) -> int:
	for key: String in items:
		var place: Dictionary = items[key]
		if str(place["spot"]) == spot and int(place["slot"]) == slot:
			return int(key)
	return -1


## The spot a furnishing stands on in your room, or "".
func furnishing_spot(uid: int) -> String:
	return str(furnishings.get(str(uid), ""))


## Puts a furnishing on a spot in your room; anything there before loses it.
func place_furnishing(uid: int, spot: String) -> void:
	for key: String in furnishings.keys():
		if str(furnishings[key]) == spot:
			furnishings.erase(key)
	furnishings[str(uid)] = spot


## Every furnishing's spot, by uid, for the room.
func furnishing_spots() -> Dictionary:
	var out := {}
	for key: String in furnishings:
		out[int(key)] = furnishings[key]
	return out


func label_of(spot: String) -> String:
	return str(labels.get(spot, ""))


## Writes on a spot's brass plate; empty words take the label off.
func set_label(spot: String, text: String) -> void:
	var words := text.strip_edges().left(LABEL_LENGTH)
	if words.is_empty():
		labels.erase(spot)
	else:
		labels[spot] = words


func to_dict() -> Dictionary:
	return {"folders": folders.duplicate(true), "stamps": stamps.duplicate(true), "slips": slips.duplicate(true),
		"items": items.duplicate(true), "labels": labels.duplicate(), "furnishings": furnishings.duplicate(),
		"ribbons": ribbons.duplicate(true)}


func from_dict(data: Dictionary) -> void:
	folders = (data.get("folders", {}) as Dictionary).duplicate(true)
	stamps = (data.get("stamps", {}) as Dictionary).duplicate(true)
	slips = (data.get("slips", {}) as Dictionary).duplicate(true)
	items = (data.get("items", {}) as Dictionary).duplicate(true)
	labels = (data.get("labels", {}) as Dictionary).duplicate()
	furnishings = (data.get("furnishings", {}) as Dictionary).duplicate()
	ribbons = (data.get("ribbons", {}) as Dictionary).duplicate(true)
