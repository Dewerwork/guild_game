extends "res://ui/paper/paper.gd"
## Mirabel Lune's chalk ledger, taken down from the Magic Room's wall (R7;
## MAG-4, R7-4): what the wards cost each week, what the desk and she paid,
## and whether they held. The clerk rings the desk's weekly share here, free.

signal share_set(copper: int)

const AmountRow := preload("res://ui/paper/amount_row.gd")

var _share: AmountRow


func _init() -> void:
	super("order")
	name = "WardLedger"


## wards: the simulation's wards view.
func open_for(wards: Dictionary, campaign_over: bool) -> void:
	clear()
	add_heading("The wards")
	var weekly := int(wards["weekly"])
	var state := "held" if str(wards["state"]) == "held" else "lapsed"
	add_text("The wards cost %d copper a week in chalk and salt. The desk pays its share; %s pays the rest from her own purse while it lasts. They are %s." % [
		weekly, StaffNames.short("warden"), state])
	add_section("The desk pays, copper a week")
	# The share is rung from a printed row: nothing, the whole, and steps between.
	var amounts: Array = []
	var step := maxi(1, int(ceil(weekly / 8.0)))
	for amount: int in range(0, weekly, step):
		amounts.append(amount)
	amounts.append(weekly)
	var now := int(wards["share"])
	if not amounts.has(now):
		amounts.append(now)
		amounts.sort()
	_share = AmountRow.new("ShareBox", amounts)
	_share.set_value_no_signal(now)
	_share.disabled = campaign_over
	_share.value_changed.connect(func(value: float) -> void: share_set.emit(int(value)))
	add_block(_share)
	add_text("Free. From the next week's end.", "faint")
	add_section("Weeks gone")
	var rows := UiKit.vbox(1)
	rows.name = "LedgerRows"
	add_block(rows)
	var ledger: Array = wards.get("ledger", [])
	if ledger.is_empty():
		add_text("Nothing paid yet: the first week's chalk is paid at its end.", "faint")
	for i: int in range(ledger.size() - 1, -1, -1):
		var row: Dictionary = ledger[i]
		var line := UiKit.wrapped("Week %d: the desk %d c, %s %d c. %s" % [int(row["week"]), int(row["desk"]), StaffNames.called("warden"), int(row["warden"]),
			"Held." if bool(row["held"]) else "Lapsed."], UiKit.INK if bool(row["held"]) else UiKit.INK_DANGER, SMALL_PRINT)
		line.name = "Week_%d" % int(row["week"])
		add_block(line)
	open()


## Rings a share, as the clerk would. For tests.
func set_share_value(copper: int) -> void:
	_share.set_amounts([copper] if not _has(copper) else _amounts())
	_share.set_value_no_signal(copper)
	share_set.emit(copper)


func _amounts() -> Array:
	var out: Array = []
	for i: int in range(_share.item_count):
		out.append(_share.get_item_id(i))
	return out


func _has(copper: int) -> bool:
	return _amounts().has(copper) or _amounts().has(float(copper))


func show_error(text: String) -> void:
	note(text)
