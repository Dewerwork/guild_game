extends Control
## The guild hall, seen from behind the front desk.
##
## Everyone in town is somewhere in the hall: at a table, or standing by the
## walls. A party back from a quest waits up close at the counter, with a
## bubble holding its one Debrief tag (D5). Clients walk in each morning and
## wait at the counter too, by the door, as do people who want to sign up, in
## the kit of the class they claim, tradespeople, and anyone asking for work
## or wanting a word. Nobody waiting shares a spot (D18). Parties sent out,
## and clients dealt with, walk to the door; once signed, an applicant walks
## on into the hall.
##
## Clicking a person asks for their option tags (person_clicked); the screen
## decides what they are offered (MNU-1). At the counter, a small word under
## the name says why they are there (Wants work; a mood once seen).
##
## The middle of the counter is the talking spot (CTR-8): whoever the clerk is
## dealing with stands there, a returned party side by side. Everyone else
## waiting stands either side of it: returned parties to the left, the queue
## to the right by the door. Someone with something on their mind comes to
## the counter in the morning to wait for a word (CTR-10).
##
## The quest board hangs on the partition at the left; the main screen puts the
## board's notes into board_slot. Like every panel, this only reads sim.view().

## Someone was clicked. kind is "adventurer", "party", "client", "applicant"
## or "trader"; at is the centre of what was clicked, on screen.
signal person_clicked(kind: String, id: String, at: Vector2)
signal overheard_requested(day: int, index: int)
## A stranger's line at the counter end of the hall (plot P3 brief, 8.7), by
## its index in the view's passing.
signal passing_requested(index: int)
## Watch supper at a table (R6; PTY-2): those sitting at it.
signal supper_requested(member_ids: Array)
## Whoever was called to the talking spot is there.
signal talker_arrived

const HallArt := preload("res://ui/art/hall_art.gd")
const Figures := preload("res://ui/art/figures.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const UiKit := preload("res://ui/ui_kit.gd")
const UiArt := preload("res://ui/art/ui_art.gd")
const HallPerson := preload("res://ui/hall_person.gd")

const S := Pixel.SCALE
const Picture := preload("res://ui/picture.gd")
## The hall's height on the stage: three fifths of it (DR-3). The art has
## Picture.EXTRA_ROWS more rows above, so the scene itself is placed that
## much higher (TOP_LEFT) and a taller window shows more of the ceiling.
const HEIGHT := HallArt.STAGE_ROWS * S
const TOP_LEFT := Vector2(0, -Picture.EXTRA_TOP)
const T := HallArt.TOP

## Places in the hall, best first, by where the feet go (art pixels). People at
## tables are hidden from the chest down by the table in front of them.
const SPOTS := [
	Vector2(190, T + 208), Vector2(487, T + 208), Vector2(206, T + 168), Vector2(264, T + 208),
	Vector2(374, T + 168), Vector2(414, T + 208), Vector2(168, T + 168), Vector2(336, T + 168),
	Vector2(412, T + 169), Vector2(227, T + 208), Vector2(451, T + 208), Vector2(130, T + 170),
]
## The spots that make each table, by their places in the hall: front left,
## front right, back left and back right of the hearth. Who sits where comes
## from the simulation's hall_groups.
const TABLE_SPOTS := [[0, 9, 3], [5, 10, 1], [11, 6, 2], [7, 4, 8]]
## Where people stand when they sit at no table: by the walls.
const WALL_SPOTS := [Vector2(112, T + 174), Vector2(546, T + 172), Vector2(108, T + 192), Vector2(590, T + 190)]
const DOOR := Vector2(592, T + 152)
## In front of the quest board, where someone stands to take a slip down.
const BOARD_SPOT := Vector2(72, T + 170)
## Where the hallway opens off the hall, by the counter's left end, on
## screen: a party fetching its kit goes in there and comes back out (HAL-8).
const HALLWAY_SPOT := Vector2(60, (T + 228) * 3)
## How long they are gone into the hallway.
const HALLWAY_SECONDS := 1.6
## Feet of someone at the counter, up close: hidden below the waist.
const COUNTER_FEET_Y := T + 227.0
const COUNTER_LEFT := 150.0
const COUNTER_RIGHT := 1770.0
## Where the outgoing clerk stands through the tutorial week: the desk end of
## the counter, by her feet.
const GUIDE_SPOT := Vector2(1830, COUNTER_FEET_Y * S)
const BUBBLE_WIDTH := 345.0
## The talking spot, in the middle of the counter, and the room kept clear
## around it; the waiting places are either side.
const TALK_X := 960.0
const TALK_ROOM := 260.0
## How far apart a returned party stands at the talking spot.
const TALK_MEMBER_GAP := 150.0
## The word under the name of someone who has something on their mind.
const ON_THEIR_MIND := "Something on their mind"
## Words kept in front of a first name on a name tag.
const TITLES := ["Sister", "Brother", "Father", "Mother", "Sir", "Dame", "Lady", "Lord", "Master", "Old"]

## The quest board's notes go in here, over the cork.
var board_slot: Control
## What hangs on the back wall goes in here, behind everyone (B1).
var wall_slot: Control

var _fire: TextureRect
var _fire_frames: Array[Texture2D] = []
var _glow: TextureRect
var _cat: TextureRect
var _cat_frames: Array[Texture2D] = []
var _back: Control
var _front: Control
var _bubbles: Control
## The words under the names of those waiting at the counter, drawn above
## everyone there so no neighbour covers them.
var _words: Control
var _night: ColorRect

## Adventurer id -> their figure in the hall.
var _people: Dictionary = {}
## Adventurer id -> index into SPOTS (or a number past the end for overflow).
var _spot_of: Dictionary = {}
## Party id -> its bubble at the counter, for stamping.
var _waiting_cards: Dictionary = {}
## Quest id -> the figure of its client, waiting at the counter.
var _clients: Dictionary = {}
## Trader id -> the figure of a tradesperson waiting at the counter.
var _traders: Dictionary = {}
## Adventurer id -> the figure of an applicant, waiting at the counter.
var _applicants: Dictionary = {}
## Dead adventurer's id -> the figure of someone come about the death,
## waiting at the counter (KinVisits).
var _kin: Dictionary = {}
## Visit id -> the figure of the plot's visitor waiting at the counter
## (PlotVisits): a stranger, or a caught agent brought by the watch.
var _visitors: Dictionary = {}
var _day: int = -1
var _clock: float = 0.0
## Whoever is at the talking spot: {"kind", "id", "members": ids} or {}.
var _talking: Dictionary = {}
## Waiting to say talker_arrived once they are there.
var _awaiting_arrival: bool = false
## Figures to put in place at once on the next showing, not walked.
var _snap: Dictionary = {}
var _last_view: Dictionary = {}
## Each adventurer's full name, for finding who said a line.
var _full_names: Dictionary = {}
## Walks to and from the talking spot become a step when set (moves skipped).
var skip_moves: bool = false
## The outgoing clerk's figure through the tutorial week, and where she is:
## "desk", "door" or "gone".
var _guide: HallPerson = null
var _guide_at: String = "gone"
## People who go by the quest board on their next walk: to take a slip down,
## or to pin one back (BRD-12).
var _via_board: Dictionary = {}
## Adventurer id -> true for anyone leaving by way of the hallway (HAL-8).
var _via_hallway: Dictionary = {}
## Adventurer id -> true for anyone leaving the hall for a room today: they
## go into the hallway and do not come back out.
var _to_room: Dictionary = {}


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = TOP_LEFT
	custom_minimum_size = Vector2(HallArt.WIDTH, HallArt.HEIGHT) * S
	size = custom_minimum_size

	add_child(_layer(HallArt.backdrop()))
	_glow = _layer(HallArt.hearth_glow(), Vector2(HallArt.FIREBOX.get_center().x - 90, HallArt.FLOOR_TOP))
	add_child(_glow)
	for frame: Image in HallArt.fire_frames():
		_fire_frames.append(Pixel.texture(frame))
	_fire = _layer(HallArt.fire_frames()[0], Vector2(HallArt.FIREBOX.position))
	add_child(_fire)
	for frame: Image in HallArt.cat_frames():
		_cat_frames.append(Pixel.texture(frame))
	_cat = _layer(HallArt.cat_frames()[0], Vector2(316, HallArt.FLOOR_TOP + 4))
	add_child(_cat)

	# What hangs on the back wall (the calendar, the tally slate): behind
	# anyone who stands in front of it.
	wall_slot = Control.new()
	wall_slot.name = "WallSlot"
	# Its things are placed in the stage's own pixels.
	wall_slot.position = -TOP_LEFT
	wall_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wall_slot)

	_back = _plain_layer("Hall")
	add_child(_back)
	add_child(_layer(HallArt.tables()))
	_front = _plain_layer("Counter")
	add_child(_front)
	add_child(_layer(HallArt.counter()))

	board_slot = Control.new()
	board_slot.name = "BoardSlot"
	board_slot.position = Vector2(HallArt.BOARD[0]) * S
	board_slot.size = Vector2(HallArt.BOARD[2] - HallArt.BOARD[0] + Vector2i(0, 8)) * S
	board_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board_slot)

	_words = _plain_layer("Words")
	add_child(_words)
	_bubbles = _plain_layer("Bubbles")
	add_child(_bubbles)

	_night = ColorRect.new()
	_night.name = "NightLight"
	_night.color = Color(0.06, 0.07, 0.2, 0.0)
	_night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_night.size = custom_minimum_size
	add_child(_night)


