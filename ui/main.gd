extends Control
## The one screen of the prototype. Builds every panel in code, sends the
## player's clicks to the simulation, and redraws from sim.view() afterwards.
##
## Panels and dialogs only ever see sim.view(), so they cannot show a hidden
## value. The F3 overlay alone reads sim.debug_view().
##
## Every stamped action lands a stamp mark on its paper before the screen
## moves on. Start with a chosen seed from the command line:
##   godot --path . -- --seed=42

const UiKit := preload("res://ui/ui_kit.gd")
const TopBar := preload("res://ui/top_bar.gd")
const HallScene := preload("res://ui/hall_scene.gd")
const HallArt := preload("res://ui/art/hall_art.gd")
const Pixel := preload("res://ui/art/pixel.gd")
const IntakePanel := preload("res://ui/intake_panel.gd")
const BoardPanel := preload("res://ui/board_panel.gd")
const TrackingPanel := preload("res://ui/tracking_panel.gd")
const DayLogPanel := preload("res://ui/day_log_panel.gd")
const DispatchDialog := preload("res://ui/dispatch_dialog.gd")
const InterviewDialog := preload("res://ui/interview_dialog.gd")
const SignUpDialog := preload("res://ui/sign_up_dialog.gd")
const DebriefDialog := preload("res://ui/debrief_dialog.gd")
const AdventurerFile := preload("res://ui/file_dialog.gd")
const NoticeDialog := preload("res://ui/notice_dialog.gd")
const OverheardDialog := preload("res://ui/overheard_dialog.gd")
const TradeDialog := preload("res://ui/trade_dialog.gd")
const ArmouryDialog := preload("res://ui/armoury_dialog.gd")
const SearchDialog := preload("res://ui/search_dialog.gd")
const DebugOverlay := preload("res://ui/debug_overlay.gd")
const StampMark := preload("res://ui/stamp_mark.gd")

## Set before the node enters the tree to fix the seed (tests do this).
## Otherwise it comes from --seed=N, or is picked at random.
var start_seed: int = -1
## Set before the node enters the tree to play with other data (tests do
## this, for a one-month campaign). Otherwise the game's own files are loaded.
var start_data: GameData = null
## How long a stamp mark shows before the screen moves on. Tests set 0.
var stamp_seconds: float = 0.7
var sim: Simulation

var top_bar: TopBar
var hall: HallScene
var intake: IntakePanel
var board: BoardPanel
var tracking: TrackingPanel
var day_log: DayLogPanel
var interview_dialog: InterviewDialog
var sign_up_dialog: SignUpDialog
var dispatch_dialog: DispatchDialog
var debrief_dialog: DebriefDialog
var file_dialog: AdventurerFile
var overheard_dialog: OverheardDialog
var notice_dialog: NoticeDialog
var trade_dialog: TradeDialog
var armoury_dialog: ArmouryDialog
var search_dialog: SearchDialog
var debug_overlay: DebugOverlay
## The top layer, where stamp marks land. Blocks clicks while a stamp shows.
var effects: Control

var _notices: Array[Dictionary] = []
var _month_summary: Dictionary = {}


func _ready() -> void:
	theme = UiKit.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var data := start_data if start_data != null else GameData.load_default()
	for problem: String in data.validate():
		push_error(problem)
	_build()
	use_simulation(Simulation.new(data, _pick_seed()))


## Plays on with a different simulation. The game uses this once; tests use it
## to set up particular situations.
func use_simulation(new_sim: Simulation) -> void:
	sim = new_sim
	dispatch_dialog.fit_preview = sim.debug_fit_preview
	dispatch_dialog.warnings_for = sim.promise_warnings
	_notices.clear()
	_month_summary = {}
	refresh()


func _pick_seed() -> int:
	if start_seed >= 0:
		return start_seed
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			return int(arg.trim_prefix("--seed="))
	return randi() % 1000000


