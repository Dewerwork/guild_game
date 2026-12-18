extends SceneTree
## Saves screenshots of the game after a few days of random play, for
## checking how the screen looks without clicking through it by hand. It
## never reads or writes the player's settings file.
##
## It needs a real display (not --headless). On Linux without one:
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . -s tools/screenshot.gd -- --days=3 --out=shots --dialogs
##
## Every picture is saved twice: at 1920 by 1080 (name_1080.png) and at
## 1920 by 1200 (name_1200.png), where the taller window shows more above.
##
## Always: the base view (the hall and the desk), under the desk, the board,
## the hallway, and each room; then the desk in use in the evening (files
## resting, a form put aside), leaned in on the clerk's map over that desk,
## the reading kit up mid-reading (a found piece on the mat, the glass over
## it, a rune lit and one tried), the book of enchantments open beside it at
## the grid and at the curses, the alchemy kit up with a material worked and
## the book beside it at a process, the desk mid-dispatch (a job's slip laid
## out, two files in the party row beside it, a piece and a piece's card on
## it), and under the desk in use (a thing stored in the drawer, one on the
## floor).
## With --dialogs also: every kind of paper (the first and second page of a
## long one), the talk view for each dealing (a chat with its transcript and
## a file over it, a client's posting, a sign-up, a dispatch, a debrief and
## a trade when the day has one), a talk in a room with the clipboard, and
## an exam in a room.
##
## Flags: --seed=N (default 42); --days=N random days to play first (default
## 3; 0 catches the first morning); --out=DIR (default user://shots);
## --wait=SECONDS to let people walk to their places first (default 3);
## --dialogs; --only=a,b to save only the pictures so named.
##
## With --tutorial it plays the outgoing clerk's last week instead, with the
## player who knows nothing but the screen (tools/mark_follower.gd), and
## saves that week's pictures as that player comes to them: the letter of
## appointment, her first scene, the arrow down under the desk, the first
## talk, the sign-up and posting forms mid-way, the bare cork to pin to, the
## dispatch form, the early end, the second morning, a debrief, day 4's
## overdue party marked on the way to the drawer and at it, the hallway and
## the Infirmary on day 5, her farewell on day 7, and her crib book open.

const MainScene := preload("res://ui/main.tscn")
const RandomPlayer := preload("res://tools/random_player.gd")
const Main := preload("res://ui/main.gd")
const Paper := preload("res://ui/paper/paper.gd")
const Follower := preload("res://tools/mark_follower.gd")
const DeskView := preload("res://ui/views/desk_view.gd")
const ArmouryDialog := preload("res://ui/armoury_dialog.gd")

const SIZES := {"1080": Vector2i(1920, 1080), "1200": Vector2i(1920, 1200)}

var main: Main
var _out := "user://shots"
var _only: PackedStringArray = []
var _saved := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game_seed := 42
	var day_count := 3
	var dialogs := false
	var wait_seconds := 3.0
	var tutorial := false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			game_seed = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--days="):
			day_count = int(arg.trim_prefix("--days="))
		elif arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg == "--dialogs":
			dialogs = true
		elif arg == "--tutorial":
			tutorial = true
		elif arg.begins_with("--wait="):
			wait_seconds = float(arg.trim_prefix("--wait="))
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	main = MainScene.instantiate()
	main.start_seed = game_seed
	main.stamp_seconds = 0.0
	main.use_settings = false
	main.skip_moves = true
	main.start_tutorial = tutorial
	root.add_child(main)
	if tutorial:
		await _tutorial_week()
		print("Saved %d pictures to %s" % [_saved, ProjectSettings.globalize_path(_out)])
		quit()
		return
	var player := RandomPlayer.new(game_seed)
	for i: int in range(day_count):
		player.play_day(main.sim)
	main.refresh()
	await create_timer(wait_seconds).timeout

	await _views()
	if dialogs:
		await _papers()
		await _talks()
		await _rooms_in_use()
	print("Saved %d pictures to %s" % [_saved, ProjectSettings.globalize_path(_out)])
	quit()


