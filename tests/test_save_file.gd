extends GutTest
## The save file (architecture 2.7): a campaign goes to bytes and back whole;
## a file that is not a save, a damaged one and one from a newer game are
## each refused in plain words; changed content loads with a warning, and
## content that has gone refuses the load and names what is missing; an old
## save is brought up to date a version at a time.

const Golden := preload("res://tools/golden.gd")
const H := preload("res://tests/helpers.gd")
## The cast's and Garrick's own lines written in dialog stage D8, after the
## fixtures: the campaigns they were saved from were played without them.
## The shared lines of that stage are known by their ids (_written_since).
const WRITTEN_SINCE: Array[String] = ["hob.person.middling", "hob.person.shared.fire", "hob.keeping.more", "hob.work.none",
	"hob.work.seek.far", "hob.yourself.nothing", "hob.quest.mixed.more", "hob.plain.quest", "hob.plain.person",
	"hob.excuse.kettle", "tamsin.person.middling", "tamsin.person.shared.road", "tamsin.keeping.more",
	"tamsin.work.seek.carry", "tamsin.work.dread.graves", "tamsin.yourself.nothing", "tamsin.quest.mixed.more",
	"tamsin.relation.hob.family", "tamsin.plain.quest", "tamsin.plain.person", "tamsin.excuse.chores", "corvin.dodge",
	"corvin.dodge.pressed", "corvin.person.middling", "corvin.person.shared.road", "corvin.yourself.nothing",
	"corvin.quest.mixed.more", "corvin.plain.quest", "corvin.plain.person", "garrick.keeping", "garrick.person.middling",
	"garrick.person.shared", "garrick.excuse", "garrick.work.open", "garrick.work.none", "garrick.yourself.nothing",
	"garrick.quest.good", "garrick.quest.mixed", "garrick.quest.bad", "garrick.plain.quest", "garrick.plain.person",
	"garrick.plain.work"]
## Words a client may have said in the fixtures that the content has changed
## since: the words now -> the words then. The town renamed old Pell (q010),
## since Odo Pell is on the roster, after save_v8 and before save_v9.
const SAID_BEFORE := {"old Mossop's coat": "old Pell's coat"}
## The last fixture written before those words changed.
const SAID_BEFORE_UNTIL := 8
## The clerk's offer to see to someone's kit, now and as it was worded before
## dialog D1, when the fixtures to save_v15 were written: a save keeps the
## choices of a conversation as they were offered.
const OFFERED_BEFORE := {
	"That old militia sword could be reforged. The guild will pay the smith.": "That old militia sword could do with seeing to.",
}
## The last fixture written before those words changed.
const OFFERED_BEFORE_UNTIL := 15

var _sim: Simulation
var _bytes: PackedByteArray


func before_all() -> void:
	_sim = Golden.play(Golden.CAMPAIGNS[0])
	_bytes = SaveFile.pack(_sim.snapshot(), {"layout": {"slips": {"q001": {"x": 3}}}}, "abc")


func test_a_campaign_goes_to_bytes_and_back_whole() -> void:
	var back := SaveFile.unpack(_bytes, "abc")
	assert_true(back["ok"], str(back.get("error", "")))
	assert_eq(str(back["warning"]), "")
	assert_eq(var_to_bytes(back["game"]), var_to_bytes(_sim.snapshot()))
	assert_eq(back["screen"], {"layout": {"slips": {"q001": {"x": 3}}}})
	var header := SaveFile.header_of(_bytes)
	assert_eq([header["version"], header["day"], str(header["seed"])], [SaveFile.VERSION, _sim.calendar.day, str(_sim.rng_seed)])
	assert_lt(_bytes.size(), var_to_bytes(_sim.snapshot()).size() / 4, "compressed")
	var loaded := Simulation.from_save(Golden.data(), back["game"])
	assert_eq(JSON.stringify(loaded.snapshot(), "", true), JSON.stringify(_sim.snapshot(), "", true))


func test_what_is_not_a_save_or_is_damaged_is_refused_in_plain_words() -> void:
	assert_eq(str(SaveFile.unpack("hello".to_utf8_buffer(), "abc")["error"]), "This is not a saved campaign.")
	assert_eq(str(SaveFile.unpack(PackedByteArray(), "abc")["error"]), "This is not a saved campaign.")
	assert_eq(str(SaveFile.unpack(_bytes.slice(0, 30), "abc")["error"]), "The saved campaign is damaged: it is cut short.")
	var cut := _bytes.slice(0, _bytes.size() - 100)
	assert_eq(str(SaveFile.unpack(cut, "abc")["error"]), "The saved campaign is damaged: what it holds does not match its own tally.")
	var flipped := _bytes.duplicate()
	flipped[flipped.size() - 50] = (flipped[flipped.size() - 50] + 1) % 256
	assert_false(SaveFile.unpack(flipped, "abc")["ok"], "one changed byte is caught")
	var scribbled := _bytes.duplicate()
	scribbled[SaveFile.MAGIC.length() + 6] = 0
	assert_string_contains(str(SaveFile.unpack(scribbled, "abc")["error"]), "damaged")


