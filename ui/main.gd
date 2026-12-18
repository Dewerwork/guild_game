extends Control
## The screen. Builds the view manager with its views (the desk, for now),
## the papers on the desk, the dialogs over them and the F3 overlay, sends the
## player's clicks to the simulation, and redraws from sim.view() afterwards.
##
## Dealings at the counter (L2): whoever the clerk deals with walks to the
## talking spot and speaks in bubbles, while the clerk picks what to say on
## the notepad on the desk. Their form, sheet, bill or file lies on the desk
## beside it, as a desk paper. One dealing at a time: starting another puts
## the last aside, and they go back to their place to wait.
##
## Views and dialogs only ever see sim.view(), so they cannot show a hidden
## value. The F3 overlay alone reads sim.debug_view().
##
## Every stamped action lands a stamp mark on its paper before the screen
## moves on. Start with a chosen seed from the command line:
##   godot --path . -- --seed=42

const UiKit := preload("res://ui/ui_kit.gd")
const HallScene := preload("res://ui/hall_scene.gd")
const BoardView := preload("res://ui/views/board_view.gd")
const Hands := preload("res://ui/hands.gd")
const ViewManager := preload("res://ui/views/view_manager.gd")
const DeskView := preload("res://ui/views/desk_view.gd")
const Picture := preload("res://ui/picture.gd")
const Paper := preload("res://ui/paper/paper.gd")
const QuestSlip := preload("res://ui/desk/quest_slip.gd")
const ShelfView := preload("res://ui/views/shelf_view.gd")
const HallwayView := preload("res://ui/views/hallway_view.gd")
const RoomView := preload("res://ui/views/room_view.gd")
const StoreView := preload("res://ui/views/store_view.gd")
const TrackingBook := preload("res://ui/desk/tracking_book.gd")
const DayBook := preload("res://ui/desk/day_book.gd")
const ClerkBook := preload("res://ui/desk/clerk_book.gd")
const MapPaper := preload("res://ui/map/map_paper.gd")
const HallPerson := preload("res://ui/hall_person.gd")
const OptionTags := preload("res://ui/option_tags.gd")
const DispatchForm := preload("res://ui/desk/dispatch_form.gd")
const InterviewDialog := preload("res://ui/interview_dialog.gd")
const SignUpDialog := preload("res://ui/sign_up_dialog.gd")
const DebriefDialog := preload("res://ui/debrief_dialog.gd")
const AdventurerFile := preload("res://ui/file_dialog.gd")
const NoticeDialog := preload("res://ui/notice_dialog.gd")
const TradeDialog := preload("res://ui/trade_dialog.gd")
const ArmouryDialog := preload("res://ui/armoury_dialog.gd")
const Kit := preload("res://ui/kits/kit.gd")
const ReadingKit := preload("res://ui/kits/reading_kit.gd")
const AlchemyKit := preload("res://ui/kits/alchemy_kit.gd")
const KitArt := preload("res://ui/art/kit_art.gd")
const InfirmaryPaper := preload("res://ui/views/rooms/infirmary_paper.gd")
const InfirmaryView := preload("res://ui/views/rooms/infirmary_view.gd")
const TestingRoomView := preload("res://ui/views/rooms/testing_room_view.gd")
const YardView := preload("res://ui/views/rooms/yard_view.gd")
const MagicRoomView := preload("res://ui/views/rooms/magic_room_view.gd")
const OwnRoomView := preload("res://ui/views/own_room_view.gd")
const StrongboxPaper := preload("res://ui/desk/strongbox_paper.gd")
const ExamScene := preload("res://ui/views/rooms/exam_scene.gd")
const SendChit := preload("res://ui/desk/send_chit.gd")
const FixtureOrder := preload("res://ui/desk/fixture_order.gd")
const RequestOrder := preload("res://ui/desk/request_order.gd")
const AppraisalOrder := preload("res://ui/desk/appraisal_order.gd")
const WardLedger := preload("res://ui/desk/ward_ledger.gd")
const SearchOrder := preload("res://ui/desk/search_order.gd")
const Roster := preload("res://ui/desk/roster.gd")
const DebugOverlay := preload("res://ui/debug_overlay.gd")
const StampMark := preload("res://ui/stamp_mark.gd")
const Settings := preload("res://ui/settings.gd")
const WindowFit := preload("res://ui/window_fit.gd")
const QuestionSheet := preload("res://ui/talk/question_sheet.gd")
const TalkView := preload("res://ui/views/talk_view.gd")
const Figures := preload("res://ui/art/figures.gd")
const Bubbles := preload("res://ui/bubbles.gd")
const Layout := preload("res://ui/layout.gd")
const StampRack := preload("res://ui/desk/stamp_rack.gd")
const StampHand := preload("res://ui/stamp_hand.gd")
const StampBox := preload("res://ui/desk/stamp_box.gd")
const Guide := preload("res://ui/onboarding/guide.gd")

## Set before the node enters the tree to fix the seed (tests do this).
## Otherwise it comes from --seed=N, or is picked at random.
var start_seed: int = -1
## Set before the node enters the tree to play with other data (tests do
## this, for a one-month campaign). Otherwise the game's own files are loaded.
var start_data: GameData = null
## Whether a new campaign begins with the outgoing clerk's last week (the
## tutorial). null leaves it to the game/tutorial setting, which is on unless
## the player turned it off; with settings unused (tests, tools) it is off
## unless set here.
var start_tutorial: Variant = null
## The tutorial week on screen: her lines, her marks, her crib book.
var guide: Guide
## How long a stamp mark shows before the screen moves on. Tests set 0.
var stamp_seconds: float = 0.7
## Seconds between one answer to an offer and the next, said at the counter.
const ANSWER_GAP := 0.7
## How long their last words stay before the screen turns away (CTR-9).
const LAST_WORDS := 1.2
## What is said about the fee in an interview: held back until a rank is stamped.
const FEE_CHOICES := ["talk_fee", "haggle_small", "haggle_big", "accept_fee"]
## Whether to read and write the player's settings file (window size and the
## like). Tests and tools set false, so they never touch it.
var use_settings: bool = true
## Where the campaign is saved, if a test sets it. Left "", the game saves
## to SaveFile.PATH when it keeps settings and has a window, and tests and
## tools save nowhere.
var save_path: String = ""
## The card at the start that offers the saved campaign.
var start_card: PanelContainer = null
var _content_fingerprint: String = ""
## The saved campaign found at the start, unpacked, while the card offers it.
var _found_save: Dictionary = {}
## The player's settings, or settings kept in memory when use_settings is off.
var settings: Settings
var sim: Simulation

var view_manager: ViewManager
var desk_view: DeskView
## What the clerk says with nobody to say it to: a refusal, a word about
## carrying. A bubble at the right edge, above the stamp rack (UX-B5).
var message: PanelContainer
var _message_text: Label
var _message_round: int = 0
## The desk budget and the purse as last seen, and each change seen this
## week, for the cash box's and the pouch's pages: {"day", "change", "after"}.
var _money_seen: Dictionary = {}
var _cash_lines: Array[Dictionary] = []
var _purse_lines: Array[Dictionary] = []
## The shelf of files under the desk.
var shelf_view: ShelfView
var hall: HallScene
## The quest board close up (L4).
var board_view: BoardView
## The clerk's two hands, which carry slips (L4).
var hands: Hands
## Where a slip picked up is read in full (UX-F1).
var slip_reader: Paper
var tracking_book: TrackingBook
var day_book: DayBook
## The Bestiary and the Book of Perils (dispatch puzzle K5b), by book.
var clerk_books: Dictionary = {}
## How much smaller a book lies beside the dispatch form, to fit the counter.
const BOOK_BESIDE_SCALE := 0.86
## The book of enchantments (DS7): lifted from its place in the kit, it lies
## this much smaller over the kit's left, clear of the rune sheet.
var enchantments_book: ClerkBook
const KIT_BOOK_AT := Vector2(12, 330)
## The clerk's map, rolled out from the drawer (regional map M4).
var map_paper: MapPaper
## The tags beside a clicked person.
var option_tags: OptionTags
var roster: Roster
var _tag_holder: HallPerson
var interview_dialog: InterviewDialog
var sign_up_dialog: SignUpDialog
var dispatch_form: DispatchForm
var hallway_view: HallwayView
## The two stores (L6), by room: "armoury" and "cellar".
var stores: Dictionary = {}
## Rooms whose door the clerk has opened: the number keys at the desk go
## straight to them (SCR-7).
var _doors_opened: Dictionary = {}
## Who was at the counter at the last refresh, by key, for the bell (SCR-8).
var _at_counter: Dictionary = {}
## The bell mark in the corner while someone new waits at the counter and
## the clerk is away from the desk.
var bell_mark: Label
var _bell: AudioStreamPlayer
## The paper out on the desk that people are called over for (L5), and who
## has been: {"kind": "dispatch", "quest", "called"} for the dispatch form,
## {"kind": "search", "party", "quest": "search:<id>", "called"} for a search
## order; or {} while neither is out.
var _calling: Dictionary = {}
## True while that form lies aside for a talk with someone else: it and its
## ticks wait, and come back with those called over when the talk ends.
var _calling_aside: bool = false
## The job being dispatched at the desk (desk build brief DS6; DR-8), while
## the dispatch form is out for it: {"quest", "row", "kit", "cards"}. "row"
## is the party row's four places beside its slip, left to right, each an
## adventurer id or ""; "kit" the pieces ticked for the party, in the order
## laid on the slip; "cards" those of them laid as cards from the stock
## ledger. {} with no job laid. Who is called over is always in the row.
var _job: Dictionary = {}
## What the job's slip was last drawn from, so it is drawn again only when
## that changes.
var _job_drawn: int = 0
## Files signed today: their folders lie on the desk until the day ends,
## their places on the shelf empty meanwhile (DR-7).
var _new_files: Array[String] = []
## Counts offers, so answers still being said stop when a new one is made.
var _offer_round: int = 0
var debrief_dialog: DebriefDialog
var file_dialog: AdventurerFile
## Talking face to face (UXD-5): whoever is at the counter, close, and the
## desk beside them.
var talk_view: TalkView
## The clerk's side of a conversation: what to say, and on its back what was said.
var question_sheet: QuestionSheet
## An exam's moves, on the clipboard in its room.
var exam_sheet: QuestionSheet
## What the clerk remembers about something said (REC-1).
var recall_note: Paper
## The cash box, opened as a ledger page (UXD-4).
var cash_ledger: Paper
## What is said in scenes: at the tables, in rooms, in an exam.
var bubbles: Bubbles
## Where things are put, which the simulation never reads (SIM-1).
var layout: Layout = Layout.new()
## The stamps at the front of the desk, and the one in the clerk's hand (L3).
var stamp_rack: StampRack
var stamp_hand: StampHand
## The fast path (STP-10): Enter presses the seal in the open paper's box.
## The stamps/key setting, off unless the player turns it on.
var stamps_key: bool = false
var notice_dialog: NoticeDialog
var trade_dialog: TradeDialog
var armoury_dialog: ArmouryDialog
## The kits under the desk that the lever brings up through the hatch
## (DS5; DR-24 to DR-30), by its stop: a found piece is read in the reading
## kit (K3), materials are worked into reagents in the alchemy kit (K10). The
## book's place is up with either, and stays up between them (DR-30a, DR-30b).
var reading_kit: ReadingKit
var alchemy_kit: AlchemyKit
var book_kit: Kit
## The book of enchantments lying closed in the book's place.
var kit_book: Button
var kits: Dictionary = {}
## The kit up, by the lever's stop, or "" for none.
var kit_up: String = ""
## The keys that move the lever at the desk (DB-9).
const LEVER_KEYS := {KEY_D: "desk", KEY_R: "reading", KEY_A: "alchemy"}
var _lever_busy: bool = false
var _lever_wanted: String = "desk"
## True while the lever folds the open map for a kit: the view stays
## leaned in (DR-34).
var _folding_for_kit: bool = false
## The Infirmary (R3), and the paper laid there: her order book, or the
## orders at a bedside.
var infirmary_view: InfirmaryView
var magic_room_view: MagicRoomView
var own_room_view: OwnRoomView
var strongbox_paper: StrongboxPaper
var infirmary_paper: InfirmaryPaper
## Every room the hallway's doors open on, by view id, the stores included.
var rooms: Dictionary = {}
## The chit that sends someone to a room, and a fixture's order (R3).
var send_chit: SendChit
var fixture_order: FixtureOrder
## A request of the guild's own, from the Case notes page (plot P3 brief, 10.2).
var request_order: RequestOrder
var appraisal_order: AppraisalOrder
var ward_ledger: WardLedger
## The exam being played in its room, {"run_id", "room"}, or {}.
var _exam: Dictionary = {}
## How many of the exam's spoken lines have been said in bubbles.
var _said_in_exam: int = 0
## The proctor's advice last put in a bubble, in a test.
var _advised: String = ""
## The view a talk or exam is going on in: "desk" at the counter, or a room.
var _talk_view: String = "desk"
var search_order: SearchOrder
var debug_overlay: DebugOverlay
## The top layer, where stamp marks land. Blocks clicks while a stamp shows.
var effects: Control

var _notices: Array[Dictionary] = []
var _month_summary: Dictionary = {}
## The last week's and month's summaries, kept in the morning tray to read
## again (D8), newest last.
var _kept_papers: Array[Dictionary] = []
## Which of them is being read, from the tray.
var _kept_at: int = 0
## True while a book taken from the drawer under the desk lies open: put
## down, the view goes back under the desk.
var _book_from_shelf: bool = false
## Where to go back to when the exam dialog closes: {"kind": "file" or
## "sign_up", "id": the adventurer's id}, or {} for nowhere.
var _exam_return: Dictionary = {}
## The dealing at the counter: {"kind", "id", "key"}, or {} for none.
var _counter: Dictionary = {}
## How many of the counter conversation's lines have been said in bubbles.
var _bubbled: int = 0
## The mood words each talk with patience has shown so far, by its key.
var _moods_seen: Dictionary = {}
## Whether whoever was called to the counter has got there, so their words
## can show.
var _arrived: bool = false
## Counts each dealing and each overheard exchange, so a timer started for
## an old one does nothing.
var _round: int = 0
## The overheard exchange playing over a table, by its key, or "".
var _overheard_key: String = ""
## That exchange as the simulation gave it, and where it was heard: [day, index].
var _overheard_view: Dictionary = {}
var _overheard_at: Array = []
## True while an overheard exchange is open in the talk view (7.9).
var _listening: bool = false
## Talk in the hall is heard without asking. Off where moves are skipped,
## as in tests, where it is asked for by the table's mark.
var overheard_by_itself: bool = true
var _hearing_soon: bool = false
## The pause before the next table's talk floats up.
const HEAR_GAP := 2.5
## Each file's shelf when last looked at, for showing a file arrive, close or
## come back (FIL-6, FIL-7). Empty until the first redraw.
var _shelf_sections: Dictionary = {}
## Changes to the shelf not yet shown: {"id", "from", "to"}.
var _shelf_changes: Array[Dictionary] = []
## Every slip's row as last seen on the board or the desk: a lapsed or
## spiked slip still shows what it said (L4). Shared with the board view.
var _slip_rows: Dictionary = {}
## Quest id -> the adventurer who has taken its slip from the board to ask
## for it (BRD-12).
var _taken_by: Dictionary = {}
## Party id -> its quest, noted when its debrief sheet is laid out, so the
## slip can go on the spike when it is filed.
var _debrief_quest: Dictionary = {}
## Moves skipped (SCR-7): walks to the counter are a step, and overheard
## talk shows at once. From the views/skip_moves setting; tests set it.
## Whether the outgoing clerk's letter and her scenes open by themselves
## through the tutorial week (hear_guide). Tests that play the week by hand
## turn it off.
var guide_opens: bool = true
## The scene of hers the screen last opened by itself, the day she last
## asked about ending it, and whether her letter lies open or has been read.
var _guide_heard: String = ""
var _end_asked_day: int = 0
var _letter_open: bool = false
var _letter_read: bool = false
var skip_moves: bool = false:
	set(value):
		skip_moves = value
		Paper.quick = value
		if talk_view != null:
			talk_view.skip_moves = value
			talk_view.bubbles.slide_seconds = 0.0 if value else 0.15
		if view_manager != null:
			view_manager.skip_moves = value
		if desk_view != null:
			desk_view.skip_moves = value
		for kit: Kit in [reading_kit, alchemy_kit, book_kit]:
			if kit != null:
				kit.skip_moves = value
		if hall != null:
			hall.skip_moves = value
		if hallway_view != null:
			hallway_view.skip_moves = value


func _ready() -> void:
	settings = Settings.new() if use_settings else Settings.new("")
	_open_window()
	theme = UiKit.make_theme()
	# The screen is laid out on a stage of 1920 by 1080 (picture.gd); a window
	# of another shape shows more round it.
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = Picture.BASE
	get_viewport().size_changed.connect(_fit_stage)
	_fit_stage()
	var data := start_data if start_data != null else GameData.load_default()
	for problem: String in content_problems(data):
		push_error(problem)
	_build()
	var campaign := Simulation.new(data, _pick_seed(), true, _wants_tutorial())
	if _wants_reading_test():
		Reading.stock_test_shelf(campaign)
	use_simulation(campaign)
	_offer_saved_campaign()


## What data.validate() found, by the content's digest (GameData.digest).
## The check takes a second and a half, and a test run opens the screen
## hundreds of times on the same content, so each content is checked once a
## process. The files under data/ do not change while it runs.
static var _problems_by_digest: Dictionary = {}


## The problems with this content, checked the first time the process sees it.
static func content_problems(data: GameData) -> Array[String]:
	var key := data.digest()
	if not _problems_by_digest.has(key):
		_problems_by_digest[key] = data.validate()
	return (_problems_by_digest[key] as Array[String]).duplicate()


## Puts the stage where the window shows it: its bottom edge on the window's,
## and its middle in the window's middle (UXD-8).
func _fit_stage() -> void:
	if not is_inside_tree():
		return
	size = Picture.BASE
	position = Picture.stage_origin(Picture.shown_size(get_viewport()))


## Plays on with a different simulation. The game uses this once; tests use it
## to set up particular situations.
func use_simulation(new_sim: Simulation) -> void:
	sim = new_sim
	# The screen asks for the view many times between actions; keep it.
	sim.cache_views = true
	dispatch_form.fit_preview = sim.debug_fit_preview
	dispatch_form.warnings_for = sim.promise_warnings
	dispatch_form.split_cost = sim.charter_split_cost
	dispatch_form.route_for = sim.route_view
	for room: RoomView in rooms.values():
		room.simulation = sim
	_at_counter.clear()
	if hands != null:
		hands.put_crate_back()
	for paper: Paper in [dispatch_form, search_order]:
		if paper.visible:
			paper.close()
	_calling = {}
	_notices.clear()
	_money_seen = {}
	_cash_lines.clear()
	_purse_lines.clear()
	_month_summary = {}
	_kept_papers.clear()
	_shelf_sections = {}
	_shelf_changes.clear()
	_slip_rows.clear()
	_taken_by.clear()
	layout.slips.clear()
	if hands != null:
		hands.keep_only([])
	_guide_heard = ""
	_end_asked_day = 0
	_letter_open = false
	_letter_read = false
	refresh()


## The window opens fully on the screen at a size that fits it, or as it was
## left last time if that still fits (WIN-3, WIN-4). Headless, and in tests and
## tools, the window is left alone.
func _open_window() -> void:
	if not use_settings or DisplayServer.get_name() == "headless":
		return
	var window := get_window()
	WindowFit.open(window, settings.get_value("window/size", Vector2i.ZERO),
		settings.get_value("window/position", Vector2i.ZERO), bool(settings.get_value("window/fullscreen", false)))
	window.size_changed.connect(_save_window)


## Remembers the window's size, place and full screen for next time.
func _save_window() -> void:
	if not use_settings or DisplayServer.get_name() == "headless":
		return
	var window := get_window()
	var fullscreen := window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	settings.set_value("window/fullscreen", fullscreen)
	if not fullscreen:
		settings.set_value("window/size", window.size)
		settings.set_value("window/position", window.position)


## F11: full screen and back.
func toggle_fullscreen() -> void:
	var window := get_window()
	if window.mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
		window.mode = Window.MODE_WINDOWED
	else:
		window.mode = Window.MODE_FULLSCREEN
	_save_window()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_window()
		save_campaign()


# --- Saving and continuing ---------------------------------------------------------


## Where this game saves, or "" for nowhere.
func _save_file() -> String:
	if not save_path.is_empty():
		return save_path
	return SaveFile.PATH if use_settings and DisplayServer.get_name() != "headless" else ""


## What the screen keeps that a save needs: where things were put (the
## layout), notices not yet read and papers kept in the tray, the doors
## opened, and the words of the notices pinned to the board.
func screen_state() -> Dictionary:
	return {"layout": layout.to_dict(), "notices": _notices.duplicate(true), "month_summary": _month_summary.duplicate(true),
		"kept_papers": _kept_papers.duplicate(true), "doors_opened": _doors_opened.duplicate(),
		"board_notices": board_view.notices()}


## Saves the campaign: each morning, and when the window closes. Not while
## the card at the start still offers an older one. Returns "" or what went
## wrong, which is also shown on the desk.
func save_campaign() -> String:
	var path := _save_file()
	if path.is_empty() or sim == null or (start_card != null and start_card.visible):
		return ""
	if _content_fingerprint.is_empty():
		_content_fingerprint = SaveFile.fingerprint()
	var problem := SaveFile.write(path, SaveFile.pack(sim.snapshot(), screen_state(), _content_fingerprint))
	if not problem.is_empty():
		say(problem)
	return problem


## Plays on from a saved campaign: the game as it was, and the screen's
## things where they were left. The clerk is back at the desk.
func continue_campaign(game: Dictionary, screen: Dictionary) -> void:
	use_simulation(Simulation.from_save(sim.data, game))
	layout.from_dict(screen.get("layout", {}))
	desk_view.forget_pieces()
	_notices.assign(screen.get("notices", []))
	_month_summary = (screen.get("month_summary", {}) as Dictionary).duplicate(true)
	_kept_papers.assign(screen.get("kept_papers", []))
	_doors_opened = (screen.get("doors_opened", {}) as Dictionary).duplicate()
	board_view.use_notices(screen.get("board_notices", {}))
	if hands != null:
		hands.keep_only([])
	refresh()


## At the start: if there is a saved campaign, a card offers it. One that
## cannot be read is set aside under another name, and the card says why.
func _offer_saved_campaign() -> void:
	var path := _save_file()
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	_content_fingerprint = SaveFile.fingerprint()
	var found := SaveFile.unpack(SaveFile.read(path), _content_fingerprint)
	var problem := str(found.get("error", ""))
	if found["ok"]:
		var gone := SaveFile.missing(found["game"], sim.data)
		if not gone.is_empty():
			problem = "The saved campaign needs things the game no longer has: %s." % ", ".join(PackedStringArray(gone.slice(0, 5)))
	if not problem.is_empty():
		DirAccess.rename_absolute(path, path + ".unreadable")
		_show_start_card({}, problem + " It has been set aside, not deleted.")
		return
	_found_save = found
	_show_start_card(found["header"], str(found["warning"]))


func _show_start_card(header: Dictionary, words: String) -> void:
	start_card = UiKit.paper(16)
	start_card.name = "StartCard"
	start_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	start_card.custom_minimum_size = Vector2(630, 0)
	start_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	start_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	var body := UiKit.vbox(10)
	start_card.add_child(body)
	body.add_child(UiKit.title("A campaign in progress" if not header.is_empty() else "The saved campaign"))
	if not words.is_empty():
		var note := UiKit.wrapped(words, UiKit.INK_FAINT, UiKit.SMALL_SIZE)
		note.name = "StartNote"
		body.add_child(note)
	var buttons := UiKit.hbox(12)
	body.add_child(buttons)
	if not header.is_empty():
		var go_on := UiKit.button("Continue, day %d" % int(header.get("day", 1)), "ContinueCampaign")
		go_on.pressed.connect(func() -> void:
			var found := _found_save
			_close_start_card()
			continue_campaign(found["game"], found["screen"]))
		buttons.add_child(go_on)
	var fresh := UiKit.button("New campaign", "NewCampaign")
	fresh.pressed.connect(func() -> void:
		# Starting over replaces the saved campaign at the next save: ask once.
		if not header.is_empty() and fresh.text == "New campaign":
			fresh.text = "Start over, and lose that one?"
			return
		_close_start_card())
	buttons.add_child(fresh)
	add_child(start_card)


func _close_start_card() -> void:
	_found_save = {}
	start_card.visible = false
	start_card.queue_free()


## Whether a new campaign begins with the tutorial week: as start_tutorial or
## the command line says, or else the game/tutorial setting (on by default).
func _wants_tutorial() -> bool:
	if start_tutorial != null:
		return bool(start_tutorial)
	for arg: String in OS.get_cmdline_user_args():
		if arg in ["--tutorial", "--no-tutorial"]:
			return arg == "--tutorial"
	return use_settings and bool(settings.get_value("game/tutorial", true))


## For now, while the reading at the desk is being tried out, every new
## campaign the game starts holds the test shelf (Reading.stock_test_shelf).
## Set it false, or take it out, once that is done. Tests and tools, which
## keep no settings, start without the shelf unless --reading-test asks.
const READING_TEST_SHELF := true


## Whether a new campaign starts with unread pieces and reagents to try the
## glass on: --reading-test or --no-reading-test on the command line, or else
## READING_TEST_SHELF in the game itself.
func _wants_reading_test() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg in ["--reading-test", "--no-reading-test"]:
			return arg == "--reading-test"
	return READING_TEST_SHELF and use_settings


func _pick_seed() -> int:
	if start_seed >= 0:
		return start_seed
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			return int(arg.trim_prefix("--seed="))
	return randi() % 1000000