func _layer(image: Image, at: Vector2 = Vector2.ZERO) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = Pixel.texture(image)
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.size = Vector2(image.get_size()) * S
	rect.position = at * S
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func _plain_layer(layer_name: String) -> Control:
	var layer := Control.new()
	layer.name = layer_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.size = custom_minimum_size
	return layer


func _process(delta: float) -> void:
	_clock += delta
	_fire.texture = _fire_frames[int(_clock * 8.0) % _fire_frames.size()]
	_glow.modulate.a = 0.85 + 0.15 * sin(_clock * 7.3) * sin(_clock * 3.1)
	# The cat flicks its tail every few seconds.
	_cat.texture = _cat_frames[1 if fmod(_clock, 4.3) < 0.35 else 0]
	if _awaiting_arrival and is_talker_here():
		_awaiting_arrival = false
		talker_arrived.emit()


# --- Showing the view --------------------------------------------------------------


func show_view(view: Dictionary) -> void:
	_last_view = view
	var can_stamp: bool = Segments.left_for(view, "debrief") > 0 and not view["campaign_over"]
	var first := _day < 0
	var new_day := not first and int(view["day"]) != _day
	_day = int(view["day"])
	if new_day:
		_nightfall()

	# Who stands where: returned parties, waiting clients, applicants,
	# tradespeople, and adventurers who want a word at the counter; everyone
	# else in the hall.
	var all_waiting: Array = view["waiting_debrief"]
	var talking_party := int(_talking.get("id", -1)) if _talking.get("kind", "") == "party" else -1
	var waiting: Array = all_waiting.filter(func(party: Dictionary) -> bool: return int(party["id"]) != talking_party)
	var desk: Array = view["desk"]
	var applicants: Array = view["applicants"]
	var traders: Array = view.get("traders", [])
	var others: Array[String] = []
	for trader: Dictionary in traders:
		others.append(trader_key(str(trader["id"])))
	var kin: Array = view.get("kin", [])
	for row: Dictionary in kin:
		others.append(kin_key(str(row["id"])))
	var visitors: Array = view.get("visitors", [])
	for row: Dictionary in visitors:
		others.append(visitor_key(str(row["id"])))
	# Anyone asking for work, or wanting a word, queues with everyone else, so
	# nobody waiting shares a spot (D18).
	var stories: Array = view["stories"]
	var reasons := {}
	for row: Dictionary in stories + view["requests"]:
		var request_id := str(row["id"])
		if not others.has(request_id):
			others.append(request_id)
		if not reasons.has(request_id):
			reasons[request_id] = reason_for(row, stories.has(row))
	var in_town := {}
	var in_rooms := {}
	var talk_places := _talk_places()
	for adventurer: Dictionary in view["hall"]:
		var id := str(adventurer["id"])
		_full_names[id] = str(adventurer["name"])
		# Something on their mind: they come to the counter for a word (CTR-10).
		if bool(adventurer.get("has_word", false)) and not others.has(id) and not adventurer["waiting_debrief"] \
				and str(adventurer.get("room", "hall")) == "hall":
			others.append(id)
			reasons[id] = ON_THEIR_MIND
		# Only those spending the day in the hall are here (R3), and anyone
		# called to the counter from a room.
		if str(adventurer.get("room", "hall")) == "hall" or talk_places.has(id) or others.has(id) or adventurer["waiting_debrief"]:
			in_town[id] = adventurer
		else:
			in_rooms[id] = adventurer
	var queue := others.filter(func(key: String) -> bool: return not talk_places.has(key))
	var at_counter := _counter_places(waiting, desk.filter(func(client: Dictionary) -> bool:
			return not talk_places.has(client_key(str(client["id"])))),
		applicants.filter(func(applicant: Dictionary) -> bool:
			return not talk_places.has(applicant_key(str(applicant["id"])))), queue)
	at_counter.merge(talk_places, true)

	# People sit by the day's groups: each group at the spots of one table.
	# Anyone at no table stands by the walls.
	var groups: Array = view.get("hall_groups", [])
	var seated := {}
	for t: int in range(mini(groups.size(), TABLE_SPOTS.size())):
		var members: Array = groups[t]
		for k: int in range(mini(members.size(), (TABLE_SPOTS[t] as Array).size())):
			seated[str(members[k])] = int(TABLE_SPOTS[t][k])
	for id: String in in_town:
		if seated.has(id):
			_spot_of[id] = seated[id]
		elif _spot_of.has(id) and int(_spot_of[id]) < SPOTS.size():
			_spot_of.erase(id)

	# Anyone gone from town, or out in Thornwick for the day, walks out of the
	# door; anyone gone to a room for the day, out by the hallway (HAL-8).
	for id: String in _people.keys():
		if not in_town.has(id):
			if in_rooms.has(id) and str(in_rooms[id].get("room", "")) != Downtime.OUT:
				_via_hallway[id] = true
				_to_room[id] = true
			_send_out(_people[id])
			_people.erase(id)
			_spot_of.erase(id)

	for id: String in in_town:
		var adventurer: Dictionary = in_town[id]
		var person: HallPerson = _people.get(id)
		var arriving := person == null
		var signed_here := arriving and _applicants.has(id)
		if arriving:
			person = _make_person(adventurer)
			_people[id] = person
		if signed_here:
			# Just signed: they step away from the counter and into the hall.
			var old: HallPerson = _applicants[id]
			_applicants.erase(id)
			person.place_at(old.feet, old.art_scale)
			_front.add_child(person)
			old.queue_free()
			arriving = false
		person.set_condition(str(adventurer["condition"]), str(adventurer.get("look", "")))
		# The speech mark has gone: someone with a word comes to the counter.
		person.set_word(false)
		person.tooltip_text = UiKit.tip(_tooltip(adventurer, str(reasons.get(id, ""))))
		person.show_tag = true

		var close := at_counter.has(id)
		person.set_counter_word(str(reasons.get(id, "")) if close else "")
		var target: Vector2
		var target_scale := HallPerson.FAR
		if close:
			target = Vector2(at_counter[id], COUNTER_FEET_Y * S)
			target_scale = HallPerson.NEAR
		else:
			target = _hall_feet(id)
		var layer := _front if close else _back

		if arriving and first:
			# Already here when the hall first shows.
			person.place_at(target, target_scale)
			layer.add_child(person)
		elif arriving and not str(adventurer.get("room", "hall")) in ["hall", Downtime.OUT]:
			# Up the hallway from a room, to the counter (CTR-11). Someone
			# back from Thornwick comes in at the door.
			_walk_in(person, target, target_scale, layer, HALLWAY_SPOT, HallPerson.NEAR)
		elif arriving:
			_walk_in(person, target, target_scale, layer)
		else:
			_go_to(person, id, target, target_scale, layer)
	_sort_back()

	_show_clients(desk, at_counter, first, view["campaign_over"])
	_show_applicants(applicants, at_counter, first, view["campaign_over"])
	_show_traders(traders, at_counter, first, view["campaign_over"])
	_show_kin(kin, at_counter, first, view["campaign_over"])
	_show_visitors(visitors, at_counter, first, view["campaign_over"])
	_show_bubbles(waiting, at_counter, can_stamp)
	_show_overheard(view.get("overheard", []))
	_show_passing(view.get("passing", []))
	_show_suppers(view.get("hall_groups", []), bool(view.get("drills_enabled", false)) and not view["campaign_over"])
	_snap.clear()
	show_words()