## Saves the screen as it is, at each size.
func _shot(name: String) -> void:
	if not _only.is_empty() and not _only.has(name):
		return
	for tag: String in SIZES:
		root.size = SIZES[tag]
		for i: int in range(6):
			await process_frame
		var path := "%s/%s_%s.png" % [_out, name, tag]
		root.get_texture().get_image().save_png(path)
		_saved += 1
	root.size = SIZES["1080"]
	await process_frame


func _settle(frames: int = 3) -> void:
	for i: int in range(frames):
		await process_frame


## Puts every paper down, ends any talk, and goes back to the hall.
func _leave() -> void:
	for round: int in range(6):
		var open := get_nodes_in_group(Paper.GROUP).filter(func(node: Node) -> bool:
			return main.is_ancestor_of(node) and (node as Control).visible and node != main.question_sheet and node != main.exam_sheet)
		if open.is_empty():
			break
		for paper: Paper in open:
			paper.put_away()
		await process_frame
	if not main._counter.is_empty():
		main._put_aside()
	if not main._exam.is_empty():
		main._close_exam()
	main._put_away_calling()
	await _settle()
	if main.view_manager.current() != "desk":
		await main.view_manager.go("desk")
	await _settle()


## Walks into a view; a scene of a story waiting in a room is heard later.
func _go(id: String) -> bool:
	await main.view_manager.go(id)
	await _settle()
	if main.view_manager.current() == "talk" and id != "talk":
		main._put_aside()
		await _settle()
		await main.view_manager.go(id)
		await _settle()
	return main.view_manager.current() == id


# --- The views ----------------------------------------------------------------------

func _views() -> void:
	await _shot("hall")
	await main.go_to_shelf()
	await _shot("under_the_desk")
	await _leave()
	await main.go_to_board()
	await _shot("board")
	await _leave()
	await main.go_to_hallway(true)
	await _shot("hallway")
	for id: String in main.view_manager._views.keys():
		if id in ["desk", "talk", "board", "shelf", "hallway"]:
			continue
		if await _go(id):
			await _shot("room_%s" % id)
	await _leave()
	await _desk_in_use()


## The desk in use, in the evening: things along the back band, three files
## put down resting with their sheet cards, a form put aside, the candlelight;
## leaned in on the map over it; then under the desk with a thing stored in
## the drawer and one on the floor.
func _desk_in_use() -> void:
	if not _only.is_empty() and not _only.has("desk_in_use") and not _only.has("under_the_desk_in_use") \
			and not _only.has("leaned_in_map") and not _only.has("reading_kit") and not _only.has("enchantments_book") \
			and not _only.has("enchantments_curses") and not _only.has("desk_dispatch") and not _only.has("alchemy_kit") \
			and not _only.has("alchemy_book"):
		return
	var moved := 0
	for row: Dictionary in main.sim.view()["armoury"]:
		if row["in_store"] and str(row["room"]) == "armoury" and moved < 6:
			main.sim.move_item(int(row["uid"]), "desk")
			moved += 1
	main.refresh()
	var files := main.sim.files_view()
	for i: int in range(mini(3, files.size())):
		main._on_open_file(str(files[i]["id"]))
		await _settle(2)
		main.file_dialog.close_file()
		await _settle(2)
	main.desk_view.show_waiting_form(true)
	main.desk_view.show_evening(true)
	await _shot("desk_in_use")
	# Leaned in on the map, unfolded over the same desk (DR-32, DR-33).
	if main.desk_view.desk_map.visible:
		await main.open_map()
		await _settle(4)
		await _shot("leaned_in_map")
		await main.level_view()
		await _settle(2)
	if _only.is_empty() or _only.has("reading_kit") or _only.has("enchantments_book") or _only.has("enchantments_curses"):
		await _reading_kit()
	if _only.is_empty() or _only.has("alchemy_kit") or _only.has("alchemy_book"):
		await _alchemy_kit()
	if _only.is_empty() or _only.has("desk_dispatch"):
		await _desk_dispatch()
	var desk := main.desk_view
	var things: Array = desk.motion.keys().filter(func(key: String) -> bool: return key.begins_with("item:"))
	if things.size() >= 2:
		desk.put_back(str(things[0]), Vector2(960, 300))
		desk.motion.push(str(things[0]), Vector2(0, 2400))
		for i: int in range(120):
			desk.motion.tick()
		main.pick_up_thing(int(str(things[1]).get_slice(":", 1)))
		main.put_down_in_drawer()
	main.refresh()
	await main.go_to_shelf()
	await _shot("under_the_desk_in_use")
	desk.show_waiting_form(false)
	await _leave()
	main.refresh()