## The view manager with the desk view (the hall across the counter above,
## the desk top below with the things on it), then the dialogs and the F3
## overlay over it, then the layer stamp marks land on.
func _build() -> void:
	var background := ColorRect.new()
	background.color = UiKit.BACKGROUND
	background.position = -Picture.BASE
	background.size = Picture.BASE * 3.0
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	view_manager = ViewManager.new()
	view_manager.name = "Views"
	add_child(view_manager)
	desk_view = DeskView.new()
	desk_view.layout = layout
	view_manager.register("desk", desk_view)
	talk_view = TalkView.new()
	talk_view.skip_moves = skip_moves
	talk_view.person_clicked.connect(_on_talk_person_clicked)
	talk_view.book_pressed.connect(_on_talk_book)
	talk_view.bubbles.recall_requested.connect(func(line_index: int) -> void:
		_on_recall(_overheard_key if not _overheard_key.is_empty() else str(_counter.get("key", "")), line_index))
	view_manager.register("talk", talk_view)
	shelf_view = ShelfView.new()
	shelf_view.layout = layout
	shelf_view.folder_pulled.connect(_on_folder_pulled)
	shelf_view.drawer_stamp_chosen.connect(func(stamp: String) -> void: stamp_hand.pick_up(stamp))
	shelf_view.tracking_pressed.connect(func() -> void: _open_book("tracking"))
	shelf_view.day_book_pressed.connect(func() -> void: _open_book("day"))
	shelf_view.armoury_pressed.connect(func() -> void: _open_book("stock"))
	shelf_view.cash_box_pressed.connect(open_cash_box)
	shelf_view.purse_pressed.connect(open_purse)
	shelf_view.crate_pressed.connect(take_crate)
	shelf_view.drawer_thing_clicked.connect(pick_up_thing)
	shelf_view.drawer_pressed.connect(put_down_in_drawer)
	shelf_view.floor_thing_clicked.connect(pick_up_from_floor)
	board_view = BoardView.new()
	board_view.layout = layout
	board_view.slip_rows = _slip_rows
	board_view.pin_requested.connect(_on_pin_requested)
	board_view.slip_clicked.connect(_on_board_slip_clicked)
	board_view.changed.connect(func() -> void: desk_view.board.show_board(layout, int(sim.view()["board"].size())))
	view_manager.register("board", board_view)
	view_manager.register("shelf", shelf_view)
	hallway_view = HallwayView.new()
	hallway_view.door_chosen.connect(enter_room)
	view_manager.register("hallway", hallway_view)
	for room: String in ["armoury", "cellar"]:
		var store := StoreView.new(room)
		store.layout = layout
		store.thing_clicked.connect(_on_store_thing_clicked.bind(room))
		store.slot_clicked.connect(_on_store_slot_clicked.bind(room))
		store.thing_dropped.connect(_on_store_thing_dropped.bind(room))
		store.label_changed.connect(func(spot: String, text: String) -> void:
			layout.set_label(spot, text)
			if not text.strip_edges().is_empty():
				guide.noticed("label")
			_show_store(room, sim.view()))
		store.put_rest_pressed.connect(put_rest_on_table.bind(room))
		store.person_clicked.connect(_on_person_clicked)
		view_manager.register(room, store)
		stores[room] = store
		rooms[room] = store
	# The four rooms with staff (R3): their doors open.
	infirmary_view = InfirmaryView.new()
	infirmary_view.bed_clicked.connect(func(id: String, at: Vector2) -> void: open_bedside_tags(id, at))
	magic_room_view = MagicRoomView.new()
	magic_room_view.circle_clicked.connect(lay_in_circle)
	magic_room_view.circle_thing_clicked.connect(_on_circle_thing)
	magic_room_view.ledger_clicked.connect(open_ward_ledger)
	for room_view: RoomView in [infirmary_view, TestingRoomView.new(), YardView.new(), magic_room_view]:
		room_view.person_clicked.connect(_on_person_clicked)
		room_view.fixture_clicked.connect(_on_fixture_clicked)
		view_manager.register(room_view.room_id, room_view)
		rooms[room_view.room_id] = room_view
	# Your room, up the stairs (L7): its door is the stairs at the hall's end.
	own_room_view = OwnRoomView.new()
	own_room_view.turn_in_requested.connect(turn_in)
	own_room_view.strongbox_clicked.connect(open_strongbox)
	own_room_view.spot_clicked.connect(_on_own_spot)
	view_manager.register("stairs", own_room_view)
	rooms["stairs"] = own_room_view
	stores["cellar"].fixture_clicked.connect(_on_fixture_clicked)
	hallway_view.open_rooms.assign(rooms.keys())
	view_manager.go("desk")
	hall = desk_view.hall
	# Whatever is clicked in the hall, leaned in, is done once the view has
	# levelled: someone in the strip has their tags opened (DB-6).
	hall.person_clicked.connect(func(kind: String, id: String, at: Vector2) -> void:
		if desk_view.leaning == "dispatch":
			_on_strip_click_for_job(kind, id)
			return
		await level_view()
		_on_person_clicked(kind, id, at))
	desk_view.board_pressed.connect(func() -> void:
		if desk_view.leaning == "dispatch":
			say("Put the slip back first.")
			return
		await level_view()
		go_to_board())
	desk_view.calendar_pressed.connect(func() -> void:
		await level_view()
		open_calendar())
	desk_view.quota_pressed.connect(func() -> void:
		await level_view()
		open_tally())
	desk_view.message.connect(say)
	desk_view.waiting_form_pressed.connect(func() -> void:
		option_tags.open_for("waiting_form", "", OptionTags.options_for("waiting_form", "", sim.view()),
			desk_view.waiting_form.get_global_rect()))
	desk_view.slip_clicked.connect(func(id: String, around: Rect2) -> void: open_slip_tags(id, around))
	desk_view.slip_tray_pressed.connect(_on_slip_tray_pressed)
	desk_view.piece_dropped.connect(_on_piece_dropped)
	desk_view.job_slip.call_requested.connect(call_row_over)
	desk_view.job_slip.put_back_requested.connect(put_away_form)
	desk_view.job_slip.line_written.connect(_on_line_written)
	desk_view.job_slip.piece_card_dropped.connect(_on_card_dropped)
	desk_view.job_slip.charter_requested.connect(func(member_ids: Array) -> void:
		for member_id: Variant in member_ids:
			call_over(str(member_id)))
	hall.overheard_requested.connect(func(day: int, index: int) -> void:
		await level_view()
		_on_overhear(day, index))
	hall.passing_requested.connect(func(index: int) -> void:
		await level_view()
		_on_hear_passing(index))
	hall.supper_requested.connect(func(member_ids: Array) -> void:
		await level_view()
		_on_supper(member_ids))
	hall.talker_arrived.connect(_on_talker_arrived)
	# Set before the screen is built (a test, a tool), moves skipped also mean
	# talk in the hall waits to be asked for. The player's own setting does not.
	overheard_by_itself = overheard_by_itself and not skip_moves
	hall.overheard_by_itself = overheard_by_itself
	skip_moves = skip_moves or bool(settings.get_value("views/skip_moves", false))

	# What is said in scenes, in bubbles over whoever says it.
	bubbles = Bubbles.new()
	# What is said in the hall keeps off the returned parties' cards.
	bubbles.keep_clear = func() -> Array:
		return hall.card_rects() if view_manager.current() == "desk" else []
	bubbles.recall_requested.connect(func(line_index: int) -> void:
		# A bubble of overheard talk opens the exchange in the talk view (7.9).
		if not _overheard_key.is_empty() and _counter.is_empty():
			_open_overheard()
		else:
			_on_recall(str(_counter.get("key", "")), line_index))
	desk_view.end_day_pressed.connect(func() -> void:
		# The click that put a paper away does not also end the day.
		if Paper.put_away_by_click:
			return
		_on_end_day())
	desk_view.tray_pressed.connect(_on_tray)
	desk_view.month_summary_pressed.connect(_on_month_summary)
	desk_view.thing_clicked.connect(pick_up_thing)
	desk_view.desk_edge_pressed.connect(put_down_on_desk)
	desk_view.map_for = func() -> Dictionary: return sim.region_map_view()
	desk_view.map_pressed.connect(open_map)
	desk_view.level_pressed.connect(func() -> void:
		# Leaned in over the job's slip, the hall waits for it (QB-14).
		if desk_view.leaning == "dispatch":
			say("Put the slip back first.")
		else:
			level_view())
	desk_view.clerk_book_pressed.connect(func(which: String) -> void: _open_book(which))
	desk_view.folder_pressed.connect(_on_open_file)
	desk_view.thing_fell.connect(func(_uid: int) -> void: shelf_view.show_things(_thing_rows(sim.view())))

	option_tags = OptionTags.new()
	option_tags.chosen.connect(_on_tag_chosen)
	option_tags.visibility_changed.connect(func() -> void:
		if not option_tags.visible and is_instance_valid(_tag_holder):
			_tag_holder.tag_held = false
			_tag_holder = null)
	add_child(option_tags)

	debug_overlay = DebugOverlay.new()
	add_child(debug_overlay)

	interview_dialog = InterviewDialog.new()
	interview_dialog.rating_requested.connect(_on_form_rating)
	interview_dialog.party_requested.connect(_on_form_party)
	interview_dialog.post_requested.connect(_on_post)
	interview_dialog.closed.connect(refresh)
	_add_talk_paper(interview_dialog)

	sign_up_dialog = SignUpDialog.new()
	sign_up_dialog.class_requested.connect(_on_sign_up_class)
	sign_up_dialog.rating_requested.connect(_on_sign_up_rating)
	sign_up_dialog.sign_requested.connect(_on_sign)
	sign_up_dialog.mark_requested.connect(_on_mark)
	sign_up_dialog.mark_open_requested.connect(func(run_id: int) -> void:
		var applicant_id := sign_up_dialog.adventurer_id
		sign_up_dialog.close()
		_open_exam(run_id, {"kind": "sign_up", "id": applicant_id}))
	sign_up_dialog.closed.connect(refresh)
	_add_talk_paper(sign_up_dialog)

	dispatch_form = DispatchForm.new()
	dispatch_form.offer_requested.connect(_on_offer)
	dispatch_form.stamp_requested.connect(_on_stamp_dispatch)
	dispatch_form.put_away_requested.connect(put_away_form)
	dispatch_form.route_requested.connect(_on_route)
	dispatch_form.party_kit_changed.connect(_on_form_kit)
	dispatch_form.sign_fit_requested.connect(_on_dispatch_sign_fit)
	dispatch_form.charter_requested.connect(func(member_ids: Array) -> void:
		for member_id: Variant in member_ids:
			call_over(str(member_id)))
	_add_talk_paper(dispatch_form)
	dispatch_form.visibility_changed.connect(_on_calling_paper_shown.bind(dispatch_form))

	debrief_dialog = DebriefDialog.new()
	debrief_dialog.buy_loot_requested.connect(_on_buy_loot)
	debrief_dialog.picks_requested.connect(_on_pick_loot)
	debrief_dialog.strike_requested.connect(_on_haggle_strike)
	debrief_dialog.file_requested.connect(_on_file_debrief)
	debrief_dialog.open_requested.connect(_on_debrief)
	_add_talk_paper(debrief_dialog)
	# Its loot bill lies beside it on the talk view's desk.
	talk_view.papers.add_child(debrief_dialog.loot_bill)

	file_dialog = AdventurerFile.new()
	file_dialog.file_update_requested.connect(_on_file_update)
	file_dialog.file_closed.connect(_on_file_closed)
	file_dialog.sit_with_requested.connect(func(id: String) -> void: _on_file_order(id, "sit_with"))
	file_dialog.exam_order_requested.connect(_on_order_exam)
	file_dialog.exam_open_requested.connect(func(run_id: int) -> void:
		var adventurer_id := file_dialog.adventurer_id
		file_dialog.close_file()
		_open_exam(run_id, {"kind": "file", "id": adventurer_id}))
	file_dialog.nominate_requested.connect(func(id: String, rank: String) -> void:
		_on_examiner_order(id, sim.nominate(id, rank), "NOMINATED"))
	file_dialog.petition_requested.connect(func(id: String) -> void:
		_on_examiner_order(id, sim.petition(id), "PETITIONED"))
	file_dialog.argue_requested.connect(_on_argue)
	file_dialog.stone_requested.connect(_on_read_stone)
	_add_talk_paper(file_dialog)

	trade_dialog = TradeDialog.new()
	trade_dialog.bill_requested.connect(_on_sign_bill)
	trade_dialog.send_away_requested.connect(_on_send_trader_away)
	trade_dialog.bill_changed.connect(_on_set_bill)
	trade_dialog.strike_requested.connect(_on_haggle_strike)
	trade_dialog.furnishing_requested.connect(_on_buy_furnishing)
	_add_talk_paper(trade_dialog)
	# Their wares and the guild's things to sell lie beside the bill.
	for sheet: Paper in trade_dialog.side_sheets():
		talk_view.papers.add_child(sheet)

	armoury_dialog = ArmouryDialog.new()
	armoury_dialog.lift_requested.connect(_on_lift_curse)
	armoury_dialog.read_requested.connect(_on_read_item)
	add_child(armoury_dialog)

	# The papers laid in the Infirmary: her order book, or a bedside's orders.
	infirmary_paper = InfirmaryPaper.new()
	infirmary_paper.assess_requested.connect(_on_assess)
	infirmary_paper.treat_requested.connect(_on_treat)
	infirmary_paper.sign_fit_requested.connect(_on_infirmary_sign_fit)
	infirmary_paper.discharge_requested.connect(func(id: String) -> void: _infirmary_free(sim.discharge(id)))
	infirmary_paper.sit_with_requested.connect(sit_with_at_bedside)
	infirmary_paper.fit_limb_requested.connect(func(id: String, uid: int) -> void: _infirmary_free(sim.fit_limb(id, uid)))
	infirmary_paper.temple_requested.connect(func(id: String) -> void: _infirmary_stamped(sim.temple_heal(id), "PAID"))
	infirmary_view.add_child(infirmary_paper)

	send_chit = SendChit.new()
	send_chit.send_requested.connect(_on_send_to_room)
	fixture_order = FixtureOrder.new()
	fixture_order.buy_requested.connect(_on_buy_fixture)
	request_order = RequestOrder.new()
	request_order.write_requested.connect(_on_write_request)
	appraisal_order = AppraisalOrder.new()
	appraisal_order.appraise_requested.connect(_on_appraise)
	appraisal_order.take_up_requested.connect(func(uid: int) -> void:
		appraisal_order.close()
		pick_up_thing(uid))
	ward_ledger = WardLedger.new()
	ward_ledger.share_set.connect(_on_ward_share)
	strongbox_paper = StrongboxPaper.new()
	strongbox_paper.pay_requested.connect(_on_pay_living)

	search_order = SearchOrder.new()
	search_order.search_requested.connect(_on_send_search)
	_add_talk_paper(search_order)
	search_order.visibility_changed.connect(_on_calling_paper_shown.bind(search_order))

	# The roster on its clipboard, beside the form people are called over for.
	roster = Roster.new()
	roster.call_requested.connect(call_over)
	roster.send_back_requested.connect(send_back)
	talk_view.papers.add_child(roster)
	roster.lay_at(TalkView.SHEET_AT)

	tracking_book = TrackingBook.new()
	tracking_book.mark_missing_requested.connect(_on_mark_missing)
	tracking_book.mark_dead_requested.connect(_on_mark_dead)
	tracking_book.search_requested.connect(_on_search_order)
	tracking_book.request_form_requested.connect(_on_request_form)
	tracking_book.marks_for = func(party_id: int) -> Array: return layout.stamps_on("tracking:%d" % party_id)
	add_child(tracking_book)

	day_book = DayBook.new()
	add_child(day_book)
	map_paper = MapPaper.new()
	map_paper.note_written.connect(_on_map_note)
	map_paper.marker_marked.connect(func(marker_id: int, how: String) -> void:
		var result := sim.mark_on_map(marker_id, how)
		_report(result)
		if result["ok"]:
			map_paper.open_for(sim.region_map_view()))
	# Folded, it lies small on the desk again, as now written and ticked, and
	# the view levels (DR-33).
	map_paper.put_down.connect(func() -> void:
		# Folded for a kit, the view stays leaned in for it (DR-34); with a
		# job out, it leans over the job's slip again (QB-13).
		if not _folding_for_kit:
			_settle_lean()
		desk_view.show_map(sim.region_map_view(), map_paper.shown(), map_paper.within()))
	# It is opened out on the desk itself, over everything there (DR-35).
	desk_view.surface.add_child(map_paper)
	# The kits stand on the leaned-in desk, over everything on it.
	book_kit = Kit.new("BookKit")
	book_kit.add_picture("BookPlace", KitArt.book_place(), ReadingKit.BOOK_AT)
	kit_book = book_kit.plain_button("EnchantmentsBook", ReadingKit.BOOK_AT + Vector2(KitArt.BOOK_IN_PLACE) * Kit.S,
		Vector2(KitArt.BOOK) * Kit.S, KitArt.enchantments_book())
	kit_book.tooltip_text = UiKit.tip("The book of enchantments")
	kit_book.pressed.connect(func() -> void: open_enchantments_book())
	reading_kit = ReadingKit.new()
	reading_kit.test_requested.connect(func(uid: int, position: int, aspect: String) -> void:
		var logged := _day_lines()
		_after_reading(uid, sim.read_item(uid, "test", [position, aspect]), logged, position))
	reading_kit.call_requested.connect(func(uid: int, guess: Dictionary) -> void:
		var logged := _day_lines()
		_after_reading(uid, sim.read_item(uid, "call", [guess]), logged))
	reading_kit.glass_swung.connect(_on_glass_swung)
	reading_kit.mat_pressed.connect(_on_mat_pressed)
	reading_kit.book_turned.connect(func(block: String) -> void: open_enchantments_book(block))
	alchemy_kit = AlchemyKit.new()
	alchemy_kit.work_requested.connect(func(process_id: String, uids: Array) -> void:
		var result := sim.use_bench("process", [process_id, uids])
		_report(result)
		alchemy_kit.worked(process_id, result))
	alchemy_kit.make_requested.connect(func(recipe_id: String) -> void:
		var result := sim.use_bench("make", [recipe_id])
		_report(result)
		alchemy_kit.made(recipe_id, result))
	alchemy_kit.book_turned.connect(func(block: String) -> void: open_enchantments_book(block))
	kits = {"reading": reading_kit, "alchemy": alchemy_kit}
	for kit: Kit in [book_kit, reading_kit, alchemy_kit]:
		kit.skip_moves = skip_moves
		desk_view.surface.add_child(kit)
	desk_view.lever.moved.connect(_on_lever)
	desk_view.lever.refused.connect(func(stop: String, why: String) -> void:
		say("The handle stops short of %s: %s." % [DeskView.Lever.NAMES[stop], why]))
	for which: String in ["bestiary", "perils"]:
		var clerk_book := ClerkBook.new(which)
		clerk_book.page_wanted.connect(_on_buy_page)
		clerk_book.ribbons_moved.connect(func(book_id: String, marks: Array) -> void: layout.ribbons[book_id] = marks)
		add_child(clerk_book)
		clerk_books[which] = clerk_book
	for book: Paper in [tracking_book, day_book, armoury_dialog, map_paper] + clerk_books.values():
		book.put_down.connect(_on_book_put_down)
	enchantments_book = ClerkBook.new(ClerkBook.ENCHANTMENTS)
	enchantments_book.scale = Vector2.ONE * BOOK_BESIDE_SCALE
	enchantments_book.ribbons_moved.connect(func(book_id: String, marks: Array) -> void: layout.ribbons[book_id] = marks)
	enchantments_book.put_down.connect(_show_kit_book)
	add_child(enchantments_book)

	notice_dialog = NoticeDialog.new()
	notice_dialog.closed.connect(_show_next_notice)
	notice_dialog.closed.connect(func() -> void:
		if _letter_open:
			_letter_open = false
			_letter_read = true
			hear_guide())
	notice_dialog.kept_turned.connect(func(step: int) -> void: _show_kept(_kept_at + step))
	add_child(notice_dialog)

	# A slip taken up to read in full (UX-F1).
	slip_reader = Paper.new("quest")
	slip_reader.name = "SlipReader"
	add_child(slip_reader)

	# The question sheet lies on the talk view's desk; an exam's moves are on
	# a sheet of their own, on the clipboard in its room.
	question_sheet = QuestionSheet.new()
	question_sheet.choice_pressed.connect(func(choice_id: String) -> void: _on_choose(question_sheet.key, choice_id))
	question_sheet.recall_requested.connect(func(line_index: int) -> void: _on_recall(question_sheet.key, line_index))
	question_sheet.approach_changed.connect(func(_approach: String) -> void: refresh())
	question_sheet.lay_at(TalkView.SHEET_AT)
	talk_view.papers.add_child(question_sheet)
	exam_sheet = QuestionSheet.new()
	exam_sheet.name = "ExamSheet"
	exam_sheet.choice_pressed.connect(func(choice_id: String) -> void: _on_choose(exam_sheet.key, choice_id))
	exam_sheet.lay_at(TalkView.SHEET_AT)
	recall_note = Paper.new("slip")
	recall_note.name = "RecallNote"
	recall_note.lay_at(TalkView.PAPER_AT + Vector2(120, 150))
	talk_view.papers.add_child(recall_note)
	add_child(bubbles)
	guide = Guide.new(self)
	# Over the views, under every paper.
	move_child(bubbles, view_manager.get_index() + 1)

	# The stamp rack lies over everything at the front of the desk, so it is in
	# reach whatever paper is open; the held stamp follows the pointer over all.
	stamp_rack = StampRack.new()
	stamp_rack.stamp_chosen.connect(func(stamp: String) -> void: stamp_hand.pick_up(stamp))
	add_child(stamp_rack)
	desk_view.rack = stamp_rack
	hands = Hands.new()
	hands.changed.connect(func() -> void: _show_slips(sim.view()))
	hands.put_back_pressed.connect(put_back_held)
	add_child(hands)
	stamp_hand = StampHand.new()
	stamp_hand.can_spend = func(box: StampBox) -> bool: return Segments.left_for(sim.view(), box.action) > 0 and not _over()
	stamp_hand.cover = top_dialog
	stamp_hand.missed.connect(_on_stamp_missed)
	stamps_key = stamps_key or bool(settings.get_value("stamps/key", false))
	add_child(stamp_hand)
	view_manager.moved.connect(_on_moved)
	# Her bubbles and marks lie over everything but the tags and the hands.
	add_child(guide)
	add_child(guide.crib_book)
	shelf_view.crib_book_pressed.connect(func() -> void: _open_book("crib"))
	bell_mark = UiKit.label("The bell: someone is at the counter", UiKit.TEXT, 14)
	bell_mark.name = "BellMark"
	var bell_box := UiKit.style(Color(0.55, 0.12, 0.08, 0.9), Color("1e140e"), 6)
	bell_box.content_margin_left = 10
	bell_box.content_margin_right = 10
	bell_mark.add_theme_stylebox_override("normal", bell_box)
	bell_mark.position = Vector2(1440, 27)
	bell_mark.visible = false
	bell_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bell_mark)
	_bell = AudioStreamPlayer.new()
	_bell.stream = _bell_sound()
	_bell.volume_db = -10.0
	add_child(_bell)

	# What the clerk says to nobody: a tan bubble at the right edge (UX-B5).
	message = PanelContainer.new()
	message.name = "Message"
	var said := UiKit.style(Color("e3cfa4"), Color("1e140e"), 12)
	said.set_border_width_all(3)
	said.set_corner_radius_all(12)
	message.add_theme_stylebox_override("panel", said)
	# It never takes a click: what lies under it can still be pressed.
	message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message_text = UiKit.wrapped("", UiKit.INK, 15)
	_message_text.name = "MessageText"
	_message_text.custom_minimum_size = Vector2(420, 0)
	_message_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message.add_child(_message_text)
	message.visible = false
	add_child(message)
	effects = Control.new()
	effects.name = "Effects"
	effects.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(effects)


## Redraws the view on screen and any book open on the desk from the
## simulation's public view.
func refresh() -> void:
	StaffNames.use(sim.staff_view())
	var view := sim.view()
	desk_view.tray_papers = _notices.size() + _kept_papers.size()
	_note_money(view)
	_keep_slips_in_step(view)
	view_manager.show_view(view)
	_show_slips(view)
	stamp_rack.show_slots(Segments.left_for(view, "") if not view["campaign_over"] else 0)
	if tracking_book.visible:
		tracking_book.show_view(view)
	if day_book.visible:
		day_book.show_view(view)
	for which: String in clerk_books:
		if (clerk_books[which] as ClerkBook).visible:
			(clerk_books[which] as ClerkBook).show_view(view)
	if enchantments_book.visible:
		enchantments_book.show_view(_enchantments_view())
	talk_view.show_books(view.get("books", {}))
	if not _calling.is_empty():
		_show_calling(view)
	desk_view.lever.set_pins(_lever_pins())
	_check_mat()
	if alchemy_kit.is_up:
		alchemy_kit.show_bench(sim.bench_view())
	# A piece on the reading kit's mat is not also lying on the desk.
	desk_view.show_things(_thing_rows(view).filter(func(row: Dictionary) -> bool: return int(row["uid"]) != reading_kit.uid),
		hands.held_uids())
	# With a job laid on the desk, its slip stands for the form (DS6).
	desk_view.show_waiting_form(not _calling.is_empty() and _job.is_empty())
	_show_job(view)
	desk_view.show_folders(_desk_folders())
	shelf_view.show_things(_thing_rows(view), hands.held_uids())
	if rooms.has(view_manager.current()):
		_show_room(view_manager.current(), view)
	hallway_view.show_view(view)
	_hear_the_hall()
	_ring_for_newcomers(view)
	_note_shelf_changes()
	if view_manager.current() == "shelf":
		shelf_view.show_files(sim.files_view())
		shelf_view.show_view(view)
	if question_sheet.is_open() and not _counter.is_empty():
		var talk := sim.conversation_view(str(_counter["key"]))
		if not talk.is_empty():
			question_sheet.show_conversation(_with_tellings(talk))
	guide.refresh()
	if debug_overlay.visible:
		debug_overlay.show_debug(sim.debug_view(), file_dialog.adventurer_id if file_dialog.visible else "")


## F3: hidden, today's page, the plot page when the data has plots, hidden.
func toggle_debug() -> void:
	debug_overlay.turn_page(not (sim.debug_view()["plot"] as Dictionary).is_empty())
	dispatch_form.debug_enabled = debug_overlay.visible
	dispatch_form.refresh_debug()
	refresh()


