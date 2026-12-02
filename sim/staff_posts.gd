class_name StaffPosts
extends RefCounted
## The guild's posts, and who holds them. Code finds a member of staff by the
## post they hold, never by their id; each staff record lists its posts
## ("posts": ["yard_master", "d_bout_opponent"]), so a successor or a new
## member of staff is a change to data.
##
## A post is held by the first record that lists it, in staff order: the
## files in name order, then successors taken on. A successor stands in for
## the holder only where the holder's record says so (see stand_in_for).

## Every post, and what its holder does.
const POSTS := {
	"infirmary_keeper": "Keeps the Infirmary: assesses, treats and clears people, and keeps the beds.",
	"yard_master": "Keeps the yard and teaches in it. Runs and signs drills and the party exam's runs, calls their twists, writes the yard log.",
	"d_bout_opponent": "Fights the bout in the D exam.",
	"examiner": "Keeps the Testing Room. Runs and signs the guild's exams above the clerk's authority or left open at the day's end; judges and signs the party exam; keeps the Cellar while an exam is held there.",
	"warden": "Keeps the Magic Room and teaches in it. Does readings and appraisals, and keeps the wards.",
	"visiting_examiner": "Comes from the regional Chapter: runs and signs exams away from the guild, keeps the Testing Room on her visits, and fights the bout in the A and S exams.",
}
## The posts the game needs held, each by exactly one record.
const REQUIRED: Array[String] = ["infirmary_keeper", "yard_master", "d_bout_opponent", "examiner", "warden",
	"visiting_examiner"]


## The member of staff holding a post, or null. With include_gone, someone
## who has left still answers, as their record does; without it, they do not.
static func holder(staff: Dictionary, post: String, include_gone: bool = false) -> Staff:
	for member: Staff in staff.values():
		if lists(member.def, post):
			return member if include_gone or not member.gone else null
	return null


## The id of the record holding a post, whether or not they have left, or "".
static func id_of(staff: Dictionary, post: String) -> String:
	var member := holder(staff, post, true)
	return member.id if member != null else ""


## The records listing a post, by id, in file order.
static func holders_in(data: GameData, post: String) -> Array[String]:
	var out: Array[String] = []
	for record: Dictionary in data.staff_defs:
		if lists(record, post):
			out.append(str(record.get("id", "?")))
	return out


## Whether a staff record lists a post.
static func lists(record: Dictionary, post: String) -> bool:
	var posts: Variant = record.get("posts", [])
	return posts is Array and (posts as Array).has(post)


## Every problem with the posts on the staff records.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	for record: Dictionary in data.staff_defs:
		var label := str(record.get("id", "?"))
		var posts: Variant = record.get("posts", [])
		if not posts is Array:
			problems.append("Staff %s: posts must be a list." % label)
			continue
		for post: Variant in posts:
			if not POSTS.has(str(post)):
				problems.append("Staff %s holds an unknown post, %s; the posts are %s." % [label, post,
					", ".join(PackedStringArray(POSTS.keys()))])
	for post: String in REQUIRED:
		var holders := holders_in(data, post)
		if holders.is_empty():
			problems.append("No member of staff holds the %s post. Its holder: %s" % [post, POSTS[post]])
		elif holders.size() > 1:
			problems.append("The %s post is held by %s; each post has one holder." % [post, " and ".join(holders)])
	for fixture_id: Variant in data.fixtures:
		var effect: Variant = (data.fixtures[fixture_id] as Dictionary).get("effect", {})
		if effect is Dictionary and str((effect as Dictionary).get("kind", "")) == "proctor_skill" \
				and holders_in(data, str((effect as Dictionary).get("post", ""))).is_empty():
			problems.append("Fixture %s raises the skill of %s, which is not a post anyone on the staff holds." % [
				fixture_id, (effect as Dictionary).get("post", "nobody")])
	return problems
