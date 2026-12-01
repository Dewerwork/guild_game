extends "res://ui/modal.gd"
## The search order: send someone after a party in the tracking book.
## One runner goes for news and comes back with it. A rescue goes in to bring
## them home: it can save people who would otherwise die, if it gets there in
## time and gets through, and it can go badly for the rescuers. The guild
## seal sends them: in the news box or the rescue box (L3-4).

signal search_requested(party_id: int, kind: String, member_ids: Array)

const StampBox := preload("res://ui/desk/stamp_box.gd")
const Figures := preload("res://ui/art/figures.gd")

var party_id: int = 0
var _ticks: Dictionary = {}
var _party_max: int = 4
var _campaign_over: bool = false
var _count: Label
var _error: Label
var _news: StampBox
var _rescue: StampBox


func _init() -> void:
	super(660.0)


func open_for(row: Dictionary, view: Dictionary) -> void:
	clear_sheet()
	party_id = int(row["id"])
	_ticks.clear()
	_party_max = int(view["party_max"])
	_campaign_over = view["campaign_over"]
	add_heading("Search order")

	body.add_child(UiKit.title("After %s" % ", ".join(PackedStringArray(row["members"])), UiKit.INK, 18))
	body.add_child(UiKit.wrapped("On “%s”  ·  left day %d  ·  expected day %d  ·  %s" % [
		row["quest_title"], row["left_day"], row["expected_return_day"], row["status"]], UiKit.INK_FAINT, 14))
	if not str(row["news"]).is_empty():
		body.add_child(UiKit.wrapped("Last news: %s" % row["news"], UiKit.INK_WARN, 14))
	body.add_child(UiKit.wrapped("A news run is one runner, who goes to see how they are and comes straight back. A rescue goes in to bring them home: in time, it can save lives. Late, it finds the dead. Too weak, it may need rescuing itself.",
		UiKit.INK, 14))
	body.add_child(UiKit.rule())

	body.add_child(UiKit.caption("Send"))
	var roster := GridContainer.new()
	roster.columns = 2
	roster.add_theme_constant_override("h_separation", 12)
	roster.add_theme_constant_override("v_separation", 2)
	var any_free := false
	for adventurer: Dictionary in view["hall"]:
		if not adventurer["available"]:
			continue
		any_free = true
		var id := str(adventurer["id"])
		var tick := UiKit.tick("%s\n%s  ·  %s  ·  %s" % [adventurer["name"], adventurer["class"], UiKit.rank_text(adventurer),
			adventurer["condition"]], "Searcher_%s" % id)
		tick.icon = Figures.bust(str(adventurer["class"]), Figures.look_for(id), str(adventurer["condition"]))
		tick.toggled.connect(func(_on: bool) -> void: _update())
		roster.add_child(tick)
		_ticks[id] = tick
	body.add_child(roster)
	if not any_free:
		body.add_child(UiKit.wrapped("Nobody in the hall is free to go.", UiKit.INK_FAINT))
	_count = UiKit.wrapped("", UiKit.INK_FAINT)
	foot.add_child(_count)
	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	foot.add_child(_error)

	var cancel := UiKit.button("Cancel", "CancelSearch")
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
	_update()
	open()


func selected_ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in _ticks:
		if (_ticks[id] as CheckBox).button_pressed:
			out.append(id)
	return out


func show_error(text: String) -> void:
	_error.text = text


func _update() -> void:
	var count := selected_ids().size()
	_count.text = "%d ticked. A news run is one runner; a rescue is 1 to %d." % [count, _party_max]
	_news.set_ready(not _campaign_over and count == 1, "Tick one runner" if not _campaign_over else "The campaign is over.")
	_rescue.set_ready(not _campaign_over and count >= 1 and count <= _party_max,
		"Tick 1 to %d to go" % _party_max if not _campaign_over else "The campaign is over.")
