extends "res://ui/modal.gd"
## The debrief: the party's report in their own voice, then the facts for the
## file: the true rank, any hidden hazard, injuries, deaths, and pay.


func _init() -> void:
	super(600.0)


func open_report(report: Dictionary) -> void:
	UiKit.clear(body)
	body.add_child(UiKit.heading("Debrief"))
	body.add_child(UiKit.wrapped("%s  ·  %s" % [report["quest_title"], report["outcome"]], UiKit.TEXT, UiKit.TITLE_SIZE))

	var voice := UiKit.paper(12)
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
		facts.add_child(UiKit.label("Hidden hazard: %s" % ", ".join(PackedStringArray(hazards)), UiKit.WARN))
	var injuries: Array = report["injuries"]
	if not injuries.is_empty():
		var parts: Array[String] = []
		for injury: Dictionary in injuries:
			parts.append("%s (%s)" % [injury["name"], injury["condition"]])
		facts.add_child(UiKit.wrapped("Injured: %s" % ", ".join(PackedStringArray(parts)), UiKit.WARN))
	var deaths: Array = report["deaths"]
	if not deaths.is_empty():
		facts.add_child(UiKit.wrapped("Dead: %s" % ", ".join(PackedStringArray(deaths)), UiKit.DANGER))
	var result_text := str(report["result_text"])
	if int(report["commission"]) > 0:
		result_text += " Your commission is %d copper." % report["commission"]
	facts.add_child(UiKit.wrapped(result_text, UiKit.TEXT_FAINT))

	var buttons := UiKit.hbox(10)
	buttons.add_child(UiKit.spacer())
	var done := UiKit.button("File it", "CloseDebrief")
	done.custom_minimum_size = Vector2(110, 0)
	done.pressed.connect(close)
	buttons.add_child(done)
	body.add_child(buttons)
	open()