## A returned party's bubble, for stamping, or null if it is not shown.
func waiting_card_for(party_id: int) -> Control:
	return _waiting_cards.get(party_id)


## The figure of an adventurer in the hall, or null.
func person_for(adventurer_id: String) -> Control:
	return _people.get(adventurer_id)


## The figure of a client waiting at the counter, or null.
func client_for(quest_id: String) -> Control:
	return _clients.get(quest_id)


static func client_key(quest_id: String) -> String:
	return "client_" + quest_id


static func applicant_key(adventurer_id: String) -> String:
	return "applicant_" + adventurer_id


static func trader_key(trader_id: String) -> String:
	return "trader_" + trader_id


static func kin_key(dead_id: String) -> String:
	return "kin_" + dead_id


static func visitor_key(visit_id: String) -> String:
	return "visitor_" + visit_id


## The figure of a tradesperson waiting at the counter, or null.
func trader_for(trader_id: String) -> Control:
	return _traders.get(trader_id)


func _make_person(adventurer: Dictionary) -> HallPerson:
	var id := str(adventurer["id"])
	var person := HallPerson.new()
	person.name = "File_%s" % id
	person.setup(id, str(adventurer["class"]), Figures.look_for(id), short_name(str(adventurer["name"])))
	person.condition = str(adventurer["condition"])
	person.drawn = str(adventurer.get("look", ""))
	person.pressed.connect(func() -> void: _clicked("adventurer", id, person))
	person.yields_to = _someone_behind
	return person


## Whether someone further off than `front` is in sight under a point on
## screen: a click there is theirs, as `front` can be clicked anywhere else
## on their body and they nowhere else.
func _someone_behind(front: HallPerson, point: Vector2) -> bool:
	for group: Dictionary in [_people, _clients, _applicants, _traders, _kin, _visitors]:
		for other: HallPerson in group.values():
			if other == front or not is_instance_valid(other) or not other.visible or other.disabled:
				continue
			if other.art_scale < front.art_scale - 0.5 and other.drawn_at_screen(point, true):
				return true
	return false


## The figure a click at a point on screen goes to, or null: for tests. As
## the screen does it, the nearest figure drawn there takes it, unless it
## yields to someone behind (`yields_to`), and then the next.
func figure_at(point: Vector2) -> HallPerson:
	var found: HallPerson = null
	for group: Dictionary in [_people, _clients, _applicants, _traders, _kin, _visitors]:
		for person: HallPerson in group.values():
			if is_instance_valid(person) and person.visible and not person.disabled \
					and person._has_point(person.get_global_transform().affine_inverse() * point):
				if found == null or person.art_scale > found.art_scale:
					found = person
	return found


func _clicked(kind: String, id: String, figure: Control) -> void:
	person_clicked.emit(kind, id, figure.get_global_rect().get_center())


## What was clicked for this person, for placing their tags beside it.
## The figures drawn over this one, where they overlap it: a click there
## lands on them, not on it.
func figures_over(figure: Control) -> Array[Control]:
	var out: Array[Control] = []
	if figure == null:
		return out
	var all: Array = _people.values() + _clients.values() + _traders.values() + _applicants.values() + _kin.values() \
		+ _visitors.values() \
		+ [guide_figure()]
	for other: Variant in all:
		if not is_instance_valid(other) or other == figure:
			continue
		var control := other as Control
		if control.is_visible_in_tree() and control.is_greater_than(figure) \
				and control.get_global_rect().intersects(figure.get_global_rect()):
			out.append(control)
	return out


func figure_for(kind: String, id: String) -> Control:
	match kind:
		"adventurer":
			return _people.get(id)
		"client":
			return _clients.get(id)
		"applicant":
			return _applicants.get(id)
		"trader":
			return _traders.get(id)
		"kin":
			return _kin.get(id)
		"visitor":
			return _visitors.get(id)
		"party":
			return _waiting_cards.get(int(id))
		"guide":
			return guide_figure()
	return null


# --- The outgoing clerk (the tutorial week) ---------------------------------------


## Shows the outgoing clerk from onboarding_view()["guide"]: at the desk end
## of the counter, by the door on her last evening, or not at all ({} or
## "gone"). She is clicked as anyone is: person_clicked says "guide".
func show_guide(guide: Dictionary) -> void:
	var at := str(guide.get("at", "gone"))
	var id := str(guide.get("id", ""))
	if id.is_empty() or at == "gone":
		if guide_figure() != null:
			_guide.disabled = true
			if _guide_at == "door" and not skip_moves:
				_guide.fade_out()
			else:
				_guide.queue_free()
		_guide = null
		_guide_at = "gone"
		return
	if guide_figure() == null:
		_guide = HallPerson.new()
		_guide.name = "Guide"
		_guide.setup(id, str(guide.get("figure", "")), Figures.look_for(id), str(guide.get("short_name", "")))
		_guide.tooltip_text = UiKit.tip(str(guide.get("name", "")))
		var figure := _guide
		_guide.pressed.connect(func() -> void: _clicked("guide", id, figure))
		_front.add_child(_guide)
		if at == "door":
			_guide.place_at(DOOR * S, HallPerson.FAR)
		else:
			_guide.place_at(GUIDE_SPOT, HallPerson.NEAR)
	elif at != _guide_at:
		if at == "door" and not skip_moves:
			_guide.walk_to(DOOR * S, HallPerson.FAR)
		elif at == "door":
			_guide.place_at(DOOR * S, HallPerson.FAR)
		else:
			_guide.place_at(GUIDE_SPOT, HallPerson.NEAR)
	_guide.set_word(bool(guide.get("has_word", false)))
	_guide_at = at


## The outgoing clerk's figure, or null when she is not in the hall.
func guide_figure() -> HallPerson:
	return _guide if _guide != null and is_instance_valid(_guide) and not _guide.is_queued_for_deletion() else null


## Turns the outgoing clerk to face a point on screen.
func guide_faces(point: Vector2) -> void:
	if guide_figure() != null:
		_guide.faces_left = point.x < _guide.get_global_rect().get_center().x


