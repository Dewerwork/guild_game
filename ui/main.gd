extends Control
## The one screen of the prototype. Builds every panel in code, sends the
## player's clicks to the simulation, and redraws from sim.view() afterwards.
##
## Panels and dialogs only ever see sim.view(), so they cannot show a hidden
## value. The F3 overlay alone reads sim.debug_view().
##
## Start with a chosen seed from the command line:
##   godot --path . -- --seed=42

const UiKit := preload("res://ui/ui_kit.gd")
const TopBar := preload("res://ui/top_bar.gd")
const HallPanel := preload("res://ui/hall_panel.gd")
const IntakePanel := preload("res://ui/intake_panel.gd")
const BoardPanel := preload("res://ui/board_panel.gd")
const TrackingPanel := preload("res://ui/tracking_panel.gd")
const DayLogPanel := preload("res://ui/day_log_panel.gd")
const DispatchDialog := preload("res://ui/dispatch_dialog.gd")
const DebriefDialog := preload("res://ui/debrief_dialog.gd")
const DebugOverlay := preload("res://ui/debug_overlay.gd")

## Set before the node enters the tree to fix the seed (tests do this).
## Otherwise it comes from --seed=N, or is picked at random.
var start_seed: int = -1
var sim: Simulation

var top_bar: TopBar
var hall: HallPanel
var intake: IntakePanel
var board: BoardPanel
var tracking: TrackingPanel
var day_log: DayLogPanel
var dispatch_dialog: DispatchDialog
var debrief_dialog: DebriefDialog
var debug_overlay: DebugOverlay


func _ready() -> void:
	theme = UiKit.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var data := GameData.load_default()
	for problem: String in data.validate():
		push_error(problem)
	sim = Simulation.new(data, _pick_seed())
	_build()
	refresh()


func _pick_seed() -> int:
	if start_seed >= 0:
		return start_seed
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			return int(arg.trim_prefix("--seed="))
	return randi() % 1000000


func _build() -> void:
	var background := ColorRect.new()
	background.color = UiKit.BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	add_child(margin)

	var rows := UiKit.vbox(8)
	margin.add_child(rows)

	top_bar = TopBar.new()
	top_bar.end_day_pressed.connect(_on_end_day)
	rows.add_child(top_bar)

	var upper := UiKit.hbox(8)
	upper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upper.size_flags_stretch_ratio = 2.6
	rows.add_child(upper)

	hall = HallPanel.new()
	hall.custom_minimum_size = Vector2(280, 0)
	hall.debrief_requested.connect(_on_debrief)
	upper.add_child(hall)

	intake = IntakePanel.new()
	intake.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	intake.post_requested.connect(_on_post)
	intake.reject_requested.connect(_on_reject)
	upper.add_child(intake)

	board = BoardPanel.new()
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.dispatch_requested.connect(_on_dispatch_requested)
	upper.add_child(board)

	var lower := UiKit.hbox(8)
	lower.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lower.size_flags_stretch_ratio = 1.0
	rows.add_child(lower)

	tracking = TrackingPanel.new()
	tracking.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tracking.size_flags_stretch_ratio = 1.3
	lower.add_child(tracking)

	day_log = DayLogPanel.new()
	day_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lower.add_child(day_log)

	debug_overlay = DebugOverlay.new()
	add_child(debug_overlay)

	dispatch_dialog = DispatchDialog.new()
	dispatch_dialog.fit_preview = sim.debug_fit_preview
	dispatch_dialog.stamp_requested.connect(_on_stamp)
	add_child(dispatch_dialog)

	debrief_dialog = DebriefDialog.new()
	add_child(debrief_dialog)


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
		debug_overlay.show_debug(sim.debug_view())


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


# --- Player actions ----------------------------------------------------------


func _on_post(quest_id: String, rating: String) -> void:
	_report(sim.post_quest(quest_id, rating))


func _on_reject(quest_id: String) -> void:
	_report(sim.reject_quest(quest_id))


func _on_dispatch_requested(quest_id: String) -> void:
	var view := sim.view()
	for slip: Dictionary in view["board"]:
		if slip["id"] == quest_id:
			dispatch_dialog.open_for(slip, view)
			return


func _on_stamp(quest_id: String, member_ids: Array) -> void:
	var result := sim.dispatch(quest_id, member_ids)
	if result["ok"]:
		dispatch_dialog.close()
	else:
		dispatch_dialog.show_error(str(result["error"]))
	_report(result)


func _on_debrief(party_id: int) -> void:
	var result := sim.debrief(party_id)
	if result["ok"]:
		debrief_dialog.open_report(result["report"])
	_report(result)


func _on_end_day() -> void:
	_report(sim.end_day())


## Redraws, and shows the reason in the top bar if the action was refused.
func _report(result: Dictionary) -> void:
	refresh()
	top_bar.show_message("" if result["ok"] else str(result["error"]))
	if sim.month_over:
		top_bar.show_message("The month is over.")