## The screen, top to bottom: the hall seen across the counter (with the
## quest board on the partition at its left and the top bar on the ceiling
## beam), then the desk top with the intake tray, tracking book, and day log.
func _build() -> void:
	var desk_top := HallScene.HEIGHT
	var screen := Vector2(1280, 720)
	var background := ColorRect.new()
	background.color = UiKit.BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var desk := TextureRect.new()
	desk.name = "Desk"
	var desk_art := HallArt.desk(ceili(screen.x / Pixel.SCALE), ceili((screen.y - desk_top) / Pixel.SCALE))
	desk.texture = Pixel.texture(desk_art)
	desk.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	desk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	desk.stretch_mode = TextureRect.STRETCH_SCALE
	desk.position = Vector2(0, desk_top)
	desk.size = Vector2(desk_art.get_size()) * Pixel.SCALE
	desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(desk)

	hall = HallScene.new()
	hall.position = Vector2.ZERO
	hall.size = Vector2(screen.x, desk_top)
	hall.debrief_requested.connect(_on_debrief)
	hall.file_requested.connect(_on_open_file)
	hall.overheard_requested.connect(_on_overhear)
	hall.client_requested.connect(_on_see_client)
	hall.trader_requested.connect(_on_trade)
	hall.applicant_requested.connect(_on_see_applicant)
	add_child(hall)

	board = BoardPanel.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.dispatch_requested.connect(_on_dispatch_requested)
	hall.board_slot.add_child(board)

	top_bar = TopBar.new()
	top_bar.position = Vector2.ZERO
	top_bar.size = Vector2(screen.x, 40)
	top_bar.end_day_pressed.connect(_on_end_day)
	top_bar.month_summary_pressed.connect(_on_month_summary)
	top_bar.armoury_pressed.connect(_on_armoury)
	add_child(top_bar)

	var papers := UiKit.hbox(10)
	papers.position = Vector2(10, desk_top + 10)
	papers.size = Vector2(screen.x - 20, screen.y - desk_top - 18)
	add_child(papers)

	intake = IntakePanel.new()
	intake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intake.size_flags_stretch_ratio = 1.08
	intake.see_requested.connect(_on_see_client)
	intake.reject_requested.connect(_on_reject)
	intake.trade_requested.connect(_on_trade)
	intake.send_away_requested.connect(_on_send_trader_away)
	intake.see_applicant_requested.connect(_on_see_applicant)
	intake.turn_away_applicant_requested.connect(_on_turn_away_applicant)
	intake.answer_request_requested.connect(_on_answer_request)
	intake.hear_story_requested.connect(_on_answer_request)
	papers.add_child(intake)

	tracking = TrackingPanel.new()
	tracking.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tracking.size_flags_stretch_ratio = 1.0
	tracking.mark_missing_requested.connect(_on_mark_missing)
	tracking.mark_dead_requested.connect(_on_mark_dead)
	tracking.search_requested.connect(_on_search_order)
	papers.add_child(tracking)

	day_log = DayLogPanel.new()
	day_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	day_log.size_flags_stretch_ratio = 0.56
	papers.add_child(day_log)

	debug_overlay = DebugOverlay.new()
	add_child(debug_overlay)

	interview_dialog = InterviewDialog.new()
	interview_dialog.choice_requested.connect(_on_choose)
	interview_dialog.rating_requested.connect(_on_form_rating)
	interview_dialog.party_requested.connect(_on_form_party)
	interview_dialog.post_requested.connect(_on_post)
	interview_dialog.closed.connect(refresh)
	add_child(interview_dialog)

	sign_up_dialog = SignUpDialog.new()
	sign_up_dialog.choice_requested.connect(_on_choose)
	sign_up_dialog.class_requested.connect(_on_sign_up_class)
	sign_up_dialog.rating_requested.connect(_on_sign_up_rating)
	sign_up_dialog.rank_test_requested.connect(_on_sign_up_rank_test)
	sign_up_dialog.sign_requested.connect(_on_sign)
	sign_up_dialog.closed.connect(refresh)
	add_child(sign_up_dialog)

	dispatch_dialog = DispatchDialog.new()
	dispatch_dialog.stamp_requested.connect(_on_stamp_dispatch)
	add_child(dispatch_dialog)

	debrief_dialog = DebriefDialog.new()
	debrief_dialog.buy_loot_requested.connect(_on_buy_loot)
	debrief_dialog.choice_requested.connect(_on_choose)
	debrief_dialog.picks_requested.connect(_on_pick_loot)
	debrief_dialog.strike_requested.connect(_on_haggle_strike)
	debrief_dialog.file_requested.connect(_on_file_debrief)
	add_child(debrief_dialog)

	file_dialog = AdventurerFile.new()
	file_dialog.talk_requested.connect(_on_talk)
	file_dialog.choice_requested.connect(_on_choose)
	file_dialog.recall_requested.connect(_on_recall)
	file_dialog.rank_test_requested.connect(_on_rank_test)
	file_dialog.file_update_requested.connect(_on_file_update)
	file_dialog.file_closed.connect(_on_file_closed)
	add_child(file_dialog)
	overheard_dialog = OverheardDialog.new()
	overheard_dialog.recall_requested.connect(_on_overheard_recall)
	add_child(overheard_dialog)

	trade_dialog = TradeDialog.new()
	trade_dialog.bill_requested.connect(_on_sign_bill)
	trade_dialog.send_away_requested.connect(_on_send_trader_away)
	trade_dialog.bill_changed.connect(_on_set_bill)
	trade_dialog.choice_requested.connect(_on_choose)
	trade_dialog.strike_requested.connect(_on_haggle_strike)
	add_child(trade_dialog)

	armoury_dialog = ArmouryDialog.new()
	add_child(armoury_dialog)

	search_dialog = SearchDialog.new()
	search_dialog.search_requested.connect(_on_send_search)
	add_child(search_dialog)

	notice_dialog = NoticeDialog.new()
	notice_dialog.closed.connect(_show_next_notice)
	add_child(notice_dialog)

	effects = Control.new()
	effects.name = "Effects"
	effects.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(effects)


