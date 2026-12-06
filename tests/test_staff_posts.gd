extends GutTest
## Staff are found by post, never by id (game-scope 5.2): each record lists
## the posts it holds, every post the game needs is held exactly once, and
## the holder of a post is found the way each part of the game looks them up,
## including or leaving out someone who has left.

const H := preload("res://tests/helpers.gd")

## Who holds each post in the shipped data.
const HOLDERS := {"infirmary_keeper": "margery_thole", "yard_master": "jory_brask", "d_bout_opponent": "jory_brask",
	"examiner": "hugh_tallis", "warden": "mirabel_lune", "visiting_examiner": "thava_sorn"}


func test_every_post_is_held_by_its_member_of_staff() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	for post: String in HOLDERS:
		assert_eq(StaffPosts.id_of(sim.staff, post), HOLDERS[post], post)
		assert_eq(StaffPosts.holder(sim.staff, post).id, HOLDERS[post], post)
	assert_eq(StaffPosts.validate(sim.data), [] as Array[String])
	assert_eq(StaffPosts.REQUIRED.size(), StaffPosts.POSTS.size(), "every post is needed")


func test_someone_who_has_left_answers_only_when_asked_to() -> void:
	var sim := Simulation.new(H.content_data(), 1)
	(sim.staff["margery_thole"] as Staff).gone = true
	assert_null(StaffPosts.holder(sim.staff, "infirmary_keeper"), "not on the staff")
	assert_eq(StaffPosts.holder(sim.staff, "infirmary_keeper", true).id, "margery_thole", "but her record answers")
	assert_eq(StaffPosts.id_of(sim.staff, "infirmary_keeper"), "margery_thole")
	assert_null(StaffPosts.holder(sim.staff, "no_such_post", true))
	assert_eq(StaffPosts.id_of(sim.staff, "no_such_post"), "")


func _records_with(changes: Dictionary) -> Array:
	var out: Array = []
	for record: Dictionary in GameData.load_default().staff_defs:
		var copy := record.duplicate(true)
		if changes.has(copy["id"]):
			copy["posts"] = changes[copy["id"]]
		out.append(copy)
	return out


func _problems(changes: Dictionary) -> Array[String]:
	return StaffPosts.validate(H.custom_data([], [], {}, {"staff": _records_with(changes)}))


func test_each_mistake_has_its_own_message() -> void:
	assert_has(_problems({"thava_sorn": []}),
		"No member of staff holds the visiting_examiner post. Its holder: %s" % StaffPosts.POSTS["visiting_examiner"])
	assert_has(_problems({"hugh_tallis": ["examiner", "warden"]}),
		"The warden post is held by hugh_tallis and mirabel_lune; each post has one holder.")
	var unknown := _problems({"hugh_tallis": ["examiner", "cook"]})
	assert_eq(unknown.size(), 1)
	assert_string_starts_with(unknown[0], "Staff hugh_tallis holds an unknown post, cook; the posts are ")
	assert_has(_problems({"hugh_tallis": "examiner"}), "Staff hugh_tallis: posts must be a list.")


func test_successors_live_on_the_records_that_take_them_on() -> void:
	var data := GameData.load_default()
	assert_eq(str(data.successor_kind("orderly")["room"]), "infirmary")
	assert_eq(str(data.successor_kind("bout_veteran")["stands_in"]["post"]), "d_bout_opponent")
	assert_true(data.successor_kind("cook").is_empty())
	var sim := Simulation.new(H.content_data(), 1)
	var stand_ins := StaffPosts.stand_ins_for(StaffPosts.holder(sim.staff, "d_bout_opponent"), "d_bout_opponent")
	assert_eq(stand_ins, [["bout_veteran", "shoulder_gone"]] as Array[Array])


func _with_successors(id: String, kinds: Variant) -> Array[String]:
	var records: Array = []
	for record: Dictionary in GameData.load_default().staff_defs:
		var copy := record.duplicate(true)
		if copy["id"] == id:
			copy["successors"] = kinds
		records.append(copy)
	return StaffPosts.validate(H.custom_data([], [], {}, {"staff": records}))


func test_each_successor_mistake_has_its_own_message() -> void:
	var where := "Staff hugh_tallis's successor"
	assert_has(_with_successors("hugh_tallis", {"orderly": {"post": "Clerk", "room": "testing", "skills": {}}}),
		"Staff margery_thole's successor orderly is also on hugh_tallis's record; each kind belongs to one record.",
		"reported on the later record, in file order")
	assert_has(_with_successors("hugh_tallis", {"aide": {"post": "", "room": "testing", "skills": {}}}),
		"%s aide needs a post, the words for what they do." % where)
	assert_has(_with_successors("hugh_tallis", {"aide": {"post": "Aide", "room": "kitchen", "skills": {}}}),
		"%s aide works in an unknown room." % where)
	assert_has(_with_successors("hugh_tallis", {"aide": {"post": "Aide", "room": "testing", "skills": {"oral": 5}}}),
		"%s aide rates oral outside 0 to 3." % where)
	assert_has(_with_successors("hugh_tallis", {"aide": {"post": "Aide", "room": "testing",
		"skills": {"oral": {"field_skill": "juggling"}}}}), "%s aide takes oral from an unknown field skill." % where)
	assert_has(_with_successors("hugh_tallis", {"aide": {"post": "Aide", "room": "testing", "skills": {},
		"stands_in": {"post": "cook", "while_flag": ""}}}), "%s aide stands in for an unknown post." % where)
	assert_has(_with_successors("hugh_tallis", {"aide": {"post": "Aide", "room": "testing", "skills": {},
		"stands_in": {"post": "examiner", "while_flag": ""}}}), "%s aide stands in with no while_flag." % where)
	assert_has(_with_successors("hugh_tallis", ["aide"]),
		"Staff hugh_tallis: successors must be an object of kind -> what they do.")
