extends "res://ui/paper/paper.gd"
## The appraisal order (R7; CAR-10): something laid in the Magic Room's
## circle for Mirabel Lune to read, what it does and whether it is cursed, at
## its cost from the desk budget once the guild seal is on it. Laid in the
## Magic Room. Once appraised it says what she found. With the rooms
## automatic (dispatch puzzle K8) she appraises only what nothing else can
## tell: for anything else the row's "no_appraisal" says so, and the seal
## box is shut.

signal appraise_requested(uid: int)
## The thing is taken back up out of the circle.
signal take_up_requested(uid: int)

const StampBox := preload("res://ui/desk/stamp_box.gd")

var uid: int = -1


func _init() -> void:
	super("order")
	name = "AppraisalOrder"


## row: the thing's armoury row; cost: money.appraise_cost.
func open_for(row: Dictionary, cost: int, budget: int, campaign_over: bool) -> void:
	clear()
	uid = int(row["uid"])
	add_heading("Appraisal")
	add_block(UiKit.hand(str(row["name"]), PRINT_SIZE + 2))
	if bool(row.get("appraised", false)):
		add_text("%s has read it." % StaffNames.short("warden"), "faint")
		var found := UiKit.wrapped(str(row.get("does", "Nothing in it but what you see.")), UiKit.HAND_INK, PRINT_SIZE)
		found.add_theme_font_override("font", UiKit.hand_font())
		found.name = "Found"
		add_block(found)
	elif row.has("no_appraisal"):
		add_text(str(row["no_appraisal"]))
	else:
		add_text("Laid in the circle for %s to read: what it does, and whether it is cursed." % StaffNames.short("warden"))
		add_text("%d copper, from the desk budget (%d c in it)." % [cost, budget], "faint")
	var take := UiKit.button("Take it up", "TakeUp")
	take.pressed.connect(func() -> void: take_up_requested.emit(uid))
	var seal := StampBox.new("AppraiseSeal", ["seal"], "Guild seal")
	seal.area = self
	seal.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: appraise_requested.emit(uid))
	if bool(row.get("appraised", false)):
		seal.set_ready(false, "Appraised already.")
	elif row.has("no_appraisal"):
		seal.set_ready(false, str(row["no_appraisal"]))
	elif campaign_over:
		seal.set_ready(false, "The campaign is over.")
	elif budget < cost:
		seal.set_ready(false, "The desk budget cannot cover it.")
	add_buttons([take]).add_child(seal)
	open()


func show_error(text: String) -> void:
	note(text)