func test_a_save_from_a_newer_game_is_refused() -> void:
	var start := SaveFile.MAGIC.length() + 4
	var length := _bytes.decode_u32(SaveFile.MAGIC.length())
	var header := _bytes.slice(start, start + length).get_string_from_utf8()
	var now := "\"version\":%d" % SaveFile.VERSION
	assert_true(header.contains(now))
	var later := header.replace(now, "\"version\":%d" % (SaveFile.VERSION + 1)).to_utf8_buffer()
	var size := PackedByteArray()
	size.resize(4)
	size.encode_u32(0, later.size())
	var newer := _bytes.slice(0, SaveFile.MAGIC.length())
	newer.append_array(size)
	newer.append_array(later)
	newer.append_array(_bytes.slice(start + length))
	assert_string_contains(str(SaveFile.unpack(newer, "abc")["error"]), "newer version of the game")


func test_changed_content_loads_with_a_warning() -> void:
	var back := SaveFile.unpack(_bytes, "something else")
	assert_true(back["ok"])
	assert_eq(str(back["warning"]), SaveFile.CHANGED_CONTENT)


func test_the_fingerprint_is_of_the_contents_files() -> void:
	var print := SaveFile.fingerprint()
	assert_eq(print.length(), 64)
	assert_eq(SaveFile.fingerprint(), print, "the same content, the same fingerprint")
	assert_ne(SaveFile.fingerprint("res://data/staff"), print, "other files, another")
	assert_ne(SaveFile.fingerprint("res://data/cast"), SaveFile.fingerprint("res://data/staff"))


func test_nothing_is_missing_from_a_save_on_the_content_it_was_made_with() -> void:
	assert_eq(SaveFile.missing(_sim.snapshot(), Golden.data()), [] as Array[String])


func test_content_that_has_gone_is_named() -> void:
	var game := _sim.snapshot()
	var bare := H.custom_data([H.quest("q1")], [], {}, {"staff": [], "traders": {"traders": []}, "items": {"items": []},
		"townsfolk": []})
	var missing := SaveFile.missing(game, bare)
	var first := str((game["adventurers"] as Array)[0]["id"])
	assert_has(missing, "the adventurer %s" % first)
	assert_has(missing, "the townsperson mags_dray")
	assert_false(missing.any(func(what: String) -> bool: return what.begins_with("the townsperson made_")),
		"a made townsperson is in the save")
	assert_true(missing.any(func(what: String) -> bool: return what.begins_with("the quest q")), str(missing.slice(0, 5)))
	assert_has(missing, "the member of staff hugh_tallis")
	assert_true(missing.any(func(what: String) -> bool: return what.begins_with("the item ")))
	assert_true(missing.any(func(what: String) -> bool: return what.begins_with("the tradesperson ")))
	var moved := game.duplicate(true)
	var key: Variant = (moved["conversations"] as Dictionary).keys()[0]
	moved["conversations"][key]["node_id"] = "no_such_node"
	moved["conversations"][key]["ended"] = false
	var gone := SaveFile.missing(moved, Golden.data())
	assert_eq(gone.size(), 1)
	assert_string_contains(gone[0], "no_such_node")


func test_an_old_save_is_brought_up_to_date_a_version_at_a_time() -> void:
	var steps := {
		1: func(saved: Dictionary) -> Dictionary:
			saved["game"]["renamed"] = saved["game"]["old_name"]
			saved["game"].erase("old_name")
			return saved,
		2: func(saved: Dictionary) -> Dictionary:
			saved["game"]["renamed"] = int(saved["game"]["renamed"]) * 2
			return saved,
	}
	var done := SaveFile.upgrade({"game": {"old_name": 21}, "screen": {}}, 1, 3, steps)
	assert_true(done["ok"])
	assert_eq(done["saved"]["game"], {"renamed": 42})
	assert_eq(SaveFile.upgrade({"game": {"x": 1}}, 3, 3, steps)["saved"]["game"], {"x": 1}, "already up to date")
	var stuck := SaveFile.upgrade({"game": {}}, 0, 3, steps)
	assert_string_contains(str(stuck["error"]), "old format (0)")
	assert_eq(SaveFile.steps().size(), SaveFile.VERSION - 1, "one step for each version before this one")
	for version: int in range(1, SaveFile.VERSION):
		assert_true(SaveFile.steps().has(version), "a step from version %d" % version)