## Redraws every panel from the simulation's public view.
func refresh() -> void:
	var view := sim.view()
	top_bar.show_view(view)
	hall.show_view(view)
	intake.show_view(view)
	board.show_view(view)
	tracking.show_view(view)
	day_log.show_view(view)
	if debug_overlay.visible:
		debug_overlay.show_debug(sim.debug_view(), file_dialog.adventurer_id if file_dialog.visible else "")


func toggle_debug() -> void:
	debug_overlay.visible = not debug_overlay.visible
	dispatch_dialog.debug_enabled = debug_overlay.visible
	dispatch_dialog.refresh_debug()
	refresh()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F3:
		toggle_debug()
		get_viewport().set_input_as_handled()


# --- Stamped actions ---------------------------------------------------------


## Posts the client's form. The client says goodbye and the stamp lands on
## the form before the dialog closes.
func _on_post(quest_id: String) -> void:
	var result := sim.post_quest(quest_id)
	if not result["ok"]:
		interview_dialog.show_error(str(result["error"]))
		_report(result)
		return
	interview_dialog.show_view(result["conversation"], sim.view())
	interview_dialog.set_stamping(true)
	_stamp_then(interview_dialog.form_panel, "POSTED", func() -> void:
		interview_dialog.close()
		_report(result))


## Signs the applicant. They say their thanks, and the stamp lands on the
## form before the dialog closes and they walk into the hall.
func _on_sign(adventurer_id: String) -> void:
	var result := sim.sign_up(adventurer_id)
	if not result["ok"]:
		sign_up_dialog.show_error(str(result["error"]))
		_report(result)
		return
	sign_up_dialog.show_view(result["conversation"], sim.view())
	sign_up_dialog.set_stamping(true)
	_stamp_then(sign_up_dialog.form_panel, "SIGNED", func() -> void:
		sign_up_dialog.close()
		_report(result))


