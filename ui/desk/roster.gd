extends "res://ui/paper/paper.gd"
## The roster: a sheet on a clipboard beside the dispatch form or the search
## order, listing everyone in town. A tick by a name calls them over to the
## counter; crossing the tick out sends them back. So a party is put
## together without leaving the counter. Someone who cannot go out is greyed,
## with the reason printed in their line, and cannot be ticked.

signal call_requested(adventurer_id: String)
signal send_back_requested(adventurer_id: String)

const TickBox := preload("res://ui/paper/tick_box.gd")
const Rooms := preload("res://sim/rooms.gd")
const DispatchForm := preload("res://ui/desk/dispatch_form.gd")

var _shown: Array = []
var _called_shown: Array = []
var _why_shown: Array = []


func _init() -> void:
	super("sheet")
	name = "Roster"
	outside_puts_down = false


## Lists `rows` (the hall rows of the simulation's view), with a tick by
## each of `called`. No more than `most` can be ticked.
func show_roster(rows: Array, called: Array, most: int) -> void:
	var listed: Array = []
	for row: Dictionary in rows:
		if not bool(row.get("waiting_debrief", false)):
			listed.append(row)
	var ids := listed.map(func(row: Dictionary) -> String: return str(row["id"]))
	var called_now := called.map(func(id: Variant) -> String: return str(id))
	# Why each cannot go, as the dispatch form has it: "" for those who can.
	var whys := listed.map(func(row: Dictionary) -> String: return DispatchForm.why_not(row))
	if visible and ids == _shown and called_now == _called_shown and whys == _why_shown:
		return
	var page_was := page if visible else 0
	_shown = ids
	_called_shown = called_now
	_why_shown = whys
	clear()
	add_heading("Roster")
	add_text("Tick a name to call them over. The counter takes %d." % most, "faint")
	if listed.is_empty():
		add_text("Nobody is in town today.", "faint")
	for row: Dictionary in listed:
		var id := str(row["id"])
		var rank := str(row["rank_on_file"]) if not str(row.get("rank_on_file", "")).is_empty() else str(row.get("claimed_rank", ""))
		var about := "%s-rank %s" % [rank, row["class"]]
		var where := str(row.get("room", "hall"))
		if where != "hall":
			about += ", " + Rooms.where_words(where)
		if str(row.get("condition", "Healthy")) != "Healthy":
			about += ", %s" % str(row["condition"]).to_lower()
		var box := TickBox.new("", "Roster_%s" % id)
		box.custom_minimum_size = Vector2(TickBox.BOX + 9.0, TickBox.BOX + 6.0)
		box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		box.set_pressed_no_signal(called_now.has(id))
		var why := DispatchForm.why_not(row)
		# Someone ticked can always be sent back, whatever bars them.
		box.disabled = not called_now.has(id) and (called_now.size() >= most or not why.is_empty())
		box.toggled.connect(func(on: bool) -> void:
			if on:
				call_requested.emit(id)
			else:
				send_back_requested.emit(id))
		var line := UiKit.hbox(3)
		line.name = "Line_%s" % id
		line.add_child(box)
		var who := UiKit.vbox(-3)
		who.modulate.a = 0.55 if box.disabled else 1.0
		var full_name := UiKit.label(str(row["name"]), UiKit.INK, PRINT_SIZE)
		full_name.add_theme_font_override("font", UiKit.bold_font())
		who.add_child(full_name)
		var about_line := UiKit.label(about, UiKit.INK_FAINT, SMALL_PRINT)
		about_line.name = "About_%s" % id
		who.add_child(about_line)
		if not why.is_empty():
			var reason := UiKit.label(why, UiKit.INK_WARN, SMALL_PRINT)
			reason.name = "Why_%s" % id
			who.add_child(reason)
		line.add_child(who)
		add_block(line)
	open()
	if page_was > 0:
		turn_to.call_deferred(mini(page_was, maxi(0, page_count() - 1)))