## Why someone asking at the counter is there, as the front-desk card said:
## "Wants work", "Would like to go out with Ivo", "Would rather not go out
## with Ivo", "Has come to say goodbye", or "Would like a word".
static func reason_for(row: Dictionary, wants_a_word: bool) -> String:
	if wants_a_word:
		# Something on their mind (dispatch puzzle K9): the view marks the row.
		return ON_THEIR_MIND if bool(row.get("mind", false)) else "Would like a word"
	match str(row.get("kind", "work")):
		"with":
			return "Would like to go out with %s" % row.get("about", "someone")
		"not_with":
			return "Would rather not go out with %s" % row.get("about", "someone")
		"farewell":
			return "Has come to say goodbye"
	return "Wants work"


## The name on someone's tag: their first name, or a title and name.
static func short_name(full: String) -> String:
	var words := full.split(" ", false)
	if words.is_empty():
		return full
	if words.size() >= 2 and TITLES.has(words[0]):
		return "%s %s" % [words[0], words[1]]
	return words[0]


func _tooltip(adventurer: Dictionary, reason: String = "") -> String:
	var lines := PackedStringArray([str(adventurer["name"]),
		"%s  ·  %s" % [adventurer["class"], UiKit.rank_text(adventurer)],
		str(adventurer["condition"]) + (", %s" % str(adventurer["fatigue"]).to_lower() if str(adventurer.get("fatigue", "Rested")) != "Rested" else "")])
	if adventurer.get("in_bed", false):
		lines.append("In a bed in the infirmary")
	elif adventurer.get("held", false):
		lines.append("Not yet cleared by %s" % StaffNames.short("infirmary_keeper"))
	if adventurer["waiting_debrief"]:
		lines.append("Waiting for a debrief")
	if adventurer.get("retired", false):
		lines.append("Retired from the roster")
	if not reason.is_empty():
		lines.append(reason)
	lines.append("Click for what you can do")
	return "\n".join(lines)


## Where this adventurer sits or stands in the hall: their seat at a table
## (set from the day's groups in show_view), or a place by the walls.
func _hall_feet(id: String) -> Vector2:
	if not _spot_of.has(id):
		var taken := {}
		for other: String in _spot_of:
			taken[_spot_of[other]] = true
		var spot := SPOTS.size()
		while taken.has(spot):
			spot += 1
		_spot_of[id] = spot
	var index: int = _spot_of[id]
	if index < SPOTS.size():
		return SPOTS[index] * S
	var extra := index - SPOTS.size()
	if extra < WALL_SPOTS.size():
		return WALL_SPOTS[extra] * S
	# More people than places: line them up along the back wall.
	extra -= WALL_SPOTS.size()
	return Vector2(120 + (extra * 37) % 400, T + 166 + (floori(extra / 8.0) % 2) * 3) * S


## Screen x of everyone waiting at the counter, either side of the talking
## spot. Returned parties stand together from the left end; waiting clients
## line up from the right end, by the door, the first to arrive nearest it,
## with applicants queueing on after them, and then everyone else waiting
## (keyed as given in `others`: tradespeople, and adventurers who want a
## word). A long queue carries on past the talking spot to its left. Clients
## are keyed by client_key(), applicants by applicant_key(). When they cannot
## all fit, everyone stands closer together.
func _counter_places(waiting: Array, clients: Array = [], applicants: Array = [], others: Array = []) -> Dictionary:
	var out := {}
	var queue_keys: Array[String] = []
	for client: Dictionary in clients:
		queue_keys.append(client_key(str(client["id"])))
	for applicant: Dictionary in applicants:
		queue_keys.append(applicant_key(str(applicant["id"])))
	for key: Variant in others:
		queue_keys.append(str(key))
	if waiting.is_empty() and queue_keys.is_empty():
		return out
	var member_gap := TALK_MEMBER_GAP
	var party_gap := 100.0
	var client_gap := 180.0
	var figure_width := Figures.WIDTH * HallPerson.NEAR
	var total := 0.0
	for party: Dictionary in waiting:
		total += member_gap * ((party["member_ids"] as Array).size() - 1) + figure_width
	total += party_gap * maxi(0, waiting.size() - 1)
	if not queue_keys.is_empty():
		total += figure_width + client_gap * (queue_keys.size() - 1)
		if not waiting.is_empty():
			total += party_gap
	# The counter less the talking spot, as one run from the left end to the
	# right end.
	var left_run := TALK_X - TALK_ROOM / 2.0 - COUNTER_LEFT
	var room := left_run + COUNTER_RIGHT - (TALK_X + TALK_ROOM / 2.0)
	if total > room:
		var squeeze := room / total
		member_gap *= squeeze
		party_gap *= squeeze
		client_gap *= squeeze
		figure_width *= squeeze
	var along := func(u: float) -> float:
		return roundf(COUNTER_LEFT + u if u <= left_run else TALK_X + TALK_ROOM / 2.0 + u - left_run)
	var u := 0.0
	for party: Dictionary in waiting:
		var ids: Array = party["member_ids"]
		for i: int in range(ids.size()):
			out[str(ids[i])] = along.call(u + figure_width / 2.0 + i * member_gap)
		u += member_gap * (ids.size() - 1) + figure_width + party_gap
	for i: int in range(queue_keys.size()):
		out[queue_keys[i]] = along.call(room - figure_width / 2.0 - i * client_gap)
	return out


## Where whoever is at the talking spot stands: one person in the middle, a
## party side by side about it. Keyed as _counter_places() keys them.
func _talk_places() -> Dictionary:
	var out := {}
	match str(_talking.get("kind", "")):
		"adventurer":
			out[str(_talking["id"])] = TALK_X
		"client":
			out[client_key(str(_talking["id"]))] = TALK_X
		"applicant":
			out[applicant_key(str(_talking["id"]))] = TALK_X
		"trader":
			out[trader_key(str(_talking["id"]))] = TALK_X
		"kin":
			out[kin_key(str(_talking["id"]))] = TALK_X
		"visitor":
			out[visitor_key(str(_talking["id"]))] = TALK_X
		"party", "called":
			# A returned party, or people called over for a job (L5), side by side.
			var ids: Array = _talking.get("members", [])
			for i: int in range(ids.size()):
				out[str(ids[i])] = roundf(TALK_X + (i - (ids.size() - 1) / 2.0) * TALK_MEMBER_GAP)
	return out


# --- The talking spot -----------------------------------------------------------


## Calls someone to the talking spot: an adventurer, a client, an applicant,
## a tradesperson, or a returned party (with its members' ids). They walk
## there from where they are; talker_arrived says when they are there. Anyone
## already at the spot goes back to their place.
func set_talking(kind: String, id: String, members: Array = []) -> void:
	var before := _talking
	_talking = {"kind": kind, "id": id, "members": members.duplicate()}
	if before == _talking:
		if is_talker_here():
			talker_arrived.emit.call_deferred()
		return
	_awaiting_arrival = true
	if skip_moves:
		_snap = _talk_places()
		for key: String in _snap.keys():
			_snap[key] = true
	_replace()


## Sends someone by the quest board on their next walk: to take down the slip
## they want, or to pin it back (BRD-12).
func visit_board(adventurer_id: String) -> void:
	_via_board[adventurer_id] = true


func is_visiting_board(adventurer_id: String) -> bool:
	return _via_board.has(adventurer_id)


## Sends people leaving the hall by way of the hallway first: a dispatched
## party fetching its kit from the stores, then out through the hall (HAL-8).
func via_hallway(ids: Array) -> void:
	for id: Variant in ids:
		_via_hallway[str(id)] = true