func _input(event: InputEvent) -> void:
	var let_go := event as InputEventMouseButton
	if let_go != null and not let_go.pressed and Paper.put_away_by_click:
		# After whatever was under the click has heard of it.
		(func() -> void: Paper.put_away_by_click = false).call_deferred()
	if let_go != null and let_go.pressed and let_go.button_index == MOUSE_BUTTON_LEFT and message.visible \
			and message.get_global_rect().has_point(let_go.global_position):
		# A click on the clerk's message puts it aside, and still goes to
		# whatever lies under it.
		say("")
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F3:
		toggle_debug()
		get_viewport().set_input_as_handled()
	elif key != null and key.pressed and not key.echo and key.keycode == KEY_F11:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()
	elif key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE and enchantments_book.visible \
			and not _any_dialog_open() and not option_tags.is_open() and not _typing():
		# Esc puts the book of enchantments back in its place before the
		# view steps back (DS7).
		get_viewport().set_input_as_handled()
		enchantments_book.put_away()
	elif key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE and not desk_view.leaning.is_empty() \
			and desk_view.leaning != "dispatch" and view_manager.current() == "desk" and not option_tags.is_open() \
			and not _typing():
		# Leaned in, Esc steps back first: the map is folded, or the lever
		# goes to Desk, and the view levels, before anything else is put down.
		get_viewport().set_input_as_handled()
		level_view()
	elif key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE and _talk_book() != null \
			and not _any_dialog_open() and not option_tags.is_open() and not _typing():
		# Esc closes the book opened over the talk view's papers (DR-9b).
		get_viewport().set_input_as_handled()
		_talk_book().put_away()
	elif key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE and _any_dialog_open() \
			and not option_tags.is_open() and not _typing():
		# Esc puts down the paper on top: a notice, a book, a slip read close (6.1).
		get_viewport().set_input_as_handled()
		(top_dialog() as Paper).put_away()
	elif key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE and not _any_dialog_open() \
			and not option_tags.is_open() and not _typing():
		get_viewport().set_input_as_handled()
		if recall_note.visible:
			recall_note.close()
		elif own_room_view.is_visible_in_tree() and own_room_view.dismiss_ask():
			pass
		elif _top_paper() != null and _top_paper() != _paper_for(str(_counter.get("kind", ""))) \
				and not _top_paper() in [dispatch_form, search_order, roster]:
			# Esc puts away the paper on top.
			_close_paper(_top_paper())
		elif question_sheet.is_visible_in_tree() and question_sheet.step_back():
			# Esc in the middle of a choice made in steps goes back to the topics.
			pass
		elif not _counter.is_empty() and view_manager.current() == "talk":
			# Esc at the counter ends the talk, or puts the dealing aside (CTR-9).
			leave_counter()
		elif view_manager.current() != "desk":
			# Esc steps back toward the desk (SCR-5). From a dispatch, the form waits.
			_step_back()
		elif not _calling.is_empty():
			_put_away_calling()
			say("The form is put away, and those called over go back.")
		else:
			# Esc steps back toward the desk (SCR-5). From the desk there is nowhere to go.
			_step_back()
	elif key != null and key.pressed and not key.echo and LEVER_KEYS.has(key.keycode) and not key.ctrl_pressed \
			and not key.alt_pressed and not key.meta_pressed and view_manager.current() == "desk" and not option_tags.is_open() \
			and not _typing() and _top_paper() == null and (not _any_dialog_open() or top_dialog() == map_paper):
		# D, R and A move the lever, and the player sees it move (DB-9, DR-31).
		get_viewport().set_input_as_handled()
		var stop: String = LEVER_KEYS[key.keycode]
		if stop == "desk" and desk_view.lever.stop == "desk":
			level_view()
		else:
			desk_view.lever.move_to(stop)
	elif key != null and key.pressed and not key.echo and key.keycode in [KEY_ENTER, KEY_KP_ENTER] and stamps_key \
			and not _typing() and not option_tags.is_open():
		# The fast path: Enter seals the open paper, in its box.
		var box := seal_box_for_enter()
		if box != null:
			press_stamp("seal", box)
			get_viewport().set_input_as_handled()
	elif key != null and key.pressed and not key.echo and key.keycode in [KEY_DOWN, KEY_UP] and not _any_dialog_open() \
			and not option_tags.is_open() and not _typing() and _top_paper() == null:
		# The down arrow looks under the desk; up comes back (DR-4). From the
		# hallway, down comes back to the desk.
		if key.keycode == KEY_DOWN and view_manager.current() == "desk":
			get_viewport().set_input_as_handled()
			go_to_shelf()
		elif key.keycode == KEY_UP and view_manager.current() == "shelf":
			get_viewport().set_input_as_handled()
			view_manager.back()
		elif key.keycode == KEY_DOWN and view_manager.current() == "hallway":
			get_viewport().set_input_as_handled()
			view_manager.back()
	elif key != null and key.pressed and not key.echo and key.keycode in [KEY_LEFT, KEY_RIGHT] and not _any_dialog_open() \
			and not option_tags.is_open() and not _typing() and view_manager.current() == "desk" and _top_paper() == null:
		# The left or right arrow turns to the hallway of doors (SCR-4).
		get_viewport().set_input_as_handled()
		go_to_hallway(key.keycode == KEY_RIGHT)
	elif key != null and key.pressed and not key.echo and key.keycode in [KEY_LEFT, KEY_RIGHT] and not _any_dialog_open() \
			and not option_tags.is_open() and not _typing() and _top_paper() == null \
			and (rooms.has(view_manager.current()) or view_manager.current() in ["hallway", "board"]):
		# In a room, the hallway or at the board, the left or right arrow
		# steps back out, as Esc does: a room to the hallway, the hallway
		# and the board to the hall.
		get_viewport().set_input_as_handled()
		view_manager.back()
	elif key != null and key.pressed and not key.echo and key.keycode >= KEY_1 and key.keycode <= KEY_8 \
			and view_manager.current() in ["desk", "hallway"] and not _any_dialog_open() and not option_tags.is_open() \
			and not _typing() and _top_paper() == null:
		# A number key goes straight to a room whose door has been opened (SCR-7),
		# and in the hallway to any door that opens. A door that does not says why.
		var room: String = HallwayView.ROOMS[key.keycode - KEY_1]
		get_viewport().set_input_as_handled()
		if not hallway_view.is_open(room) or not rooms.has(room):
			say("%s: %s." % [HallwayView.NAMES[room], hallway_view.shut_reason(room).to_lower()])
		elif view_manager.current() == "hallway":
			enter_room(room)
		elif _doors_opened.has(room):
			go_to_room(room)
		else:
			say("%s: not opened yet. Go by the hallway (Left or Right) the first time." % HallwayView.NAMES[room])
	elif key != null and key.pressed and not key.echo and key.keycode == KEY_TAB and not _any_dialog_open() \
			and not _typing() and question_sheet.is_visible_in_tree():
		# Tab turns the question sheet over, to the transcript and back (UXD-13).
		question_sheet.turn_over()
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
	# Its slip lands in the desk's back band (DS6; DR-7).
	var landed := desk_view.band_place("slip:%s" % quest_id)
	layout.put_at_desk("slip:%s" % quest_id, landed.x, landed.y, layout.top_desk_layer() + 1)
	interview_dialog.show_view(result["conversation"], sim.view())
	interview_dialog.set_stamping(true)
	_sheet().set_choices_enabled(false)
	_talk_on(Simulation.intake_key(quest_id))
	_stamp_then(interview_dialog, "POSTED", func() -> void:
		interview_dialog.close()
		_report(result)
		say("Posted. The slip lies at the back of the desk."))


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
	_sheet().set_choices_enabled(false)
	_talk_on(Simulation.sign_up_key(adventurer_id))
	_stamp_then(sign_up_dialog, "SIGNED", func() -> void:
		sign_up_dialog.close()
		# The new file's folder lies on the desk until the day ends (DR-7).
		if not _new_files.has(adventurer_id):
			_new_files.append(adventurer_id)
		_rest_folder(adventurer_id)
		_report(result))


## The seal on the dispatch form, once everyone has agreed (DSP-7): the party
## is sent, and walks out by the front door.
func _on_stamp_dispatch(quest_id: String, member_ids: Array, kit_uids: Array = []) -> void:
	var result := sim.dispatch(quest_id, member_ids, kit_uids)
	if not result["ok"]:
		dispatch_form.show_error(str(result["error"]))
		_report(result)
		return
	# The job's slip is clipped in the tracking book: its folders go back on
	# the shelf, and the pieces' cards are gone (DS6).
	_end_job(true)
	# They fetch their kit from the stores on the way out (HAL-8).
	hall.via_hallway(member_ids)
	var walkers: Array = []
	for id: Variant in member_ids:
		var file := sim.file_view(str(id))
		walkers.append({"id": str(id), "class": str(file["class"]), "condition": str(file["condition"])})
	hallway_view.walk_people(walkers, "armoury")
	_stamp_then(dispatch_form.panel, "DISPATCHED", func() -> void:
		dispatch_form.close()
		_report(result))


## "Offer the job" on the dispatch form: each one at the counter answers, in
## a bubble, one after another, and a tick or a cross goes by their name.
## Free (DSP-1).
func _on_offer(quest_id: String, member_ids: Array, kit_uids: Array) -> void:
	var result := sim.offer(quest_id, member_ids, kit_uids)
	if not result["ok"]:
		dispatch_form.show_error(str(result["error"]))
		refresh()
		return
	dispatch_form.show_answers(result["answers"])
	# What they say for their own way, if they would rather take it (M2).
	var argued: Dictionary = result.get("route", {})
	dispatch_form.show_route_argument(argued)
	refresh()
	_offer_round += 1
	var round := _offer_round
	talk_view.bubbles.clear()
	var said := 0
	for answer: Dictionary in result["answers"]:
		var line := str(answer.get("line", ""))
		if line.is_empty():
			continue
		if said > 0 and not hall.skip_moves and is_inside_tree():
			await get_tree().create_timer(ANSWER_GAP).timeout
			if round != _offer_round:
				return
		var name_said := _name_of(str(answer["id"]))
		talk_view.bring_forward(str(answer["id"]))
		talk_view.bubbles.say({"speaker": str(answer["id"]), "name": name_said, "text": line, "index": said},
			false, talk_view.head_x(str(answer["id"])), true)
		said += 1
	if not argued.is_empty() and not str(argued.get("line", "")).is_empty() and bool(result["all_agree"]):
		if said > 0 and not hall.skip_moves and is_inside_tree():
			await get_tree().create_timer(ANSWER_GAP).timeout
			if round != _offer_round:
				return
		talk_view.bring_forward(str(argued["by"]))
		talk_view.bubbles.say({"speaker": str(argued["by"]), "name": _name_of(str(argued["by"])), "text": str(argued["line"]),
			"index": said}, false, talk_view.head_x(str(argued["by"])), true)


## The clerk's waypoints on the dispatch form's map, or their own way taken
## (regional map M2). Free.
func _on_route(quest_id: String, out_points: Array, back_points: Array, theirs: bool) -> void:
	var result := sim.plan_route(quest_id, out_points, back_points, theirs)
	if not result["ok"]:
		dispatch_form.show_error(str(result["error"]))
	dispatch_form.refresh_routes()
	refresh()


## A line written on the slip's empty one, or rubbed out (K5): on the job's
## slip at the desk (DS6, DR-9).
func _on_line_written(quest_id: String, index: int, tag: String, level: int) -> void:
	var result := sim.write_line(quest_id, index, tag, level)
	if not result["ok"]:
		say(str(result["error"]))
	var view := sim.view()
	for row: Dictionary in view["board"] + view["desk_slips"]:
		if str(row["id"]) == quest_id:
			dispatch_form.refresh_lines(row)
	refresh()


## Opens the dispatch form for a slip, from the tray or the board: the slip
## is laid in the desk's workspace as the job (DS6; DR-8), with the form
## ready at the counter, and the tags on people in the hall gain Call over.
## The party is built at the desk, and "Call them over" on the slip takes
## them to the counter. Anyone in `call` is called over at once, such as
## someone just told they could go on it, or a chartered party, and the
## view turns to the counter.
func _open_dispatch(quest_id: String, call: Array = []) -> void:
	var view := sim.view()
	var slip := {}
	# From the board or from the slip tray (L4-1).
	for row: Dictionary in view["board"] + view["desk_slips"]:
		if row["id"] == quest_id:
			slip = row
	if slip.is_empty():
		return
	if not _calling.is_empty() and str(_calling.get("quest", "")) != quest_id:
		# One form at a time: the one that is out is put away for this one.
		# What its people said to the offer, the guild keeps for the day.
		put_away_form()
	if not _calling.is_empty():
		for id: Variant in call:
			call_over(str(id))
		if not call.is_empty() and _counter.is_empty():
			_enter_calling()
		return
	_put_aside()
	if slip_reader.visible:
		slip_reader.put_away()
	if view_manager.current() != "desk":
		await view_manager.go("desk", "pull_out" if view_manager.current() == "board" else "cut")
	_put_away_calling()
	# Only one thing is leaned into at a time (DR-23): the job takes the view.
	if not desk_view.leaning.is_empty() and desk_view.leaning != "dispatch":
		await level_view()
	_calling = {"kind": "dispatch", "quest": quest_id, "called": [] as Array[String]}
	dispatch_form.lay_at(TalkView.PAPER_AT)
	dispatch_form.open_for(slip, view)
	# The slip is laid in the workspace, out of the tray or off the band.
	_job = {"quest": quest_id, "row": ["", "", "", ""], "kit": [] as Array[int], "cards": [] as Array[int]}
	_job_drawn = 0
	layout.forget_at_desk("slip:%s" % quest_id)
	for id: Variant in call:
		call_over(str(id))
	_show_calling(sim.view())
	refresh()
	if not call.is_empty():
		_enter_calling()
	else:
		# The view leans in over the job's slip (quest slip brief QS4).
		_lean_for_job()


## Calls someone in the hall over to the counter for the job on the form
## (DSP-5). Up to a party's most stand there, side by side.
func call_over(adventurer_id: String) -> void:
	if _calling.is_empty():
		return
	var called: Array = _calling["called"]
	if called.has(adventurer_id):
		return
	if called.size() >= int(sim.view()["party_max"]):
		say("The counter takes %d at most. Send someone back first." % int(sim.view()["party_max"]))
		return
	# Their file joins the party row beside the job's slip (DS6; rule 6).
	if not _job.is_empty() and not job_row().has(adventurer_id) and not _place_row(adventurer_id, _free_row_place()):
		return
	called.append(adventurer_id)
	_show_calling(sim.view())
	_enter_calling()


## Sends someone at the counter back to their place (DSP-5). Their file
## leaves the party row and goes back on the shelf.
func send_back(adventurer_id: String) -> void:
	if _calling.is_empty():
		return
	(_calling["called"] as Array).erase(adventurer_id)
	_leave_row(adventurer_id, true)
	_show_calling(sim.view())


## Who has been called over, at the counter and on the form.
func called_over() -> Array[String]:
	var out: Array[String] = []
	if not _calling.is_empty():
		out.assign(_calling["called"])
	return out


# --- A job at the desk (desk build brief DS6; DR-8, DR-9) ----------------------------


## The party row beside the job's slip, left to right: the ids in it.
func job_row() -> Array[String]:
	var out: Array[String] = []
	for id: Variant in _job.get("row", []):
		if not str(id).is_empty():
			out.append(str(id))
	return out


## The pieces ticked for the party on the job's slip, in the order laid.
func job_kit() -> Array[int]:
	var out: Array[int] = []
	out.assign(_job.get("kit", []))
	return out


## The row's first free place, nearest the slip first, or -1.
func _free_row_place() -> int:
	var row: Array = _job.get("row", [])
	for place: int in [1, 2, 0, 3]:
		if place < row.size() and str(row[place]).is_empty():
			return place
	return -1


## Puts someone's file in a place of the party row, their folder snapped
## there. Refused, with a line, for a place taken by someone else or with
## the row full, or for someone not in the hall. Returns whether they are in it.
func _place_row(adventurer_id: String, place: int) -> bool:
	if _job.is_empty():
		return false
	var row: Array = _job["row"]
	if place < 0:
		say("Two places each side of the slip, and all four are taken.")
		return false
	if not str(row[place]).is_empty() and str(row[place]) != adventurer_id:
		say("That place beside the slip is taken.")
		return false
	if not _in_the_hall(adventurer_id):
		say("%s is not in the hall." % _name_of(adventurer_id))
		return false
	var was := row.find(adventurer_id)
	if was >= 0:
		row[was] = ""
	row[place] = adventurer_id
	var key := "file:%s" % adventurer_id
	var corner: Vector2 = DeskView.ROW_PLACES[place]
	layout.put_at_desk(key, corner.x, corner.y, layout.top_desk_layer() + 1)
	_keep_folders_to(DeskView.FOLDERS_KEPT)
	desk_view.show_folders(_desk_folders())
	desk_view.snap(key, corner)
	refresh()
	return true


## Takes someone's file out of the party row: they are no longer called
## over, and the kit keeps a piece each at most. With `home`, their folder
## goes back on the shelf; otherwise it lies where it was left.
func _leave_row(adventurer_id: String, home: bool) -> void:
	if _job.is_empty():
		return
	var row: Array = _job["row"]
	var at := row.find(adventurer_id)
	if at < 0:
		return
	row[at] = ""
	if not _calling.is_empty() and (_calling["called"] as Array).has(adventurer_id):
		(_calling["called"] as Array).erase(adventurer_id)
		_show_calling(sim.view())
	var kit: Array = _job["kit"]
	while kit.size() > job_row().size():
		(_job["cards"] as Array).erase(kit.pop_back())
	if home:
		layout.forget_at_desk("file:%s" % adventurer_id)
	refresh()


func _in_the_hall(adventurer_id: String) -> bool:
	for row: Dictionary in sim.view()["hall"]:
		if str(row["id"]) == adventurer_id:
			return not bool(row["waiting_debrief"])
	return false


## The job's slip in the workspace, the party row beside it and the pieces'
## cards on it, as they now stand. A slip no longer to be had (gone from the
## board and the desk) is put away with the form.
func _show_job(view: Dictionary) -> void:
	if _job.is_empty():
		desk_view.show_cards([])
		if desk_view.job_slip.visible:
			desk_view.job_slip.close()
		_job_drawn = 0
		return
	var quest_id := str(_job["quest"])
	var slip := {}
	for row: Dictionary in view["board"] + view["desk_slips"]:
		if str(row["id"]) == quest_id:
			slip = row
	if slip.is_empty():
		put_away_form.call_deferred()
		return
	var row: Array = _job["row"]
	for i: int in range(row.size()):
		if not str(row[i]).is_empty() and not _in_the_hall(str(row[i])):
			row[i] = ""
	var ids := job_row()
	var names: Array = ids.map(func(id: String) -> Dictionary: return {"id": id, "name": _name_of(id)})
	var stores := {}
	for entry: Dictionary in view["armoury"]:
		stores[int(entry["uid"])] = entry
	var kit: Array = _job["kit"]
	for uid: int in kit.duplicate():
		if not stores.has(uid) or not ArmouryDialog.can_go_out(stores[uid]):
			kit.erase(uid)
	while kit.size() > ids.size():
		kit.pop_back()
	var cards: Array = _job["cards"]
	for uid: int in cards.duplicate():
		if not kit.has(uid):
			cards.erase(uid)
	var kit_rows: Array = []
	var card_rows: Array = []
	for uid: int in kit:
		var entry: Dictionary = stores[uid]
		kit_rows.append({"uid": uid, "name": str(entry["name"]), "card": str(entry.get("card", ""))})
		if cards.has(uid):
			card_rows.append({"uid": uid, "name": str(entry["name"]), "item": str(entry["item"])})
	var cover: Dictionary = {} if (slip.get("puzzle", {}) as Dictionary).is_empty() \
		else sim.cover_view(quest_id, ids, kit)
	var party_kit := bool(view.get("party_kit", false))
	var charters: Array = view.get("charters", [])
	var today := int(view["day"])
	var drawn := [slip, names, kit_rows, cover, party_kit, charters, today].hash()
	if drawn != _job_drawn or not desk_view.job_slip.visible:
		_job_drawn = drawn
		desk_view.job_slip.show_job(slip, names, kit_rows, cover, party_kit, charters, today)
		# The gauge behind the slip reads the row's cover (QS5).
		desk_view.gauge.show_cover(cover, skip_moves)
	desk_view.show_cards(card_rows)


## The job is done with. Sealed and sent (`sent`), the row's folders go back
## on the shelf; put back, they lie where they are. The pieces' cards go,
## and the slip leaves the workspace (put back, to the slip tray).
func _end_job(sent: bool) -> void:
	if _job.is_empty():
		return
	if sent:
		for id: String in job_row():
			layout.forget_at_desk("file:%s" % id)
	_job = {}
	_show_job({})
	desk_view.show_folders(_desk_folders())
	# The slip is away: the view levels (QS4).
	if desk_view.leaning == "dispatch":
		desk_view.lean_out()


## "Call them over" on the job's slip (DR-8): everyone in the party row
## walks to the counter, in the row's order, and the dispatch form there is
## filled from the desk, the names and the kit. With nobody in the row the
## clerk goes to the counter alone, where the roster calls people over.
func call_row_over() -> void:
	if _job.is_empty() or _calling.is_empty():
		return
	var ids := job_row()
	var called: Array = _calling["called"]
	for id: String in ids:
		if not called.has(id):
			called.append(id)
	called.sort_custom(func(a: String, b: String) -> bool: return ids.find(a) < ids.find(b))
	_show_calling(sim.view())
	dispatch_form.set_party_kit(job_kit())
	_enter_calling()


## Something on the desk let go after a drag (DS6). Only the clerk's drop
## counts, never the motion's nudges (rule 3):
## - a folder let go by one of the row's places joins the party row there and
##   snaps into it; one of the row let go elsewhere leaves it;
## - a piece, or a piece's card, let go on the job's slip is ticked for the
##   party's kit and stays there; one ticked let go off it is unticked, and a
##   card is gone;
## - a loose slip let go over the slip tray goes into it.
func _on_piece_dropped(key: String, footprint: Rect2) -> void:
	var id := key.get_slice(":", 1)
	if key.begins_with("slip:"):
		if desk_view.over_slip_tray(footprint):
			layout.forget_at_desk(key)
			refresh()
		return
	if _job.is_empty():
		return
	if key.begins_with("file:"):
		var place := DeskView.row_place_at(footprint)
		var was := (_job["row"] as Array).find(id)
		if place >= 0 and _place_row(id, place):
			return
		if was >= 0 and place >= 0:
			# Refused a taken place, it goes back to its own.
			desk_view.snap(key, DeskView.ROW_PLACES[was])
		elif was >= 0:
			_leave_row(id, false)
		return
	if key.begins_with("item:") or key.begins_with("card:"):
		var uid := int(id)
		if desk_view.on_job_slip(footprint):
			if _tick_kit(uid):
				desk_view.snap(key, footprint.position)
				refresh()
		elif (_job["kit"] as Array).has(uid):
			(_job["kit"] as Array).erase(uid)
			(_job["cards"] as Array).erase(uid)
			refresh()


## A piece's line dragged out of the stock ledger and let go on the job's
## slip (DB-12): the piece is ticked, and its card lies where it was let go.
func _on_card_dropped(uid: int, at: Vector2) -> void:
	if _job.is_empty() or not _tick_kit(uid):
		return
	var cards: Array = _job["cards"]
	if not cards.has(uid):
		cards.append(uid)
	# It lies where it was let go, kept on the slip. Leaned in, the desk's
	# places are spread down it as drawn: in its space the card's middle is
	# that much less far below its corner.
	var card := Vector2(DeskView.CARD_ART) * DeskView.S
	var deep := Vector2(card.x, card.y / desk_view.spread())
	var slip := desk_view.job_rect()
	var corner := (desk_view.desk_point(at) - deep / 2.0).clamp(slip.position, slip.end - deep)
	layout.put_at_desk("card:%d" % uid, corner.x, corner.y, layout.top_desk_layer() + 1)
	desk_view.snap("card:%d" % uid, corner)
	refresh()


## Ticks a piece for the party's kit on the job's slip, under the form's
## rule: a piece each at most, of what can go out. Refused with a line.
## Returns whether it is ticked.
func _tick_kit(uid: int) -> bool:
	var view := sim.view()
	var kit: Array = _job["kit"]
	if kit.has(uid):
		return true
	if not bool(view.get("party_kit", false)):
		say("Each carries their own: ring it under their name on the dispatch form.")
		return false
	var entry := {}
	for row: Dictionary in view["armoury"]:
		if int(row["uid"]) == uid:
			entry = row
	if entry.is_empty() or not ArmouryDialog.can_go_out(entry):
		say("That does not go out with a party.")
		return false
	if kit.size() >= job_row().size():
		say("A piece each at most: lay another file beside the slip first.")
		return false
	kit.append(uid)
	return true


## The party's kit ticked on the dispatch form at the counter: the job's
## slip shows the same, and a card no longer ticked is gone.
func _on_form_kit(uids: Array) -> void:
	if _job.is_empty():
		return
	var kit: Array = _job["kit"]
	kit.clear()
	for uid: Variant in uids:
		kit.append(int(uid))
	refresh()


## The dispatch form or search order put away: whoever was called over goes
## back to their place.
func _on_calling_paper_shown(paper: Paper) -> void:
	if paper.visible or _calling.is_empty() or _calling_aside:
		return
	if (paper == search_order) != (str(_calling.get("kind", "")) == "search"):
		return
	_calling_put_away()


## The form people were called over for is gone: they go back, and the
## job's slip goes back in the slip tray.
func _calling_put_away() -> void:
	_end_job(false)
	_calling = {}
	_calling_aside = false
	_offer_round += 1
	talk_view.bubbles.clear()
	roster.close()
	talk_view.roster_board = false
	if str(hall.talking().get("kind", "")) == "called":
		hall.end_talking()
	if view_manager.current() == "talk" and _counter.is_empty():
		_leave_talk("desk")
	refresh()


## Turns to those called over, face to face: the form on the desk beside
## them (7.8). Esc steps back to the hall to call others; the form waits.
func _enter_calling() -> void:
	if _calling.is_empty() or not _counter.is_empty():
		return
	if _calling_aside:
		# The form that lay aside for a talk comes back, as it was.
		_calling_aside = false
		_calling_paper().visible = true
		_arrange_papers()
	_talk_view = "desk"
	talk_view.set_place(null)
	talk_view.back_to = "desk"
	_show_calling(sim.view())
	if view_manager.current() == "desk":
		view_manager.go("talk", "face")


## Puts away whichever paper people are being called over for.
func _put_away_calling() -> void:
	if _calling_aside:
		# Lying aside it is out of sight: closing it tells nobody, so say so here.
		_calling_paper().close()
		_calling_put_away()
		refresh()
		return
	for paper: Paper in [dispatch_form, search_order]:
		if paper.visible:
			paper.close()


## The paper people are being called over for: the search order or the
## dispatch form.
func _calling_paper() -> Paper:
	return search_order if str(_calling.get("kind", "")) == "search" else dispatch_form


## Lays the form aside for a talk with someone else (it is not put away):
## it waits, with its ticks and whoever was called over.
func _set_calling_aside() -> void:
	if _calling.is_empty() or _calling_aside:
		return
	_calling_aside = true
	_offer_round += 1
	_calling_paper().visible = false
	roster.close()
	talk_view.roster_board = false
	say("The form waits, with those called over, until this talk is done.")


## Shows who is called over: walking to the counter, and on the form.
func _show_calling(view: Dictionary) -> void:
	if _calling.is_empty():
		return
	var in_hall := {}
	for row: Dictionary in view["hall"]:
		if not row["waiting_debrief"]:
			in_hall[str(row["id"])] = true
	var called: Array = _calling["called"]
	for id: Variant in called.duplicate():
		if not in_hall.has(str(id)):
			called.erase(id)
	if _counter.is_empty():
		hall.set_talking("called", str(_calling["quest"]), called)
		var people: Array = []
		for row: Dictionary in view["hall"]:
			if called.has(str(row["id"])):
				people.append(_person(str(row["id"]), str(row["name"]), str(row["class"]), str(row["condition"])))
		talk_view.show_people(people)
	# A form lying aside is not written on: out of sight its lines cannot be
	# laid out. It is brought up to date when it comes back.
	if _calling_aside:
		return
	if str(_calling["kind"]) == "search":
		search_order.show_counter(called, view)
	else:
		dispatch_form.show_counter(called, view)
	# The roster lies beside the form, to call the rest over from (no talk
	# of its own is going on then, so the question sheet's place is free).
	if _counter.is_empty():
		talk_view.roster_board = true
		roster.lay_at(TalkView.SHEET_AT)
		roster.show_roster(view["hall"], called, int(view["party_max"]))


## Debrief in a party's bubble: the blank debrief sheet lies on the desk, for
## the guild seal (L3-2). Free.
func open_blank_debrief(party_id: int) -> void:
	for party: Dictionary in sim.view()["waiting_debrief"]:
		if int(party["id"]) == party_id:
			_debrief_quest[party_id] = str(party.get("quest_id", ""))
			_lay_paper(debrief_dialog)
			if debrief_dialog.get_parent() != talk_view.papers:
				debrief_dialog.lay_at(_beside_the_parties(debrief_dialog))
			debrief_dialog.open_blank(party, _over())
			return


## Where a paper lies clear of the returned parties' cards in the hall: at
## the side of the picture farther from them.
func _beside_the_parties(paper: Paper) -> Vector2:
	var sheet := paper.sheet_size()
	var at := paper.default_place()
	var cards := Rect2()
	for party: Dictionary in sim.view()["waiting_debrief"]:
		var card := hall.waiting_card_for(int(party["id"]))
		if card != null and card.is_visible_in_tree():
			cards = card.get_global_rect() if cards.size == Vector2.ZERO else cards.merge(card.get_global_rect())
	if cards.size == Vector2.ZERO:
		return at
	var inverse := (paper.get_parent() as Control).get_global_transform().affine_inverse()
	cards = Rect2(inverse * cards.position, cards.size * inverse.get_scale())
	var left_room := cards.position.x
	var right_room := Picture.BASE.x - cards.end.x
	at.x = Picture.BASE.x - 24.0 - sheet.x if right_room >= left_room else 24.0
	return at


