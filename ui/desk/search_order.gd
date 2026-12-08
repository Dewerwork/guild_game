extends "res://ui/paper/paper.gd"
## The search order (L5; DSP-6), lying on the desk: send someone after a
## party in the tracking book. Whoever goes is called over to the counter
## from their tags, as for a dispatch, and sent back the same way. Searchers
## are not asked: the seal sends them. One runner goes for news and comes back
## with it. A rescue goes in to bring them home: it can save people who would
## otherwise die, if it gets there in time and gets through, and it can go
## badly for the rescuers. The guild seal goes in the news box or the rescue
## box (L3-4).

signal search_requested(party_id: int, kind: String, member_ids: Array)

const StampBox := preload("res://ui/desk/stamp_box.gd")
const DispatchForm := preload("res://ui/desk/dispatch_form.gd")

var party_id: int = 0
var _party_max: int = 4
var _campaign_over: bool = false
var _called: Array[String] = []
var _rows: Dictionary = {}
var _counter_list: VBoxContainer
var _empty_note: Label
var _state: Label
var _news: StampBox
var _rescue: StampBox


func _init() -> void:
	super("form", true)
	name = "SearchOrder"
	outside_puts_down = false


func open_for(row: Dictionary, view: Dictionary) -> void:
	clear()
	party_id = int(row["id"])
	_party_max = int(view["party_max"])
	_campaign_over = view["campaign_over"]
	_called.clear()
	_rows.clear()
	add_heading("Search order")
	add_block(field("After", UiKit.hand(", ".join(PackedStringArray(row["members"])), PRINT_SIZE)))
	add_text("On \"%s\". Left day %d, expected day %d. %s." % [
		row["quest_title"], row["left_day"], row["expected_return_day"], str(row["status"]).capitalize()], "faint")
	if not str(row["news"]).is_empty():
		add_block(UiKit.wrapped("Last news: %s" % row["news"], UiKit.INK_WARN, SMALL_PRINT))
	add_text("A news run is one runner, who goes to see how they are and comes straight back. A rescue goes in to bring them home: in time, it can save lives. Late, it finds the dead. Too weak, it may need rescuing itself.")

	add_section("At the counter")
	_empty_note = UiKit.wrapped("Nobody yet. Tick a name on the roster to call them over.", UiKit.INK_FAINT, SMALL_PRINT)
	_empty_note.name = "NobodyCalled"
	add_block(_empty_note)
	_counter_list = UiKit.vbox(4)
	_counter_list.name = "AtCounter"
	add_block(_counter_list)
	_state = UiKit.wrapped("", UiKit.INK_FAINT, SMALL_PRINT)
	_state.name = "FormState"
	foot.add_child(_state)

	# Two boxes for the guild seal: a runner for news, or a rescue (L3-4).
	_news = StampBox.new("SendNews", ["seal"], "Seal: for news")
	_news.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void:
		search_requested.emit(party_id, "news", selected_ids()))
	_rescue = StampBox.new("SendRescue", ["seal"], "Seal: a rescue")
	_rescue.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void:
		search_requested.emit(party_id, "rescue", selected_ids()))
	# One under the other, each the width of the page, so neither is cut.
	var boxes := UiKit.vbox(6)
	boxes.name = "Buttons"
	boxes.add_child(_news)
	boxes.add_child(_rescue)
	foot.add_child(boxes)
	_build_rows()
	_update()
	open()


## Shows whoever stands at the counter now, from their hall rows.
func show_counter(called: Array, view: Dictionary) -> void:
	var before := _called.duplicate()
	_called.clear()
	for id: Variant in called:
		_called.append(str(id))
	_rows.clear()
	for row: Dictionary in view["hall"]:
		if _called.has(str(row["id"])):
			_rows[str(row["id"])] = row
	_build_rows()
	_update()
	# The order turns to whoever was called last, where their row is overleaf.
	if before != _called and not _called.is_empty():
		_turn_to_rows.call_deferred()


func _turn_to_rows() -> void:
	if not visible or _counter_list == null:
		return
	await get_tree().process_frame
	if not visible or _counter_list == null or not is_instance_valid(_counter_list):
		return
	body.lay_out()
	# A long list is unrolled onto the pages: its rows are then blocks themselves.
	var rows: Array[Control] = []
	for id: String in _called:
		var row := find_child("Row_%s" % id, true, false) as Control
		if row != null and not row.is_queued_for_deletion():
			rows.append(row)
	var first := body.page_of(_counter_list)
	var last := first
	if not rows.is_empty() and rows[0].get_parent() == body:
		first = body.page_of(rows[0])
		last = body.page_of(rows.back())
	if first >= 0 and (page < first or page > last):
		turn_to(clampi(page, first, last))


func selected_ids() -> Array[String]:
	return _called.duplicate()


func show_error(text: String) -> void:
	note(text)


func _build_rows() -> void:
	if _counter_list == null:
		return
	UiKit.clear(_counter_list)
	_empty_note.visible = _called.is_empty()
	for id: String in _called:
		var row: Dictionary = _rows.get(id, {})
		if row.is_empty():
			continue
		var words := UiKit.vbox(0)
		words.name = "Row_%s" % id
		words.add_child(UiKit.hand(str(row["name"]), PRINT_SIZE))
		words.add_child(UiKit.label("%s, %s, %s" % [row["class"], UiKit.rank_text(row), str(row["condition"]).to_lower()],
			UiKit.INK_FAINT, SMALL_PRINT))
		var why := DispatchForm.why_not(row)
		if not why.is_empty():
			var warn := UiKit.wrapped(why, UiKit.INK_WARN, SMALL_PRINT)
			warn.name = "Note_%s" % id
			words.add_child(warn)
		_counter_list.add_child(words)
	lay_out()


func _update() -> void:
	if _state == null:
		return
	var count := _called.size()
	var greyed := _called.filter(func(id: String) -> bool: return not DispatchForm.why_not(_rows.get(id, {})).is_empty())
	_state.text = "%d at the counter. A news run is one runner; a rescue is 1 to %d." % [count, _party_max]
	if not greyed.is_empty():
		_state.text += " Send back whoever cannot go."
	var fit := greyed.is_empty() and not _campaign_over
	_news.set_ready(fit and count == 1, "Call one runner over" if not _campaign_over else "The campaign is over.")
	_rescue.set_ready(fit and count >= 1 and count <= _party_max,
		"Call 1 to %d over" % _party_max if not _campaign_over else "The campaign is over.")