## A rank test at the desk, before signing. The stamp lands on the form,
## which then shows the result.
func _on_sign_up_rank_test(adventurer_id: String) -> void:
	var result := sim.rank_test(adventurer_id)
	if not result["ok"]:
		sign_up_dialog.show_error(str(result["error"]))
		_report(result)
		return
	sign_up_dialog.set_stamping(true)
	_stamp_then(sign_up_dialog.form_panel, "TESTED", func() -> void:
		sign_up_dialog.set_stamping(false)
		_after_sign_up(Simulation.sign_up_key(adventurer_id), result))


func _on_stamp_dispatch(quest_id: String, member_ids: Array, kit_uids: Array = []) -> void:
	var result := sim.dispatch(quest_id, member_ids, kit_uids)
	if not result["ok"]:
		dispatch_dialog.show_error(str(result["error"]))
		_report(result)
		return
	_stamp_then(dispatch_dialog.panel, "DISPATCHED", func() -> void:
		dispatch_dialog.close()
		_report(result))


func _on_debrief(party_id: int) -> void:
	var target := hall.waiting_card_for(party_id)
	var member_ids: Array = []
	for party: Dictionary in sim.view()["waiting_debrief"]:
		if int(party["id"]) == party_id:
			member_ids = party["member_ids"]
	var result := sim.debrief(party_id)
	if not result["ok"]:
		_report(result)
		return
	_stamp_then(target, "DEBRIEFED", func() -> void:
		_report(result)
		if result.has("conversation"):
			debrief_dialog.open_debrief(result["conversation"], sim.view())
		else:
			debrief_dialog.open_report(result["report"], _members_in_hall(member_ids), int(sim.view()["desk_budget"])))


## The hall's entries for these adventurers, for portraits.
func _members_in_hall(ids: Array) -> Array:
	var out: Array = []
	for adventurer: Dictionary in sim.view()["hall"]:
		if ids.has(adventurer["id"]):
			out.append(adventurer)
	return out


func _on_rank_test(adventurer_id: String) -> void:
	_keep_notes(adventurer_id, file_dialog.notes_text())
	var result := sim.rank_test(adventurer_id)
	if not result["ok"]:
		file_dialog.show_error(str(result["error"]))
		_report(result)
		return
	_stamp_then(file_dialog.panel, "TESTED", func() -> void:
		_report(result)
		_on_open_file(adventurer_id))


func _on_mark_missing(party_id: int) -> void:
	var target := tracking.row_for(party_id)
	var result := sim.mark_missing(party_id)
	if not result["ok"]:
		_report(result)
		return
	_stamp_then(target, "MISSING", func() -> void: _report(result))


func _on_mark_dead(party_id: int) -> void:
	var target := tracking.row_for(party_id)
	var result := sim.mark_dead(party_id)
	if not result["ok"]:
		_report(result)
		return
	_stamp_then(target, "DEAD", func() -> void: _report(result))


## Signs a bill of sale with a tradesperson.
func _on_sign_bill(trader_id: String, buy_uids: Array, sell_uids: Array) -> void:
	var result := sim.trade(trader_id, buy_uids, sell_uids)
	if not result["ok"]:
		trade_dialog.show_error(str(result["error"]))
		_report(result)
		return
	_stamp_then(trade_dialog.panel, "SIGNED", func() -> void:
		_report(result)
		_on_trade(trader_id))


## Sends someone after a party in the tracking book.
func _on_send_search(party_id: int, kind: String, member_ids: Array) -> void:
	var result := sim.send_search(party_id, kind, member_ids)
	if not result["ok"]:
		search_dialog.show_error(str(result["error"]))
		_report(result)
		return
	_stamp_then(search_dialog.panel, "SENT", func() -> void:
		search_dialog.close()
		_report(result))