## The seal pressed on the blank debrief sheet: the debrief opens, and the
## party step up to the counter.
func _on_debrief(party_id: int) -> void:
	var target: Control = debrief_dialog.panel if debrief_dialog.visible else hall.waiting_card_for(party_id)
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
			_lay_paper(debrief_dialog, talk_view.papers)
			debrief_dialog.open_debrief(result["conversation"], sim.view())
			_begin_counter("party", str(party_id), Simulation.debrief_key(party_id),
				"Debrief: %s" % result["conversation"]["sheet"]["quest_title"], member_ids)
		else:
			_lay_paper(debrief_dialog)
			debrief_dialog.open_report(result["report"], _members_in_hall(member_ids), int(sim.view()["desk_budget"])))


## The hall's entries for these adventurers, for portraits.
func _members_in_hall(ids: Array) -> Array:
	var out: Array = []
	for adventurer: Dictionary in sim.view()["hall"]:
		if ids.has(adventurer["id"]):
			out.append(adventurer)
	return out


# --- Exams ----------------------------------------------------------------------


## Orders an exam from someone's file. The stamp lands on the file, then the
## exam opens; the file comes back when it closes.
func _on_order_exam(adventurer_id: String, rank: String) -> void:
	_keep_notes(adventurer_id, file_dialog.notes_text())
	var result := sim.order_exam(adventurer_id, rank)
	var at := stamp_hand.take_press_point()
	if not result["ok"]:
		_report(result)
		_on_open_file(adventurer_id)
		file_dialog.show_error(str(result["error"]))
		return
	_keep_mark("file:" + adventurer_id, file_dialog.pages, "ORDERED", at)
	_stamp_then(file_dialog.panel, "ORDERED", func() -> void:
		file_dialog.close_file()
		_report(result)
		_open_exam(int(result["run"]["id"]), {"kind": "file", "id": adventurer_id}))


## Has an applicant sit The Mark at the desk. The stamp lands on the sign-up
## form, then the exam opens; the sign-up comes back when it closes.
func _on_mark(adventurer_id: String) -> void:
	var result := sim.order_exam(adventurer_id, "F")
	if not result["ok"]:
		sign_up_dialog.show_error(str(result["error"]))
		_report(result)
		return
	sign_up_dialog.set_stamping(true)
	_stamp_then(sign_up_dialog, "ORDERED", func() -> void:
		sign_up_dialog.close()
		_report(result)
		_open_exam(int(result["run"]["id"]), {"kind": "sign_up", "id": adventurer_id}))


## The view each exam room is, by the room in the simulation.
const EXAM_ROOMS := {"testing": "testing_room", "cellar": "cellar", "yard": "training_yard", "magic": "magic_room"}


## Opens an exam in the guild still open today, in its room (ROM-3): the
## candidate in front, the proctor in bubbles, the margin on the slate, and
## the moves on the notepad. `back` says where to go when it is closed.
func _open_exam(run_id: int, back: Dictionary) -> void:
	var run := _open_run(run_id)
	if run.is_empty():
		_report({"ok": false, "error": "That exam is not running."})
		return
	var room := str(EXAM_ROOMS.get(str(run.get("room", "")), "testing_room"))
	_put_aside()
	# Putting a talk aside turns the screen away from it: the walk to the
	# exam's room waits for that turn, or it would never be made.
	while view_manager.is_moving():
		await view_manager.moved
	_exam_return = back
	# Who stands in front of the slate is kept: once the run is over the
	# simulation no longer lists it, and they must not be drawn twice.
	_exam = {"run_id": run_id, "room": room, "people": _run_people(run)}
	_said_in_exam = 0
	if view_manager.current() != room:
		await view_manager.go(room, "door")
	_talk_view = room
	# Everyone else in the room steps aside, clear of the slate.
	_show_room(room, sim.view())
	(rooms[room] as RoomView).show_exam(run)
	# The moves are on a sheet on the clipboard, at the room's right (7.10).
	if exam_sheet.get_parent() != rooms[room]:
		if exam_sheet.get_parent() != null:
			exam_sheet.get_parent().remove_child(exam_sheet)
		(rooms[room] as Node).add_child(exam_sheet)
	exam_sheet.set_choices_enabled(true)
	_advised = ""
	bubbles.visible = true
	exam_sheet.open_for("%s: %s" % [run["exam"], run["attribute"]] if str(run.get("kind", "")) in ["test", "drill", "party_exam", "reading"] \
		else "%s, %s exam" % [run["exam"], run["rank"]], _exam_talk(run))
	_say_exam_lines(run)


func _open_run(run_id: int) -> Dictionary:
	for run: Dictionary in sim.view()["open_runs"]:
		if int(run["id"]) == run_id:
			return run
	return {}


## The exam on the notepad, as a conversation: what was said, and the moves
## (numbered, so number keys play them), then Step away or Close.
func _exam_talk(run: Dictionary) -> Dictionary:
	var lines: Array = []
	for entry: Dictionary in run["log"]:
		if entry.has("line"):
			var speaker := str(entry.get("speaker", ""))
			lines.append({"speaker": "clerk" if speaker == "You" else speaker, "name": speaker, "text": UiKit.speech(str(entry["line"]))})
	var choices: Array = []
	for move: Dictionary in run["moves"]:
		# A test's moves can carry an argument: the format to change to, or
		# the question to ask.
		var arg := str(move.get("arg", ""))
		choices.append({"id": str(move["id"]) if arg.is_empty() else "%s|%s" % [move["id"], arg], "text": str(move["label"])})
	choices.append({"id": "close", "text": "Step away" if not (run["moves"] as Array).is_empty() else "Close"})
	return {"key": "exam:%d" % int(run["id"]), "transcript": lines, "choices": choices, "player": "clerk"}


## What has been said in the exam and not yet shown, in bubbles: the
## proctor's and the candidate's over their heads, the clerk's from below.
func _say_exam_lines(run: Dictionary) -> void:
	var room: RoomView = rooms.get(str(_exam.get("room", "")))
	var speech := (run["log"] as Array).filter(func(entry: Dictionary) -> bool: return entry.has("line"))
	for i: int in range(_said_in_exam, speech.size()):
		var entry: Dictionary = speech[i]
		var speaker := str(entry.get("speaker", ""))
		var line := {"speaker": speaker, "name": speaker, "text": UiKit.speech(str(entry["line"])), "index": i}
		if speaker == "You":
			bubbles.say(line, clerk_anchor(), true)
		elif room != null and room.exam != null:
			bubbles.say(line, room.exam.anchor_for(speaker))
	_said_in_exam = speech.size()
	# In a test, the proctor advises each step in a bubble (R4.4).
	var advice := str(run.get("advice_line", ""))
	if str(run.get("kind", "")) == "test" and not advice.is_empty() and advice != _advised and room != null and room.exam != null:
		var by := str(run.get("advice_by", ""))
		bubbles.say({"speaker": by, "name": by, "text": UiKit.speech(advice), "index": speech.size()}, room.exam.anchor_for(by))
	_advised = advice


## A move in the exam (free), from the notepad. When it ends, the result is
## stamped on the slate.
func _on_exam_move(run_id: int, move: String) -> void:
	var result := sim.test_move(run_id, move.get_slice("|", 0), move.get_slice("|", 1) if move.contains("|") else "")
	var room: RoomView = rooms.get(str(_exam.get("room", "")))
	if not result["ok"]:
		_report(result)
		return
	if room != null:
		room.show_exam(result["run"])
	exam_sheet.show_conversation(_exam_talk(result["run"]))
	_say_exam_lines(result["run"])
	if not result.has("report"):
		refresh()
		return
	if str(result["run"].get("kind", "")) in ["test", "drill", "party_exam", "reading"]:
		# A test or a reading is signed by its proctor, not sealed: it is
		# chalked up, and the report comes to the desk in the morning.
		_report(result)
		refresh()
		return
	_sheet().set_choices_enabled(false)
	_stamp_then(room.exam.result_panel if room != null and room.exam != null else self, ExamScene.stamp_word(result["run"]),
		func() -> void:
			_sheet().set_choices_enabled(true)
			if room != null and room.exam != null:
				room.exam.show_run(result["run"])
			_report(result))


## Steps away from the exam, or closes it once over, and goes back to what
## it was opened from: their file or the sign-up, at the desk; or stays.
func _close_exam() -> void:
	var room: RoomView = rooms.get(str(_exam.get("room", "")))
	if room != null:
		room.clear_exam()
	_exam = {}
	exam_sheet.close()
	bubbles.clear()
	_talk_view = "desk"
	_on_exam_closed()


## Back to whatever the exam was opened from: their file, or the sign-up.
func _on_exam_closed() -> void:
	var back := _exam_return
	_exam_return = {}
	if not back.is_empty() and view_manager.current() != "desk":
		await view_manager.go("desk", "cut")
	refresh()
	match str(back.get("kind", "")):
		"file":
			_on_open_file(str(back["id"]))
		"sign_up":
			for applicant: Dictionary in sim.view()["applicants"]:
				if applicant["id"] == back["id"]:
					_on_see_applicant(str(back["id"]))


## A nomination or a petition for the visiting examiner, from the file
## (stamped). The stamp lands on the file, which opens again.
func _on_examiner_order(adventurer_id: String, result: Dictionary, word: String) -> void:
	_keep_notes(adventurer_id, file_dialog.notes_text())
	var at := stamp_hand.take_press_point()
	if not result["ok"]:
		_report(result)
		_on_open_file(adventurer_id)
		file_dialog.show_error(str(result["error"]))
		return
	_keep_mark("file:" + adventurer_id, file_dialog.pages, word, at)
	_stamp_then(file_dialog.panel, word, func() -> void:
		_report(result)
		_on_open_file(adventurer_id), at)


## Argues an examiner's result (free). It stands; she says so.
func _on_argue(run_id: int) -> void:
	var adventurer_id := file_dialog.adventurer_id
	_keep_notes(adventurer_id, file_dialog.notes_text())
	var result := sim.argue_result(run_id)
	_report(result)
	_on_open_file(adventurer_id)
	if not result["ok"]:
		file_dialog.show_error(str(result["error"]))
	elif not str(result.get("line", "")).is_empty():
		file_dialog.show_note("%s: %s" % [sim.view()["examiner"]["name"], UiKit.speech(str(result["line"]))])


# --- The infirmary --------------------------------------------------------------


## Into the Infirmary (R3; ROM-5): her beds, and her at her table.
func _on_infirmary() -> void:
	_doors_opened["infirmary"] = true
	if view_manager.current() != "infirmary":
		await view_manager.go("infirmary", "door")


## The bedside tags for whoever lies in a bed (ROM-5).
func open_bedside_tags(adventurer_id: String, at: Vector2) -> void:
	var bed := infirmary_view.bed_for(adventurer_id)
	var around := bed.get_global_rect() if bed != null else Rect2(at - Vector2(30, 30), Vector2(60, 60))
	option_tags.open_for("bed", adventurer_id, OptionTags.options_for("bed", adventurer_id, sim.view()), around)


## Lays the orders at someone's bedside, or her order book with no one.
## `box` is the order the clerk came for ("assess", "treat", "sign_fit",
## "temple_heal"): the paper turns to the page with that box.
## In a talk (with her, or with someone in a bed) it lies on the talk
## view's desk, so it shows without leaving the talk.
func open_infirmary_paper(adventurer_id: String = "", report: Dictionary = {}, box: String = "") -> void:
	if view_manager.current() == "talk" or (not _counter.is_empty() and _arrived):
		_lay_paper(infirmary_paper, talk_view.papers)
	elif infirmary_paper.get_parent() != infirmary_view:
		_home_infirmary_paper()
	infirmary_paper.open_for(sim.view(), report, adventurer_id, box)
	guide.noticed("order_book")


## The order book goes back to the ward after a talk, closed.
func _home_infirmary_paper() -> void:
	if infirmary_paper == null or infirmary_paper.get_parent() == infirmary_view:
		return
	if infirmary_paper.visible:
		infirmary_paper.close()
	if infirmary_paper.get_parent() != null:
		infirmary_paper.get_parent().remove_child(infirmary_paper)
	infirmary_view.add_child(infirmary_paper)
	infirmary_paper.lay_at(infirmary_paper.default_place())


## Sits with someone in a bed, then talks with them there (R3-4): the
## sitting counts once a day, and the talk follows the usual rules.
func sit_with_at_bedside(adventurer_id: String) -> void:
	var sat := sim.sit_with(adventurer_id)
	# Already sat with today, or nothing on file to ease: they still talk.
	if not sat["ok"] and not str(sat["error"]).begins_with("You have already sat") \
			and not str(sat["error"]).begins_with("Nothing on the file"):
		_report(sat)
		return
	if infirmary_paper.visible:
		infirmary_paper.close()
	var talk := sim.talk(adventurer_id)
	_report(sat if sat["ok"] else {"ok": true})
	if not talk["ok"]:
		_report(talk)
		return
	_begin_counter("adventurer", adventurer_id, str(talk["conversation"]["key"]), _name_of(adventurer_id), [], "infirmary")
	refresh()


func _on_assess(adventurer_id: String, look_for: String) -> void:
	_infirmary_stamped(sim.assess(adventurer_id, look_for), "ASSESSED")


func _on_treat(adventurer_id: String, condition_uid: int, treatment_id: String) -> void:
	_infirmary_stamped(sim.treat(adventurer_id, condition_uid, treatment_id), "ADMITTED")


func _on_infirmary_sign_fit(adventurer_id: String) -> void:
	_infirmary_stamped(sim.sign_fit(adventurer_id), "SIGNED FIT")


## A stamped order in the infirmary. The stamp lands on the room's paper,
## then the room opens again with any report she wrote. Refused before the
## stamp, or refused at the door with the slot spent, the reason shows instead.
func _infirmary_stamped(result: Dictionary, word: String) -> void:
	var at := infirmary_paper.bedside
	if not result["ok"]:
		_report(result)
		open_infirmary_paper(at)
		infirmary_paper.show_error(str(result["error"]))
		return
	_stamp_then(infirmary_paper.panel, word, func() -> void:
		_report(result)
		open_infirmary_paper(at, result.get("report", {})))


## A free order in the infirmary: the room redraws at once.
func _infirmary_free(result: Dictionary) -> void:
	_report(result)
	if infirmary_paper.visible:
		open_infirmary_paper(infirmary_paper.bedside)
		if not result["ok"]:
			infirmary_paper.show_error(str(result["error"]))
	elif not result["ok"]:
		say(str(result["error"]))


## An order from someone's file: an assessment or a signature (stamped), or
## sitting with them (free). The file opens again after.
func _on_file_order(adventurer_id: String, order: String) -> void:
	_keep_notes(adventurer_id, file_dialog.notes_text())
	var result: Dictionary
	match order:
		"assess":
			result = sim.assess(adventurer_id)
		"sign_fit":
			result = sim.sign_fit(adventurer_id)
		_:
			result = sim.sit_with(adventurer_id)
	if not result["ok"] or order == "sit_with":
		_report(result)
		_on_open_file(adventurer_id)
		if not result["ok"]:
			file_dialog.show_error(str(result["error"]))
		return
	_stamp_then(file_dialog.panel, "ASSESSED" if order == "assess" else "SIGNED FIT", func() -> void:
		_report(result)
		_on_open_file(adventurer_id))


## The seal on a stone order in the file (dispatch puzzle K6): the desk reads
## them again with the stone ringed, and the file opens again with what it read.
func _on_read_stone(adventurer_id: String, stone_id: String) -> void:
	_keep_notes(adventurer_id, file_dialog.notes_text())
	var result := sim.read_stone(adventurer_id, stone_id)
	if not result["ok"]:
		_report(result)
		_on_open_file(adventurer_id)
		file_dialog.show_error(str(result["error"]))
		return
	_stamp_then(file_dialog.panel, "READ", func() -> void:
		_report(result)
		_on_open_file(adventurer_id))


## The seal on the fitness slip beside someone Sister Thole has kept back:
## they are signed fit, against advice, before the offer (L3-3). The mark
## lands on the slip, and the form shows them cleared.
func _on_dispatch_sign_fit(adventurer_id: String) -> void:
	var box := dispatch_form.find_child("SignFit_%s" % adventurer_id, true, false) as Control
	var at := stamp_hand.take_press_point()
	var result := sim.sign_fit(adventurer_id)
	if not result["ok"]:
		dispatch_form.show_error(str(result["error"]))
		_report(result)
		return
	_stamp_then(box if box != null else dispatch_form.panel, "SIGNED FIT", func() -> void:
		_report(result)
		_show_calling(sim.view()), at)


## The Missing stamp, fetched from the drawer, pressed on an overdue entry
## in the tracking book. The mark stays on the entry.
func _on_mark_missing(party_id: int) -> void:
	var target := tracking_book.row_for(party_id)
	var at := stamp_hand.take_press_point()
	var result := sim.mark_missing(party_id)
	if not result["ok"]:
		_report(result)
		return
	_keep_mark("tracking:%d" % party_id, target, "MISSING", at)
	# The mark lands in its own place on the entry, inside the page.
	var place := tracking_book.mark_place(party_id, "MISSING")
	_stamp_then(place if place != null else target, "MISSING", func() -> void: _report(result), at)


## The Deceased stamp, pressed on a missing party's entry.
func _on_mark_dead(party_id: int) -> void:
	var target := tracking_book.row_for(party_id)
	var at := stamp_hand.take_press_point()
	var was := {}
	for row: Dictionary in sim.view()["tracking"]:
		if int(row["id"]) == party_id:
			was = row
	var result := sim.mark_dead(party_id)
	if not result["ok"]:
		_report(result)
		return
	_keep_mark("tracking:%d" % party_id, target, "DECEASED", at)
	# The simulation drops the party from the book at once: the entry stays on
	# the page, struck through, until the day ends.
	if not was.is_empty():
		tracking_book.keep_closed(was, int(sim.view()["day"]))
	var place := tracking_book.mark_place(party_id, "DECEASED")
	_stamp_then(place if place != null else target, "DECEASED", func() -> void: _report(result), at)


## Signs a bill of sale with a tradesperson.
func _on_sign_bill(trader_id: String, buy_uids: Array, sell_uids: Array) -> void:
	var result := sim.trade(trader_id, buy_uids, sell_uids)
	if not result["ok"]:
		trade_dialog.show_error(str(result["error"]))
		_report(result)
		return
	_stamp_then(trade_dialog.panel, "SIGNED", func() -> void:
		_report(result)
		_on_trade(trader_id)
		say("Signed: %s." % _trade_words(buy_uids.size(), sell_uids.size())))


func _trade_words(bought: int, sold: int) -> String:
	var parts: Array[String] = []
	if bought > 0:
		parts.append("%d bought" % bought)
	if sold > 0:
		parts.append("%d sold" % sold)
	return " and ".join(PackedStringArray(parts)) if not parts.is_empty() else "nothing changed hands"


## Sends someone after a party in the tracking book.
func _on_send_search(party_id: int, kind: String, member_ids: Array) -> void:
	var result := sim.send_search(party_id, kind, member_ids)
	if not result["ok"]:
		search_order.show_error(str(result["error"]))
		_report(result)
		return
	_stamp_then(search_order.panel, "SENT", func() -> void:
		search_order.close()
		_report(result))


## Lands a stamp mark on the paper `target`, holds it for stamp_seconds with
## clicks blocked, then carries on. The candles update straight away, so the
## time slot is seen to go: the candle that burns down gives a puff of smoke.
func _stamp_then(target: Control, word: String, then: Callable, pressed_at: Vector2 = Vector2.INF) -> void:
	if pressed_at == Vector2.INF:
		pressed_at = stamp_hand.take_press_point()
	desk_view.show_slots(sim.view())
	stamp_rack.show_slots(Segments.left_for(sim.view(), ""))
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
		var settled := _visible_rect(target)
		if settled == area:
			break
		area = settled
	var mark := StampMark.new(word, StampMark.size_for(word, area))
	effects.add_child(mark)
	# The mark lands where the stamp was pressed, or else in the paper's middle.
	var at := pressed_at if pressed_at != Vector2.INF and area.has_point(pressed_at) else area.get_center()
	mark.land(effects.get_global_transform().affine_inverse() * at)
	await get_tree().create_timer(stamp_seconds).timeout
	mark.queue_free()
	effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	then.call()


# --- People in the hall and at the counter ------------------------------------------


## Someone was clicked: their tags open beside them (MNU-1). A returned
## party's bubble holds its one Debrief tag, so pressing it debriefs (D5).
func _on_person_clicked(kind: String, id: String, at: Vector2) -> void:
	if kind == "party":
		_on_debrief(int(id))
		return
	var options := OptionTags.options_for(kind, id, _tag_view())
	if options.is_empty():
		return
	var figure := hall.figure_for(kind, id) if view_manager.current() == "desk" else null
	var room: RoomView = rooms.get(view_manager.current())
	if room != null:
		figure = room.person_for(id)
	var around := figure.get_global_rect() if figure != null else Rect2(at - Vector2(20, 40), Vector2(40, 80))
	option_tags.open_for(kind, id, options, around)
	# Their name stays up while their tags are open (UX-A3).
	if figure is HallPerson:
		_tag_holder = figure
		_tag_holder.tag_held = true


## The view the tags are offered from: the simulation's, and who is called
## over for the dispatch form out on the desk.
func _tag_view() -> Dictionary:
	# A copy: the simulation's view is shared with every other caller.
	var view := sim.view().duplicate()
	if not _calling.is_empty():
		view["calling"] = {"quest": _calling["quest"], "called": called_over()}
	# Where the clerk is: a room offers Come to the desk on people there.
	view["where"] = _talk_view if view_manager.current() == "talk" else view_manager.current()
	view["guide"] = guide.view().get("guide", {})
	return view


## A tag was picked: the handler the card's button had.
func _on_tag_chosen(option_id: String, kind: String, id: String) -> void:
	match option_id:
		"staff_talk":
			talk_to_staff(id)
		"guide_talk":
			talk_to_guide(id)
		"crib_book":
			_open_book("crib")
		"call_over":
			call_over(id)
		"send_back":
			send_back(id)
		"talk":
			if rooms.has(view_manager.current()) and not stores.has(view_manager.current()):
				talk_in_room(id)
			else:
				_on_talk(id)
		"send_to":
			open_send_chit(id)
		"come_to_desk":
			come_to_desk(id)
		"bed_assess", "bed_treat", "bed_sign_fit", "bed_temple_heal":
			open_infirmary_paper(id, {}, option_id.trim_prefix("bed_"))
		"send_home":
			_infirmary_free(sim.discharge(id))
		"fit_limb":
			var limb := OptionTags.limb_for(OptionTags._infirmary_row(id, sim.view()), sim.view())
			if not limb.is_empty():
				_infirmary_free(sim.fit_limb(id, int(limb["uid"])))
		"sit_with":
			sit_with_at_bedside(id)
		"order_book":
			open_infirmary_paper()
		"argue":
			argue_with_examiner()
		"file":
			pull_file(id)
		"answer", "hear":
			_on_answer_request(id)
		"hear_kin":
			_on_hear_kin(id)
		"hear_visitor":
			_on_hear_visitor(id)
		"debrief":
			_on_debrief(int(id))
		"see_client":
			_on_see_client(id)
		"turn_away_client":
			_on_reject(id)
		"see_applicant":
			_on_see_applicant(id)
		"turn_away_applicant":
			_on_turn_away_applicant(id)
		"trade":
			_on_trade(id)
		"send_away":
			_on_send_trader_away(id)
		"pick_up":
			take_slip(id)
		"pin_up":
			pin_from_tray(id)
		"back_to_form":
			_enter_calling()
		"put_away_form":
			put_away_form()
		"dispatch_slip":
			_open_dispatch(id, [])
		"take_down":
			take_down_slip(id)
		"bin":
			layout.slip(id)["state"] = "binned"
			refresh()
		_:
			push_warning("No handler for the %s tag on %s %s." % [option_id, kind, id])


# --- Free actions --------------------------------------------------------------


func _on_reject(quest_id: String) -> void:
	_report(sim.reject_quest(quest_id))
	# Turned away while being talked with: the talk is over.
	if str(_counter.get("key", "")) == Simulation.intake_key(quest_id):
		_show_counter_talk()


## Calls a client up to the desk, or goes back to one already seen.
func _on_see_client(quest_id: String) -> void:
	var result := sim.see_client(quest_id)
	if not result["ok"]:
		_report(result)
		return
	interview_dialog.open_for(result["conversation"], sim.view())
	_begin_counter("client", quest_id, Simulation.intake_key(quest_id),
		str(result["conversation"]["form"]["client_name"]))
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
	_begin_counter("applicant", adventurer_id, Simulation.sign_up_key(adventurer_id),
		str(result["conversation"]["form"]["name"]))
	refresh()


func _on_turn_away_applicant(adventurer_id: String) -> void:
	_report(sim.turn_away_applicant(adventurer_id))
	if str(_counter.get("key", "")) == Simulation.sign_up_key(adventurer_id):
		_show_counter_talk()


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
	_talk_on(key)
	# An applicant who has walked out takes the form with them: left open, it
	# would lie beside the next talk.
	if sign_up_dialog.visible and _counter.is_empty() and not shown.is_empty() and bool(shown["ended"]):
		sign_up_dialog.close()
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
	_talk_on(key)
	# A client who has walked out takes the form with them: left open, it
	# would lie beside the next talk.
	if interview_dialog.visible and _counter.is_empty() and not shown.is_empty() and bool(shown["ended"]):
		interview_dialog.close()
	refresh()


func _on_dispatch_requested(quest_id: String) -> void:
	_open_dispatch(quest_id, [])


## Opens a bill of sale with a visiting tradesperson.
func _on_trade(trader_id: String) -> void:
	var view := sim.view()
	for trader: Dictionary in view["traders"]:
		if trader["id"] == trader_id:
			var key := Simulation.trade_key(trader_id)
			trade_dialog.open_for(trader, view, sim.conversation_view(key))
			if not sim.conversation_view(key).is_empty():
				_begin_counter("trader", trader_id, key, str(trader["name"]))
			return
	trade_dialog.close()


func _on_send_trader_away(trader_id: String) -> void:
	var result := sim.send_trader_away(trader_id)
	if result["ok"] and trade_dialog.visible and trade_dialog.trader_id == trader_id:
		trade_dialog.close()
	_report(result)


func _on_armoury() -> void:
	armoury_dialog.open_for(sim.view())


## "Read it under the glass" in the armoury ledger (K3, DB-11): the ledger
## is put away, the clerk comes up to the desk, the lever goes to Reading,
## and the piece is laid on the mat. It is not opened yet: the glass does
## that.
func _on_read_item(uid: int) -> void:
	armoury_dialog.close()
	if view_manager.current() != "desk":
		await view_manager.go("desk", "tilt_up")
	if not await pull_lever("reading"):
		return
	_lay_on_mat(uid)


## A piece on the reading kit's mat, by its row.
func _lay_on_mat(uid: int) -> void:
	reading_kit.lay(_ledger_row(uid))
	refresh()