## The lever at Reading and the kit up through the hatch (DS5), mid-reading:
## a found piece on the mat (one is put in the stores if none is there),
## the glass swung over it, its first rune lit and another tried.
func _reading_kit() -> void:
	var uid := -1
	for row: Dictionary in main.sim.view()["armoury"]:
		if bool(row.get("unread", false)) and row["in_store"]:
			uid = int(row["uid"])
			break
	if uid < 0:
		main.sim._store("ashford_falchion")
		main.sim.changed()
		uid = int(main.sim.armoury[main.sim.armoury.size() - 1]["uid"])
	main.refresh()
	if not await main.pull_lever("reading"):
		print("  (no reading kit: the switch is off)")
		return
	main._lay_on_mat(uid)
	if main.sim.calendar.slots_left <= 0:
		# Late in the day: a time slot for the picture's sake.
		main.sim.calendar.slots_left = 1
	main._on_glass_swung(uid)
	await _settle(2)
	var entry := main.sim.find_stored(uid)
	var all := Enchant.runes(Enchant.of_item(main.sim.data.item_def(str(entry["item"]))), main.sim.data)
	var order := Reading.slots(entry, main.sim.data)
	if order.size() >= 2:
		var first: String = all[order[0]]
		main.reading_kit.picked = 0
		main.reading_kit.test_requested.emit(uid, 0, first if main.sim.data.aspects.has(first) else "earth")
		await _settle(2)
		var tried := "wind" if all[order[1]] != "wind" else "fire"
		main.reading_kit.picked = 1
		main.reading_kit.test_requested.emit(uid, 1, tried)
		await _settle(30)
	# Notices the tests brought are read first: the kit shows clear.
	for i: int in range(10):
		if not main.notice_dialog.visible:
			break
		main.notice_dialog.put_away()
		await _settle(2)
	await _shot("reading_kit")
	# The book of enchantments lifted from its place beside the kit (DS7):
	# at the grid, as a skill picked on the rune sheet turns it, and at the
	# curses.
	main.open_enchantments_book("grid")
	await _settle(30)
	await _shot("enchantments_book")
	main.enchantments_book.go_to("Section_curses")
	await _settle(10)
	await _shot("enchantments_curses")
	main.enchantments_book.put_away()
	await _settle(2)
	await main.pull_lever("desk")
	await _settle(2)


## The lever at Alchemy and its kit up (desk build brief section 12; K10):
## the materials in its tray (a few of each kind put in the stores first),
## the first tool that takes one dry material worked once, and one material
## lying in the first tool that takes two. Then the book of enchantments
## lifted beside it, turned to that tool's process.
func _alchemy_kit() -> void:
	var kinds := 0
	for id: String in main.sim.data.items:
		if Alchemy.is_material(main.sim.data.item_def(id)) and kinds < 8:
			main.sim._store(id)
			main.sim._store(id)
			kinds += 1
	main.sim.changed()
	main.refresh()
	if not await main.pull_lever("alchemy"):
		print("  (no alchemy kit: the switch is off)")
		return
	var kit := main.alchemy_kit
	var bench := main.sim.bench_view()
	var two := ""
	for process: Dictionary in bench["processes"]:
		var takes := int(process["takes"])
		for kind: Dictionary in bench["materials"]:
			if takes == 1 and bool(process["dry"]) and bool(kind["dry"]) and not kit.held.has(str(process["id"])):
				kit._pick(str(kind["item"]))
				kit._on_tool(str(process["id"]))
				kit._on_tool(str(process["id"]))
				await _settle(2)
				break
			if takes == 2 and two.is_empty():
				two = str(process["id"])
				kit._put(two, str(kind["item"]))
				break
	await _settle(10)
	# Notices the day brought are read first: the kit shows clear.
	for i: int in range(10):
		if not main.notice_dialog.visible:
			break
		main.notice_dialog.put_away()
		await _settle(2)
	await _shot("alchemy_kit")
	main.open_enchantments_book("process_" + str((bench["processes"][0] as Dictionary)["id"]))
	await _settle(30)
	await _shot("alchemy_book")
	main.enchantments_book.put_away()
	await _settle(2)
	await main.pull_lever("desk")
	await _settle(2)


