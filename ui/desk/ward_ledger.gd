extends "res://ui/desk/desk_paper.gd"
## Hester Lune's chalk ledger, taken down from the Magic Room's wall (R7;
## MAG-4, R7-4): what the wards cost each week, what the desk and she paid,
## and whether they held. The clerk sets the desk's weekly share here, free.

signal share_set(copper: int)

var _share: SpinBox
var _error: Label


func _init() -> void:
	super(460.0)
	name = "WardLedger"


## wards: the simulation's wards view.
func open_for(wards: Dictionary, campaign_over: bool) -> void:
	clear_sheet()
	add_heading("The wards")
	var weekly := int(wards["weekly"])
	var state := "held" if str(wards["state"]) == "held" else "lapsed"
	body.add_child(UiKit.wrapped("The wards cost %d copper a week in chalk and salt. The desk pays its share; %s pays the rest from her own purse while it lasts. They are %s." % [
		weekly, StaffNames.short("warden"), state], UiKit.INK))
	var rows := UiKit.vbox(1)
	rows.name = "LedgerRows"
	var ledger: Array = wards.get("ledger", [])
	if ledger.is_empty():
		rows.add_child(UiKit.label("Nothing paid yet: the first week's chalk is paid at its end.", UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	for i: int in range(ledger.size() - 1, -1, -1):
		var row: Dictionary = ledger[i]
		var line := UiKit.label("Week %d: the desk %d c, %s %d c. %s" % [int(row["week"]), int(row["desk"]), StaffNames.called("warden"), int(row["warden"]),
			"Held." if bool(row["held"]) else "Lapsed."], UiKit.INK if bool(row["held"]) else UiKit.INK_DANGER, UiKit.SMALL_SIZE)
		line.name = "Week_%d" % int(row["week"])
		rows.add_child(line)
	body.add_child(rows)
	var line := UiKit.hbox(8)
	line.add_child(UiKit.label("The desk pays", UiKit.INK, UiKit.SMALL_SIZE))
	_share = SpinBox.new()
	_share.name = "ShareBox"
	_share.min_value = 0
	_share.max_value = weekly
	_share.step = 1
	_share.value = int(wards["share"])
	_share.suffix = "c a week"
	_share.custom_minimum_size = Vector2(140, 0)
	_share.editable = not campaign_over
	line.add_child(_share)
	body.add_child(line)
	_error = UiKit.wrapped("", UiKit.INK_DANGER, UiKit.SMALL_SIZE)
	_error.visible = false
	foot.add_child(_error)
	var close_button := UiKit.button("Hang it back", "CloseLedger")
	close_button.pressed.connect(close)
	var set_button := UiKit.button("Set the share", "SetShare")
	set_button.tooltip_text = "Free. From the next week's end."
	set_button.disabled = campaign_over
	set_button.pressed.connect(func() -> void: share_set.emit(int(_share.value)))
	add_buttons([close_button, set_button])
	open()


## Sets the share in the box, for tests.
func set_share_value(copper: int) -> void:
	_share.value = copper


func show_error(text: String) -> void:
	_error.text = text
	_error.visible = not text.is_empty()