## A click on the reading kit's mat (DB-11): the unread piece in hand is
## laid on it, or, with the hand empty and the mat bare, the first unread
## piece lying at the desk.
func _on_mat_pressed() -> void:
	var held := hands.next_item()
	if not held.is_empty() and str(held.get("kind", "")) == "thing":
		var uid := int(held["uid"])
		if not bool(_ledger_row(uid).get("unread", false)):
			say("Only a piece still unread goes under the glass.")
			return
		reading_kit.lay(_ledger_row(uid))
		_put_thing_down(uid, "desk")
		return
	if reading_kit.uid >= 0:
		return
	for row: Dictionary in _thing_rows(sim.view()):
		var lying := str((layout.desk.get("item:%d" % int(row["uid"]), {}) as Dictionary).get("under", "")).is_empty()
		if bool(row.get("unread", false)) and row["in_store"] and str(row["room"]) == "desk" and lying:
			_lay_on_mat(int(row["uid"]))
			return
	say("Nothing unread lies at the desk. Bring one in hand, or pick one in the armoury ledger.")


## The glass swung over the piece on the mat: the reading opens, the first
## time each day for a time slot (K3).
func _on_glass_swung(uid: int) -> void:
	var result := sim.read_item(uid, "open", [])
	_report(result)
	if not result["ok"]:
		reading_kit.note(str(result["error"]))


## Keeps the mat as the piece on it is now: bare once it is read, broken,
## gone or taken up, and up to date while the kit is up.
func _check_mat() -> void:
	if reading_kit.uid < 0:
		return
	var row := _ledger_row(reading_kit.uid)
	if row.is_empty() or not bool(row.get("unread", false)) or not row["in_store"] or hands.holding("item:%d" % reading_kit.uid):
		reading_kit.clear_mat()
	elif reading_kit.is_up:
		reading_kit.show_row(row)


## How many lines the day book has today, to find the ones an action adds.
func _day_lines() -> int:
	return (sim.view().get("log", []) as Array).size()


## After a test or the call: the kit shows what happened. A piece read, or
## broken, leaves the mat; what the day book wrote of it (K3) is the note.
func _after_reading(uid: int, result: Dictionary, logged: int, position: int = -1) -> void:
	var name := str(_ledger_row(uid).get("name", "")).to_lower()
	_report(result)
	if not result["ok"]:
		reading_kit.note(str(result["error"]))
		return
	var row := _ledger_row(uid)
	reading_kit.show_result(result, position)
	var said := str(result.get("words", ""))
	if row.is_empty() or not row.has("reading"):
		# Broken, read right, or with nothing left on it to read.
		for line: Variant in (sim.view().get("log", []) as Array).slice(logged):
			if not name.is_empty() and str(line).contains(name):
				said = str(line)
		if not row.is_empty():
			said = "%s %s" % [said, row.get("card", "")]
	reading_kit.note(said.strip_edges())


# --- The lever and the kits (DS5) ------------------------------------------------------

## The stops whose switch is off, each with why (DB-10), as the
## simulation's kits_view says: the alchemy kit with the bench (K10).
func _lever_pins() -> Dictionary:
	var ready := sim.kits_view()
	var out := {}
	if not bool(ready.get("reading", false)):
		out["reading"] = "nothing is read yet"
	if not bool(ready.get("alchemy", false)):
		out["alchemy"] = "no kit yet"
	return out


## Moves the lever to a stop as the hand would (a key, the armoury ledger),
## and returns once what it brings up is up: false if the stop is pinned.
func pull_lever(stop: String) -> bool:
	if not desk_view.lever.move_to(stop):
		return false
	await lever_settled()
	return kit_up == stop or stop == "desk"


## Returns once the lever's kits have stopped moving.
func lever_settled() -> void:
	while _lever_busy and is_inside_tree():
		await get_tree().process_frame


## The lever has come to a stop (DR-26, DR-29): its kit comes up through
## the hatch, or at Desk the kit goes down, the hatch shuts and the view
## levels. A move made while the last is under way waits for it.
func _on_lever(stop: String) -> void:
	_lever_wanted = stop
	if _lever_busy:
		return
	_lever_busy = true
	while _lever_wanted != (kit_up if not kit_up.is_empty() else "desk"):
		await _lever_step(_lever_wanted)
	_lever_busy = false


func _lever_step(to: String) -> void:
	if to == "desk":
		var down: Kit = kits[kit_up]
		kit_up = ""
		_close_kit_book()
		book_kit.sink()
		await down.sink()
		await desk_view.close_hatch()
		await _settle_lean()
		return
	# A kit folds the map (DR-34); the view stays leaned in for the kit.
	if map_paper.visible:
		_folding_for_kit = true
		map_paper.put_away()
		_folding_for_kit = false
	if not kit_up.is_empty():
		# Kit to kit (DR-29): the first sinks while the view stays leaned in,
		# and the book stays up (DR-30b).
		var down: Kit = kits[kit_up]
		kit_up = ""
		await down.sink()
	else:
		await desk_view.open_hatch()
	await desk_view.lean_in(to)
	kit_up = to
	if to == "reading":
		_check_mat()
		reading_kit.show_row(_ledger_row(reading_kit.uid) if reading_kit.uid >= 0 else {})
	if to == "alchemy":
		alchemy_kit.show_bench(sim.bench_view())
	if not book_kit.is_up:
		book_kit.rise()
	await (kits[to] as Kit).rise()


## Leaving the desk with a kit up: it goes down at once, as it is (DR-30),
## the hatch shuts and the lever is at Desk again.
func _put_kits_away() -> void:
	_lever_wanted = "desk"
	desk_view.lever.show_stop("desk")
	for kit: Kit in kits.values():
		kit.sink(true)
	_close_kit_book()
	book_kit.sink(true)
	kit_up = ""
	desk_view.close_hatch(true)


## The book of enchantments' view, as the clerk's book reads a book's.
func _enchantments_view() -> Dictionary:
	return {"books": {ClerkBook.ENCHANTMENTS: sim.enchantments_view()}, "campaign_over": bool(sim.view()["campaign_over"])}


## Lifts the book of enchantments from its place in the kit (DS7;
## enchantments-book-requirements 3), a little smaller over the kit's left,
## open at the pages it was left at, or turned to `block` (a block of
## Simulation.enchantments_view(): a lit rune or a pick on the rune sheet,
## requirements 3.1). Open already, it only turns. It goes back to its place
## at a click away from it but on the rune sheet, which is a paper (the
## glass, a jar, the mat), at Esc, and when the kit goes down; it keeps its
## pages meanwhile.
func open_enchantments_book(block: String = "") -> void:
	if sim.enchantments_view().is_empty():
		return
	if not enchantments_book.visible:
		enchantments_book.lay_at(KIT_BOOK_AT)
		enchantments_book.set_ribbons(layout.ribbons.get(ClerkBook.ENCHANTMENTS, []))
	enchantments_book.open_book(_enchantments_view(), block)
	_show_kit_book()


## The kit goes down: the book with it, closed in its place.
func _close_kit_book() -> void:
	if enchantments_book.visible:
		enchantments_book.close()
	_show_kit_book()


## The closed book lies in its place while the book is not open.
func _show_kit_book() -> void:
	kit_book.visible = not enchantments_book.visible


## The temple lifts a curse (K2): paid, and the ledger shows it gone.
func _on_lift_curse(uid: int) -> void:
	var result := sim.lift_curse(uid)
	_report(result)
	if result["ok"] and armoury_dialog.visible:
		armoury_dialog.open_for(sim.view())


## Opens a search order for a party in the tracking book.
## Send after them, from a tracking book entry (DSP-6): the book is put
## away and a search order lies on the desk. Whoever goes is called over to
## the counter, as for a dispatch; searchers are not asked.
func _on_search_order(party_id: int) -> void:
	if not _calling.is_empty() and str(_calling.get("quest", "")) != "search:%d" % party_id:
		# One form at a time: the one that is out is put away for this one.
		put_away_form()
	var view := sim.view()
	for row: Dictionary in view["tracking"]:
		if int(row["id"]) == party_id:
			if tracking_book.visible:
				tracking_book.close()
			if view_manager.current() != "desk":
				await view_manager.go("desk", "cut")
			_put_aside()
			_put_away_calling()
			_calling = {"kind": "search", "party": party_id, "quest": "search:%d" % party_id,
				"called": [] as Array[String]}
			search_order.lay_at(TalkView.PAPER_AT)
			search_order.open_for(row, view)
			_show_calling(sim.view())
			refresh()
			_enter_calling()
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
	# The party go to the tables, and the slip goes on the spike (L4). A
	# talk with someone else is not ended by filing an old sheet.
	if _counter.is_empty() or str(_counter.get("key", "")) == Simulation.debrief_key(party_id):
		_end_counter()
	debrief_dialog.close()
	var quest_id := str(_debrief_quest.get(party_id, ""))
	if not quest_id.is_empty() and layout.slips.has(quest_id):
		layout.slip(quest_id)["state"] = "spiked"
	refresh()


func _after_debrief(key: String, result: Dictionary) -> void:
	var shown := sim.conversation_view(key)
	if debrief_dialog.is_talking() and not shown.is_empty():
		debrief_dialog.show_debrief(shown, sim.view())
		debrief_dialog.show_error("" if result["ok"] else str(result["error"]))
	_talk_on(key)
	refresh()


## Ticks the bill under discussion with a tradesperson.
func _on_set_bill(trader_id: String, buy_uids: Array, sell_uids: Array) -> void:
	var result := sim.set_bill(trader_id, buy_uids, sell_uids)
	_after_trade_talk(Simulation.trade_key(trader_id), result)


func _after_trade_talk(key: String, result: Dictionary) -> void:
	if trade_dialog.visible and trade_dialog.trader_id == key.trim_prefix("trade:"):
		trade_dialog.show_talk(sim.conversation_view(key))
		trade_dialog.show_error("" if result["ok"] else str(result["error"]))
	_talk_on(key)
	refresh()


## Lays someone's file open on the desk. With someone at the counter it lies
## beside the talk, which goes on (CTR-6). The file of someone away or gone
## is pulled from the shelf, and shows no orders.
func _on_open_file(adventurer_id: String) -> void:
	var view := sim.view()
	var adventurer := {}
	var here := false
	for row: Dictionary in view["hall"]:
		if row["id"] == adventurer_id:
			adventurer = row
			here = true
	if adventurer.is_empty():
		adventurer = sim.file_view(adventurer_id)
		if adventurer.is_empty():
			return
	_lay_paper(file_dialog)
	file_dialog.open_file(adventurer, view, here)
	file_dialog.show_marks(_marks_by_page("file:" + adventurer_id))
	_arrange_papers()
	# Lifted, its folder is off the desk until it is put down again.
	desk_view.show_folders(_desk_folders())
	if debug_overlay.visible:
		debug_overlay.show_debug(sim.debug_view(), adventurer_id)


## Someone at the counter asking for work, or to go out with someone, or come
## to say goodbye, or wanting a word: they step up to the talking spot and say
## it, a word about their story first.
func _on_answer_request(adventurer_id: String) -> void:
	for key: String in [Simulation.story_key(adventurer_id), Simulation.request_key(adventurer_id)]:
		var waiting := sim.conversation_view(key)
		if not waiting.is_empty() and not waiting["ended"]:
			_begin_counter("adventurer", adventurer_id, key, _name_of(adventurer_id))
			refresh()
			return
	_on_talk(adventurer_id)


## Someone come about a death walks over to the counter, and what they came
## to hear is on the notepad.
func _on_hear_kin(dead_id: String) -> void:
	for row: Dictionary in sim.view().get("kin", []):
		if str(row["id"]) == dead_id:
			_begin_counter("kin", dead_id, Simulation.kin_key(dead_id), str(row["name"]))
			refresh()
			return


## The plot's visitor walks over to the counter, and what they have said is
## on the notepad (PlotVisits).
func _on_hear_visitor(visit_id: String) -> void:
	for row: Dictionary in sim.view().get("visitors", []):
		if str(row["id"]) == visit_id:
			_begin_counter("visitor", visit_id, str(row["key"]), str(row["name"]))
			refresh()
			return


## Talk: they walk over to the counter, and the chat starts on the notepad.
func _on_talk(adventurer_id: String) -> void:
	var result := sim.talk(adventurer_id)
	if not result["ok"]:
		_report(result)
		return
	_begin_counter("adventurer", adventurer_id, str(result["conversation"]["key"]), _name_of(adventurer_id))
	refresh()


## The clerk listens in on a table: the exchange plays in bubbles over the
## two of them, one line at a time (CTR-13).
func _on_overhear(day: int, index: int, by_itself: bool = false) -> void:
	# The mark of the exchange now in bubbles opens it in the talk view (7.9).
	if not _overheard_key.is_empty() and _overheard_at == [day, index] and _counter.is_empty():
		_open_overheard()
		return
	var table := -1
	for row: Dictionary in sim.view().get("overheard", []):
		if int(row["day"]) == day and int(row["index"]) == index:
			table = int(row["table"])
	var result := sim.overhear(day, index)
	if result["ok"]:
		var heard: Dictionary = result["conversation"]
		# Words do not rise from an empty seat: if either of them has left
		# the table since, the talk is not played over it. Its mark still
		# opens it, with both of them at the counter.
		var gone := false
		for line: Dictionary in heard.get("transcript", []):
			var who := str(line.get("name", ""))
			if not who.is_empty() and str(line.get("speaker", "")) != "narrator" \
					and hall.head_of_named(who, Vector2.INF) == Vector2.INF:
				gone = true
		if not gone:
			_overheard_at = [day, index]
			_play_overheard(heard, table)
		elif not by_itself:
			_round += 1
			bubbles.clear()
			_overheard_at = [day, index]
			_overheard_key = str(heard["key"])
			_overheard_view = heard
			_open_overheard()
	refresh()


## A stranger's line at the counter end of the hall (plot P3 brief, 8.7):
## heard once, and opened in the talk view as an overheard exchange is.
func _on_hear_passing(index: int) -> void:
	var result := sim.hear_passing(index)
	if not result["ok"]:
		say(str(result["error"]))
		return
	bubbles.clear()
	_overheard_at = []
	_overheard_key = str(result["conversation"]["key"])
	_overheard_view = result["conversation"]
	_open_overheard()
	refresh()


## The overheard exchange now in bubbles, opened in the talk view (7.9):
## those talking stand along the counter, what they said is in the column,
## and a sheet with no topics holds the transcript. Esc goes back.
func _open_overheard() -> void:
	var view := _overheard_view
	if view.is_empty():
		return
	_round += 1
	_listening = true
	bubbles.clear()
	talk_view.bubbles.clear()
	talk_view.set_place(null)
	talk_view.back_to = "desk"
	var people: Array = []
	var seen: Dictionary = {}
	var player := str(view.get("player", "clerk"))
	for line: Dictionary in view.get("transcript", []):
		var full_name := str(line.get("name", ""))
		if full_name.is_empty() or seen.has(full_name) or str(line.get("speaker", "")) in [player, "narrator"]:
			continue
		seen[full_name] = true
		var found := false
		for row: Dictionary in sim.view()["hall"]:
			if str(row["name"]) == full_name:
				people.append(_person(str(row["id"]), full_name, str(row["class"]), str(row["condition"])))
				found = true
				break
		if not found:
			people.append(_person(str(line.get("speaker", full_name)), full_name, "", "Healthy"))
	talk_view.show_people(people)
	question_sheet.with_topics = false
	question_sheet.open_for("Overheard", view)
	_arrange_papers()
	view_manager.go("talk", "face")
	for line: Dictionary in view.get("transcript", []):
		if str(line.get("speaker", "")) == "narrator":
			talk_view.bubbles.say(line)
			continue
		var who := talk_view.id_named(str(line.get("name", "")))
		if not who.is_empty():
			talk_view.bring_forward(who)
		talk_view.bubbles.say(line, false, talk_view.head_x(who), people.size() > 1)


## The talk view left: the overheard exchange is put away.
func _close_overheard() -> void:
	if not _listening:
		return
	_listening = false
	_overheard_key = ""
	_overheard_view = {}
	_overheard_at = []
	question_sheet.with_topics = true
	question_sheet.close()
	recall_note.close()
	talk_view.bubbles.clear()


## Watches supper at a table (R6): free. What they say comes in bubbles
## over the table, then what was seen, in a note.
func _on_supper(member_ids: Array) -> void:
	var result := sim.watch_supper(member_ids)
	if not result["ok"]:
		say(str(result["error"]))
		return
	_round += 1
	var round := _round
	bubbles.clear()
	bubbles.visible = true
	refresh()
	# One line at a time, each left up long enough to read, as talk
	# overheard at a table is; then what was seen, in a note.
	_supper_playing = true
	var i := 0
	for line: Dictionary in result["lines"]:
		if round != _round:
			break
		line["index"] = i
		bubbles.say(line, hall.head_of_named(str(line["name"]), Vector2(HallScene.TALK_X, 120)), false, true)
		i += 1
		if not skip_moves and is_inside_tree():
			await get_tree().create_timer(read_seconds(str(line.get("text", "")))).timeout
	say(" ".join(PackedStringArray(result["report"]["lines"])))
	if not skip_moves and is_inside_tree() and round == _round:
		await get_tree().create_timer(3.0).timeout
		if round == _round:
			bubbles.clear()
	_supper_playing = false
	_hear_the_hall()


## Talk at the tables floats up by itself while the clerk looks on at the
## hall with nothing else going on: each exchange not yet heard, one after
## another. Nothing has to be clicked to listen.
func _hear_the_hall() -> void:
	if not overheard_by_itself or _hearing_soon or not is_inside_tree():
		return
	_hearing_soon = true
	await get_tree().create_timer(HEAR_GAP).timeout
	_hearing_soon = false
	if not _hall_is_quiet():
		return
	for row: Dictionary in sim.view().get("overheard", []):
		if not bool(row["read"]):
			_on_overhear(int(row["day"]), int(row["index"]), true)
			return


## Supper being watched: nothing else is heard over it.
var _supper_playing: bool = false


## How long a line said in the hall stays before the next: time to read it.
static func read_seconds(text: String) -> float:
	return clampf(1.0 + 0.055 * text.length(), 1.8, 6.0)


## Whether the clerk is looking at the hall with nothing else to listen to.
func _hall_is_quiet() -> bool:
	return view_manager.current() == "desk" and not view_manager.is_moving() and _counter.is_empty() \
		and _calling.is_empty() and _exam.is_empty() and not _listening and _overheard_key.is_empty() and not _supper_playing \
		and bubbles.shown().is_empty() and not _any_dialog_open() and not _over()


func _play_overheard(view: Dictionary, table: int) -> void:
	_round += 1
	var round := _round
	_overheard_key = str(view["key"])
	_overheard_view = view
	bubbles.clear()
	var fallback := hall.table_top(table)
	# Whoever has left the table since is still heard from it, a little to one
	# side, so two voices do not rise from one head.
	var aside := {}
	for line: Dictionary in view.get("transcript", []):
		if round != _round:
			return
		var who := str(line.get("name", ""))
		var at := hall.head_of_named(who, Vector2.INF)
		if at == Vector2.INF:
			if not aside.has(who):
				aside[who] = fallback + Vector2(150.0 * (1 if aside.size() % 2 == 0 else -1), 0)
			at = aside[who]
		bubbles.say(line, at, false, true)
		if not skip_moves and is_inside_tree():
			await get_tree().create_timer(read_seconds(str(line.get("text", "")))).timeout
	if not skip_moves and is_inside_tree():
		await get_tree().create_timer(3.0).timeout
		if round == _round:
			bubbles.clear()
			_overheard_key = ""
			_overheard_view = {}
			_overheard_at = []
			_hear_the_hall()


## The clerk tries to remember what lies behind something said: the note lies
## beside the notepad.
func _on_recall(key: String, line_index: int) -> void:
	if key.is_empty():
		return
	var result := sim.recall(key, line_index)
	guide.noticed("recall")
	if result["ok"]:
		_show_recall(result["entries"])


## The recall note: "You remember...", and what recall() returned for a
## line. Laid over the dealing's paper in a talk; a click outside puts it down.
func _show_recall(entries: Array) -> void:
	var holder: Control = talk_view.papers if view_manager.current() == "talk" else self
	if recall_note.get_parent() != holder:
		recall_note.get_parent().remove_child(recall_note)
		holder.add_child(recall_note)
	recall_note.lay_at(TalkView.PAPER_AT + Vector2(120, 150) if holder == talk_view.papers else recall_note.default_place())
	recall_note.clear()
	recall_note.add_heading("You remember...")
	if entries.is_empty():
		recall_note.add_text("Nothing more than what was just said.", "faint")
	for entry: Variant in entries:
		var row := recall_note.add_text(QuestionSheet.recall_text(entry), "hand")
		row.name = "RecallEntry"
	recall_note.open()
	recall_note.move_to_front()


## The player says something in a conversation. A topic in a chat at the
## counter is raised in the approach chosen on the notepad.
func _on_choose(key: String, choice_id: String) -> void:
	if key.begins_with("exam:"):
		# A move in an exam played in its room, from the notepad.
		if choice_id == "close":
			_close_exam()
		else:
			_on_exam_move(int(key.trim_prefix("exam:")), choice_id)
		return
	if choice_id.begins_with("tell:"):
		_on_tell(key, choice_id.trim_prefix("tell:"))
		return
	if key.begins_with("intake:") and choice_id in FEE_CHOICES \
			and str((sim.conversation_view(key).get("form", {}) as Dictionary).get("rating", "")).is_empty():
		say("Stamp a rank on the form first: once the fee is settled the rank cannot be changed.")
		return
	var result := {}
	if _is_topic(key, choice_id):
		result = sim.ask(key, choice_id, question_sheet.approach)
	else:
		result = sim.choose(key, choice_id)
	if key.begins_with("adventurer:") or key.begins_with("request:") or key.begins_with("story:") or key.begins_with("staff:") \
			or key.begins_with("kin:") or key.begins_with("visit:"):
		if not result["ok"]:
			say(str(result["error"]))
		refresh()
		if str(_counter.get("key", "")) == key:
			_show_counter_talk()
		if int(result.get("exam_run", 0)) > 0:
			# A yes to sitting an exam: it opens, and the file after.
			var asking_id := key.trim_prefix("request:")
			_end_counter()
			if file_dialog.visible:
				file_dialog.close_file()
			_open_exam(int(result["exam_run"]), {"kind": "file", "id": asking_id})
		elif result.get("dispatch_quest", "") != "":
			# A yes: the dispatch form opens with them already on it.
			var adventurer_id := key.trim_prefix("request:")
			_end_counter()
			if file_dialog.visible:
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


## A talk with someone whose test report they have not been told (SOC-2):
## the notepad offers to tell them straight, soften it, or keep it on file.
func _with_tellings(view: Dictionary) -> Dictionary:
	var key := str(view.get("key", ""))
	if key.begins_with("intake:") and not bool(view.get("ended", false)) \
			and str((view.get("form", {}) as Dictionary).get("rating", "")).is_empty():
		# The fee settles the rank for good, so it is not talked of until a
		# rank is on the form: settled first, the quest could never be posted.
		var held := view.duplicate(true)
		for choice: Dictionary in held.get("choices", []):
			if str(choice["id"]) in FEE_CHOICES:
				choice["disabled"] = true
				choice["text"] = "%s (stamp a rank on the form first)" % str(choice["text"])
		return held
	if not key.begins_with("adventurer:") or bool(view.get("ended", false)):
		return view
	var file := sim.file_view(key.trim_prefix("adventurer:"))
	if file.is_empty() or not bool(file["untold_report"]):
		return view
	var about := "the report"
	if not (file["readings"] as Array).is_empty():
		var reading: Dictionary = file["readings"][0]
		about = "%s, %s" % [str(reading["attribute"]).capitalize(), str(reading["reading"]).to_lower()]
	var out := view.duplicate(true)
	var choices: Array = [
		{"id": "tell:straight", "text": "Tell them straight: %s" % about},
		{"id": "tell:soften", "text": "Soften it"},
		{"id": "tell:keep", "text": "Keep it on file"},
	]
	choices.append_array(out.get("choices", []))
	out["choices"] = choices
	return out


## Tells someone what their test report said, from the notepad: the clerk's
## words and theirs in bubbles.
func _on_tell(key: String, how: String) -> void:
	var adventurer_id := key.trim_prefix("adventurer:")
	var result := sim.tell_reading(adventurer_id, how)
	if not result["ok"]:
		say(str(result["error"]))
	elif not str(result["said"]).is_empty():
		var who := _name_of(adventurer_id)
		talk_view.bubbles.say({"speaker": "clerk", "name": "You", "text": UiKit.speech(str(result["said"])), "index": -2}, true)
		talk_view.bubbles.say({"speaker": adventurer_id, "name": who, "text": UiKit.speech(str(result["reply"])), "index": -3},
			false, talk_view.head_x(adventurer_id))
	refresh()
	_show_counter_talk()


func _is_topic(key: String, choice_id: String) -> bool:
	# A rumour to start is put together from the invent choice's picks.
	if choice_id.begins_with("invent:"):
		return true
	for choice: Dictionary in sim.conversation_view(key).get("choices", []):
		if choice["id"] == choice_id:
			return bool(choice.get("topic", false))
	return false


## Re-files or re-rates someone from their file, then shows the file again.
func _on_file_update(adventurer_id: String, field: String, value: String) -> void:
	_keep_notes(adventurer_id, file_dialog.notes_text())
	var at := stamp_hand.take_press_point()
	var result := sim.set_file(adventurer_id, field, value)
	if result["ok"] and field == "rank":
		# A rank stamp's mark stays on the file where it was pressed. A file
		# carries one rank mark: the new one takes the old one's place.
		for key: String in layout.stamps.keys():
			if key == "file:" + adventurer_id or key.begins_with("file:%s#" % adventurer_id):
				layout.stamps[key] = (layout.stamps[key] as Array).filter(func(mark: Dictionary) -> bool:
					return not StampBox.rank_stamps().has(str(mark.get("stamp", ""))))
		_keep_mark("file:" + adventurer_id, file_dialog.pages, value, at)
	refresh()
	_on_open_file(adventurer_id)
	if not result["ok"]:
		file_dialog.show_error(str(result["error"]))


func _on_file_closed(adventurer_id: String, notes: String) -> void:
	_keep_notes(adventurer_id, notes)
	# Put down at the desk, outside a talk, it rests there as its folder.
	if file_dialog.get_parent() == desk_view:
		_rest_folder(adventurer_id)


func _keep_notes(adventurer_id: String, notes: String) -> void:
	var file := sim.file_view(adventurer_id)
	if not file.is_empty() and str(file["notes"]) != notes:
		sim.set_notes(adventurer_id, notes)


func _on_end_day() -> void:
	if _guide_holds_the_bell():
		return
	if _night_holds_the_day():
		return
	if not _exam.is_empty():
		_close_exam()
	# A form left out is put away: yesterday's answers are not today's.
	_put_away_calling()
	var file_open := file_dialog.adventurer_id if file_dialog.visible else ""
	if not file_open.is_empty():
		_keep_notes(file_open, file_dialog.notes_text())
	# The day's new files go back to the shelf with the day (DR-7).
	for id: String in _new_files:
		layout.forget_at_desk("file:%s" % id)
	_new_files.clear()
	_report(sim.end_day())
	_show_the_new_day(file_open)
	save_campaign()
	# The morning: people walk the hallway to the rooms they spend the day in (HAL-8).
	var going := {}
	for row: Dictionary in sim.view()["hall"]:
		var room := str(row.get("room", "hall"))
		if room in ["yard", "magic"]:
			if not going.has(room):
				going[room] = []
			(going[room] as Array).append({"id": str(row["id"]), "class": str(row["class"]), "condition": str(row["condition"])})
	for room: String in going:
		hallway_view.walk_people(going[room], {"yard": "training_yard", "magic": "magic_room"}[room], false)