func is_going_via_hallway(adventurer_id: String) -> bool:
	return _via_hallway.has(adventurer_id)


## Someone coming in from a room to the counter enters by the hallway
## (CTR-11). Their room in the view says so; nothing to keep here.
func via_hallway_in(_ids: Array) -> void:
	pass


## Sends whoever is at the talking spot back to where they were.
func end_talking() -> void:
	if _talking.is_empty():
		return
	var leaving := _talk_places()
	_talking = {}
	_awaiting_arrival = false
	if skip_moves:
		for key: String in leaving:
			_snap[key] = true
	_replace()


## Who is at the talking spot: {"kind", "id", "members"}, or {} for nobody.
func talking() -> Dictionary:
	return _talking.duplicate()


## Whether everyone called to the talking spot is standing there.
func is_talker_here() -> bool:
	if _talking.is_empty():
		return false
	# Staff talked to in the hall stand at the counter already.
	if str(_talking.get("kind", "")) == "staff":
		return true
	for key: String in _talk_places():
		var person := _figure_by_key(key)
		if person == null or person.is_walking() or absf(person.goal.x - TALK_X) > TALK_ROOM \
				or person.feet.distance_to(person.goal) > 1.0:
			return false
	return true


## The top of a speaker's head, for a speech bubble's tail: the person at the
## talking spot, or the member of a party there whose name is `speaker_name`.
func anchor_for(speaker_name: String = "") -> Vector2:
	var keys := _talk_places().keys()
	var chosen := ""
	if str(_talking.get("kind", "")) in ["party", "called"] and not speaker_name.is_empty():
		for key: Variant in keys:
			var person := _figure_by_key(str(key))
			if person != null and _full_names.get(str(key), "") == speaker_name:
				chosen = str(key)
	if chosen.is_empty() and not keys.is_empty():
		chosen = str(keys[0]) if keys.size() == 1 else ""
	if chosen.is_empty():
		return Vector2(TALK_X, COUNTER_FEET_Y * S - Figures.HEIGHT * HallPerson.NEAR)
	return head_of(_figure_by_key(chosen))


## The top of a figure's head, on screen.
func head_of(person: Control) -> Vector2:
	var figure := person as HallPerson
	if figure == null:
		return Vector2(TALK_X, COUNTER_FEET_Y * S - Figures.HEIGHT * HallPerson.NEAR)
	return global_position + Vector2(figure.goal.x, figure.goal.y - Figures.HEIGHT * figure.goal_scale)


## The top of the head of the adventurer with this full name, if they are in
## the hall away from the counter; otherwise `fallback`.
func head_of_named(full_name: String, fallback: Vector2) -> Vector2:
	for id: String in _full_names:
		if _full_names[id] == full_name and _people.has(id):
			var person: HallPerson = _people[id]
			# Someone gone up to the counter since is heard from the table.
			if is_equal_approx(person.goal_scale, HallPerson.NEAR):
				return fallback
			return head_of(person)
	return fallback


## Over the middle of a table, on screen: where talk there is heard from.
func table_top(table: int) -> Vector2:
	if table < 0 or table >= TABLE_SPOTS.size():
		return global_position + Vector2(TALK_X, (T + 150) * S)
	var centre := Vector2.ZERO
	for spot: int in TABLE_SPOTS[table]:
		centre += SPOTS[spot] * S
	centre /= (TABLE_SPOTS[table] as Array).size()
	return global_position + Vector2(centre.x, centre.y - Figures.HEIGHT * HallPerson.FAR)


## A figure by the key the counter places use.
func _figure_by_key(key: String) -> HallPerson:
	if key.begins_with("client_"):
		return _clients.get(key.trim_prefix("client_"))
	if key.begins_with("applicant_"):
		return _applicants.get(key.trim_prefix("applicant_"))
	if key.begins_with("trader_"):
		return _traders.get(key.trim_prefix("trader_"))
	if key.begins_with("kin_"):
		return _kin.get(key.trim_prefix("kin_"))
	if key.begins_with("visitor_"):
		return _visitors.get(key.trim_prefix("visitor_"))
	return _people.get(key)


## Places everyone again from the last view shown.
func _replace() -> void:
	if not _last_view.is_empty():
		show_view(_last_view)


## Sends someone to where they belong: at once if they are to be snapped
## there, or else walking, unless they are bound there already.
func _go_to(person: HallPerson, key: String, target: Vector2, target_scale: float, layer: Control) -> void:
	if _snap.has(key):
		person.place_at(target, target_scale)
		_settle(person, layer)
	elif not person.is_bound_for(target, target_scale):
		_walk(person, target, target_scale, layer)


func _walk_in(person: HallPerson, target: Vector2, target_scale: float, layer: Control, from: Vector2 = DOOR * S,
		from_scale: float = HallPerson.FAR) -> void:
	person.place_at(from, from_scale)
	person.modulate.a = 0.0
	_front.add_child(person)
	var fade := person.create_tween()
	fade.tween_property(person, "modulate:a", 1.0, 0.3)
	var walk := person.walk_to(target, target_scale, 0.2)
	walk.tween_callback(func() -> void: _settle(person, layer))


func _walk(person: HallPerson, target: Vector2, target_scale: float, layer: Control) -> void:
	if person.get_parent() != _front:
		person.reparent(_front)
	if _via_board.has(person.person_id):
		# By way of the quest board: there first, then on to where they go.
		_via_board.erase(person.person_id)
		var first := person.walk_to(BOARD_SPOT * S, HallPerson.FAR)
		first.tween_callback(func() -> void:
			if is_instance_valid(person) and person.is_inside_tree():
				_walk(person, target, target_scale, layer))
		return
	var walk := person.walk_to(target, target_scale)
	walk.tween_callback(func() -> void: _settle(person, layer))


## Puts someone who has arrived in the layer they belong to.
func _settle(person: HallPerson, layer: Control) -> void:
	if not is_instance_valid(person) or person.is_queued_for_deletion():
		return
	if person.get_parent() != layer:
		person.reparent(layer)
	_sort_back()
	show_words()


## Draws people further back first, so nearer people stand in front.
func _sort_back() -> void:
	var people := _back.get_children()
	people.sort_custom(func(a: Node, b: Node) -> bool:
		return (a as Control).position.y + (a as Control).size.y < (b as Control).position.y + (b as Control).size.y)
	for i: int in range(people.size()):
		_back.move_child(people[i], i)


func _send_out(person: HallPerson) -> void:
	# Free the name straight away, so someone new can take it.
	person.name = "Leaving_%s_%d" % [person.person_id, person.get_instance_id()]
	person.disabled = true
	person.mouse_filter = Control.MOUSE_FILTER_IGNORE
	person.show_tag = false
	if person.get_parent() != _front:
		person.reparent(_front)
	if _via_hallway.has(person.person_id):
		_via_hallway.erase(person.person_id)
		if _to_room.has(person.person_id):
			# Off to a room for the day: into the hallway, and gone.
			_to_room.erase(person.person_id)
			if not skip_moves:
				person.walk_to(HALLWAY_SPOT, HallPerson.NEAR).tween_callback(func() -> void: person.fade_out())
			else:
				person.queue_free()
			return
		if not skip_moves:
			# Into the hallway by the counter's end, and back out a moment later.
			var there := person.walk_to(HALLWAY_SPOT, HallPerson.NEAR)
			there.tween_property(person, "modulate:a", 0.0, 0.2)
			there.tween_interval(HALLWAY_SECONDS)
			there.tween_property(person, "modulate:a", 1.0, 0.2)
			there.tween_callback(func() -> void:
				(func() -> void:
					if is_instance_valid(person):
						person.walk_to(DOOR * S, HallPerson.FAR).tween_callback(func() -> void: person.fade_out())
				).call_deferred())
			return
	var walk := person.walk_to(DOOR * S, HallPerson.FAR)
	walk.tween_callback(func() -> void: person.fade_out())