## The desk mid-dispatch (DS6; DR-8): a job's slip laid in the workspace,
## the first two in the hall in the party row beside it, a piece lying
## at the desk let go on it and another piece's card from the stock ledger.
func _desk_dispatch() -> void:
	var view := main.sim.view()
	var slips: Array = view["desk_slips"] + view["board"]
	if slips.is_empty() and not (view["desk"] as Array).is_empty():
		# Nothing posted lies about: the first client's job is posted.
		var quest_id := str(view["desk"][0]["id"])
		var key := Simulation.intake_key(quest_id)
		main.sim.see_client(quest_id)
		main.sim.set_form(quest_id, "rating", "D")
		main.sim.set_form(quest_id, "party_size", 2)
		main.sim.choose(key, "talk_fee")
		main.sim.choose(key, "accept_fee")
		main.sim.post_quest(quest_id)
		main.refresh()
		view = main.sim.view()
		slips = view["desk_slips"] + view["board"]
	# The free first, then anyone else in the hall.
	var free: Array = (view["hall"] as Array).filter(func(row: Dictionary) -> bool: return bool(row["available"])) \
		+ (view["hall"] as Array).filter(func(row: Dictionary) -> bool:
			return not bool(row["available"]) and not bool(row["waiting_debrief"]))
	if slips.is_empty() or free.size() < 2:
		print("  (no job to lay out, or nobody free: %d slips, %d free, %d clients)" % [slips.size(), free.size(), (view["desk"] as Array).size()])
		return
	for key: String in main.layout.desk.keys():
		if key.begins_with("file:"):
			main.layout.forget_at_desk(key)
	main.desk_view.show_evening(false)
	await main._open_dispatch(str(slips[0]["id"]))
	await _settle(2)
	main._place_row(str(free[0]["id"]), 1)
	main._place_row(str(free[1]["id"]), 2)
	var desk := main.desk_view
	var pieces: Array = []
	for row: Dictionary in main.sim.view()["armoury"]:
		if ArmouryDialog.can_go_out(row):
			pieces.append(row)
	for row: Dictionary in pieces:
		if str(row["room"]) == "desk" and desk.motion.has("item:%d" % int(row["uid"])):
			# Under the trip, right of the map that lies under the slip.
			desk.snap("item:%d" % int(row["uid"]), DeskView.WORK_AT + Vector2(170, 312))
			main._tick_kit(int(row["uid"]))
			break
	for row: Dictionary in pieces:
		if not main.job_kit().has(int(row["uid"])):
			main._on_card_dropped(int(row["uid"]), desk.job_slip.get_global_transform() * Vector2(80, 560))
			break
	# Only the row's folders lie by the slip.
	for key: String in main.layout.desk.keys():
		if key.begins_with("file:") and not main.job_row().has(key.trim_prefix("file:")):
			main.layout.forget_at_desk(key)
	main.refresh()
	# Leaned in over the slip (quest slip QS4), once the lean has settled.
	await main.desk_view.lean_settled()
	await _settle(4)
	await _shot("desk_dispatch")
	main.put_away_form()
	await main.desk_view.lean_settled()
	await _settle(2)


# --- The papers ---------------------------------------------------------------------

## Saves a paper's first page, and its second if it has one.
func _paper(name: String, paper: Paper) -> void:
	await _settle(4)
	if paper == null or not paper.is_visible_in_tree():
		print("  (no %s today)" % name)
		return
	await _shot(name)
	if paper.page_count() > 1:
		paper.turn_to(1)
		await _shot("%s_page2" % name)
		paper.turn_to(0)


func _first_available() -> String:
	for row: Dictionary in main.sim.view()["hall"]:
		if bool(row["available"]):
			return str(row["id"])
	return ""