## Papers left open over the end of the day are written again for the new
## one: a posting or sign-up form's dates (what is ringed or stamped on it is
## the simulation's, and stays), and a file.
func _show_the_new_day(file_open: String) -> void:
	if interview_dialog.visible and not interview_dialog.quest_id.is_empty():
		var talk := sim.conversation_view(Simulation.intake_key(interview_dialog.quest_id))
		if talk.has("form"):
			interview_dialog.show_view(talk, sim.view())
		else:
			# The client did not wait the night: the form goes with them.
			interview_dialog.close()
	if sign_up_dialog.visible and not sign_up_dialog.adventurer_id.is_empty():
		var talk := sim.conversation_view(Simulation.sign_up_key(sign_up_dialog.adventurer_id))
		if talk.has("form"):
			sign_up_dialog.show_view(talk, sim.view())
		else:
			sign_up_dialog.close()
	if not _counter.is_empty():
		_show_counter_talk()
	if not file_open.is_empty() and file_dialog.visible and file_dialog.adventurer_id == file_open:
		_on_open_file(file_open)


## Shows the campaign summary again, or the last month's for a one-month campaign.
func _on_month_summary() -> void:
	if not _month_summary.is_empty() and not notice_dialog.visible:
		notice_dialog.show_notice(_month_summary)


## Redraws, shows the reason on the message slip if the action was refused,
## and shows any new notices: summaries and back-from-the-dead.
func _report(result: Dictionary) -> void:
	_notices.append_array(sim.take_notices())
	refresh()
	say("" if result["ok"] else str(result["error"]))
	var room: RoomView = rooms.get(view_manager.current())
	if room != null:
		room.say_note("" if result["ok"] else str(result["error"]))
	if _over():
		say("The campaign is over.")
	_show_next_notice()


## Notices open by themselves, one after another (D8). The week's and the
## month's summaries are kept in the tray to read again.
func _show_next_notice() -> void:
	_drop_old_kept()
	if notice_dialog.visible or _notices.is_empty():
		refresh_tray()
		return
	# Not papers: words on the desk, and on their doors (R8). Several are said
	# together, so each can be read; one whose scene was already heard is dropped.
	var words := PackedStringArray()
	while not _notices.is_empty() and str(_notices[0]["type"]) == "staff_word":
		var word: Dictionary = _notices.pop_front()
		var room_row: Dictionary = (sim.view()["rooms"] as Dictionary).get(str(word["room"]), {})
		if not room_row.is_empty() and not bool((room_row.get("staff", {}) as Dictionary).get("scene", false)):
			continue
		words.append("%s would like a word, in %s." % [word["name"], Rooms.NAMES.get(str(word["room"]), "their room")])
	if not words.is_empty():
		say(" ".join(words))
	if _notices.is_empty():
		refresh_tray()
		return
	var notice: Dictionary = _notices.pop_front()
	_pin_notice(notice)
	if str(notice["type"]) == "week_summary":
		# The week's summary clears the spike (L4).
		for id: String in layout.slips_in("spiked"):
			layout.slips.erase(id)
	if notice["type"] == "month_summary" or notice["type"] == "campaign_summary":
		_month_summary = notice
	# The summaries and the examiner's seat list are kept in the tray.
	if str(notice["type"]).ends_with("_summary") or str(notice["type"]) == "seat_list":
		_kept_papers.assign(_kept_papers.filter(func(kept: Dictionary) -> bool: return kept["type"] != notice["type"]))
		_kept_papers.append(notice)
	notice_dialog.show_notice(notice)
	refresh_tray()


## The tray's count of papers, which changes as notices are read.
func refresh_tray() -> void:
	desk_view.tray_papers = _notices.size() + _kept_papers.size()
	desk_view.show_tray(sim.view())


## The morning tray: the next notice waiting, or the newest summary kept in
## it. Once the campaign is over, its summary.
func _on_tray() -> void:
	if notice_dialog.visible:
		return
	if not _notices.is_empty():
		_show_next_notice()
	elif _over():
		_on_month_summary()
	elif not _kept_papers.is_empty():
		# The newest first; the foot of the paper turns to the older ones.
		_show_kept(_kept_papers.size() - 1)


## Opens one of the papers kept in the tray, oldest first.
func _show_kept(index: int) -> void:
	if _kept_papers.is_empty():
		return
	_kept_at = clampi(index, 0, _kept_papers.size() - 1)
	notice_dialog.show_kept(_kept_papers[_kept_at], _kept_at, _kept_papers.size())


## The examiner's seat list is kept only while it applies: until her visit
## is over.
func _drop_old_kept() -> void:
	var examiner: Dictionary = sim.view()["examiner"]
	var applies: bool = bool(examiner.get("announced", false)) and int(sim.view()["day"]) <= int(examiner.get("end_day", 0))
	if not applies:
		_kept_papers.assign(_kept_papers.filter(func(kept: Dictionary) -> bool: return str(kept["type"]) != "seat_list"))


func _on_tracking_book() -> void:
	tracking_book.open_book(sim.view())
	guide.noticed("tracking_book")


# --- The board and the slips (L4) ----------------------------------------------------


## Goes up to the quest board from the desk.
func go_to_board() -> void:
	if view_manager.is_moving() or view_manager.current() == "board":
		return
	board_view.show_view(sim.view())
	await view_manager.go("board", "push_in")


## A click on the cork: the slip in hand is pinned there (BRD-4). `at` is in
## the cork's own pixels.
func _on_pin_requested(at: Vector2) -> void:
	var item := hands.next_item()
	if item.is_empty() or str(item.get("kind", "")) != "slip":
		return
	var id := str(item["id"])
	var result := sim.pin_quest(id)
	if not result["ok"]:
		_report(result)
		return
	layout.pin_slip(id, at)
	hands.release(id)
	refresh()
	board_view.show_view(sim.view())


## A slip in the tray pinned straight to a bare place on the board.
func pin_from_tray(quest_id: String) -> void:
	var result := sim.pin_quest(quest_id)
	if not result["ok"]:
		_report(result)
		return
	layout.pin_slip(quest_id, layout.bare_place())
	if hands.holding(quest_id):
		hands.release(quest_id)
	if slip_reader.visible:
		slip_reader.put_away()
	refresh()
	board_view.show_view(sim.view())
	say("Pinned to the board.")


## The dispatch form or search order that is out is put away, unsent: those
## called over go back to where they were.
func put_away_form() -> void:
	if _calling.is_empty():
		return
	_put_away_calling()
	if not _calling.is_empty():
		_calling_put_away()
	say("The form is put away, and those called over go back.")


## Takes a slip from the tray into a free hand.
func take_slip(quest_id: String) -> void:
	var row: Dictionary = _slip_rows.get(quest_id, {})
	if not hands.hold({"kind": "slip", "id": quest_id, "title": str(row.get("title", quest_id))}):
		say("Both hands are full.")
		return
	# Off the desk: laid down again, it goes in the tray unless put on the desk.
	layout.forget_at_desk("slip:%s" % quest_id)
	if slip_reader.visible:
		# In hand, it is no longer held up to read.
		slip_reader.put_away()


## Takes a slip down from the board into a hand (BRD-10).
func take_down_slip(quest_id: String) -> void:
	if hands.is_full():
		say("Both hands are full.")
		return
	var result := sim.take_down(quest_id)
	if not result["ok"]:
		_report(result)
		return
	layout.slip(quest_id)["state"] = "desk"
	take_slip(quest_id)
	refresh()
	if view_manager.current() == "board":
		board_view.show_view(sim.view())


## A click on the slip tray with a slip in hand lays it down there.
func _on_slip_tray_pressed() -> void:
	var item := hands.next_item()
	if not item.is_empty():
		hands.release(str(item["id"]))


## Lays a slip out to be read in full (UX-F1): a quest's slip, or a notice
## pinned to the board.
func read_slip(id: String) -> void:
	var today := int(sim.view()["day"])
	if id.begins_with("notice:"):
		var notice: Dictionary = board_view.notices().get(id, {})
		if notice.is_empty():
			return
		slip_reader.clear()
		slip_reader.add_heading(str(notice["title"]))
		slip_reader.add_text(str(notice["text"]), "small")
	elif _slip_rows.has(id):
		QuestSlip.fill(slip_reader, _slip_rows[id], today, str(layout.slip(id)["state"]) == "lapsed")
	else:
		return
	slip_reader.lay_at(Vector2(Picture.BASE.x - slip_reader.sheet_size().x - 60.0, 90.0))
	slip_reader.open()


## The tags for a slip: in the tray, on the board, or lapsed.
func open_slip_tags(quest_id: String, around: Rect2) -> void:
	read_slip(quest_id)
	var state := str(layout.slip(quest_id)["state"])
	var kind := "lapsed_slip" if state == "lapsed" else "board_slip" if state == "live" else "desk_slip"
	option_tags.open_for(kind, quest_id, OptionTags.options_for(kind, quest_id, sim.view()), around)


func _on_board_slip_clicked(id: String, around: Rect2) -> void:
	if id.begins_with("notice:"):
		read_slip(id)
		return
	open_slip_tags(id, around)


## Keeps the layout's slips in step with the simulation: posted slips lie in
## the tray, pinned ones are live, one taken by someone asking for it is
## off the board with its place kept, a dispatched one is clipped in the
## tracking book, and one gone from the board otherwise has lapsed (BRD-11).
func _keep_slips_in_step(view: Dictionary) -> void:
	var on_board := {}
	var on_desk := {}
	for row: Dictionary in view["board"]:
		on_board[str(row["id"])] = true
		_slip_rows[str(row["id"])] = row
	for row: Dictionary in view["desk_slips"]:
		on_desk[str(row["id"])] = true
		_slip_rows[str(row["id"])] = row
	var away := {}
	for party: Dictionary in view["tracking"]:
		away[str(party.get("quest_id", ""))] = true
	# Someone asking for a quest on the board has walked over and taken its
	# slip (BRD-12); when they no longer ask, they pin it back where it was.
	var asked := {}
	for request: Dictionary in view["requests"]:
		var quest_id := str(request.get("quest_id", ""))
		if quest_id.is_empty() or not on_board.has(quest_id):
			continue
		asked[quest_id] = str(request["id"])
		if not _taken_by.has(quest_id):
			_taken_by[quest_id] = str(request["id"])
			hall.visit_board(str(request["id"]))
	for quest_id: String in _taken_by.keys():
		if not asked.has(quest_id):
			if on_board.has(quest_id):
				hall.visit_board(str(_taken_by[quest_id]))
			_taken_by.erase(quest_id)
	for id: String in on_desk:
		layout.slip(id)["state"] = "desk"
	# A slip no longer lying loose on the desk is forgotten there.
	for key: String in layout.desk.keys():
		if key.begins_with("slip:") and not on_desk.has(key.trim_prefix("slip:")):
			layout.forget_at_desk(key)
	for id: String in on_board:
		layout.slip(id)["state"] = "taken" if asked.has(id) else "live"
	for id: String in layout.slips.keys():
		if id.begins_with("notice:") or on_board.has(id) or on_desk.has(id):
			continue
		var state := str(layout.slips[id]["state"])
		if away.has(id):
			layout.slips[id]["state"] = "clipped"
		elif state in ["live", "taken"]:
			layout.slips[id]["state"] = "lapsed"
			# The day it went, for its small slip (quest slip brief QB-21).
			layout.slips[id]["lapsed_day"] = int(view["day"])
		elif state == "desk":
			layout.slips.erase(id)
	var still: Array = on_desk.keys()
	for row: Dictionary in _thing_rows(view):
		if row["in_store"]:
			still.append("item:%d" % int(row["uid"]))
	hands.keep_only(still)


## The slips on the desk and the small board, as they now stand.
func _show_slips(view: Dictionary) -> void:
	var held := hands.held_ids()
	var job := str(_job.get("quest", ""))
	var lying: Array = (view["desk_slips"] as Array).filter(func(row: Dictionary) -> bool:
		return not held.has(str(row["id"])) and str(row["id"]) != job)
	# Those the clerk laid in the slip tray lie there; a posting's slip lies
	# loose on the desk where it landed or was left (DS6; DR-7).
	desk_view.show_desk_slips(lying.filter(func(row: Dictionary) -> bool: return not layout.desk.has("slip:%s" % row["id"])))
	desk_view.show_lying_slips(lying.filter(func(row: Dictionary) -> bool: return layout.desk.has("slip:%s" % row["id"])))
	var spiked: Array = layout.slips_in("spiked").map(func(id: String) -> String:
		return str((_slip_rows.get(id, {}) as Dictionary).get("title", id)))
	desk_view.show_spike(spiked)
	desk_view.board.show_board(layout, (view["board"] as Array).size())
	if view_manager.current() == "board":
		board_view.show_view(view)


# --- The hallway, the rooms and carrying (L6) --------------------------------------


## Turns from the desk to the hallway of doors (SCR-4): to the right, or the
## left. Esc or the down arrow turns back the other way.
func go_to_hallway(right: bool = true) -> void:
	if view_manager.is_moving() or view_manager.current() != "desk":
		return
	hallway_view.back_move = "swing_left" if right else "swing"
	hallway_view.show_view(sim.view())
	await view_manager.go("hallway", "swing" if right else "swing_left")


## A door was clicked in the hallway: walk to it and through it (HAL-3).
func enter_room(room: String) -> void:
	if view_manager.is_moving() or not rooms.has(room):
		return
	_doors_opened[room] = true
	_show_room(room, sim.view())
	await view_manager.go(room, "walk")


## Straight to a room whose door has been opened, from the desk (SCR-7). Its
## way back is the hallway, as always.
func go_to_room(room: String) -> void:
	if view_manager.is_moving() or not rooms.has(room) or not _doors_opened.has(room):
		return
	_show_room(room, sim.view())
	await view_manager.go(room, "door")


## The views a lesson of the tutorial week may wait for the clerk to look at,
## and what the game is told was seen.
const GUIDE_NOTICES := {"shelf": "under_desk", "hallway": "hallway", "stairs": "own_room"}


func _on_moved(_from: String, to: String) -> void:
	# An exam belongs to its room: walked out on, it is put down there (and
	# taken up again on walking back in), not carried about as the talk in hand.
	if not _exam.is_empty() and to != str(_exam["room"]):
		var left: RoomView = rooms.get(str(_exam["room"]))
		if left != null:
			left.clear_exam()
		_exam = {}
		_exam_return = {}
		exam_sheet.close()
		_talk_view = "desk"
	# Tags belong to whoever they were opened on, in the view they stood in.
	option_tags.close()
	# A book opened in the talk view stays there (DR-9b).
	if to != "talk" and _talk_book() != null:
		_talk_book().close()
	# The desk is left level, with the map folded and any kit down.
	if to != "desk" and (not kit_up.is_empty() or desk_view.hatch.is_open or desk_view.lever.stop != "desk"):
		_put_kits_away()
	if to != "desk" and (not desk_view.leaning.is_empty() or desk_view.lean_amount > 0.0):
		if map_paper.visible:
			map_paper.put_away()
		desk_view.lean_out(true)
	# Back at the desk with a job out, the view leans in over its slip again,
	# and the player sees it (QB-15).
	if to == "desk":
		_lean_for_job()
	guide.moved()
	if to in GUIDE_NOTICES:
		guide.noticed(str(GUIDE_NOTICES[to]))
	if message.visible:
		_place_message()
	# The seal is in reach at the desk, and in every room on its cord (STP-9).
	stamp_rack.visible = to in ["desk", "talk"] or view_manager.view_of(to) is RoomView
	if to == "desk":
		bell_mark.visible = false
	if to == "shelf":
		shelf_view.show_view(sim.view())
		shelf_view.show_things(_thing_rows(sim.view()), hands.held_uids())
	if _from == "desk" and to != "talk" and not _overheard_key.is_empty() and not _listening:
		# Talk at a table is left behind in the hall.
		_round += 1
		_overheard_key = ""
		_overheard_view = {}
	if rooms.has(to):
		# A room walked into by any way is one whose number key now works.
		_doors_opened[to] = true
		_show_room(to, sim.view())
		# A scene of their story waiting in the room is played on walking in (R8):
		# not on turning back from a talk there, or a scene put aside would
		# start again at once and could never be left. It comes before an exam
		# left open in the room, which is taken up again after it.
		var room_view: RoomView = rooms[to]
		var scene_of := ""
		if _from != "talk" and _exam.is_empty() and _counter.is_empty() and not room_view.sim_room.is_empty():
			var keeper: Dictionary = (sim.view()["rooms"] as Dictionary).get(room_view.sim_room, {}).get("staff", {})
			if bool(keeper.get("scene", false)):
				scene_of = str(keeper["id"])
		if not scene_of.is_empty():
			talk_to_staff.call_deferred(scene_of)
		elif _exam.is_empty():
			# Walking into a room where an exam was left open goes back to it.
			for run: Dictionary in sim.view()["open_runs"]:
				if str(EXAM_ROOMS.get(str(run.get("room", "")), "")) == to:
					_open_exam.call_deferred(int(run["id"]), {})
					break
	if _from == "talk":
		_close_overheard()
	# Scene bubbles belong to the scene they were said in.
	if to == "talk" or _from != "talk":
		bubbles.clear()
	bubbles.visible = to != "talk"
	if to == "desk":
		_hear_the_hall()


## Shows a room from the simulation's view: its staff and people, its
## fixtures, its beds (the Infirmary), any exam played there, and a store's
## things.
func _show_room(room_id: String, view: Dictionary) -> void:
	var room: RoomView = rooms[room_id]
	if stores.has(room_id):
		_show_store(room_id, view)
	elif not room.sim_room.is_empty():
		var row: Dictionary = (view["rooms"] as Dictionary).get(room.sim_room, {})
		if room == infirmary_view:
			room.show_people(row.get("staff", {}), [], row.get("helpers", []))
			infirmary_view.show_beds(view["infirmary"], row)
		else:
			# Whoever sits an exam here stands in front of the slate instead.
			var people: Array = (row.get("people", []) as Array).filter(func(person: Dictionary) -> bool:
				return _exam.is_empty() or not _exam_people().has(str(person["id"])))
			var exam_here := not _exam.is_empty() and str(_exam.get("room", "")) == room_id
			room.show_people(row.get("staff", {}) if _exam.is_empty() else {}, people, row.get("helpers", []), exam_here)
	room.show_fixtures(view["fixtures"])
	if room is YardView:
		(room as YardView).show_log(view["training"])
	if room == own_room_view:
		own_room_view.show_own_room(view, layout.furnishing_spots())
	if room == magic_room_view:
		magic_room_view.show_wards(view["wards"])
		magic_room_view.show_circle(view["armoury"], hands.held_uids())
	if not _exam.is_empty() and str(_exam["room"]) == room_id:
		var run := _open_run(int(_exam["run_id"]))
		if not run.is_empty():
			room.show_exam(run)


func _exam_candidate() -> String:
	var run := _open_run(int(_exam.get("run_id", 0)))
	return str(run["candidate"]["id"]) if not run.is_empty() else ""


## Everyone the open exam, test or drill puts in front of the slate.
func _exam_people() -> Array:
	return _exam.get("people", [])


## Everyone a run puts in front of the slate.
func _run_people(run: Dictionary) -> Array:
	if run.is_empty():
		return []
	if run.has("members"):
		return (run["members"] as Array).map(func(row: Dictionary) -> String: return str(row["id"]))
	return [str(run["candidate"]["id"])]


func _show_store(room: String, view: Dictionary) -> void:
	var store: StoreView = stores[room]
	store.show_store(view["armoury"], hands.held_uids())
	store.set_crate(hands.crate.size() if hands.carrying_crate else 0)


## Picks up a thing lying on the desk, the counter or in a store, into a
## free hand (CAR-8). It still lies where it was until it is put down.
func pick_up_thing(uid: int) -> void:
	var row := _ledger_row(uid)
	if row.is_empty() or not row["in_store"]:
		return
	if hands.holding("item:%d" % uid):
		return
	var large := str(row.get("size", "")) == "large"
	if not hands.hold({"kind": "thing", "id": "item:%d" % uid, "uid": uid, "title": str(row["name"]), "large": large,
			"item": str(row["item"]), "wear": str(row.get("wear", "sound"))}):
		if large and not hands.carrying_crate:
			_say_where("That takes both hands. Put down what you are holding first.")
		else:
			_say_where("Both hands are full." if not hands.carrying_crate else "Your hands are full with the crate.")
	refresh()


## The crate under the desk, beside the drawer (DB-16): takes up everything
## lying at the desk, on the counter and on the floor under the desk in both
## hands, or, carried, puts it back (CAR-8). What is stored in the drawer
## stays there.
func take_crate() -> void:
	if hands.carrying_crate:
		hands.put_crate_back()
		refresh()
		return
	var things: Array = []
	for row: Dictionary in sim.view()["armoury"]:
		var stored := str((layout.desk.get("item:%d" % int(row["uid"]), {}) as Dictionary).get("under", "")) == "drawer"
		if row["in_store"] and str(row["room"]) in ["desk", "counter"] and not stored:
			things.append({"kind": "thing", "id": "item:%d" % int(row["uid"]), "uid": int(row["uid"]), "title": str(row["name"]),
				"item": str(row["item"]), "wear": str(row.get("wear", "sound"))})
	if things.is_empty():
		say("Nothing on the desk or the counter to carry.")
		return
	if not hands.hold_crate(things):
		say("Put down what you are holding first: the crate takes both hands.")
		return
	guide.noticed("crate")
	refresh()


## A right click with something held puts the last thing taken back where
## it was: a slip to the slip tray, a thing to where it lay, the crate to
## under the desk (UXD-4).
func put_back_held() -> void:
	if hands.carrying_crate:
		hands.put_crate_back()
	else:
		var item := hands.next_item()
		if item.is_empty():
			return
		hands.release(str(item["id"]))
	refresh()


## Puts the thing in hand down on the desk where it was clicked (`at`, in
## the desk's space), or, with no place, in the back band's next free place.
func put_down_on_desk(at: Vector2 = Vector2(-1, -1)) -> void:
	var item := hands.next_item()
	if not item.is_empty() and str(item.get("kind", "")) == "slip":
		# A slip lies loose where it was put down (DS6).
		var key := "slip:%s" % item["id"]
		var slip_size := Vector2(DeskView.SMALL_SLIP) * DeskView.S
		var place := desk_view.band_place(key) if at.x < 0.0 \
			else (at - slip_size / 2.0).clamp(Vector2.ZERO, DeskView.DESK.size - slip_size)
		layout.put_at_desk(key, place.x, place.y, layout.top_desk_layer() + 1)
		hands.release(str(item["id"]))
		refresh()
		return
	if item.is_empty() or str(item.get("kind", "")) != "thing":
		return
	var key := "item:%d" % int(item["uid"])
	var corner := desk_view.band_place(key) if at.x < 0.0 \
		else (at - DeskView.THING / 2.0).clamp(Vector2.ZERO, DeskView.DESK.size - DeskView.THING)
	desk_view.put_back(key, corner)
	_put_thing_down(int(item["uid"]), "desk")
	desk_view.settle()


## Puts the thing in hand into the drawer under the desk, with the stored
## loot (DR-36b): to the simulation it lies at the desk, as before.
func put_down_in_drawer() -> void:
	var item := hands.next_item()
	if item.is_empty() or str(item.get("kind", "")) != "thing":
		return
	var key := "item:%d" % int(item["uid"])
	var row := _ledger_row(int(item["uid"]))
	if not row.is_empty() and bool(row.get("furnishing", false)):
		_say_where("%s is yours, not the guild's. Carry it up to your room." % row["name"])
		return
	desk_view.forget_piece(key)
	layout.put_at_desk(key, 0.0, 0.0, layout.top_desk_layer() + 1, "drawer")
	_put_thing_down(int(item["uid"]), "desk")


## A thing that fell off the desk, clicked on the floor under it: it goes
## back on the desk, in the back band (DR-39).
func pick_up_from_floor(uid: int) -> void:
	var key := "item:%d" % uid
	layout.forget_at_desk(key)
	refresh()


## The folders resting closed on the desk (DB-5), lowest first: a file put
## down at the desk lies there as its folder, until more than the desk keeps
## send the oldest back to the shelf. The file lifted now is not among them.
func _desk_folders() -> Array:
	var keys: Array = layout.desk.keys().filter(func(key: String) -> bool:
		return key.begins_with("file:") and str(layout.desk[key]["under"]).is_empty())
	keys.sort_custom(func(a: String, b: String) -> bool: return int(layout.desk[a]["layer"]) < int(layout.desk[b]["layer"]))
	var out: Array = []
	for key: String in keys:
		var id := key.get_slice(":", 1)
		if file_dialog.visible and file_dialog.adventurer_id == id:
			continue
		var file := sim.file_view(id)
		if file.is_empty():
			layout.forget_at_desk(key)
			continue
		out.append(file)
	return out


## A file put down at the desk rests there as its folder, the sheet card on
## its front, where it lay before it was lifted or in the workspace's next
## free place (DB-5). The oldest past what the desk keeps goes to the shelf.
func _rest_folder(adventurer_id: String) -> void:
	var key := "file:%s" % adventurer_id
	var place: Vector2 = desk_view.folder_place(key)
	if layout.desk.has(key):
		place = Vector2(float(layout.desk[key]["x"]), float(layout.desk[key]["y"]))
	layout.put_at_desk(key, place.x, place.y, layout.top_desk_layer() + 1)
	_keep_folders_to(DeskView.FOLDERS_KEPT)
	desk_view.show_folders(_desk_folders())


## Sends the oldest folders resting on the desk back to the shelf until no
## more than `most` lie there. Those in the job's party row stay (DS6).
func _keep_folders_to(most: int) -> void:
	var row := job_row()
	var resting: Array = layout.desk.keys().filter(func(other: String) -> bool:
		return other.begins_with("file:") and not row.has(other.trim_prefix("file:")))
	resting.sort_custom(func(a: String, b: String) -> bool: return int(layout.desk[a]["layer"]) < int(layout.desk[b]["layer"]))
	while resting.size() + row.size() > most and not resting.is_empty():
		layout.forget_at_desk(str(resting.pop_front()))


## A thing in a store was clicked: with nothing to put down, pick it up.
func _on_store_thing_clicked(uid: int, room: String) -> void:
	var item := hands.next_item()
	if not item.is_empty() and str(item.get("kind", "")) == "thing" and int(item["uid"]) != uid and hands.is_full():
		_say_where("That place is taken. Put it down in an empty slot.")
		return
	if hands.holding("item:%d" % uid):
		# Clicked again: put it back where it lies.
		hands.release("item:%d" % uid)
		_show_store(room, sim.view())
		return
	pick_up_thing(uid)


## An empty slot in a store was clicked: put down the thing in hand there,
## or the next out of the crate.
func _on_store_slot_clicked(spot: String, slot: int, room: String) -> void:
	var item := hands.next_item()
	if item.is_empty() or str(item.get("kind", "")) != "thing":
		return
	var store: StoreView = stores[room]
	if store.thing_at(spot, slot) >= 0:
		return
	_put_thing_down(int(item["uid"]), room, spot, slot)


## A thing dragged from one slot to another in a store (ARM-3): it moves
## there, and anything there takes its old slot.
func _on_store_thing_dropped(uid: int, spot: String, slot: int, room: String) -> void:
	var store: StoreView = stores[room]
	var from := store.place_of(uid)
	if from.is_empty():
		return
	var there := store.thing_at(spot, slot)
	if there == uid:
		return
	_give_place_away(spot, slot, uid)
	layout.place_item(uid, spot, slot)
	if there >= 0:
		layout.place_item(there, str(from["spot"]), int(from["slot"]))
	guide.noticed("rearranged")
	_show_store(room, sim.view())