## Lands a stamp mark on the paper `target`, holds it for stamp_seconds with
## clicks blocked, then carries on. The top bar updates straight away so the
## time slot is seen to go.
func _stamp_then(target: Control, word: String, then: Callable) -> void:
	top_bar.show_view(sim.view())
	if stamp_seconds <= 0.0:
		then.call()
		return
	effects.mouse_filter = Control.MOUSE_FILTER_STOP
	# A form opened this very frame has not been laid out yet, and wrapping text
	# can take a second pass. Wait until the paper stops moving (a few frames at most).
	var area := get_global_rect()
	for i: int in range(5):
		await get_tree().process_frame
		if target == null or not is_instance_valid(target) or not target.is_inside_tree():
			area = get_global_rect()
			break
		var settled := target.get_global_rect()
		if settled == area:
			break
		area = settled
	var mark := StampMark.new(word, StampMark.size_for(word, area))
	effects.add_child(mark)
	mark.land(effects.get_global_transform().affine_inverse() * area.get_center())
	await get_tree().create_timer(stamp_seconds).timeout
	mark.queue_free()
	effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	then.call()


# --- Free actions --------------------------------------------------------------


func _on_reject(quest_id: String) -> void:
	_report(sim.reject_quest(quest_id))


## Calls a client up to the desk, or goes back to one already seen.
func _on_see_client(quest_id: String) -> void:
	var result := sim.see_client(quest_id)
	if not result["ok"]:
		_report(result)
		return
	interview_dialog.open_for(result["conversation"], sim.view())
	refresh()


## Calls an applicant up to the desk, or goes back to one already seen.
func _on_see_applicant(adventurer_id: String) -> void:
	var result := sim.see_applicant(adventurer_id)
	if not result["ok"]:
		_report(result)
		return
	var looks_like := "Fighter"
	for applicant: Dictionary in sim.view()["applicants"]:
		if applicant["id"] == adventurer_id:
			looks_like = str(applicant["looks_like"])
	sign_up_dialog.open_for(result["conversation"], sim.view(), looks_like)
	refresh()


func _on_turn_away_applicant(adventurer_id: String) -> void:
	_report(sim.turn_away_applicant(adventurer_id))


func _on_sign_up_class(adventurer_id: String, cls: String) -> void:
	_after_sign_up(Simulation.sign_up_key(adventurer_id), sim.set_sign_up(adventurer_id, "class", cls))


func _on_sign_up_rating(adventurer_id: String, rating: String) -> void:
	_after_sign_up(Simulation.sign_up_key(adventurer_id), sim.set_sign_up(adventurer_id, "rating", rating))


## Shows the sign-up as it now stands, and the screen behind it.
func _after_sign_up(key: String, result: Dictionary) -> void:
	var shown := sim.conversation_view(key)
	if sign_up_dialog.visible and not shown.is_empty():
		sign_up_dialog.show_view(shown, sim.view())
		sign_up_dialog.show_error("" if result["ok"] else str(result["error"]))
	refresh()


func _on_form_rating(quest_id: String, rating: String) -> void:
	_after_interview(Simulation.intake_key(quest_id), sim.set_form(quest_id, "rating", rating))


func _on_form_party(quest_id: String, count: int) -> void:
	_after_interview(Simulation.intake_key(quest_id), sim.set_form(quest_id, "party_size", count))


## Shows the interview as it now stands, and the screen behind it.
func _after_interview(key: String, result: Dictionary) -> void:
	var shown := sim.conversation_view(key)
	if interview_dialog.visible and not shown.is_empty():
		interview_dialog.show_view(shown, sim.view())
		interview_dialog.show_error("" if result["ok"] else str(result["error"]))
	refresh()


func _on_dispatch_requested(quest_id: String) -> void:
	_open_dispatch(quest_id, [])


func _open_dispatch(quest_id: String, preselect: Array) -> void:
	var view := sim.view()
	for slip: Dictionary in view["board"]:
		if slip["id"] == quest_id:
			dispatch_dialog.open_for(slip, view, preselect)
			return