# --- The counter -----------------------------------------------------------------


## The small word under each name at the counter (why they are there, or a
## mood once seen), for everyone standing there, not walking. Neighbours'
## words go up a row where they would cover each other.
func show_words() -> void:
	UiKit.clear(_words)
	var standing: Array[HallPerson] = []
	for group: Dictionary in [_people, _clients, _applicants, _traders, _kin, _visitors]:
		for person: HallPerson in group.values():
			if is_instance_valid(person) and not person.is_walking() and not person.counter_word.is_empty() \
					and is_equal_approx(person.goal_scale, HallPerson.NEAR):
				standing.append(person)
	standing.sort_custom(func(a: HallPerson, b: HallPerson) -> bool: return a.goal.x < b.goal.x)
	var placed: Array[Rect2] = []
	for i: int in range(standing.size()):
		var person := standing[i]
		var slip := PanelContainer.new()
		slip.name = "Word_%s" % person.person_id
		slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slip.add_to_group("name_tags")
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.11, 0.075, 0.05, 0.82)
		box.set_corner_radius_all(5)
		box.content_margin_left = 5
		box.content_margin_right = 5
		box.content_margin_bottom = 1
		slip.add_theme_stylebox_override("panel", box)
		var lines := VBoxContainer.new()
		lines.add_theme_constant_override("separation", -3)
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slip.add_child(lines)
		if person.show_tag and not person.name_on_tag.is_empty():
			var name_label := UiKit.label(person.name_on_tag, UiKit.TEXT, 12)
			name_label.add_theme_font_override("font", UiKit.bold_font())
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lines.add_child(name_label)
		var word := UiKit.label(person.counter_word, person.counter_color, 11)
		word.name = "CounterWord"
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lines.add_child(word)
		_words.add_child(slip)
		var slip_size := slip.get_combined_minimum_size()
		var head_top := person.goal.y - Figures.HEIGHT * HallPerson.NEAR
		var x := clampf(person.goal.x - slip_size.x / 2.0, 6.0, size.x - slip_size.x - 6.0)
		# The lowest row over their head where the slip covers no other.
		var rect := Rect2(roundf(x), roundf(head_top - slip_size.y + 6.0), slip_size.x, slip_size.y)
		var lowest := rect
		while rect.position.y > 4.0 and placed.any(func(other: Rect2) -> bool: return other.grow(1.0).intersects(rect)):
			rect.position.y -= slip_size.y + 2.0
		if rect.position.y < 4.0:
			rect = lowest
		placed.append(rect)
		slip.position = rect.position


## The word slip over someone at the counter, or null.
func word_for(id: String) -> Control:
	return _words.get_node_or_null("Word_%s" % id) as Control


func _show_bubbles(waiting: Array, at_counter: Dictionary, can_stamp: bool) -> void:
	UiKit.clear(_bubbles)
	_waiting_cards.clear()
	var previous_right := -INF
	var row := 0
	for party: Dictionary in waiting:
		var ids: Array = party["member_ids"]
		var centre := COUNTER_LEFT
		if not ids.is_empty():
			centre = 0.0
			for id: Variant in ids:
				centre += float(at_counter.get(str(id), COUNTER_LEFT))
			centre /= ids.size()
		var left := clampf(centre - BUBBLE_WIDTH / 2.0, 24.0, size.x - BUBBLE_WIDTH - 24.0)
		# Raise a bubble that would overlap its neighbour.
		row = (row + 1) % 2 if left < previous_right + 8.0 else 0
		previous_right = left + BUBBLE_WIDTH
		var bottom := (COUNTER_FEET_Y - Figures.HEIGHT * HallPerson.NEAR / S) * S - 12.0 - row * 51.0
		# The bubble sits at the bottom of a column, so it grows upwards to fit its words.
		var holder := VBoxContainer.new()
		holder.alignment = BoxContainer.ALIGNMENT_END
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.position = Vector2(left, bottom - 400.0)
		holder.size = Vector2(BUBBLE_WIDTH, 400.0)
		_bubbles.add_child(holder)
		var bubble := _bubble(party, can_stamp)
		holder.add_child(bubble)
		var tail := UiKit.picture(UiArt.bubble_tail())
		tail.position = Vector2(clampf(centre, left + 24, left + BUBBLE_WIDTH - 54) - 15.0, bottom - 3.0)
		_bubbles.add_child(tail)
		_waiting_cards[int(party["id"])] = bubble


## When set, talk at the tables is heard without asking: the screen plays
## each exchange in bubbles as the clerk looks on.
var overheard_by_itself: bool = false

## A small speech bubble over each table the clerk could listen in on today.
## Clicking it reads the exchange. A bubble already read is fainter.
func _show_overheard(audible: Array) -> void:
	for row: Dictionary in audible:
		# Talk not yet heard floats up by itself; the mark is for hearing it again.
		if overheard_by_itself and not row["read"]:
			continue
		var table := int(row["table"])
		if table < 0 or table >= TABLE_SPOTS.size():
			continue
		var centre := Vector2.ZERO
		for spot: int in TABLE_SPOTS[table]:
			centre += SPOTS[spot] * S
		centre /= (TABLE_SPOTS[table] as Array).size()
		var mark := UiKit.button("...", "Overheard_%d" % int(row["index"]))
		mark.focus_mode = Control.FOCUS_NONE
		var box := UiKit.style(Color(1, 1, 1, 0.92), Color(UiKit.INK, 0.8), 0)
		box.set_border_width_all(2)
		box.set_corner_radius_all(9)
		box.content_margin_left = 7
		box.content_margin_right = 7
		box.content_margin_top = 0
		box.content_margin_bottom = 2
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			mark.add_theme_stylebox_override(state, box)
		mark.add_theme_font_override("font", UiKit.bold_font())
		mark.add_theme_font_size_override("font_size", UiKit.fs(13))
		mark.add_theme_color_override("font_color", UiKit.INK)
		mark.add_theme_color_override("font_hover_color", UiKit.INK)
		mark.tooltip_text = "Listen in" if not row["read"] else "Hear it again"
		mark.modulate.a = 0.55 if row["read"] else 1.0
		mark.position = Vector2(centre.x - 21.0, centre.y - (Figures.HEIGHT + 1) * HallPerson.FAR - 30.0)
		# Not on a returned party's card: beside it, or else above it.
		mark.reset_size()
		for card: Rect2 in card_areas():
			if card.grow(3.0).intersects(Rect2(mark.position, mark.size)):
				var right := card.end.x + 6.0
				var left := card.position.x - 6.0 - mark.size.x
				var beside := right if absf(right - mark.position.x) <= absf(left - mark.position.x) else left
				if absf(beside - mark.position.x) <= 120.0:
					mark.position.x = beside
				else:
					mark.position.y = card.position.y - mark.size.y - 6.0
		var day := int(row["day"])
		var index := int(row["index"])
		mark.pressed.connect(func() -> void: overheard_requested.emit(day, index))
		_bubbles.add_child(mark)


