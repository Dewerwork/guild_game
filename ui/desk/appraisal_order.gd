extends "res://ui/desk/desk_paper.gd"
## The appraisal order (R7; CAR-10): something laid in the Magic Room's
## circle for Hester Lune to read, what it does and whether it is cursed, at
## its cost from the desk budget once the guild seal is on it. Laid in the
## Magic Room. Once appraised it says what she found.

signal appraise_requested(uid: int)
## The thing is taken back up out of the circle.
signal take_up_requested(uid: int)

const StampBox := preload("res://ui/desk/stamp_box.gd")

var uid: int = -1
var _error: Label


func _init() -> void:
	super(460.0)
	name = "AppraisalOrder"


## row: the thing's armoury row; cost: money.appraise_cost.
func open_for(row: Dictionary, cost: int, budget: int, campaign_over: bool) -> void:
	clear_sheet()
	uid = int(row["uid"])
	add_heading("Appraisal: %s" % row["name"])
	if bool(row.get("appraised", false)):
		body.add_child(UiKit.wrapped("%s has read it." % StaffNames.short("warden"), UiKit.INK_FAINT, UiKit.SMALL_SIZE))
		var found := UiKit.wrapped(str(row.get("does", "Nothing in it but what you see.")), UiKit.INK)
		found.name = "Found"
		body.add_child(found)
	else:
		body.add_child(UiKit.wrapped("Laid in the circle for %s to read: what it does, and whether it is cursed." % StaffNames.short("warden"),
			UiKit.INK))
		body.add_child(UiKit.label("%d copper, from the desk budget (%d c in it)." % [cost, budget], UiKit.INK_FAINT,
			UiKit.SMALL_SIZE))
	_error = UiKit.wrapped("", UiKit.INK_DANGER, UiKit.SMALL_SIZE)
	_error.visible = false
	foot.add_child(_error)
	var cancel := UiKit.button("Put away", "CancelAppraisal")
	cancel.pressed.connect(close)
	var take := UiKit.button("Take it up", "TakeUp")
	take.tooltip_text = "Take it back up out of the circle."
	take.pressed.connect(func() -> void: take_up_requested.emit(uid))
	var seal := StampBox.new("AppraiseSeal", ["seal"], "Seal here to have it appraised")
	seal.custom_minimum_size = Vector2(170, 40)
	seal.area = panel
	seal.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: appraise_requested.emit(uid))
	if bool(row.get("appraised", false)):
		seal.set_ready(false, "Appraised already.")
	elif campaign_over:
		seal.set_ready(false, "The campaign is over.")
	elif budget < cost:
		seal.set_ready(false, "The desk budget cannot cover it.")
	add_buttons([cancel, take]).add_child(seal)
	open()


func show_error(text: String) -> void:
	_error.text = text
	_error.visible = not text.is_empty()
