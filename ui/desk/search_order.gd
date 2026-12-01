extends "res://ui/desk/desk_paper.gd"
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
const Figures := preload("res://ui/art/figures.gd")
const DispatchForm := preload("res://ui/desk/dispatch_form.gd")

var party_id: int = 0
var _party_max: int = 4
var _campaign_over: bool = false
var _called: Array[String] = []
var _rows: Dictionary = {}
var _counter_list: VBoxContainer
var _empty_note: Label
var _count: Label
var _error: Label
var _news: StampBox
var _rescue: StampBox


func _init() -> void:
	super(680.0)
	name = "SearchOrder"


func open_for(row: Dictionary, view: Dictionary) -> void:
	clear_sheet()
	party_id = int(row["id"])
	_party_max = int(view["party_max"])
	_campaign_over = view["campaign_over"]
	_called.clear()
	_rows.clear()
	add_heading("Search order")
	# Whom they go after at the left; who stands at the counter beside it.
	var parts := add_columns([{"ratio": 0.9, "min_width": 240, "separation": 3},
		{"ratio": 1.1, "min_width": 300, "separation": 4}])
	var after := parts[0]
	var title := UiKit.title("After %s" % ", ".join(PackedStringArray(row["members"])), UiKit.INK, 17)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	after.add_child(title)
	after.add_child(UiKit.wrapped("On “%s”  ·  left day %d  ·  expected day %d  ·  %s" % [
		row["quest_title"], row["left_day"], row["expected_return_day"], row["status"]], UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	if not str(row["news"]).is_empty():
		after.add_child(UiKit.wrapped("Last news: %s" % row["news"], UiKit.INK_WARN, UiKit.SMALL_SIZE))
	after.add_child(UiKit.wrapped("A news run is one runner, who goes to see how they are and comes straight back. A rescue goes in to bring them home: in time, it can save lives. Late, it finds the dead. Too weak, it may need rescuing itself.",
		UiKit.INK, UiKit.SMALL_SIZE))

	var counter := parts[1]
	var at := UiKit.label("At the counter", UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	at.add_theme_font_override("font", UiKit.bold_font())
	counter.add_child(at)
	_empty_note = UiKit.wrapped("Nobody yet. Click someone in the hall and choose Call over.", UiKit.INK_FAINT, UiKit.SMALL_SIZE)
	_empty_note.name = "NobodyCalled"
	counter.add_child(_empty_note)
	_counter_list = UiKit.vbox(4)
	_counter_list.name = "AtCounter"
	counter.add_child(_counter_list)
	_count = UiKit.wrapped("", UiKit.INK_FAINT)
	_count.name = "FormState"
	foot.add_child(_count)
	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	_error.visible = false
	foot.add_child(_error)

	var cancel := UiKit.button("Put away", "CancelSearch")
	cancel.pressed.connect(close)
	# Two boxes for the guild seal: a runner for news, or a rescue (L3-4).
	_news = StampBox.new("SendNews", ["seal"], "Seal here: send for news")
	_news.custom_minimum_size = Vector2(160, 40)
	_news.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void:
		search_requested.emit(party_id, "news", selected_ids()))
	_rescue = StampBox.new("SendRescue", ["seal"], "Seal here: send a rescue")
	_rescue.custom_minimum_size = Vector2(160, 40)
	_rescue.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void:
		search_requested.emit(party_id, "rescue", selected_ids()))
	var buttons := add_buttons([cancel])
	buttons.add_child(_news)
	buttons.add_child(_rescue)
	_build_rows()
	_update()
	open()


## Shows whoever stands at the counter now, from their hall rows.
func show_counter(called: Array, view: Dictionary) -> void:
	_called.clear()
	for id: Variant in called:
		_called.append(str(id))
	_rows.clear()
	for row: Dictionary in view["hall"]:
		if _called.has(str(row["id"])):
			_rows[str(row["id"])] = row
	_build_rows()
	_update()


func selected_ids() -> Array[String]:
	return _called.duplicate()


func show_error(text: String) -> void:
	_error.text = text
	_error.visible = not text.is_empty()


func _build_rows() -> void:
	if _counter_list == null:
		return
	UiKit.clear(_counter_list)
	_empty_note.visible = _called.is_empty()
	for id: String in _called:
		var row: Dictionary = _rows.get(id, {})
		if row.is_empty():
			continue
		var line := UiKit.hbox(10)
		line.name = "Row_%s" % id
		var bust := UiKit.picture(Figures.bust(str(row["class"]), Figures.look_for(id), str(row["condition"])))
		line.add_child(bust)
		var words := UiKit.vbox(0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var who := UiKit.label(str(row["name"]), UiKit.INK, 15)
		who.add_theme_font_override("font", UiKit.bold_font())
		words.add_child(who)
		words.add_child(UiKit.label("%s  ·  %s  ·  %s" % [row["class"], UiKit.rank_text(row), row["condition"]],
			UiKit.INK_FAINT, UiKit.SMALL_SIZE))
		var why := DispatchForm.why_not(row)
		if not why.is_empty():
			var note := UiKit.wrapped(why, UiKit.INK_WARN, UiKit.SMALL_SIZE)
			note.name = "Note_%s" % id
			words.add_child(note)
			for part: Control in [bust, words]:
				part.modulate = Color(1, 1, 1, 0.45)
		line.add_child(words)
		_counter_list.add_child(line)


func _update() -> void:
	if _count == null:
		return
	var count := _called.size()
	var greyed := _called.filter(func(id: String) -> bool: return not DispatchForm.why_not(_rows.get(id, {})).is_empty())
	_count.text = "%d at the counter. A news run is one runner; a rescue is 1 to %d." % [count, _party_max]
	if not greyed.is_empty():
		_count.text += " Send back whoever cannot go."
	var fit := greyed.is_empty() and not _campaign_over
	_news.set_ready(fit and count == 1, "Call one runner over" if not _campaign_over else "The campaign is over.")
	_rescue.set_ready(fit and count >= 1 and count <= _party_max,
		"Call 1 to %d over" % _party_max if not _campaign_over else "The campaign is over.")