## Opens a bill of sale with a visiting tradesperson.
func _on_trade(trader_id: String) -> void:
	var view := sim.view()
	for trader: Dictionary in view["traders"]:
		if trader["id"] == trader_id:
			trade_dialog.open_for(trader, view, sim.conversation_view(Simulation.trade_key(trader_id)))
			return
	trade_dialog.close()


func _on_send_trader_away(trader_id: String) -> void:
	var result := sim.send_trader_away(trader_id)
	if result["ok"] and trade_dialog.visible and trade_dialog.trader_id == trader_id:
		trade_dialog.close()
	_report(result)


func _on_armoury() -> void:
	armoury_dialog.open_for(sim.view())


## Opens a search order for a party in the tracking book.
func _on_search_order(party_id: int) -> void:
	var view := sim.view()
	for row: Dictionary in view["tracking"]:
		if int(row["id"]) == party_id:
			search_dialog.open_for(row, view)
			return


func _on_buy_loot(party_id: int) -> void:
	var result := sim.buy_loot(party_id)
	_report(result)
	_after_debrief(Simulation.debrief_key(party_id), result)


## Ticks which of a party's loot to haggle over.
func _on_pick_loot(party_id: int, picks: Array) -> void:
	var result := sim.pick_loot(party_id, picks)
	_after_debrief(Simulation.debrief_key(party_id), result)


## Stops the needle on a haggle's bar.
func _on_haggle_strike(key: String, at: int) -> void:
	var result := sim.haggle_strike(key, at)
	if key.begins_with("trade:"):
		_after_trade_talk(key, result)
	else:
		_after_debrief(key, result)


## Files a debrief: the party go to the tables, and anything unsold goes elsewhere.
func _on_file_debrief(party_id: int) -> void:
	var talk := sim.conversation_view(Simulation.debrief_key(party_id))
	if not talk.is_empty() and not talk["ended"]:
		_report(sim.end_debrief(party_id))
	debrief_dialog.close()
	refresh()


func _after_debrief(key: String, result: Dictionary) -> void:
	var shown := sim.conversation_view(key)
	if debrief_dialog.is_talking() and not shown.is_empty():
		debrief_dialog.show_debrief(shown, sim.view())
		debrief_dialog.show_error("" if result["ok"] else str(result["error"]))
	refresh()


## Ticks the bill under discussion with a tradesperson.
func _on_set_bill(trader_id: String, buy_uids: Array, sell_uids: Array) -> void:
	var result := sim.set_bill(trader_id, buy_uids, sell_uids)
	_after_trade_talk(Simulation.trade_key(trader_id), result)


func _after_trade_talk(key: String, result: Dictionary) -> void:
	if trade_dialog.visible and trade_dialog.trader_id == key.trim_prefix("trade:"):
		trade_dialog.show_talk(sim.conversation_view(key))
		trade_dialog.show_error("" if result["ok"] else str(result["error"]))
	refresh()


func _on_open_file(adventurer_id: String) -> void:
	var view := sim.view()
	for adventurer: Dictionary in view["hall"]:
		if adventurer["id"] == adventurer_id:
			file_dialog.open_file(adventurer, view)
			if debug_overlay.visible:
				debug_overlay.show_debug(sim.debug_view(), adventurer_id)
			# A word about their story comes first, then a request for work;
			# otherwise pick up a chat left open.
			for key: String in [Simulation.story_key(adventurer_id), Simulation.request_key(adventurer_id)]:
				var waiting := sim.conversation_view(key)
				if not waiting.is_empty() and not waiting["ended"]:
					file_dialog.show_chat(waiting)
					return
			var chat := sim.conversation_view(Simulation.chat_key(adventurer_id))
			if not chat.is_empty() and not chat["ended"]:
				file_dialog.show_chat(chat)
			return


## Opens the file of someone at the desk asking for work or wanting a word,
## with what they want in the chat.
func _on_answer_request(adventurer_id: String) -> void:
	_on_open_file(adventurer_id)


