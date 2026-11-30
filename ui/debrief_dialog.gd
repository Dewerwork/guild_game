extends "res://ui/modal.gd"
## The debrief: the party's report in their own voice, then the facts for the
## file: the true rank, any hidden hazard, injuries, deaths, and pay.

const Figures := preload("res://ui/art/figures.gd")


func _init() -> void:
	super(640.0)


## `members` are the survivors who came back, as the hall shows them:
## dictionaries with "id", "name", "class", and "condition".
func open_report(report: Dictionary, members: Array = []) -> void:
	UiKit.clear(body)
	add_heading("Debrief")
	body.add_child(UiKit.title("%s  ·  %s" % [report["quest_title"], report["outcome"]], UiKit.INK, 18))

	if not members.is_empty():
		var faces := UiKit.hbox(10)
		for member: Dictionary in members:
			var id := str(member["id"])
			var face := UiKit.vbox(0)
			var picture := UiKit.picture(Figures.bust(str(member["class"]), Figures.look_for(id), str(member["condition"]), 3))
			picture.tooltip_text = "%s, %s" % [member["name"], str(member["condition"]).to_lower()]
			picture.mouse_filter = Control.MOUSE_FILTER_PASS
			face.add_child(picture)
			var name_label := UiKit.label(str(member["name"]).get_slice(" ", 0), UiKit.INK_FAINT, 12)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			face.add_child(name_label)
			faces.add_child(face)
		body.add_child(faces)

	# Their words, set off like a quotation.
	var voice := PanelContainer.new()
	var quote := StyleBoxFlat.new()
	quote.bg_color = Color(1, 1, 1, 0.35)
	quote.border_color = Color(UiKit.STAMP_RED, 0.7)
	quote.border_width_left = 4
	quote.content_margin_left = 14
	quote.content_margin_right = 10
	quote.content_margin_top = 8
	quote.content_margin_bottom = 8
	voice.add_theme_stylebox_override("panel", quote)
	voice.add_child(UiKit.wrapped(str(report["text"]), UiKit.INK))
	body.add_child(voice)

	var facts := UiKit.vbox(3)
	body.add_child(facts)
	var rank_line := "True rank: %s" % report["true_rank"]
	if report["true_rank"] != report["claimed_rank"]:
		rank_line += " (the slip said %s)" % report["claimed_rank"]
	facts.add_child(UiKit.label(rank_line))
	facts.add_child(UiKit.label("Party it needed: %d" % report["party_size"]))
	var hazards: Array = report["hidden_hazards"]
	if hazards.is_empty():
		facts.add_child(UiKit.label("Hidden hazard: none"))
	else:
		facts.add_child(UiKit.label("Hidden hazard: %s" % ", ".join(PackedStringArray(hazards)), UiKit.INK_WARN))
	var injuries: Array = report["injuries"]
	if not injuries.is_empty():
		var parts: Array[String] = []
		for injury: Dictionary in injuries:
			parts.append("%s (%s)" % [injury["name"], injury["condition"]])
		facts.add_child(UiKit.wrapped("Injured: %s" % ", ".join(PackedStringArray(parts)), UiKit.INK_WARN))
	var deaths: Array = report["deaths"]
	if not deaths.is_empty():
		facts.add_child(UiKit.wrapped("Dead: %s" % ", ".join(PackedStringArray(deaths)), UiKit.INK_DANGER))
	var result_text := str(report["result_text"])
	if int(report["commission"]) > 0:
		result_text += " Your commission is %d copper." % report["commission"]
	facts.add_child(UiKit.wrapped(result_text, UiKit.INK_FAINT))

	var done := UiKit.button("File it", "CloseDebrief")
	done.custom_minimum_size = Vector2(110, 0)
	done.pressed.connect(close)
	add_buttons([done])
	open()
