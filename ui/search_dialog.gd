extends "res://ui/modal.gd"
## The search order: send someone after a party in the tracking book.
## One runner goes for news and comes back with it. A rescue goes in to bring
## them home: it can save people who would otherwise die, if it gets there in
## time and gets through, and it can go badly for the rescuers.

signal search_requested(party_id: int, kind: String, member_ids: Array)

const Figures := preload("res://ui/art/figures.gd")

var party_id: int = 0
var _ticks: Dictionary = {}
var _party_max: int = 4
var _can_stamp: bool = true
var _count: Label
var _error: Label
var _news: Button
var _rescue: Button


func _init() -> void:
	super(660.0)


func open_for(row: Dictionary, view: Dictionary) -> void:
	UiKit.clear(body)
	party_id = int(row["id"])
	_ticks.clear()
	_party_max = int(view["party_max"])
	_can_stamp = int(view["slots_left"]) > 0 and not view["campaign_over"]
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
	_count = UiKit.label("", UiKit.INK_FAINT)
	body.add_child(_count)
	_error = UiKit.wrapped("", UiKit.INK_DANGER)
	body.add_child(_error)

	var cancel := UiKit.button("Cancel", "CancelSearch")
	cancel.pressed.connect(close)
	_news = UiKit.stamp_button("Send for news", "SendNews")
	_news.pressed.connect(func() -> void: search_requested.emit(party_id, "news", selected_ids()))
	_rescue = UiKit.stamp_button("Send a rescue", "SendRescue")
	_rescue.pressed.connect(func() -> void: search_requested.emit(party_id, "rescue", selected_ids()))
	add_buttons([cancel, _news, _rescue])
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
	_news.disabled = not _can_stamp or count != 1
	_rescue.disabled = not _can_stamp or count < 1 or count > _party_max
