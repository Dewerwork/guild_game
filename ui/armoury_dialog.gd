extends "res://ui/modal.gd"
## The armoury ledger: everything the guild owns, what it is for, and where
## it is. Gear goes out on the dispatch form and comes back with its party;
## consumables are used up; loot waits for the right tradesperson.

const UiArt := preload("res://ui/art/ui_art.gd")


func _init() -> void:
	super(720.0)


func open_for(view: Dictionary) -> void:
	UiKit.clear(body)
	add_heading("Armoury")
	var stores: Array = view["armoury"]
	var in_store := 0
	for entry: Dictionary in stores:
		if entry["in_store"]:
			in_store += 1
	body.add_child(UiKit.label("%d in store, %d out." % [in_store, stores.size() - in_store], UiKit.INK_FAINT))

	var scroll := UiKit.scroll_list(6)
	scroll.custom_minimum_size = Vector2(0, 380)
	body.add_child(scroll)
	var list: VBoxContainer = scroll.get_child(0)
	if stores.is_empty():
		list.add_child(UiKit.wrapped("The shelves are bare. Tradespeople sell gear, and parties bring back loot.", UiKit.INK_FAINT))
	for entry: Dictionary in stores:
		var row := UiKit.vbox(1)
		var top := UiKit.hbox(10)
		var shown_name := str(entry["name"])
		if str(entry.get("wear", "sound")) != "sound":
			shown_name += " (%s)" % entry["wear"]
		var name_label := UiKit.title(shown_name, UiKit.INK if entry["in_store"] else UiKit.INK_FAINT, 15)
		top.add_child(name_label)
		var status := UiKit.label(str(entry["status"]), UiKit.INK_FAINT if entry["in_store"] else UiKit.INK_WARN, UiKit.SMALL_SIZE)
		top.add_child(status)
		row.add_child(top)
		row.add_child(UiKit.label("%s  ·  %s" % [UiKit.item_kind_text(str(entry["kind"])), entry["category"]], UiKit.INK_FAINT, 12))
		row.add_child(UiKit.wrapped(str(entry["description"]), UiKit.INK, 13))
		row.add_child(UiKit.rule())
		list.add_child(row)

	body.add_child(UiKit.wrapped("Tick gear and consumables on the dispatch form to send them with a party, one each. Sell anything to a tradesperson who deals in it.",
		UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	var done := UiKit.button("Close", "CloseArmoury")
	done.custom_minimum_size = Vector2(100, 0)
	done.pressed.connect(close)
	add_buttons([done])
	open()