func test_the_step_from_version_9_renames_hester_lune_and_odo_fenn_in_ids_and_words() -> void:
	var game := {"staff": {"hugh_tallis": {"fired_beats": ["day_one", "odo_fenn"]}, "hester_lune": {"id": "hester_lune"}},
		"conversations": {"staff:hester_lune": {"key": "staff:hester_lune"}},
		"action_log": [{"name": "talk_staff", "args": ["hester_lune"]}],
		"notes": ["Hester Lune read Odo Pell at The Circle.", "Hester says no.", "Hester Pike's orchard.",
			"H. Lune, Warden.", "Odo Fenn's files.", "asked_odo_fenn"]}
	var done: Dictionary = SaveFile.steps()[9].call({"game": game, "screen": {}})["game"]
	assert_eq((done["staff"] as Dictionary).keys(), ["hugh_tallis", "mirabel_lune"], "renamed in its place")
	assert_eq(done["staff"]["mirabel_lune"]["id"], "mirabel_lune")
	assert_eq(done["staff"]["hugh_tallis"]["fired_beats"], ["day_one", "fenn_odo"])
	assert_eq(done["conversations"].keys(), ["staff:mirabel_lune"])
	assert_eq(done["conversations"]["staff:mirabel_lune"]["key"], "staff:mirabel_lune")
	assert_eq(done["action_log"][0]["args"], ["mirabel_lune"])
	assert_eq(done["notes"], ["Mirabel Lune read Odo Pell at The Circle.", "Mirabel says no.", "Hester Pike's orchard.",
		"M. Lune, Warden.", "Fenn Odo's files.", "asked_fenn_odo"])


func test_a_save_is_written_whole_and_read_back() -> void:
	var path := "user://test_save_file.save"
	assert_eq(SaveFile.write(path, _bytes), "")
	assert_eq(SaveFile.read(path), _bytes)
	assert_false(FileAccess.file_exists(path + ".part"), "the half-written file is gone")
	assert_eq(SaveFile.write(path, "second".to_utf8_buffer()), "", "and written over")
	assert_eq(SaveFile.read(path).get_string_from_utf8(), "second")
	DirAccess.remove_absolute(path)
	assert_true(SaveFile.read(path).is_empty(), "no file reads as nothing")


## The content the save fixtures were played on: the tuning of their day
## (Golden.old_save_settings), and the staff in the order their files had then,
## the Warden's first while it was hester_lune.json. A save keeps its staff in
## the order it was written; a new campaign takes them in file order, and the
## order is the order they draw on the dice.
func _old_save_data() -> GameData:
	var data := H.content_data(Golden.old_save_settings())
	var warden := data.staff_def("mirabel_lune")
	data.staff_defs.erase(warden)
	data.staff_defs.push_front(warden)
	# The starting six had no sheets then: no attributes, field skills or kit
	# (quest resolution B36).
	for id: String in ["a01", "a02", "a03", "a04", "a05", "a06"]:
		for field: String in ["attributes", "field_skills", "inventory", "draft_fields"]:
			data.adventurer_def(id).erase(field)
	# Nor the lines of dialog stage D8's writing pass.
	var kept := func(line: Variant) -> bool: return not (line is Dictionary and _written_since(str(line.get("id", ""))))
	data.lines_generic["lines"] = (data.lines_generic["lines"] as Array).filter(kept)
	for sheet: Dictionary in data.adventurers:
		if sheet.get("lines") is Array:
			sheet["lines"] = (sheet["lines"] as Array).filter(kept)
	for turn: Dictionary in data.turns:
		turn["lines"] = (turn["lines"] as Array).filter(func(line: Dictionary) -> bool:
			return not _written_since(str(line.get("replaces", ""))))
	return data


static func _written_since(id: String) -> bool:
	return WRITTEN_SINCE.has(id) or id.begins_with("generic.voiced.") or id == "generic.answer.person.shared.any.2" \
		or (id.begins_with("generic.plain.") and id.ends_with(".more"))


