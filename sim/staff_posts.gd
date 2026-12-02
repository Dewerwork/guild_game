class_name StaffPosts
extends RefCounted
## The guild's posts, and who holds them. Code finds a member of staff by the
## post they hold, never by their id; each staff record lists its posts
## ("posts": ["yard_master", "d_bout_opponent"]), so a successor or a new
## member of staff is a change to data.
##
## A post is held by the first record that lists it, in staff order: the
## files in name order, then successors taken on. A record may also say what
## kinds of successor its holder can take on from the retired (RM-8):
##
##   "successors": {"bout_veteran": {"post": "The D bout's veteran",
##     "room": "yard", "skills": {"d_bout": 2, "strength": 1},
##     "stands_in": {"post": "d_bout_opponent", "while_flag": "shoulder_gone"}}}
##
## A skill is a number, or {"field_skill": name, "less": n}: the retiree's
## field skill, less n, kept within 0 to 3. A successor with "stands_in"
## takes that post's place while its holder carries the flag.

## Every post, and what its holder does.
const POSTS := {
	"infirmary_keeper": "Keeps the Infirmary: assesses, treats and clears people, and keeps the beds.",
	"yard_master": "Keeps the yard and teaches in it. Runs and signs drills and the party exam's runs, calls their twists, writes the yard log.",
	"d_bout_opponent": "Fights the bout in the D exam.",
	"examiner": "Keeps the Testing Room. Runs and signs the guild's exams above the clerk's authority or left open at the day's end; judges and signs the party exam; keeps the Cellar while an exam is held there.",
	"warden": "Keeps the Magic Room and teaches in it. Does readings and appraisals, and keeps the wards.",
	"visiting_examiner": "Comes from the regional Chapter: runs and signs exams away from the guild, keeps the Testing Room on her visits, and fights the bout in the A and S exams.",
}
## The words for each post, for text that names a post nobody holds.
const TITLES := {"infirmary_keeper": "the Infirmarian", "yard_master": "the Yardmaster",
	"d_bout_opponent": "the D bout's opponent", "examiner": "the Examiner", "warden": "the Warden",
	"visiting_examiner": "the visiting examiner"}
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


## The staff record for a retired adventurer taken on as a successor of this
## kind: their name, people and age, the kind's post and room, their spirits,
## skills from the kind (some from their own field skills), no bias and no
## moves, and their own greetings and goodbyes for the lines staff need.
static func successor_record(adventurer: Adventurer, kind: String, spec: Dictionary) -> Dictionary:
	var skills := {}
	var spec_skills: Dictionary = spec.get("skills", {})
	for key: Variant in spec_skills:
		var value: Variant = spec_skills[key]
		if value is Dictionary:
			var from := FieldSkills.rating(adventurer, str((value as Dictionary).get("field_skill", "")))
			skills[key] = clampi(from - int((value as Dictionary).get("less", 0)), 0, 3)
		else:
			skills[key] = int(value)
	var hello := str(adventurer.greetings[0]) if not adventurer.greetings.is_empty() else "Clerk."
	var bye := str(adventurer.goodbyes[0]) if not adventurer.goodbyes.is_empty() else "Mind how you go."
	var voice := {}
	for key: String in Staff.VOICE_KEYS:
		voice[key] = [hello if key == "greeting" else (bye if key == "goodbye" else "")]
	voice["report"] = ["Seen to, as asked."]
	voice["push"] = ["Once more, then."]
	voice["stop"] = ["That's enough. We stop here."]
	voice["overruled"] = ["Your call, Clerk."]
	voice["death"] = ["I'll sit with them a while."]
	voice["signature"] = ["%s, %s." % [adventurer.name, spec["post"]]]
	return {"id": "%s_%s" % [kind, adventurer.id], "name": adventurer.name, "short_name": adventurer.name.get_slice(" ", 0),
		"people": adventurer.people, "age": adventurer.age, "post": str(spec["post"]), "room": str(spec["room"]),
		"start": {"loyalty": adventurer.loyalty, "morale": adventurer.morale, "trust": adventurer.trust, "liking": adventurer.liking},
		"proctor_skills": skills, "bias": [], "voice": voice, "moves": {}, "successor_of": adventurer.id,
		"class": adventurer.adventurer_class}


## The kinds of successor that stand in for a post's holder, in the order
## their record lists them: [kind, the flag the holder must carry].
static func stand_ins_for(holder: Staff, post: String) -> Array[Array]:
	var out: Array[Array] = []
	var kinds: Variant = holder.def.get("successors", {})
	if not kinds is Dictionary:
		return out
	for kind: Variant in kinds:
		var stands_in: Variant = ((kinds as Dictionary)[kind] as Dictionary).get("stands_in", {})
		if stands_in is Dictionary and str((stands_in as Dictionary).get("post", "")) == post:
			out.append([str(kind), str((stands_in as Dictionary).get("while_flag", ""))])
	return out


## Every problem with the posts on the staff records.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	problems.append_array(_successor_problems(data))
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


## The successors on the records: each kind once across the staff, with a
## post, a known room, skills from 0 to 3 or from a field skill, and a
## stand-in for a real post while a flag is set.
static func _successor_problems(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	var seen := {}
	for record: Dictionary in data.staff_defs:
		var label := str(record.get("id", "?"))
		var kinds: Variant = record.get("successors", {})
		if not kinds is Dictionary:
			problems.append("Staff %s: successors must be an object of kind -> what they do." % label)
			continue
		for kind: Variant in kinds:
			var where := "Staff %s's successor %s" % [label, kind]
			if seen.has(kind):
				problems.append("%s is also on %s's record; each kind belongs to one record." % [where, seen[kind]])
			seen[kind] = label
			var spec: Variant = (kinds as Dictionary)[kind]
			if not spec is Dictionary:
				problems.append("%s must be an object." % where)
				continue
			if str((spec as Dictionary).get("post", "")).is_empty():
				problems.append("%s needs a post, the words for what they do." % where)
			if not Staff.ROOMS.has(str((spec as Dictionary).get("room", ""))):
				problems.append("%s works in an unknown room." % where)
			var skills: Variant = (spec as Dictionary).get("skills", {})
			if not skills is Dictionary:
				problems.append("%s: skills must be an object." % where)
			else:
				for key: Variant in skills:
					var value: Variant = (skills as Dictionary)[key]
					if value is Dictionary:
						if not FieldSkills.ALL.has(str((value as Dictionary).get("field_skill", ""))):
							problems.append("%s takes %s from an unknown field skill." % [where, key])
					elif not (value is int or value is float) or int(value) < 0 or int(value) > 3:
						problems.append("%s rates %s outside 0 to 3." % [where, key])
			var stands_in: Variant = (spec as Dictionary).get("stands_in", {})
			if stands_in is Dictionary and not (stands_in as Dictionary).is_empty():
				if not POSTS.has(str((stands_in as Dictionary).get("post", ""))):
					problems.append("%s stands in for an unknown post." % where)
				if str((stands_in as Dictionary).get("while_flag", "")).is_empty():
					problems.append("%s stands in with no while_flag." % where)
	return problems