func _on_talk(adventurer_id: String) -> void:
	var result := sim.talk(adventurer_id)
	if result["ok"]:
		file_dialog.show_chat(result["conversation"])
	else:
		file_dialog.show_error(str(result["error"]))
	refresh()


## The clerk listens in on a table, and reads what was said.
func _on_overhear(day: int, index: int) -> void:
	var result := sim.overhear(day, index)
	if result["ok"]:
		overheard_dialog.show_exchange(result["conversation"])
	refresh()


func _on_overheard_recall(key: String, line_index: int) -> void:
	var result := sim.recall(key, line_index)
	if result["ok"]:
		overheard_dialog.chat.show_recall(result["entries"])


## The clerk tries to remember what lies behind something said.
func _on_recall(key: String, line_index: int) -> void:
	var result := sim.recall(key, line_index)
	if result["ok"]:
		file_dialog.chat.show_recall(result["entries"])


## The player says something in a conversation. A topic in a chat in the
## hall is raised in the approach chosen in the file.
func _on_choose(key: String, choice_id: String) -> void:
	var result := {}
	if _is_topic(key, choice_id):
		result = sim.ask(key, choice_id, file_dialog.approach)
	else:
		result = sim.choose(key, choice_id)
	var shown := sim.conversation_view(key)
	if key.begins_with("adventurer:") or key.begins_with("request:") or key.begins_with("story:"):
		file_dialog.show_chat(shown)
		if not result["ok"]:
			file_dialog.show_error(str(result["error"]))
		refresh()
		if result.get("dispatch_quest", "") != "":
			# A yes: the dispatch form opens with them already on it.
			var adventurer_id := key.trim_prefix("request:")
			file_dialog.close_file()
			_open_dispatch(str(result["dispatch_quest"]), [adventurer_id])
	elif key.begins_with("sign_up:"):
		_after_sign_up(key, result)
	elif key.begins_with("debrief:"):
		_after_debrief(key, result)
	elif key.begins_with("trade:"):
		_after_trade_talk(key, result)
	else:
		_after_interview(key, result)


func _is_topic(key: String, choice_id: String) -> bool:
	for choice: Dictionary in sim.conversation_view(key).get("choices", []):
		if choice["id"] == choice_id:
			return bool(choice.get("topic", false))
	return false


## Re-files or re-rates someone from their file, then shows the file again.
func _on_file_update(adventurer_id: String, field: String, value: String) -> void:
	_keep_notes(adventurer_id, file_dialog.notes_text())
	var result := sim.set_file(adventurer_id, field, value)
	refresh()
	_on_open_file(adventurer_id)
	if not result["ok"]:
		file_dialog.show_error(str(result["error"]))


func _on_file_closed(adventurer_id: String, notes: String) -> void:
	_keep_notes(adventurer_id, notes)


func _keep_notes(adventurer_id: String, notes: String) -> void:
	var adventurer := sim.find_adventurer(adventurer_id)
	if adventurer != null and adventurer.notes != notes:
		sim.set_notes(adventurer_id, notes)


func _on_end_day() -> void:
	_report(sim.end_day())


## Shows the campaign summary again, or the last month's for a one-month campaign.
func _on_month_summary() -> void:
	if not _month_summary.is_empty() and not notice_dialog.visible:
		notice_dialog.show_notice(_month_summary)


## Redraws, shows the reason in the top bar if the action was refused, and
## shows any new notices: summaries and back-from-the-dead.
func _report(result: Dictionary) -> void:
	refresh()
	top_bar.show_message("" if result["ok"] else str(result["error"]))
	if sim.campaign_over:
		top_bar.show_message("The campaign is over.")
	_notices.append_array(sim.take_notices())
	_show_next_notice()


func _show_next_notice() -> void:
	if notice_dialog.visible or _notices.is_empty():
		return
	var notice: Dictionary = _notices.pop_front()
	if notice["type"] == "month_summary" or notice["type"] == "campaign_summary":
		_month_summary = notice
	notice_dialog.show_notice(notice)