## tests/fixtures/save_v1.save to save_v16.save were written by the game as
## it was at format versions 1 to 16: campaign 2 of the golden master, 1012
## actions in, a few actions into a day, with the golden master's settings of
## the time (Golden.old_save_settings). Brought up to date and played on,
## each ends as that campaign does played straight through.
##
## A rumour a client told before the save is kept in the words they said
## then. Where the content has changed those words since the fixtures were
## written (SAID_BEFORE: the words now, and then), the campaign played
## straight through is compared with the old words put back; so too a choice
## the clerk was offered before the save (OFFERED_BEFORE), for the fixtures
## written before the change.
func test_saves_from_each_old_version_are_brought_up_to_date_and_play_on() -> void:
	var campaign: Dictionary = Golden.CAMPAIGNS[1]
	var straight := Golden.play(campaign, _old_save_data())
	var actions: Array = straight.action_log
	var expected_now := Golden.digests(straight)
	var expected_since := expected_now.duplicate()
	var expected_then := expected_now.duplicate()
	var quests := JSON.stringify(straight.snapshot()["quests"], "", true)
	for now: String in SAID_BEFORE:
		quests = quests.replace(now, str(SAID_BEFORE[now]))
	expected_then["quests"] = quests.sha256_text()
	var conversations := JSON.stringify(straight.snapshot()["conversations"], "", true)
	for now: String in OFFERED_BEFORE:
		conversations = conversations.replace(now, str(OFFERED_BEFORE[now]))
	expected_now["conversations"] = conversations.sha256_text()
	expected_then["conversations"] = conversations.sha256_text()
	for version: int in range(1, SaveFile.VERSION):
		var bytes := FileAccess.get_file_as_bytes("res://tests/fixtures/save_v%d.save" % version)
		assert_eq(int(SaveFile.header_of(bytes)["version"]), version)
		var back := SaveFile.unpack(bytes, "v%d-fixture" % version)
		assert_true(back["ok"], str(back.get("error", "")))
		var game: Dictionary = back["game"]
		assert_false(game.has("yard_log") or game.has("mediated_on"), "the copies version 1 kept are gone")
		for adventurer: Dictionary in game["adventurers"]:
			assert_true(adventurer.has("flags") and not adventurer.has("story_flags"), "version 2's story_flags are flags")
		for event: Dictionary in game["events"]["events"]:
			assert_false(event.has("clerk_knows"), "version 3's flag on each event is gone")
		assert_gt((game["beliefs"]["rows"] as Array).size(), 0, "version 5 had no beliefs; hall news is rebuilt")
		assert_eq(int(game["marks_against"]), 0, "version 6 kept no marks against the clerk")
		assert_eq([game["good_reviews"], game["warnings"], game["reviews"]], [0, 0, []], "version 7 had no reviews")
		for adventurer: Dictionary in game["adventurers"]:
			assert_eq(adventurer["owed_back"], {}, "version 6 had nothing owed back")
		for adventurer: Dictionary in game["adventurers"]:
			for cond: Dictionary in adventurer["conditions"]:
				assert_true(cond.has("holder") and not cond.has("known") and not cond.has("named"),
					"version 4's known and named are the clerk's knowledge")
		assert_eq(SaveFile.missing(game, Golden.data()), [] as Array[String])
		if version <= 8:
			assert_false(game.has("town"), "version 8 had no town")
		assert_true((game["staff"] as Dictionary).has("mirabel_lune") and not (game["staff"] as Dictionary).has("hester_lune"),
			"version 9 named the Warden Hester Lune")
		for quest: Variant in (game["quests"] as Dictionary).values():
			assert_eq((quest as Dictionary)["client_greeting"], "", "version 10 had no greetings")
		for adventurer: Dictionary in game["adventurers"]:
			assert_eq([adventurer["town_thirds"], adventurer["kit_tended_day"], adventurer["debts"]], [{}, 0, []],
				"version 11 had no downtime")
			assert_eq(adventurer["advice"], {}, "version 12 had no advice")
		assert_eq(game["kin_visits"], {}, "version 13 had nobody come about a death")
		assert_eq(game["town_figures"], [], "version 14 kept no town's figure")
		assert_false(game.has("plot_world") or game.has("fallen_places"), "version 15 had no plots")
		for adventurer: Dictionary in game["adventurers"]:
			assert_false(adventurer.has("skill_levels") or adventurer.has("skill_knowledge"),
				"version 16 had no skill levels; they come from the sheet on the load")
		var loaded := Simulation.from_save(_old_save_data(), game)
		if version <= 8:
			assert_eq(loaded.town.keys(), straight.town.keys(), "and gains the town a new campaign on its seed has")
		else:
			# A saved town keeps the people it made; the written townsfolk added
			# since (The Drive's fourteen) join it on the load.
			for person: Dictionary in straight.data.townsfolk:
				assert_true(loaded.town.has(person["id"]), "%s joins the saved town" % person["id"])
		if game.has("town") and version <= 10:
			assert_false((game["town"] as Dictionary).has("hob_fenner"), "saved before the country clients, who join on the load")
		assert_eq(loaded.action_log.size(), 1012)
		assert_gt(JournalLookups.yard_lines(loaded).size(), 0, "the yard log is read from the Journal")
		for i: int in range(1012, actions.size()):
			loaded.apply_action(actions[i])
		var expected := expected_then if version <= SAID_BEFORE_UNTIL else expected_now
		if version > OFFERED_BEFORE_UNTIL:
			expected = expected_since
		var changed := Golden.changed_parts(expected, Golden.digests(loaded))
		if version > 8:
			# Its town was saved when the town was smaller; it keeps the people it
			# made then, so only the town differs from a campaign begun today.
			changed.erase("town")
		assert_eq(changed, [] as Array[String],
			"the version %d save, played on, ends as the campaign does" % version)
