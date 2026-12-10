extends "res://ui/paper/paper.gd"
## A request of the guild's own (plot P3 brief, 10.2 and 15; CAU-5), taken
## from the Case notes page of the tracking book: a place written in by
## ringing one of those the case notes and the slips have named, go and look
## or deal with it ringed, and the guild seal on it. The request lands on
## the desk as a slip, and whoever goes is called over and sent from there
## as for any slip; the desk budget pays for the days out when they go.

signal write_requested(place: String, kind: String)

const StampBox := preload("res://ui/desk/stamp_box.gd")
const Choices := preload("res://ui/paper/choices.gd")

var _places: Choices
var _kinds: Choices
var _seal: StampBox
var _campaign_over: bool = false


func _init() -> void:
	super("order")
	name = "RequestOrder"


## form: view()["custom"].
func open_for(form: Dictionary, campaign_over: bool) -> void:
	clear()
	_campaign_over = campaign_over
	add_heading("A request of the guild's own")
	add_text("Where:", "faint")
	_places = Choices.new("RequestPlace")
	for row: Dictionary in form.get("places", []):
		var words := str(row["name"])
		_places.add_item(words.substr(0, 1).to_upper() + words.substr(1), str(row["place"]), "Place_%s" % row["place"])
	_places.chosen.connect(func(_id: Variant) -> void: _update())
	add_block(_places)
	add_text("To:", "faint")
	_kinds = Choices.new("RequestKind")
	for row: Dictionary in form.get("kinds", []):
		_kinds.add_item(str(row["name"]), str(row["kind"]), "Kind_%s" % row["kind"])
	_kinds.chosen.connect(func(_id: Variant) -> void: _update())
	add_block(_kinds)
	add_text("No client pays. %d copper a day out for the whole party, from the desk budget, when they are sent." %
		int(form.get("fee_per_day", 0)), "faint")
	_seal = StampBox.new("WriteRequest", ["seal"], "Guild seal")
	_seal.area = self
	_seal.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void:
		write_requested.emit(str(_places.selected_id()), str(_kinds.selected_id())))
	set_foot(_seal)
	_update()
	open()


func _update() -> void:
	if _campaign_over:
		_seal.set_ready(false, "The campaign is over.")
	elif _places.selected < 0 or _kinds.selected < 0:
		_seal.set_ready(false, "Ring a place and a kind")
	else:
		_seal.set_ready(true, "")


func show_error(text: String) -> void:
	note(text)