## Carrying the crate in a store: everything left in it goes on the table,
## each thing back in the slot it was kept in, if that is free (ARM-5).
func put_rest_on_table(room: String) -> void:
	var store: StoreView = stores[room]
	while hands.carrying_crate and not hands.crate.is_empty():
		var uid := int(hands.crate[0]["uid"])
		var kept := layout.item_place(uid)
		var spot := store.table_spot()
		var slot := store.free_slot_on(spot)
		if not kept.is_empty() and str(kept["spot"]).begins_with(room + ":") and store.thing_at(str(kept["spot"]), int(kept["slot"])) < 0:
			spot = str(kept["spot"])
			slot = int(kept["slot"])
		_put_thing_down(uid, room, spot, slot)
		store = stores[room]


## Puts a thing down in a room: carried there, so move_item() if the room is
## new to it (once), and kept in a store's spot and slot.
func _put_thing_down(uid: int, room: String, spot: String = "", slot: int = -1) -> void:
	var row := _ledger_row(uid)
	if row.is_empty():
		hands.release("item:%d" % uid)
		return
	# Your own things go up to your room, not into the guild's stores (L7).
	if bool(row.get("furnishing", false)) and not room in ["desk", "counter", "own_room"]:
		_say_where("%s is yours, not the guild's. Carry it up to your room." % row["name"])
		return
	if not bool(row.get("furnishing", false)) and room == "own_room":
		_say_where("That belongs to the guild, not your room.")
		return
	if str(row["room"]) != room:
		var result := sim.move_item(uid, room)
		if not result["ok"]:
			_say_where(str(result["error"]))
			hands.release("item:%d" % uid)
			refresh()
			return
	if not spot.is_empty():
		_give_place_away(spot, slot, uid)
		layout.place_item(uid, spot, slot)
	hands.release("item:%d" % uid)
	refresh()


## A slot taken by something new: whatever was kept there before, and is
## away, loses its outline (ARM-5).
func _give_place_away(spot: String, slot: int, uid: int) -> void:
	var before := layout.item_at(spot, slot)
	if before >= 0 and before != uid:
		layout.items.erase(str(before))


func _ledger_row(uid: int) -> Dictionary:
	for row: Dictionary in _thing_rows(sim.view()):
		if int(row["uid"]) == uid:
			return row
	return {}


## Everything that can lie on the desk and be carried: the guild's things,
## and the clerk's own furnishings (L7), shaped like the guild's rows.
static func _thing_rows(view: Dictionary) -> Array:
	var out: Array = (view.get("armoury", []) as Array).duplicate()
	for row: Dictionary in view.get("furnishings", []):
		out.append({"uid": int(row["uid"]), "item": str(row["id"]), "name": str(row["name"]), "kind": "furnishing",
			"category": "Your own", "description": str(row["description"]), "wear": "sound", "room": str(row["room"]),
			"in_store": true, "status": "Yours", "furnishing": true, "size": str(row["size"])})
	return out


## A word about carrying, where the clerk is: the message slip at the desk,
## or the note in a room.
func _say_where(text: String) -> void:
	say(text)


## Rings the bell when someone new comes to the counter while the clerk is
## away from the desk (SCR-8): in the hallway or a room, not under the desk
## (DB-7). Its mark shows until the clerk is back.
func _ring_for_newcomers(view: Dictionary) -> void:
	var now := {}
	for row: Dictionary in view["desk"]:
		now["client:%s" % row["id"]] = true
	for row: Dictionary in view["applicants"]:
		now["applicant:%s" % row["id"]] = true
	for row: Dictionary in view["requests"] + view["stories"]:
		now["asking:%s" % row["id"]] = true
	for row: Dictionary in view.get("traders", []):
		now["trader:%s" % row["id"]] = true
	for row: Dictionary in view.get("kin", []):
		now["kin:%s" % row["id"]] = true
	for row: Dictionary in view.get("visitors", []):
		now["visitor:%s" % row["id"]] = true
	for row: Dictionary in view["waiting_debrief"]:
		now["party:%s" % row["id"]] = true
	var newcomer := now.keys().any(func(key: String) -> bool: return not _at_counter.has(key))
	_at_counter = now
	if newcomer and not view_manager.current() in ["desk", "shelf", ""]:
		bell_mark.visible = true
		if _bell.is_inside_tree():
			_bell.play()


## A small bell, made in code: a bright note that rings away.
static func _bell_sound() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.8)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i: int in range(count):
		var time := float(i) / rate
		var level := (sin(TAU * 1320.0 * time) * 0.6 + sin(TAU * 2640.0 * time) * 0.25) * exp(-time * 5.0) * 0.5
		data.encode_s16(i * 2, int(clampf(level, -1.0, 1.0) * 32767.0))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = rate
	sound.data = data
	return sound


# --- The rooms (R3) ---------------------------------------------------------------


## Talk with someone where they stand in a room (CTR-12): bubbles over them
## and the notepad, and nobody walks anywhere.
func talk_in_room(adventurer_id: String) -> void:
	var where := view_manager.current()
	var result := sim.talk(adventurer_id)
	if not result["ok"]:
		_report(result)
		return
	_begin_counter("adventurer", adventurer_id, str(result["conversation"]["key"]), _name_of(adventurer_id), [], where)
	refresh()


## Talks to a member of staff where they stand (R8; RM-5): bubbles and the
## notepad in their room. A scene of their story waiting there is heard first.
func talk_to_staff(staff_id: String) -> void:
	var result := sim.talk_staff(staff_id)
	if not result["ok"]:
		_report(result)
		return
	var name := ""
	for row: Variant in (sim.view()["rooms"] as Dictionary).values():
		var keeper: Dictionary = (row as Dictionary).get("staff", {})
		if str(keeper.get("id", "")) == staff_id:
			name = str(keeper["name"])
		for helper: Dictionary in (row as Dictionary).get("helpers", []):
			if str(helper["id"]) == staff_id:
				name = str(helper["name"])
	_begin_counter("staff", staff_id, Simulation.staff_key(staff_id), name, [], view_manager.current())
	refresh()


## Talks to the outgoing clerk across the desk's end (the tutorial week): the
## talk view, with her topics and "The job" on the sheet. Anything of her own
## she has to say is heard first.
## The tutorial week opens itself. On the first morning the letter of
## appointment is laid open; when it is put down, and after that whenever a
## scene of the guide's is waiting and the clerk is at the desk with nothing
## else in hand, the talk with her opens, once for each scene. The guide's
## own clock calls this; so does the bell, with `now`, before a day ends
## over something she has not yet said.
func hear_guide(now: bool = false) -> bool:
	if not guide_opens or not guide.is_on() or _letter_open or sim == null:
		return false
	var word := guide.word_waiting()
	if word.is_empty() or (word == _guide_heard and not now):
		return false
	if (start_card != null and is_instance_valid(start_card) and start_card.visible) or notice_dialog.visible \
			or not _notices.is_empty() or view_manager.is_moving() or view_manager.current() != "desk" \
			or not _counter.is_empty() or _top_paper() != null or _any_dialog_open() or option_tags.is_open():
		return false
	var week := guide.view()
	var letter: Dictionary = week.get("letter", {})
	if str(week.get("mode", "")).is_empty() and not _letter_read and not letter.is_empty():
		_letter_open = true
		notice_dialog.show_notice({"type": "appointment", "title": str(letter.get("title", "")), "lines": letter.get("lines", [])})
		return true
	_guide_heard = word
	talk_to_guide(str((week["guide"] as Dictionary)["id"]))
	return true


## Before the bell, through the tutorial week: a scene of hers not yet heard
## is heard first; and once a day, with today's essentials undone, she asks
## whether the clerk means it. True when the day is not to end yet.
## On a plot's finale night, ending the day brings the guild master and the
## night instead (plot P7 brief, PB118): the day ends once the night is over.
func _night_holds_the_day() -> bool:
	var dusk: Dictionary = sim.view().get("dusk", {})
	if dusk.is_empty():
		return false
	if not _exam.is_empty():
		_close_exam()
	_begin_counter("visitor", str(dusk["id"]), str(dusk["key"]), str(dusk["name"]))
	refresh()
	return true


func _guide_holds_the_bell() -> bool:
	var week := guide.view()
	if not guide_opens or not bool(week.get("active", false)):
		return false
	if not guide.word_waiting().is_empty() and guide.word_waiting() != _guide_heard and hear_guide(true):
		return true
	var today := int(week.get("day", 0))
	if int(week.get("undone_today", 0)) > 0 and _end_asked_day != today and not str(week.get("end_check", "")).is_empty():
		_end_asked_day = today
		guide.say_aside(str(week["end_check"]))
		return true
	return false


func talk_to_guide(staff_id: String) -> void:
	var result := sim.talk_staff(staff_id)
	if not result["ok"]:
		_report(result)
		return
	_begin_counter("staff", staff_id, Simulation.staff_key(staff_id), str(guide.view()["guide"]["name"]), [], "desk")
	refresh()


## Calls someone in a room up to the counter (CTR-11): the clerk goes back to
## the desk, and they walk up the hallway to talk there.
func come_to_desk(adventurer_id: String) -> void:
	if view_manager.current() != "desk":
		await view_manager.go("desk", "cut")
	hall.via_hallway_in([adventurer_id])
	_on_talk(adventurer_id)


## Lays the chit that sends someone to a room (R3; WAT-2): on the desk, or
## in the room the clerk is in.
func open_send_chit(adventurer_id: String) -> void:
	var row := OptionTags._hall_row(adventurer_id, sim.view())
	if row.is_empty():
		return
	var here: Control = view_manager.view_of(view_manager.current())
	_lay_paper(send_chit, here)
	var partners: Array = (sim.view()["hall"] as Array).filter(func(other: Dictionary) -> bool:
		return str(other["id"]) != adventurer_id and not bool(other.get("in_bed", false)))
	send_chit.open_for(row, _over(), sim.tests_for(adventurer_id), sim.training_options(adventurer_id), partners,
		sim.drill_options(), sim.reading_options(adventurer_id), sim.training_rooms(adventurer_id),
		sim.trial_options(adventurer_id), sim.train_options(adventurer_id))


## The seal on the chit: they go, or say why not, in a bubble (WAT-3). Sent
## to a test, they go to its room and the test opens there (R4.4); the
## Market Errand is played out by Hugh in the market. Training a skill (K8)
## is its own action, free, and goes to the room its tag names.
func _on_send_to_room(adventurer_id: String, room: String, purpose: String, arg: String = "") -> void:
	if purpose == "drill":
		_on_order_drill(adventurer_id, arg)
		return
	var result := sim.train(adventurer_id, arg) if purpose == "skill" else sim.send_to_room(adventurer_id, room, purpose, arg)
	if not result["ok"] and not result.has("refused_by"):
		send_chit.show_error(str(result["error"]))
		_report(result)
		return
	var who := _name_of(adventurer_id)
	var words := "Right you are." if result["ok"] else str(result.get("line", ""))
	_stamp_then(send_chit.panel, "SENT" if result["ok"] else "REFUSED", func() -> void:
		send_chit.close()
		_report(result)
		if result["ok"] and purpose == "train" and result.has("partner_refused"):
			say("Sent to train. The sparring partner would not: %s" % result["partner_refused"])
		if result["ok"] and purpose == "reading":
			_open_exam(int(result["run"]["id"]), {})
			return
		if result["ok"] and purpose == "test":
			var run: Dictionary = result["run"]
			if str(run["venue"]) == "guild":
				_open_exam(int(run["id"]), {})
			else:
				say("%s will play %s out in the market. The report comes to the desk tomorrow." % [
					run["proctor"], run["exam"]])
			return
		var room_view: RoomView = rooms.get(view_manager.current())
		var anchor := room_view.anchor_for(who) if room_view != null else hall.head_of(hall.person_for(adventurer_id))
		bubbles.visible = true
		bubbles.say({"speaker": adventurer_id, "name": who, "text": words, "index": 0}, anchor)
		# Said in passing: it goes once there has been time to read it.
		_round += 1
		var round := _round
		if is_inside_tree() and not skip_moves:
			await get_tree().create_timer(read_seconds(words) + 1.0).timeout
			if round == _round:
				bubbles.clear())


## The seal on the chit for a drill or the party exam (R6): ordered for them
## and those ticked. A drill opens in its room; the party exam is judged
## over two days.
func _on_order_drill(adventurer_id: String, arg: String) -> void:
	var drill_id := arg.get_slice("|", 0)
	var members: Array = [adventurer_id]
	for other: String in arg.get_slice("|", 1).split(",", false):
		members.append(other)
	var result := sim.order_party_exam(members) if drill_id == "party_exam" else sim.order_drill(drill_id, members)
	if not result["ok"]:
		send_chit.show_error(str(result["error"]))
		_report(result)
		return
	_stamp_then(send_chit.panel, "ORDERED", func() -> void:
		send_chit.close()
		_report(result)
		if drill_id == "party_exam":
			say("%s and %s will judge them over two days. Their report comes to the desk after." % [
				StaffNames.short("yard_master"), StaffNames.short("examiner")])
		else:
			_open_exam(int(result["run"]["id"]), {}))


## A fixture's spot in a room: its order, for the seal (RM-7).
func _on_fixture_clicked(fixture_id: String, _at: Vector2) -> void:
	for row: Dictionary in sim.view()["fixtures"]:
		if str(row["id"]) == fixture_id:
			_lay_paper(fixture_order, view_manager.view_of(view_manager.current()))
			fixture_order.open_for(row, int(sim.view()["desk_budget"]), _over())


# --- Your room (L7) --------------------------------------------------------------


## Turns in for the night from your own bed (OWN-3): the day ends, and the
## morning starts at the desk.
func turn_in() -> void:
	if _over():
		own_room_view.say_note("The campaign is over.")
		return
	_on_end_day()
	await view_manager.go("desk", "cut")
	refresh()


## Opens the strongbox: the purse, what is due, and arrears, with Pay.
func open_strongbox() -> void:
	_lay_paper(strongbox_paper, own_room_view)
	strongbox_paper.open_for(sim.view()["living"], _over())


## Pays the week's room and board from the purse (free).
func _on_pay_living() -> void:
	var result := sim.pay_living()
	_report(result)
	if not result["ok"]:
		strongbox_paper.show_error(str(result["error"]))
		return
	strongbox_paper.open_for(sim.view()["living"], _over())


## A spot in your room: put the furnishing in hand down there, or, empty
## handed, pick up what stands there.
func _on_own_spot(spot: String) -> void:
	var item := hands.next_item()
	var there := own_room_view.uid_at(spot)
	if item.is_empty() or str(item.get("kind", "")) != "thing":
		if there >= 0:
			pick_up_thing(there)
		else:
			own_room_view.say_note(OwnRoomView.spot_words(spot))
		return
	var uid := int(item["uid"])
	var row := _ledger_row(uid)
	if not bool(row.get("furnishing", false)):
		_say_where("That belongs to the guild, not your room.")
		return
	if there >= 0 and there != uid:
		_say_where("Something stands there already.")
		return
	layout.place_furnishing(uid, spot)
	_put_thing_down(uid, "own_room")


## A furnishing bought from a tradesperson's bill, from your purse: it lands
## on the desk. The bill shows again.
func _on_buy_furnishing(trader_id: String, furnishing_id: String) -> void:
	var result := sim.buy_furnishing(trader_id, furnishing_id)
	_report(result)
	if not result["ok"]:
		trade_dialog.show_error(str(result["error"]))
		return
	_on_trade(trader_id)


# --- The Magic Room (R7) ---------------------------------------------------------


## Lays the thing in hand in the Magic Room's circle (CAR-10), carried there
## (move_item, once), and lays the appraisal order beside it.
func lay_in_circle() -> void:
	var item := hands.next_item()
	if item.is_empty() or str(item.get("kind", "")) != "thing":
		magic_room_view.say_note("Carry something here to lay it in the circle for %s to appraise." % StaffNames.called("warden"))
		return
	var uid := int(item["uid"])
	_put_thing_down(uid, "magic_room")
	if _ledger_row(uid).get("room", "") == "magic_room":
		magic_room_view.say_note("")
		open_appraisal_order(uid)


## Something lying in the circle: with a thing in hand, lay that down too;
## else its appraisal order.
func _on_circle_thing(uid: int) -> void:
	var item := hands.next_item()
	if not item.is_empty() and str(item.get("kind", "")) == "thing" and int(item["uid"]) != uid:
		lay_in_circle()
		return
	if hands.holding("item:%d" % uid):
		hands.release("item:%d" % uid)
		refresh()
		return
	open_appraisal_order(uid)


## The appraisal order for a thing in the circle, laid in the Magic Room.
func open_appraisal_order(uid: int) -> void:
	var row := _ledger_row(uid)
	if row.is_empty():
		return
	var view := sim.view()
	_lay_paper(appraisal_order, magic_room_view)
	appraisal_order.open_for(row, int(view["wards"]["appraise_cost"]), int(view["desk_budget"]), _over())


## The seal on the appraisal order: Mirabel reads it, and says what she found.
func _on_appraise(uid: int) -> void:
	var result := sim.appraise(uid)
	if not result["ok"]:
		appraisal_order.show_error(str(result["error"]))
		_report(result)
		return
	_stamp_then(appraisal_order.panel, "APPRAISED", func() -> void:
		appraisal_order.close()
		_report(result)
		var keeper: Dictionary = (sim.view()["rooms"]["magic"] as Dictionary).get("staff", {})
		var who := str(keeper.get("name", StaffNames.full("warden")))
		bubbles.visible = true
		bubbles.say({"speaker": StaffNames.id_in("warden"), "name": who, "text": UiKit.speech(str(result["words"])), "index": 0},
			magic_room_view.anchor_for(who)))


## Mirabel's chalk ledger, taken down from the wall (R7-4).
func open_ward_ledger() -> void:
	_lay_paper(ward_ledger, magic_room_view)
	ward_ledger.open_for(sim.view()["wards"], _over())


## The desk's share of the wards, set at her ledger (free).
func _on_ward_share(copper: int) -> void:
	var result := sim.set_ward_share(copper)
	_report(result)
	if not result["ok"]:
		ward_ledger.show_error(str(result["error"]))
		return
	ward_ledger.open_for(sim.view()["wards"], _over())
	refresh()


## The form for a request of the guild's own, from the Case notes page: the
## book is put away and the form lies on the desk.
func _on_request_form() -> void:
	var form: Dictionary = sim.view().get("custom", {})
	if form.is_empty():
		return
	if tracking_book.visible:
		tracking_book.close()
	if view_manager.current() != "desk":
		await view_manager.go("desk", "cut")
	_lay_paper(request_order)
	request_order.open_for(form, _over())


## Writes the request: its slip lands on the desk, to be sent as any is.
func _on_write_request(place: String, kind: String) -> void:
	var result := sim.write_request(place, kind)
	if not result["ok"]:
		request_order.show_error(str(result["error"]))
		_report(result)
		return
	_stamp_then(request_order.panel, "WRITTEN", func() -> void:
		request_order.close()
		_report(result)
		refresh())


func _on_buy_fixture(fixture_id: String) -> void:
	var result := sim.buy_fixture(fixture_id)
	if not result["ok"]:
		fixture_order.show_error(str(result["error"]))
		_report(result)
		return
	_stamp_then(fixture_order.panel, "BOUGHT", func() -> void:
		fixture_order.close()
		_report(result))


## Argues the visiting examiner's latest result, to her face, in the Testing
## Room (free). It stands; she says so in a bubble.
func argue_with_examiner() -> void:
	for row: Dictionary in sim.view()["examiner"]["results"]:
		if not bool(row.get("argued", false)):
			var result := sim.argue_result(int(row["run_id"]))
			_report(result)
			if result["ok"] and not str(result.get("line", "")).is_empty():
				var room: RoomView = rooms.get(view_manager.current())
				var name_said := str(sim.view()["examiner"]["name"])
				bubbles.visible = true
				bubbles.say({"speaker": StaffNames.id_in("visiting_examiner"), "name": name_said, "text": UiKit.speech(str(result["line"])), "index": 0},
					room.anchor_for(name_said) if room != null else Vector2(960, 450))
			return


# --- The shelf ---------------------------------------------------------------------


## Tilts down to the shelf under the desk, with nothing chosen.
func go_to_shelf() -> void:
	if view_manager.is_moving() or view_manager.current() == "shelf":
		return
	shelf_view.show_files(sim.files_view())
	shelf_view.show_view(sim.view())
	await view_manager.go("shelf", "tilt_down")


## The folded map on the desk is clicked: it is unfolded on the desk and the
## view leans in over it (DR-33). The hatch stays shut and the lever where
## it is. Returns once leaned in.
func open_map() -> void:
	if view_manager.current() != "desk":
		return
	# Only one thing is leaned into at a time (DR-23).
	if not kit_up.is_empty():
		await level_view()
	map_paper.lay_at(DeskView.MAP_OPEN_AT)
	map_paper.open_for(sim.region_map_view())
	await desk_view.lean_in("map")


## Levels the view if it is leaned in (DB-6): the map is folded, or the
## lever goes to Desk and the kit sinks. Returns once level, at once when it
## is.
func level_view() -> void:
	if not kit_up.is_empty() or _lever_busy or desk_view.lever.stop != "desk":
		if desk_view.lever.stop != "desk":
			desk_view.lever.move_to("desk")
		else:
			_on_lever("desk")
		await lever_settled()
		return
	if map_paper.visible:
		map_paper.put_away()
	await _settle_lean()


## Where the view rests at the desk with nothing else leaned in for: level,
## or, while a job is out, leaned in over its slip (quest slip QB-13).
## Returns once there.
func _settle_lean() -> void:
	if not _job.is_empty() and view_manager.current() == "desk":
		await desk_view.lean_in("dispatch")
	else:
		await desk_view.lean_out()


## Leans in over the job's slip, at the lean's own pace, when a job is out
## at the desk and nothing else has the view (QS4, QB-15).
func _lean_for_job() -> void:
	if _job.is_empty() or view_manager.current() != "desk" or not desk_view.leaning.is_empty():
		return
	await desk_view.lean_in("dispatch")


## A click in the hall's strip while leaned in over the job's slip (quest
## slip QB-14): someone there joins the party row in its first free place,
## as Call over does, and the view stays leaned in. Anything else in the
## hall waits until the slip is put back or sealed.
func _on_strip_click_for_job(kind: String, id: String) -> void:
	if kind != "adventurer":
		say("Put the slip back first.")
		return
	if not job_row().has(id):
		_place_row(id, _free_row_place())


## A book taken from the drawer under the desk, or from the bookends: the
## view comes up to the desk, and the book is lifted there (DR-36a).
func _open_book(which: String) -> void:
	_book_from_shelf = view_manager.current() == "shelf"
	if view_manager.current() == "shelf":
		await view_manager.go("desk", "tilt_up")
	match which:
		"tracking":
			_on_tracking_book()
		"day":
			day_book.open_book(sim.view())
		"stock":
			_on_armoury()
		"crib":
			guide.open_crib_book()
		"bestiary", "perils":
			_open_clerk_book(which)


## Opens one of the clerk's two books (K5b): from the bookends, lifted over
## the desk as the other books are; or in the talk view (`in_talk`), from the
## edge of its right half, a little smaller over the papers there, where it
## stays open while they are written on, until clicked again, Esc, or the
## talk is left (DR-9a, DR-9b). One is open in the talk view at a time.
func _open_clerk_book(which: String, in_talk: bool = false) -> void:
	var book: ClerkBook = clerk_books.get(which)
	if book == null:
		return
	for other: String in clerk_books:
		var open_one := clerk_books[other] as ClerkBook
		if other != which and open_one.visible and in_talk:
			open_one.close()
	var moved := book.visible and book.outside_puts_down != (not in_talk)
	book.outside_puts_down = not in_talk
	if not book.visible or moved:
		book.moved_by_hand = false
		book.scale = Vector2.ONE * (BOOK_BESIDE_SCALE if in_talk else 1.0)
		book.lay_at(_talk_book_place(book.sheet_size() * book.scale) if in_talk else book.default_place())
	book.set_ribbons(layout.ribbons.get(which, []))
	book.open_book(sim.view())


## Where a book opened in the talk view lies: over the papers on its right
## half, in the middle of it.
static func _talk_book_place(wide: Vector2) -> Vector2:
	var x := TalkView.HALF + maxf(6.0, (TalkView.HALF - wide.x) / 2.0)
	return Vector2(minf(x, Picture.BASE.x - wide.x), TalkView.PAPER_AT.y).round()


## A click on a closed book along the talk view's edge: it opens over the
## papers, or, open already, closes (DR-9b).
func _on_talk_book(which: String) -> void:
	var book: ClerkBook = clerk_books.get(which)
	if book == null:
		return
	if book.visible and not book.outside_puts_down:
		book.put_away()
	else:
		_open_clerk_book(which, true)


## The book open over the talk view's papers, or null.
func _talk_book() -> ClerkBook:
	for which: String in clerk_books:
		var book := clerk_books[which] as ClerkBook
		if book.visible and not book.outside_puts_down:
			return book
	return null


## The clerk buys an entry's copied page from the trader who copies them
## (K-48), from the entry's page.
func _on_buy_page(trader_id: String, book: String, id: String) -> void:
	_report(sim.buy_page(trader_id, book, id))


## The clerk's note on the map (MAP-3), written or rubbed out; the map is
## laid out again with it.
func _on_map_note(cell: Vector2i, text: String) -> void:
	var result := sim.note_on_map(cell.x, cell.y, text)
	_report(result)
	if result["ok"]:
		map_paper.open_for(sim.region_map_view())


## A book taken from the drawer under the desk is put down: it goes back in
## the drawer, and the view stays on the desk (DR-36a). What changed on the
## shelf meanwhile is shown now.
func _on_book_put_down() -> void:
	if not _book_from_shelf:
		return
	_book_from_shelf = false
	_show_shelf_changes.call_deferred()


## Notes each change to the desk budget and the purse, as the view shows
## them, for the cash box's and the pouch's pages. A new week starts afresh.
func _note_money(view: Dictionary) -> void:
	var week := int(view["week"])
	if int(_money_seen.get("week", week)) != week:
		_cash_lines.clear()
		_purse_lines.clear()
	for entry: Array in [["desk_budget", _cash_lines], ["purse", _purse_lines]]:
		var now := int(view[entry[0]])
		if _money_seen.has(entry[0]) and int(_money_seen[entry[0]]) != now:
			(entry[1] as Array).append({"day": int(view["day"]), "change": now - int(_money_seen[entry[0]]), "after": now})
		_money_seen[entry[0]] = now
	_money_seen["week"] = week


static func _money_lines(lines: Array, nothing: String) -> Array:
	if lines.is_empty():
		return [nothing]
	return lines.map(func(line: Dictionary) -> String:
		return "Day %d: %s%d c, leaving %d c" % [line["day"], "+" if int(line["change"]) > 0 else "", line["change"], line["after"]])


