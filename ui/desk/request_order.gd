extends "res://ui/paper/paper.gd"
## A request of the guild's own (plot P3 brief, 10.2 and 15; CAU-5), taken
## from the Case notes page of the tracking book: a place written in by
## ringing one of those the case notes and the slips have named, go and look
## or deal with it ringed, and the guild seal on it. The request lands on
## the desk as a slip, and whoever goes is called over and sent from there
## as for any slip; the desk budget pays for the days out when they go.
##
## Its second part is recon (plot P9 brief, 6.1): a plot job on the board
## ringed, and a kind of recon. Ringing in one part clears the other, and
## the seal writes whichever is ringed in full.

signal write_requested(place: String, kind: String)

const StampBox := preload("res://ui/desk/stamp_box.gd")
const Choices := preload("res://ui/paper/choices.gd")

var _places: Choices
var _kinds: Choices
var _jobs: Choices
var _recons: Choices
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
	_places.chosen.connect(func(_id: Variant) -> void: _ringed(true))
	add_block(_places)
	add_text("To:", "faint")
	_kinds = Choices.new("RequestKind")
	for row: Dictionary in form.get("kinds", []):
		_kinds.add_item(str(row["name"]), str(row["kind"]), "Kind_%s" % row["kind"])
	_kinds.chosen.connect(func(_id: Variant) -> void: _ringed(true))
	add_block(_kinds)
	_jobs = null
	_recons = null
	var jobs: Array = form.get("jobs", [])
	if not jobs.is_empty():
		_jobs = Choices.new("RequestJob")
		_recons = Choices.new("RequestRecon")
		add_text("Or, to find out more about a job on the board:", "faint")
		for i: int in jobs.size():
			var job: Dictionary = jobs[i]
			_jobs.add_item("%s (%s)" % [job["title"], job["place"]] if not str(job["place"]).is_empty() else str(job["title"]),
				str(job["quest_id"]), "Job_%d" % i)
		_jobs.chosen.connect(func(_id: Variant) -> void: _ringed(false))
		add_block(_jobs)
		add_text("How:", "faint")
		for row: Dictionary in (jobs[0] as Dictionary).get("types", []):
			_recons.add_item(str(row["name"]), str(row["type"]), "Recon_%s" % row["type"])
		_recons.chosen.connect(func(_id: Variant) -> void: _ringed(false))
		add_block(_recons)
	add_text("No client pays. %d copper a day out for the whole party, from the desk budget, when they are sent." %
		int(form.get("fee_per_day", 0)), "faint")
	_seal = StampBox.new("WriteRequest", ["seal"], "Guild seal")
	_seal.area = self
	_seal.pressed_with.connect(func(_stamp: String, _at: Vector2) -> void: _write())
	set_foot(_seal)
	_update()
	open()


## Ringing in one part of the form clears the other.
func _ringed(place_part: bool) -> void:
	if place_part:
		if _jobs != null:
			_jobs.select(-1)
			_recons.select(-1)
	else:
		_places.select(-1)
		_kinds.select(-1)
	_update()


func _recon_ringed() -> bool:
	return _jobs != null and _jobs.selected >= 0 and _recons.selected >= 0


func _write() -> void:
	if _recon_ringed():
		write_requested.emit(str(_jobs.selected_id()), str(_recons.selected_id()))
	else:
		write_requested.emit(str(_places.selected_id()), str(_kinds.selected_id()))


func _update() -> void:
	if _campaign_over:
		_seal.set_ready(false, "The campaign is over.")
	elif _recon_ringed():
		_seal.set_ready(true, "")
	elif _places.selected < 0 or _kinds.selected < 0:
		_seal.set_ready(false, "Ring a place and a kind, or a job and a recon")
	else:
		_seal.set_ready(true, "")


func show_error(text: String) -> void:
	note(text)