func _papers() -> void:
	var view := main.sim.view()
	var someone := _first_available()
	# A file (kind "file"), with all its pages.
	if not someone.is_empty():
		main._on_open_file(someone)
		await _paper("paper_file", main.file_dialog)
		await _leave()
		# An order: the send chit.
		main.open_send_chit(someone)
		await _paper("paper_send_chit", main.send_chit)
		await _leave()
	# Books and ledgers from the desk and under it.
	for entry: Array in [["paper_slip_tray", main._on_tray, main.dispatch_form], ["paper_tracking_book", main._on_tracking_book, main.tracking_book],
			["paper_stock_ledger", main._on_armoury, main.armoury_dialog], ["paper_calendar", main.open_calendar, main.notice_dialog],
			["paper_tally", main.open_tally, main.notice_dialog], ["paper_map", main.desk_view.map_pressed.emit, main.map_paper]]:
		(entry[1] as Callable).call()
		await _paper(str(entry[0]), entry[2])
		await _leave()
	await main._open_book("day")
	await _paper("paper_day_book", main.day_book)
	await _leave()
	await main.go_to_shelf()
	main.open_cash_box()
	await _paper("paper_cash_box", main.cash_ledger)
	await _leave()
	# A slip, read in full.
	for slip: Dictionary in view.get("board", []):
		await main.go_to_board()
		main.read_slip(str(slip["id"]))
		await _paper("paper_slip", main.slip_reader)
		await _leave()
		break
	# A notice: the month so far, if one has been kept, or the calendar's page.
	if not main._month_summary.is_empty():
		main._on_month_summary()
		await _paper("paper_notice", main.notice_dialog)
		await _leave()
	# The strongbox and the ward ledger, where the campaign has them.
	if await _go("stairs"):
		main.open_strongbox()
		await _paper("paper_strongbox", main.strongbox_paper)
		await _leave()
	if await _go("magic_room"):
		main.open_ward_ledger()
		await _paper("paper_ward_ledger", main.ward_ledger)
		await _leave()
	if await _go("infirmary"):
		main.open_infirmary_paper()
		await _paper("paper_infirmary", main.infirmary_paper)
		await _leave()


# --- Talking face to face -----------------------------------------------------------

func _talks() -> void:
	var view := main.sim.view()
	var someone := _first_available()
	if not someone.is_empty():
		# A chat: the column, the sheet's front and back, and a file over it.
		main._on_talk(someone)
		await _settle(6)
		var key := Simulation.chat_key(someone)
		for round: int in range(2):
			var talk := main.sim.conversation_view(key)
			for choice: Dictionary in talk.get("choices", []):
				if not bool(talk.get("ended", false)) and bool(choice.get("enabled", true)) and main._is_topic(key, str(choice["id"])):
					main._on_choose(key, str(choice["id"]))
					break
			await _settle(4)
		await _shot("talk_chat")
		main.question_sheet.show_side(2)
		await _shot("talk_transcript")
		main.question_sheet.show_side(1)
		main._on_open_file(someone)
		await _paper("talk_file", main.file_dialog)
		await _leave()
	view = main.sim.view()
	if not (view["desk"] as Array).is_empty():
		main._on_see_client(str(view["desk"][0]["id"]))
		await _settle(6)
		await _paper("talk_client", main.interview_dialog)
		await _leave()
	for applicant: Dictionary in view.get("applicants", []):
		main._on_see_applicant(str(applicant["id"]))
		await _settle(6)
		await _paper("talk_sign_up", main.sign_up_dialog)
		await _leave()
		break
	for slip: Dictionary in view.get("board", []):
		var call: Array = []
		for row: Dictionary in view["hall"]:
			if bool(row["available"]) and call.size() < 3:
				call.append(str(row["id"]))
		main._open_dispatch(str(slip["id"]), call)
		await _settle(6)
		await _paper("talk_dispatch", main.dispatch_form)
		await _leave()
		break
	for party: Dictionary in view.get("waiting_debrief", []):
		main._on_debrief(int(party["id"]))
		await _settle(6)
		await _paper("talk_debrief", main.debrief_dialog)
		await _leave()
		break
	for trader: Dictionary in view.get("traders", []):
		main._on_trade(str(trader["id"]))
		await _settle(6)
		await _paper("talk_trade", main.trade_dialog)
		await _leave()
		break
	for row: Dictionary in view.get("tracking", []):
		if bool(row.get("overdue", false)) or str(row.get("status", "")) == "missing":
			main._on_search_order(int(row["party_id"]))
			await _settle(6)
			await _paper("talk_search_order", main.search_order)
			await _leave()
			break


# --- Rooms in use -------------------------------------------------------------------

