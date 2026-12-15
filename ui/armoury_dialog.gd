extends "res://ui/paper/paper.gd"
## The stock ledger: everything the guild owns, what it is for, and where
## it is: the room it lies in, or the party it is out with. Gear goes out on the dispatch form and comes back with its party;
## consumables are used up; healing comes back if nobody needed it; loot waits for the right tradesperson.

const UiArt := preload("res://ui/art/ui_art.gd")

## The temple lifts the curse on a thing in store (K2).
signal lift_requested(uid: int)
## A found piece goes under the glass at the desk (K3).
signal read_requested(uid: int)


func _init() -> void:
	super("ledger")
	name = "StockLedger"


func open_for(view: Dictionary) -> void:
	clear()
	add_heading("Stock ledger")
	var stores: Array = view["armoury"]
	var in_store := 0
	for entry: Dictionary in stores:
		if entry["in_store"]:
			in_store += 1
	body.add_child(UiKit.label("%d in store, %d out." % [in_store, stores.size() - in_store], UiKit.INK_FAINT, SMALL_PRINT))

	# One row per thing, down the left page then the right.
	var list := body
	if stores.is_empty():
		list.add_child(UiKit.wrapped("The shelves are bare. Tradespeople sell gear, and parties bring back loot.", UiKit.INK_FAINT))
	for entry: Dictionary in stores:
		var row := UiKit.vbox(1)
		var top := UiKit.hbox(9)
		var shown_name := str(entry["name"])
		if str(entry.get("wear", "sound")) != "sound":
			shown_name += " (%s)" % entry["wear"]
		var name_label := UiKit.title(shown_name, UiKit.INK if entry["in_store"] else UiKit.INK_FAINT, 13)
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(name_label)
		# Where it lies: the ledger's room column (SIM-9, CAR-9).
		var room := UiKit.label(UiKit.room_name(str(entry.get("room", ""))) if entry["in_store"] else "", UiKit.INK_FAINT,
			UiKit.SMALL_SIZE)
		room.name = "Room_%d" % int(entry["uid"])
		top.add_child(room)
		row.add_child(top)
		row.add_child(UiKit.wrapped(str(entry["status"]), UiKit.INK_FAINT if entry["in_store"] else UiKit.INK_WARN, SMALL_PRINT))
		row.add_child(UiKit.wrapped("%s  ·  %s" % [UiKit.item_kind_text(str(entry["kind"])), entry["category"]], UiKit.INK_FAINT, SMALL_PRINT))
		row.add_child(UiKit.wrapped(str(entry["description"]), UiKit.INK, SMALL_PRINT))
		# Magic (R7): what it does once appraised, or that nobody knows yet.
		# Hover no longer carries it (UX-F2).
		if entry.has("does"):
			var does := UiKit.wrapped(str(entry["does"]), UiKit.INK_WARN if bool(entry.get("cursed", false)) else UiKit.INK,
				SMALL_PRINT)
			does.name = "Does_%d" % int(entry["uid"])
			row.add_child(does)
		# An enchanted piece (K2): what the armoury pays for one, and the temple
		# for a curse on it.
		if entry.has("price"):
			row.add_child(UiKit.wrapped("The armoury pays %d copper for one." % int(entry["price"]), UiKit.INK_FAINT, SMALL_PRINT))
		# A found piece nobody has read (K3): it goes under the glass, which
		# takes a segment of the day the first time it is opened that day.
		if bool(entry.get("unread", false)) and entry["in_store"]:
			var piece := int(entry["uid"])
			var read := UiKit.button("Back under the glass" if bool(entry.get("reading_open", false)) else "Read it under the glass",
				"Read_%d" % piece)
			read.pressed.connect(func() -> void: read_requested.emit(piece))
			row.add_child(read)
		if bool(entry.get("cursed", false)) and entry["in_store"]:
			var uid := int(entry["uid"])
			var lift := UiKit.button("Lift the curse at the temple (%d copper)" % int(entry["lift_cost"]), "Lift_%d" % uid)
			lift.pressed.connect(func() -> void: lift_requested.emit(uid))
			row.add_child(lift)
		row.add_child(rule())
		list.add_child(row)

	body.add_child(UiKit.wrapped("Tick gear, consumables and healing on the dispatch form to send them with a party, one each. Sell anything to a tradesperson who deals in it.",
		UiKit.INK_FAINT, SMALL_PRINT))
	open()
