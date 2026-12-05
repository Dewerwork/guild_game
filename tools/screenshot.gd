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
## Always: the base view (the hall and the desk's lip), the desk top, under
## the desk, the board, the hallway, and each room.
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
## clerk who does as she says (tools/tutorial_clerk.gd), and saves that
## week's pictures: day 1's first talk with her tag on the question sheet,
## the early end at the snuffer, day 4's overdue party marked on the way to
## the drawer and at it, the Infirmary on day 5, her at the door on day 7,
## and her crib book open.

const MainScene := preload("res://ui/main.tscn")
const RandomPlayer := preload("res://tools/random_player.gd")
const Main := preload("res://ui/main.gd")
const Paper := preload("res://ui/paper/paper.gd")
const TutorialClerk := preload("res://tools/tutorial_clerk.gd")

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
	await main.go_to_desk_top()
	await _shot("desk_top")
	await main.go_to_shelf()
	await _shot("under_the_desk")
	await _leave()
	await main.go_to_board()
	await _shot("board")
	await _leave()
	await main.go_to_hallway(true)
	await _shot("hallway")
	for id: String in main.view_manager._views.keys():
		if id in ["desk", "desk_top", "talk", "board", "shelf", "hallway"]:
			continue
		if await _go(id):
			await _shot("room_%s" % id)
	await _leave()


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
	# Books and ledgers from the desk top and under the desk.
	await main.go_to_desk_top()
	for entry: Array in [["paper_slip_tray", main._on_tray, main.dispatch_form], ["paper_tracking_book", main._on_tracking_book, main.tracking_book],
			["paper_stock_ledger", main._on_armoury, main.armoury_dialog], ["paper_calendar", main.open_calendar, main.notice_dialog],
			["paper_tally", main.open_tally, main.notice_dialog]]:
		(entry[1] as Callable).call()
		await _paper(str(entry[0]), entry[2])
		await _leave()
		await main.go_to_desk_top()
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


## Plays on, as the guide says, until she points at `target` (on or after
## `day`), or is at the door for "the_door". False if the week ended first.
func _play_to(clerk: TutorialClerk, target: String, day: int = 1) -> bool:
	clerk.stopped = false
	clerk.stop_when = func(sim: Simulation) -> bool:
		var view := sim.onboarding_view()
		return int(view["day"]) >= day and (view["points_at"] as Array).has(target)
	clerk.play_week(main.sim)
	main.refresh()
	await _settle(6)
	return clerk.stopped


func _tutorial_week() -> void:
	var clerk := TutorialClerk.new("full")
	var ob: Onboarding = main.sim.onboarding
	await _settle(6)
	await _shot("tutorial_first_morning")
	if await _play_to(clerk, "question_sheet"):
		var veteran := ob.role("veteran_at_home")
		if veteran != null:
			main._on_talk(veteran.id)
			await _settle(6)
		await _shot("tutorial_day1_first_talk")
		await _leave()
	if await _play_to(clerk, "snuffer"):
		await _shot("tutorial_day1_early_end")
	if await _play_to(clerk, "drawer", 4):
		await _shot("tutorial_day4_overdue")
		await _go("shelf")
		await _shot("tutorial_day4_drawer")
		await _leave()
	if await _play_to(clerk, "infirmary_door", 5):
		await _go("hallway")
		await _shot("tutorial_day5_hallway")
		main._show_room("infirmary", main.sim.view())
		await _go("infirmary")
		await _shot("tutorial_day5_infirmary")
		await _leave()
	if await _play_to(clerk, "the_door", 7):
		await _shot("tutorial_day7_door")
	await _go("shelf")
	await _shot("tutorial_crib_book_in_drawer")
	await main._open_book("crib")
	await _settle(6)
	main.guide.crib_book.turn_to(1)
	await _settle(6)
	await _shot("tutorial_crib_book")