## A mark at the counter end of the hall for each stranger's line up today
## (plot P3 brief, 8.7): someone passing through says something at the
## counter, heard as a table's talk is. Gone once heard.
func _show_passing(lines: Array) -> void:
	for i: int in range(lines.size()):
		var row: Dictionary = lines[i]
		var mark := UiKit.button("...", "Passing_%d" % int(row["index"]))
		mark.focus_mode = Control.FOCUS_NONE
		var box := UiKit.style(Color(1, 1, 1, 0.92), Color(UiKit.INK, 0.8), 0)
		box.set_border_width_all(2)
		box.set_corner_radius_all(9)
		box.content_margin_left = 7
		box.content_margin_right = 7
		box.content_margin_top = 0
		box.content_margin_bottom = 2
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			mark.add_theme_stylebox_override(state, box)
		mark.add_theme_font_override("font", UiKit.bold_font())
		mark.add_theme_font_size_override("font_size", UiKit.fs(13))
		mark.add_theme_color_override("font_color", UiKit.INK)
		mark.add_theme_color_override("font_hover_color", UiKit.INK)
		mark.tooltip_text = "Listen in"
		# Past the last place at the counter, above the bell: one under another.
		mark.position = Vector2(COUNTER_RIGHT + 12.0,
			COUNTER_FEET_Y * S - (Figures.HEIGHT + 1) * HallPerson.NEAR + 20.0 + 46.0 * i)
		var index := int(row["index"])
		mark.pressed.connect(func() -> void: passing_requested.emit(index))
		_bubbles.add_child(mark)


## A "Watch supper" tag under each table where two or more sit (R6): free,
## and plays the supper in bubbles over the table.
func _show_suppers(groups: Array, enabled: bool) -> void:
	if not enabled:
		return
	for t: int in range(mini(groups.size(), TABLE_SPOTS.size())):
		var members: Array = groups[t]
		if members.size() < 2:
			continue
		var centre := Vector2.ZERO
		for spot: int in TABLE_SPOTS[t]:
			centre += SPOTS[spot] * S
		centre /= (TABLE_SPOTS[t] as Array).size()
		var tag := UiKit.button("Watch supper", "Supper_%d" % t)
		tag.focus_mode = Control.FOCUS_NONE
		tag.add_theme_font_size_override("font_size", UiKit.fs(11))
		tag.tooltip_text = "Watch them eat together"
		tag.modulate.a = 0.85
		tag.reset_size()
		tag.position = _supper_spot(centre, tag.size)
		var ids := members.duplicate()
		tag.pressed.connect(func() -> void: supper_requested.emit(ids))
		_bubbles.add_child(tag)


## Where a table's "Watch supper" tag goes: under the table's middle if
## nobody at the counter stands in front of it there; else along the table to
## either side, or over the heads of those sitting, wherever it lies on
## nobody at the counter and on no returned party's card.
func _supper_spot(centre: Vector2, tag_size: Vector2) -> Vector2:
	var busy: Array[Rect2] = card_areas()
	for group: Dictionary in [_people, _clients, _applicants, _traders, _kin, _visitors]:
		for person: HallPerson in group.values():
			if is_instance_valid(person) and is_equal_approx(person.goal_scale, HallPerson.NEAR):
				# About their drawn body, which is narrower than their box.
				var tall := Figures.HEIGHT * HallPerson.NEAR
				busy.append(Rect2(person.goal.x - 66.0, person.goal.y - tall, 132.0, tall))
	var under := Vector2(centre.x - tag_size.x / 2.0, centre.y + 4.0 * S)
	var over_heads := centre.y - (Figures.HEIGHT + 1) * HallPerson.FAR - 30.0
	var spots: Array[Vector2] = [under, under + Vector2(-120, 0), under + Vector2(120, 0),
		Vector2(centre.x + 30.0, over_heads), Vector2(centre.x - 30.0 - tag_size.x, over_heads)]
	for spot: Vector2 in spots:
		var area := Rect2(spot, tag_size)
		if not busy.any(func(other: Rect2) -> bool: return other.intersects(area)):
			return spot
	return under


## The cards of the parties waiting at the counter.
func waiting_cards() -> Array:
	return _waiting_cards.values().filter(func(card: Variant) -> bool: return is_instance_valid(card))


## Where the returned parties' cards lie, in the hall's own pixels: from the
## card itself once it has been laid out, and before that from where it was
## put and about how tall it stands.
func card_areas() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for card: Control in _waiting_cards.values():
		if not is_instance_valid(card):
			continue
		var holder := card.get_parent() as Control
		if holder == null:
			continue
		var tall := maxf(card.size.y, 150.0)
		out.append(Rect2(holder.position.x, holder.position.y + holder.size.y - tall, holder.size.x, tall))
	return out


## The same, on screen: what is said in the hall keeps off them.
func card_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for area: Rect2 in card_areas():
		out.append(Rect2(global_position + area.position, area.size))
	return out