func _rooms_in_use() -> void:
	# A talk in a room, on the clipboard: whoever keeps the Infirmary.
	if await _go("infirmary"):
		var keeper: Dictionary = (main.sim.view()["rooms"] as Dictionary).get("infirmary", {}).get("staff", {})
		if not keeper.is_empty():
			main.talk_to_staff(str(keeper["id"]))
			await _settle(6)
			await _shot("talk_in_a_room")
		await _leave()
	# An exam in its room, part way.
	var candidate := _first_available()
	if not candidate.is_empty():
		var ordered: Dictionary = main.sim.order_exam(candidate, "D")
		if bool(ordered.get("ok", false)):
			main.refresh()
			await main._open_exam(int(ordered["run"]["id"]), {})
			await _settle(6)
			for i: int in range(2):
				main._on_exam_move(int(ordered["run"]["id"]), "hold")
				await _settle(4)
			await _shot("exam_in_a_room")
		else:
			print("  (no exam could be ordered today)")
		await _leave()


# --- The tutorial week ---------------------------------------------------------------


## The week's pictures, each taken the first time the screen is so: the
## lesson and step on the note ("" for any), the view ("" for any, "notice"
## for a notice lying open), who is at the counter
## ("" for any), and the earliest day.
const TUTORIAL_SHOTS := {
	"tutorial_letter": ["", "notice", "", 1],
	"tutorial_first_scene": ["", "talk", "staff", 1],
	"tutorial_day1_arrow_down": ["d1_look_down/1", "desk", "", 1],
	"tutorial_day1_first_talk": ["d1_follow_up/1", "talk", "", 1],
	"tutorial_day1_sign_up": ["d1_sign/1", "talk", "", 1],
	"tutorial_day1_posting": ["d1_client/", "talk", "client", 1],
	"tutorial_day1_pin": ["d1_pin/4", "board", "", 1],
	"tutorial_day1_dispatch": ["d1_dispatch_t2/", "talk", "", 1],
	"tutorial_day1_early_end": ["d1_end_early", "", "", 1],
	"tutorial_day2_morning": ["", "talk", "staff", 2],
	"tutorial_day2_debrief": ["d2_ask_more/1", "talk", "", 2],
	"tutorial_day4_overdue": ["d4_overdue/1", "desk", "", 4],
	"tutorial_day4_drawer": ["d4_overdue/1", "shelf", "", 4],
	"tutorial_day5_hallway": ["d5_assess/1", "hallway", "", 5],
	"tutorial_day5_infirmary": ["d5_assess/2", "infirmary", "", 5],
	"tutorial_day7_farewell": ["", "talk", "staff", 7],
}


## Played by the player who knows nothing but the screen
## (tools/mark_follower.gd), so every picture is of a moment a new player
## reaches by doing only what is marked.
func _tutorial_week() -> void:
	var follower := Follower.new(main)
	var taken := {}
	# As fast as the machine draws: the week is some hundreds of turns.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await _settle(6)
	follower.before_turn = func() -> void:
		main.guide.tick()
		await _settle(2)
		var step: String = main.guide.step_key()
		var view: String = "notice" if main.notice_dialog.visible else main.view_manager.current()
		var counter := str(main._counter.get("kind", ""))
		var day := int(main.sim.view()["day"])
		for shot: String in TUTORIAL_SHOTS:
			var want: Array = TUTORIAL_SHOTS[shot]
			if taken.has(shot) or day < int(want[3]) or (not str(want[1]).is_empty() and view != str(want[1])):
				continue
			if (str(want[0]).is_empty() or step.begins_with(str(want[0]))) and (str(want[2]).is_empty() or counter == str(want[2])) \
					and (want[2] != "staff" or day == int(want[3])):
				taken[shot] = true
				print("  %s (day %d)" % [shot, day])
				await _settle(8)
				await _shot(shot)
	await follower.play(func() -> bool:
		return int(main.sim.view()["day"]) >= 8 or not bool(main.sim.onboarding_view().get("active", false)), 3000)
	await _leave()
	await _go("shelf")
	await _shot("tutorial_crib_book_in_drawer")
	await main._open_book("crib")
	await _settle(6)
	main.guide.crib_book.turn_to(1)
	await _settle(6)
	await _shot("tutorial_crib_book")
