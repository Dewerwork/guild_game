class_name StaffNames
extends RefCounted
## The staff's names and figures for the screen, by the post they hold, from
## Simulation.staff_view(). No screen code writes a member of staff's name or
## id: it asks here for whoever holds the post. Main sets it on each refresh.
## Before it is set, or for a post nobody holds, a post gives its title.

## The words for a post with no holder known.
const TITLES := {"infirmary_keeper": "the Infirmarian", "yard_master": "the Yardmaster",
	"d_bout_opponent": "the D bout's opponent", "examiner": "the Examiner", "warden": "the Warden",
	"visiting_examiner": "the visiting examiner"}

static var _members: Dictionary = {}
static var _posts: Dictionary = {}


## Takes Simulation.staff_view().
static func use(view: Dictionary) -> void:
	_members = {}
	for member: Dictionary in view.get("members", []):
		_members[str(member["id"])] = member
	_posts = (view.get("posts", {}) as Dictionary).duplicate()


## The id of whoever holds a post, or "".
static func id_in(post: String) -> String:
	return str(_posts.get(post, ""))


## The post holder's short name ("Sister Thole", "Mirabel Lune").
static func short(post: String) -> String:
	return _field(post, "short_name")


## The name the post holder goes by in passing ("Mirabel", "Jory").
static func called(post: String) -> String:
	return _field(post, "called")


## The post holder's full name ("Magister Mirabel Lune").
static func full(post: String) -> String:
	return _field(post, "name")


## The figure a member of staff is drawn as, by id, or fallback.
static func figure_of(id: String, fallback: String = "Elder") -> String:
	var figure := str((_members.get(id, {}) as Dictionary).get("figure", ""))
	return figure if not figure.is_empty() else fallback


## The member of staff a name on a paper or a run belongs to: their full
## name, short name or signature. {} for anyone else.
static func by_name(written: String) -> Dictionary:
	for member: Dictionary in _members.values():
		if written in [str(member["name"]), str(member["short_name"]), str(member["signs_as"])]:
			return member
	return {}


static func _field(post: String, field: String) -> String:
	var member: Dictionary = _members.get(id_in(post), {})
	return str(member[field]) if member.has(field) else str(TITLES.get(post, "the staff"))