func _bubble(party: Dictionary, can_stamp: bool) -> Control:
	var bubble := PanelContainer.new()
	bubble.name = "Bubble_%d" % party["id"]
	var box := UiKit.paper_style(8, Color("efe4c9"))
	box.border_color = Color("1e140e")
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	bubble.add_theme_stylebox_override("panel", box)
	var column := UiKit.vbox(3)
	bubble.add_child(column)
	var heading := "Back from \"%s\"" % party["quest_title"]
	if str(party.get("kind", "quest")) != "quest":
		heading = "Back from going after the party on \"%s\"" % party["quest_title"]
	column.add_child(UiKit.title(heading, UiKit.INK, 14))
	column.add_child(UiKit.wrapped(", ".join(PackedStringArray(party["members"])), UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	# Debrief lays the blank sheet on the desk, for free; the seal opens it (L3-2).
	var debrief := UiKit.button("Debrief", "Debrief_%d" % party["id"])
	debrief.tooltip_text = "Debrief them"
	debrief.size_flags_horizontal = Control.SIZE_SHRINK_END
	var party_id := int(party["id"])
	debrief.pressed.connect(func() -> void: _clicked("party", str(party_id), debrief))
	column.add_child(debrief)
	# A click anywhere on the card does what its Debrief does.
	bubble.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	bubble.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and not debrief.disabled:
			bubble.accept_event()
			_clicked("party", str(party_id), debrief))
	return bubble


# --- Clients and the passing of days ----------------------------------------------


## Each client waiting at the front desk stands at the counter as one of the
## townsfolk. New ones walk in from the door; ones whose quest is posted, or
## who are turned away or give up, walk back out.
func _show_clients(desk: Array, at_counter: Dictionary, first: bool, campaign_over: bool) -> void:
	var here := {}
	for client: Dictionary in desk:
		here[str(client["id"])] = client
	for id: String in _clients.keys():
		if not here.has(id):
			_send_out(_clients[id])
			_clients.erase(id)
	for id: String in here:
		var client: Dictionary = here[id]
		var person: HallPerson = _clients.get(id)
		var arriving := person == null
		if arriving:
			person = _make_client(id)
			_clients[id] = person
		person.tooltip_text = UiKit.tip(_client_tooltip(client))
		person.set_counter_word(str(client.get("mood", "")) if client["seen"] else "", UiKit.mood_color(str(client.get("mood", "")), false))
		person.disabled = campaign_over
		var target := Vector2(at_counter[client_key(id)], COUNTER_FEET_Y * S)
		if arriving and first:
			person.place_at(target, HallPerson.NEAR)
			_front.add_child(person)
		elif arriving:
			_walk_in(person, target, HallPerson.NEAR, _front)
		else:
			_go_to(person, person.person_id, target, HallPerson.NEAR, _front)


## Each applicant waiting to sign up stands at the counter in the kit of the
## class they claim, with their name on a tag. Clicking them sees them.
func _show_applicants(applicants: Array, at_counter: Dictionary, first: bool, campaign_over: bool) -> void:
	var here := {}
	for applicant: Dictionary in applicants:
		here[str(applicant["id"])] = applicant
	for id: String in _applicants.keys():
		if not here.has(id):
			_send_out(_applicants[id])
			_applicants.erase(id)
	for id: String in here:
		var applicant: Dictionary = here[id]
		var person: HallPerson = _applicants.get(id)
		var arriving := person == null
		if arriving:
			person = HallPerson.new()
			person.yields_to = _someone_behind
			person.name = "Applicant_%s" % id
			person.setup(applicant_key(id), str(applicant["looks_like"]), Figures.look_for(id), short_name(str(applicant["name"])))
			person.pressed.connect(func() -> void: _clicked("applicant", id, person))
			_applicants[id] = person
		var lines := PackedStringArray([str(applicant["name"]), "Wants to sign up"])
		if applicant["seen"]:
			lines.append(str(applicant["mood"]))
		lines.append("Click for what you can do")
		person.tooltip_text = UiKit.tip("\n".join(lines))
		person.set_counter_word(str(applicant.get("mood", "")) if applicant["seen"] else "", UiKit.mood_color(str(applicant.get("mood", "")), false))
		person.disabled = campaign_over
		var target := Vector2(at_counter[applicant_key(id)], COUNTER_FEET_Y * S)
		if arriving and first:
			person.place_at(target, HallPerson.NEAR)
			_front.add_child(person)
		elif arriving:
			_walk_in(person, target, HallPerson.NEAR, _front)
		else:
			_go_to(person, person.person_id, target, HallPerson.NEAR, _front)


## Each visiting tradesperson stands at the counter as one of the townsfolk
## until they pack up. Clicking them opens a bill of sale.
func _show_traders(traders: Array, at_counter: Dictionary, first: bool, campaign_over: bool) -> void:
	var here := {}
	for trader: Dictionary in traders:
		here[str(trader["id"])] = trader
	for id: String in _traders.keys():
		if not here.has(id):
			_send_out(_traders[id])
			_traders.erase(id)
	for id: String in here:
		var trader: Dictionary = here[id]
		var person: HallPerson = _traders.get(id)
		var arriving := person == null
		if arriving:
			person = HallPerson.new()
			person.yields_to = _someone_behind
			person.name = "Trader_%s" % id
			person.setup(trader_key(id), Figures.townsfolk_for(id), Figures.look_for(id), "")
			person.show_tag = false
			person.pressed.connect(func() -> void: _clicked("trader", id, person))
			_traders[id] = person
		person.tooltip_text = UiKit.tip("%s, %s" % [trader["name"], str(trader["trade"]).to_lower()])
		person.set_counter_word(str(trader["attitude"]), UiKit.attitude_color(str(trader["attitude"])))
		person.disabled = campaign_over
		var target := Vector2(at_counter[trader_key(id)], COUNTER_FEET_Y * S)
		if arriving and first:
			person.place_at(target, HallPerson.NEAR)
			_front.add_child(person)
		elif arriving:
			_walk_in(person, target, HallPerson.NEAR, _front)
		else:
			_go_to(person, person.person_id, target, HallPerson.NEAR, _front)


## Anyone come about a death stands at the counter as one of the townsfolk
## until they are answered or go home (KinVisits). Clicking them offers to
## hear them out.
func _show_kin(rows: Array, at_counter: Dictionary, first: bool, campaign_over: bool) -> void:
	var here := {}
	for row: Dictionary in rows:
		here[str(row["id"])] = row
	for id: String in _kin.keys():
		if not here.has(id):
			_send_out(_kin[id])
			_kin.erase(id)
	for id: String in here:
		var row: Dictionary = here[id]
		var person: HallPerson = _kin.get(id)
		var arriving := person == null
		if arriving:
			person = HallPerson.new()
			person.yields_to = _someone_behind
			person.name = "Kin_%s" % id
			var visitor := str(row.get("visitor", id))
			person.setup(kin_key(id), Figures.townsfolk_for(visitor), Figures.look_for(visitor), "")
			person.show_tag = false
			person.pressed.connect(func() -> void: _clicked("kin", id, person))
			_kin[id] = person
		person.tooltip_text = UiKit.tip("%s, come about %s" % [row["name"], row["about"]])
		person.set_counter_word("Come about %s" % short_name(str(row["about"])))
		person.disabled = campaign_over
		var target := Vector2(at_counter[kin_key(id)], COUNTER_FEET_Y * S)
		if arriving and first:
			person.place_at(target, HallPerson.NEAR)
			_front.add_child(person)
		elif arriving:
			_walk_in(person, target, HallPerson.NEAR, _front)
		else:
			_go_to(person, person.person_id, target, HallPerson.NEAR, _front)


## The plot's visitor stands at the counter, drawn as their record's figure,
## until they are heard out or leave (PlotVisits). Clicking them offers to
## hear them out.
func _show_visitors(rows: Array, at_counter: Dictionary, first: bool, campaign_over: bool) -> void:
	var here := {}
	for row: Dictionary in rows:
		here[str(row["id"])] = row
	for id: String in _visitors.keys():
		if not here.has(id):
			_send_out(_visitors[id])
			_visitors.erase(id)
	for id: String in here:
		var row: Dictionary = here[id]
		var person: HallPerson = _visitors.get(id)
		var arriving := person == null
		if arriving:
			person = HallPerson.new()
			person.yields_to = _someone_behind
			person.name = "Visitor_%s" % id.validate_node_name()
			var figure := str(row.get("figure", ""))
			person.setup(visitor_key(id), figure if Figures.GRIDS.has(figure) else Figures.townsfolk_for(id),
				Figures.look_for(id), "")
			person.show_tag = false
			person.pressed.connect(func() -> void: _clicked("visitor", id, person))
			_visitors[id] = person
		person.tooltip_text = UiKit.tip("%s, waiting at the counter" % row["name"])
		person.set_counter_word(str(row["name"]))
		person.disabled = campaign_over
		var target := Vector2(at_counter[visitor_key(id)], COUNTER_FEET_Y * S)
		if arriving and first:
			person.place_at(target, HallPerson.NEAR)
			_front.add_child(person)
		elif arriving:
			_walk_in(person, target, HallPerson.NEAR, _front)
		else:
			_go_to(person, person.person_id, target, HallPerson.NEAR, _front)


## The figure of someone come about a death, waiting at the counter, or null.
func kin_for(dead_id: String) -> Control:
	return _kin.get(dead_id)


## The figure of the plot's visitor waiting at the counter, or null.
func visitor_for(visit_id: String) -> Control:
	return _visitors.get(visit_id)


## The figure of an applicant waiting at the counter, or null.
func applicant_for(adventurer_id: String) -> Control:
	return _applicants.get(adventurer_id)


func _make_client(quest_id: String) -> HallPerson:
	var person := HallPerson.new()
	person.yields_to = _someone_behind
	person.name = "Client_%s" % quest_id
	person.setup(client_key(quest_id), Figures.townsfolk_for(quest_id), Figures.look_for(quest_id), "")
	person.show_tag = false
	person.pressed.connect(func() -> void: _clicked("client", quest_id, person))
	return person


func _client_tooltip(client: Dictionary) -> String:
	var lines := PackedStringArray([str(client["client_name"]), str(client["client_about"])])
	if client["seen"]:
		lines.append("“%s”  ·  %s" % [client["title"], client["mood"]])
		lines.append("Click for what you can do")
	else:
		lines.append("Waiting to be seen")
		lines.append("Click for what you can do")
	return "\n".join(lines)


## A quick dusk and dawn over the hall when the day changes.
func _nightfall() -> void:
	var tween := _night.create_tween()
	tween.tween_property(_night, "color:a", 0.55, 0.35)
	tween.tween_interval(0.15)
	tween.tween_property(_night, "color:a", 0.0, 0.5)