## The cash box, opened (UXD-4): the desk budget, and what came in and went
## out this week.
func open_cash_box() -> void:
	var view := sim.view()
	if cash_ledger == null:
		cash_ledger = Paper.new("ledger")
		cash_ledger.name = "CashBox"
		add_child(cash_ledger)
		move_child(cash_ledger, slip_reader.get_index())
	cash_ledger.clear()
	cash_ledger.add_heading("The cash box")
	var budget := UiKit.hand("%d copper" % int(view["desk_budget"]), Paper.PRINT_SIZE + 2)
	budget.name = "DeskBudget"
	cash_ledger.add_block(Paper.field("Desk budget", budget))
	cash_ledger.add_text("Guild fees come in here; exams and back pay go out.", "faint")
	cash_ledger.add_section("This week")
	for line: Variant in _money_lines(_cash_lines, "Nothing in or out yet."):
		cash_ledger.add_text(str(line), "hand" if not _cash_lines.is_empty() else "faint")
	cash_ledger.open()
	guide.noticed("cash_box")


## The coin pouch, opened (UXD-4): the clerk's own purse, and the commission
## earned this week.
func open_purse() -> void:
	var view := sim.view()
	var earned := 0
	for line: Dictionary in _purse_lines:
		earned += maxi(0, int(line["change"]))
	notice_dialog.show_notice({"type": "page", "title": "The coin pouch", "lines": [
		"Your purse: %d c" % int(view["purse"]), "Commission earned this week: %d c" % earned, "This week:"]
		+ _money_lines(_purse_lines, "Nothing in or out yet.")})


## The calendar read close (B1; D12): the day and the week, the examiner's
## days and her closing day, and any exam held in the guild today.
func open_calendar() -> void:
	var view := sim.view()
	var lines: Array = ["Month %d, day %d of %d" % [view["month"], view["day_of_month"], view["days_in_month"]],
		"Week %d" % view["week_of_month"]]
	var examiner: Dictionary = view["examiner"]
	if examiner["announced"]:
		lines.append("%s visits on days %d to %d." % [examiner["name"], examiner["start_day"], examiner["end_day"]])
		lines.append("Nominations close on day %d." % examiner["close_day"] if examiner["open"] else "Nominations are closed.")
	if not view["campaign_over"]:
		for run: Dictionary in view["open_runs"]:
			var what := str(run["exam"]) if str(run.get("kind", "")) == "test" else "%s exam" % run["rank"]
			lines.append("Today: %s sits %s in %s." % [str(run["candidate"]["name"]).get_slice(" ", 0), what,
				{"testing": "the Testing Room", "cellar": "the Cellar", "yard": "the yard"}.get(str(run.get("room", "")), "the guild")])
	notice_dialog.show_notice({"type": "page", "title": "The calendar", "lines": lines})


## The tally slate read close (B1): the week's figures.
func open_tally() -> void:
	var view := sim.view()
	notice_dialog.show_notice({"type": "page", "title": "The tally slate", "lines": [
		"Quests completed this week: %d" % int(view["completed_this_week"]), "The week's quota: %d" % int(view["quota"])]})
	guide.noticed("slate")


## Says something with nobody to say it to, in the clerk's bubble at the
## right edge, above the stamp rack (UX-B5). "" takes it away. It goes by
## itself after a while.
func say(text: String) -> void:
	_message_round += 1
	_message_text.text = text
	message.visible = not text.is_empty()
	if text.is_empty():
		return
	_place_message()
	var round := _message_round
	if is_inside_tree():
		await get_tree().create_timer(6.0).timeout
		if round == _message_round:
			message.visible = false


## Lays the clerk's message above the stamp rack; under the desk, above the
## drawer's stamps, which it must not cover.
func _place_message() -> void:
	message.reset_size()
	var bubble_size := message.get_combined_minimum_size()
	var above := StampRack.RECT.position.y
	if view_manager.current() == "shelf":
		above = ShelfView.STAMP_DRAWER_AT.y - 126.0
	message.position = Vector2(Picture.BASE.x - 24.0 - bubble_size.x, above - 24.0 - bubble_size.y)


## File on a person: the view tilts down, their folder slides out, and the
## view tilts back with the file open on the desk. With moves skipped it
## simply opens.
func pull_file(adventurer_id: String) -> void:
	if skip_moves or view_manager.current() != "desk" or view_manager.is_moving():
		_on_open_file(adventurer_id)
		return
	shelf_view.show_files(sim.files_view())
	await view_manager.go("shelf", "tilt_down")
	await shelf_view.pull(adventurer_id)
	await view_manager.go("desk", "tilt_up")
	_on_open_file(adventurer_id)


## A folder clicked on the shelf: it slides out, and the file lies open on
## the desk.
func _on_folder_pulled(adventurer_id: String) -> void:
	if not skip_moves:
		await shelf_view.pull(adventurer_id)
	await view_manager.go("desk", "tilt_up")
	_on_open_file(adventurer_id)


## Notes any file that has arrived on the roster, been closed, or come back
## since the last redraw. Moving between the roster and away happens every
## day and is not shown.
func _note_shelf_changes() -> void:
	var first := _shelf_sections.is_empty()
	var now := {}
	for row: Dictionary in sim.files_view():
		now[str(row["id"])] = str(row["section"])
	if not first and not skip_moves:
		for id: String in now:
			var was := str(_shelf_sections.get(id, ""))
			var is_now := str(now[id])
			if was == is_now or (was in ["roster", "away"] and is_now in ["roster", "away"]):
				continue
			_shelf_changes.append({"id": id, "from": was, "to": is_now})
	_shelf_sections = now
	if not _shelf_changes.is_empty():
		_show_shelf_changes.call_deferred()


## Shows what happened on the shelf, once, when the desk is clear: the view
## tilts down, the folders slide to their places, and it tilts back.
func _show_shelf_changes() -> void:
	# Never while a book or a notice is open: it would take the view away from it.
	if _shelf_changes.is_empty() or skip_moves or view_manager.is_moving() \
			or not view_manager.current() in ["desk", "shelf"] \
			or _any_dialog_open() or effects.mouse_filter == Control.MOUSE_FILTER_STOP:
		return
	var changes := _shelf_changes.duplicate()
	_shelf_changes.clear()
	if view_manager.current() == "shelf":
		# Already looking at the shelf: the folders slide where they are.
		await shelf_view.play_changes(changes)
		return
	shelf_view.show_files(sim.files_view())
	await view_manager.go("shelf", "tilt_down")
	await shelf_view.play_changes(changes)
	if is_inside_tree():
		await get_tree().create_timer(0.4).timeout
	await view_manager.go("desk", "tilt_up")


## Whether the clerk is writing on a paper: keys are letters then.
func _typing() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and focused.has_method("is_writing"):
		return bool(focused.call("is_writing"))
	return focused is TextEdit or focused is LineEdit


# --- The counter -------------------------------------------------------------------


## Starts a dealing at the counter: `kind` is "adventurer", "client",
## "applicant", "trader", "staff" or "party" (with its members' ids). They
## walk to the talking spot; once they are there the screen turns to face
## them (the talk view), with the question sheet on the desk and what they
## say in the column of bubbles. Another dealing going on is put aside.
##
## `where` is "desk" for the counter, or a room's view, where the talk starts
## at once against the room, and nobody walks anywhere (CTR-12).
func _begin_counter(kind: String, id: String, key: String, title: String, members: Array = [], where: String = "desk") -> void:
	if not _counter.is_empty() and str(_counter["key"]) != key:
		# The screen stays facing the counter for whoever is next.
		_put_aside(false)
	# A talk begun from the close-up goes back to where the close-up was of.
	if where == "talk" or (where != "desk" and view_manager.view_of(where) == null):
		where = _talk_view if _talk_view != "talk" and view_manager.view_of(_talk_view) != null else "desk"
	# A form that is out waits while they are talked with.
	_set_calling_aside()
	_close_overheard()
	option_tags.close()
	# A sheet from a debrief already over does not lie in someone else's talk.
	if kind != "party" and debrief_dialog.visible and debrief_dialog.get_parent() == talk_view.papers:
		debrief_dialog.close()
	_round += 1
	_overheard_key = ""
	var view := sim.conversation_view(key)
	var said := (view.get("transcript", []) as Array).size()
	# A dealing taken up again shows only its last two lines afresh.
	_bubbled = 0 if said <= 3 else said - 2
	_counter = {"kind": kind, "id": id, "key": key, "where": where}
	_talk_view = where
	bubbles.clear()
	talk_view.bubbles.clear()
	var room: RoomView = rooms.get(where)
	talk_view.set_place(room.backdrop() if room != null else null)
	talk_view.back_to = where
	talk_view.show_people(_people_at_counter(kind, id, title, members))
	question_sheet.with_topics = true
	question_sheet.set_choices_enabled(true)
	question_sheet.open_for(title, _with_tellings(view))
	if where == "desk":
		hall.set_talking(kind, id, members)
		_arrived = hall.is_talker_here() or skip_moves or view_manager.current() == "talk"
	else:
		_arrived = true
	_arrange_papers()
	if _arrived:
		_face_them()
	_bubble_lines()


## Whoever was called to the counter is there: the screen turns to them, and
## what they have said shows.
func _on_talker_arrived() -> void:
	if _counter.is_empty():
		return
	_arrived = true
	_face_them()
	_bubble_lines()


## Turns to the talk view, from the hall or the room the talk is in.
func _face_them() -> void:
	if view_manager.current() != "talk":
		view_manager.go("talk", "face")


## Turns back from the talk view to where it was entered from.
func _leave_talk(where: String) -> void:
	if view_manager.current() == "talk":
		var to := where if where != "talk" and view_manager.view_of(where) != null else "desk"
		# Asked in the middle of a turn, it is done as soon as the turn is over.
		view_manager.go(to, "turn_away", true)


## Esc and the arrows step back toward the desk (SCR-5). From the close-up
## with nobody in it the way back is always open, whatever it was a
## close-up of.
func _step_back() -> void:
	if view_manager.current() == "talk" and _counter.is_empty():
		_leave_talk(talk_view.back_to)
	else:
		view_manager.back()


## A close-up of nobody, with no form out and nothing overheard, is left: the
## screen turns back by itself, so the clerk is never kept looking at an
## empty counter.
const EMPTY_TALK_SECONDS := 1.0
var _empty_talk: float = 0.0
## The round of the last talk to end, while its last words are still up.
var _ending_round: int = -1


func _process(delta: float) -> void:
	if view_manager == null or view_manager.current() != "talk" or view_manager.is_moving() or not _counter.is_empty() \
			or not _calling.is_empty() or _listening or _ending_round == _round:
		_empty_talk = 0.0
		return
	_empty_talk += delta
	if _empty_talk >= EMPTY_TALK_SECONDS:
		_empty_talk = 0.0
		talk_view.bubbles.clear()
		_back_from_talk(talk_view.back_to)


## Who stands in the talk view for a dealing: [{"id", "name", "figure", "look", "condition"}].
func _people_at_counter(kind: String, id: String, title: String, members: Array) -> Array:
	var out: Array = []
	match kind:
		"party":
			for member_id: Variant in members:
				var file := sim.file_view(str(member_id))
				if not file.is_empty() and str(file.get("condition", "")) != "Dead":
					out.append(_person(str(member_id), str(file["name"]), str(file["class"]), str(file["condition"])))
		"adventurer", "applicant":
			var file := sim.file_view(id)
			var figure := str(file.get("class", "")) if not file.is_empty() else ""
			if kind == "applicant" and figure.is_empty():
				figure = Figures.townsfolk_for(id)
			out.append(_person(id, title, figure, str(file.get("condition", "Healthy")) if not file.is_empty() else "Healthy"))
		"staff":
			out.append(_person(id, title, StaffNames.figure_of(id), "Healthy"))
		"kin":
			var visitor := id
			for row: Dictionary in sim.view().get("kin", []):
				if str(row["id"]) == id:
					visitor = str(row["visitor"])
			out.append(_person(id, title, Figures.townsfolk_for(visitor), "Healthy"))
		"visitor":
			var figure := ""
			for row: Dictionary in sim.view().get("visitors", []):
				if str(row["id"]) == id:
					figure = str(row["figure"])
			out.append(_person(id, title, figure if Figures.GRIDS.has(figure) else Figures.townsfolk_for(id), "Healthy"))
		_:
			out.append(_person(id, title, Figures.townsfolk_for(id), "Healthy"))
	if out.is_empty():
		out.append(_person(id, title, Figures.townsfolk_for(id), "Healthy"))
	return out


func _person(id: String, full_name: String, figure: String, condition: String) -> Dictionary:
	return {"id": id, "name": full_name, "figure": figure if not figure.is_empty() else Figures.townsfolk_for(id),
		"look": Figures.look_for(id), "condition": condition}


## Says in the column every line of the counter conversation not yet shown:
## the clerk's leaning right, theirs leaning left, a party's from whichever
## member says it, who steps to the middle.
func _bubble_lines() -> void:
	if _counter.is_empty() or not _arrived:
		return
	var view := sim.conversation_view(str(_counter["key"]))
	var lines: Array = view.get("transcript", [])
	var player := str(view.get("player", "clerk"))
	var several := talk_view.people_ids().size() > 1
	for i: int in range(_bubbled, lines.size()):
		var line: Dictionary = lines[i]
		var speaker := str(line.get("speaker", ""))
		if speaker == player:
			talk_view.bubbles.say(line, true)
		elif speaker == "narrator":
			talk_view.bubbles.say(line)
		else:
			var who := talk_view.id_named(str(line.get("name", "")))
			if not who.is_empty():
				talk_view.bring_forward(who)
			talk_view.bubbles.say(line, false, talk_view.head_x(who), several)
	_bubbled = lines.size()
	_show_restless(view)


## A client or an applicant near the end of their patience glances at the
## door, once: a line of narration in the column, with no mood word and no
## meter (the talk shows neither). The view tells the mood only as a word, in
## steps; the last step of three is the sign.
func _show_restless(view: Dictionary) -> void:
	var key := str(view.get("key", ""))
	var mood := str(view.get("mood", ""))
	if mood.is_empty() or not (key.begins_with("intake:") or key.begins_with("sign_up:")):
		return
	var seen: Array = _moods_seen.get(key, [])
	if seen.has(mood):
		return
	seen.append(mood)
	_moods_seen[key] = seen
	if seen.size() == 3 and not bool(view.get("ended", false)):
		talk_view.bubbles.say({"speaker": "narrator", "name": "", "text": "(They glance at the door.)", "index": -9})


## Where the clerk's own words rise from in a scene: the right edge of the
## screen, above the stamp rack (UX-C1).
static func clerk_anchor() -> Vector2:
	return Vector2(1860, 960)


## The counter conversation as it now stands, on the sheet and in bubbles.
## Once it has ended, they go back to their place.
func _show_counter_talk() -> void:
	if _counter.is_empty():
		return
	var view := sim.conversation_view(str(_counter["key"]))
	if view.is_empty():
		_end_counter()
		return
	question_sheet.show_conversation(_with_tellings(view))
	_bubble_lines()
	if view["ended"]:
		_end_counter()


## The dealing is over: they go back to their place, the question sheet is
## put away, and the screen turns back to where the talk began. Their last
## words stay a moment first (CTR-9).
func _end_counter() -> void:
	if _counter.is_empty():
		return
	_round += 1
	var round := _round
	var where := str(_counter.get("where", "desk"))
	_counter = {}
	if where == "desk":
		hall.end_talking()
	question_sheet.close()
	recall_note.close()
	if file_dialog.visible and file_dialog.get_parent() == talk_view.papers:
		file_dialog.close_file()
	_home_infirmary_paper()
	_arrange_papers()
	if not is_inside_tree() or skip_moves:
		talk_view.bubbles.clear()
		_back_from_talk(where)
		return
	# Their last words stay long enough to read: longer for a longer line.
	var said := talk_view.bubbles.texts()
	_ending_round = round
	await get_tree().create_timer(last_words_seconds(str(said.back()) if not said.is_empty() else "")).timeout
	if _ending_round == round:
		_ending_round = -1
	if round == _round:
		talk_view.bubbles.clear()
		if _counter.is_empty():
			_back_from_talk(where)


## After a talk: back to the form that waited and those called over for it,
## if one is out and the talk was at the counter; or else back to where the
## talk began.
func _back_from_talk(where: String) -> void:
	if not _calling.is_empty() and where == "desk" and not view_manager.is_moving():
		_enter_calling()
		refresh()
	else:
		_leave_talk(where)


## How long the last words of a talk stay before the screen turns away.
static func last_words_seconds(text: String) -> float:
	return clampf(LAST_WORDS + 0.045 * text.length(), LAST_WORDS, 6.0)


## Shows the counter talk again if `key` is the conversation going on there.
func _talk_on(key: String) -> void:
	if str(_counter.get("key", "")) == key:
		_show_counter_talk()


## Puts the dealing at the counter aside for now: they go back to wait, and
## the conversation stays open to take up again. Their paper is put away.
func _put_aside(leave: bool = true) -> void:
	if _counter.is_empty():
		return
	var paper := _paper_for(str(_counter["kind"])) if str(_counter.get("where", "desk")) == "desk" else null
	var where := str(_counter.get("where", "desk"))
	_round += 1
	_counter = {}
	if where == "desk":
		hall.end_talking()
	question_sheet.close()
	recall_note.close()
	talk_view.bubbles.clear()
	if paper != null and paper.visible:
		paper.close()
	if file_dialog.visible and file_dialog.get_parent() == talk_view.papers:
		file_dialog.close_file()
	_home_infirmary_paper()
	_arrange_papers()
	if leave:
		_leave_talk(where)


## The paper that lies on the desk while someone of this kind is at the counter.
func _paper_for(kind: String) -> Paper:
	match kind:
		"client":
			return interview_dialog
		"applicant":
			return sign_up_dialog
		"party":
			return debrief_dialog
		"trader":
			return trade_dialog
	return null


## Esc at the counter: a chat ends with a goodbye if one can be said;
## anything else is put aside.
func leave_counter() -> void:
	if _counter.is_empty():
		return
	var key := str(_counter["key"])
	if str(_counter.get("kind", "")) == "party":
		# A debrief is not left by a slip of the hand: goodbye there gives up
		# what was not asked or bought, and one put aside cannot be taken up.
		say("The debrief is not done. Say goodbye on the question sheet, or seal the sheet to file it.")
		return
	for choice: Dictionary in sim.conversation_view(key).get("choices", []):
		if str(choice["id"]) == "goodbye":
			_on_choose(key, "goodbye")
			return
	# With a form waiting, putting them aside turns back to it.
	var to_form := not _calling.is_empty() and str(_counter.get("where", "desk")) == "desk" \
		and view_manager.current() == "talk"
	_put_aside(not to_form)
	if to_form:
		_enter_calling()
		refresh()


## The sheet the clerk is choosing from: the exam's in a room, or the question sheet.
func _sheet() -> QuestionSheet:
	return exam_sheet if not _exam.is_empty() else question_sheet


## Someone in the talk view was clicked: their tags open beside them (7.7).
func _on_talk_person_clicked(id: String, around: Rect2) -> void:
	var kind := str(_counter.get("kind", "adventurer")) if not _counter.is_empty() else "adventurer"
	if kind == "party":
		kind = "adventurer"
	var options := OptionTags.options_for(kind, id, _tag_view())
	if id == str(_counter.get("id", "")):
		# What is already going on with them is not offered again.
		options.assign(options.filter(func(option: Dictionary) -> bool:
			return not str(option["id"]) in ["see_client", "see_applicant", "answer", "hear", "talk"]))
	if not options.is_empty():
		option_tags.open_for(kind, id, options, around)


## Who is at the counter: {"kind", "id", "key"}, or {} for nobody.
func counter() -> Dictionary:
	return _counter.duplicate()


## Whether the campaign has ended, as the view says.
func _over() -> bool:
	return bool(sim.view()["campaign_over"])


func _name_of(adventurer_id: String) -> String:
	var file := sim.file_view(adventurer_id)
	return str(file["name"]) if not file.is_empty() else adventurer_id


# --- Papers ------------------------------------------------------------------------------


## A paper that belongs to a dealing: it lies on the talk view's desk, and
## shows only there.
func _add_talk_paper(paper: Paper) -> void:
	talk_view.papers.add_child(paper)
	paper.lay_at(TalkView.PAPER_AT)
	paper.visibility_changed.connect(func() -> void:
		if not paper.visible and not _counter.is_empty() and _paper_for(str(_counter["kind"])) == paper:
			# Their paper put away: whoever is at the counter goes back to wait.
			_put_aside()
		_arrange_papers.call_deferred())


## Where a paper is laid now: on the talk view's desk in a talk, or else
## over the view the clerk is in.
func _paper_holder() -> Control:
	if view_manager.current() == "talk" or (not _counter.is_empty() and _arrived):
		return talk_view.papers
	var here := view_manager.view_of(view_manager.current())
	return here if here != null else desk_view


## Lays a paper in a view: by default wherever the clerk is. In the talk
## view it lies at the paper's place on the desk; anywhere else, in the
## middle of the picture.
func _lay_paper(paper: Paper, here: Control = null) -> void:
	if here == null:
		here = _paper_holder()
	# A paper laid in a room takes the place of the room's note.
	var note_room: RoomView = rooms.get(view_manager.current())
	if note_room != null:
		note_room.say_note("")
	if paper.get_parent() != here:
		if paper.get_parent() != null:
			paper.get_parent().remove_child(paper)
		here.add_child(paper)
	if here == talk_view.papers:
		paper.lay_at(TalkView.PAPER_AT)
	else:
		paper.lay_at(paper.default_place())


## Every paper open where it can be seen, lowest first. The question sheet
## and the recall note are not counted: they come and go with the talk.
func _open_papers() -> Array[Paper]:
	var out: Array[Paper] = []
	var holders: Array[Node] = [talk_view.papers]
	var here := view_manager.view_of(view_manager.current())
	if here != null and here != talk_view:
		holders.append(here)
	for holder: Node in holders:
		for child: Node in holder.get_children():
			# Nor is a loose sheet that goes with another paper (a loot bill).
			if child is Paper and (child as Paper).is_visible_in_tree() and not child in [question_sheet, recall_note, exam_sheet] \
					and not child.is_in_group("side_sheets"):
				out.append(child)
	return out


## The paper on top where the clerk is, or null.
func _top_paper() -> Paper:
	var open := _open_papers()
	return open.back() if not open.is_empty() else null


func _close_paper(paper: Paper) -> void:
	if paper == file_dialog:
		file_dialog.close_file()
	else:
		paper.close()


## Lays the papers of a talk on the desk: the dealing's paper at the left of
## the right half, and a second paper (a file) a little down and right of
## it, so the first one's edge shows; clicking an edge brings that paper to
## the top (7.6).
func _arrange_papers() -> void:
	if talk_view == null:
		return
	var first := true
	for child: Node in talk_view.papers.get_children():
		var paper := child as Paper
		if paper == null or not paper.visible or paper in [question_sheet, recall_note, roster]:
			continue
		# A sheet with a place of its own lies there, clear of the others.
		if paper.has_meta("talk_place"):
			paper.lay_at(paper.get_meta("talk_place"))
			continue
		paper.lay_at(TalkView.PAPER_AT if first else TalkView.SECOND_PAPER_AT)
		first = false


## The examiner's visit and her seat list are also pinned in the board's
## notices corner (BRD-13), while their notices still open as before.
func _pin_notice(notice: Dictionary) -> void:
	match str(notice["type"]):
		"examiner_visit":
			board_view.add_notice("examiner_visit", "The visiting examiner",
				"%s comes on day %d. Nominations close the day before." % [notice.get("name", "The examiner"),
					int(notice.get("start_day", 0))])
		"seat_list":
			board_view.add_notice("seat_list", "The examiner's seat list",
				"Seats from day %d. See the notice for who sits when." % int(notice.get("start_day", 0)))
		"chartered":
			board_view.add_notice("charter:%d" % int(notice["charter_id"]), str(notice["name"]),
				"Chartered at %s: %s." % [notice["rank"], ", ".join(PackedStringArray(notice["members"]))])


## Keeps a mark pressed on a lasting paper (a file, a tracking book entry) in
## the layout record, where it was pressed on `holder`, or in its middle.
func _keep_mark(paper: String, holder: Control, word: String, at: Vector2) -> void:
	if holder == null or not is_instance_valid(holder):
		return
	var local := holder.size / 2.0 if at == Vector2.INF else holder.get_global_transform().affine_inverse() * at
	# A paper of several pages keeps each mark on the page it was pressed on
	# (STP-3): "file:<id>#<page>", with the first page under the bare key.
	var sheet := holder as Paper
	var key := paper if sheet == null or sheet.page <= 0 else "%s#%d" % [paper, sheet.page]
	var mark := layout.add_stamp(key, word, local)
	if sheet != null:
		sheet.add_mark(word, local, float(mark.get("tilt", -8.0)))


## The marks kept for a paper of several pages, by page.
func _marks_by_page(paper: String) -> Dictionary:
	var out := {}
	for key: String in layout.stamps:
		if key == paper:
			out[0] = layout.stamps_on(key)
		elif key.begins_with(paper + "#"):
			out[int(key.trim_prefix(paper + "#"))] = layout.stamps_on(key)
	return out


## The dialog open over everything else, the latest opened, or null: while
## it is open only its own stamp boxes can be pressed.
func top_dialog() -> Control:
	var top: Control = null
	for dialog: Control in _dialogs():
		if dialog != null and dialog.visible and (top == null or dialog.get_index() > top.get_index()):
			top = dialog
	return top


## A press that did nothing: a dry pad says so on the message slip.
func _on_stamp_missed(_stamp: String, _at: Vector2, why: String) -> void:
	if why == "dry":
		var segments: Dictionary = sim.view().get("segments", {})
		say("The campaign is over." if _over() else (str(segments["none_left"]) if not segments.is_empty()
			else "The ink pad is dry: no time slots are left today."))
	elif why == "not_ready" and not stamp_hand.missed_reason.is_empty():
		# A box that is not ready says why where the clerk is looking.
		say(stamp_hand.missed_reason.trim_suffix(".") + ".")


## The box Enter seals on the fast path: on the dialog on top, or else the
## paper on top of the desk, the box that stands for the whole paper, or the
## only seal box there. None where two boxes would leave it unclear which.
func seal_box_for_enter() -> StampBox:
	var paper: Control = top_dialog()
	if paper == null:
		paper = _top_paper()
	if paper == null:
		return null
	# Only the boxes on the page showing: one turned past is parked far off.
	var boxes: Array = paper.find_children("*", "Control", true, false).filter(func(node: Node) -> bool:
		return node is StampBox and (node as StampBox).takes("seal") and (node as StampBox).is_visible_in_tree() \
			and (node as Control).global_position.x > paper.global_position.x - 60.0)
	for box: StampBox in boxes:
		if box.area != null:
			return box
	return boxes[0] if boxes.size() == 1 else null


## Presses a stamp straight into a box on a paper, as by hand: the fast path
## and the tests use it. Returns what happened, as StampHand does.
func press_stamp(stamp: String, box: StampBox) -> String:
	return stamp_hand.press_box(stamp, box)


## The papers that open over the views. A book opened in the talk view is
## not one: the papers under it stay in use (DR-9b).
func _dialogs() -> Array:
	var out: Array = [notice_dialog, armoury_dialog, tracking_book, day_book, map_paper, slip_reader, cash_ledger,
		guide.crib_book]
	for which: String in clerk_books:
		if (clerk_books[which] as ClerkBook).outside_puts_down:
			out.append(clerk_books[which])
	return out


## True while a dialog is open over the views.
func _any_dialog_open() -> bool:
	for dialog: Control in _dialogs():
		if dialog != null and dialog.visible:
			return true
	return false


## The part of a paper that is on screen, so a stamp lands where it can be seen.
func _visible_rect(target: Control) -> Rect2:
	var rect := target.get_global_rect()
	var stage := get_global_rect()
	return rect.intersection(stage) if stage.intersects(rect) else rect
