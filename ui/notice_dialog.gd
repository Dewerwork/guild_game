extends "res://ui/modal.gd"
## One-off notices: the weekly summary, the monthly summary, and a party
## coming back after being marked dead. The main screen shows them one at a time.

signal closed


func _init() -> void:
	super(720.0)


func show_notice(notice: Dictionary) -> void:
	UiKit.clear(body)
	match str(notice["type"]):
		"week_summary":
			_week(notice["summary"])
		"month_summary":
			_month(notice["summary"])
		"back_from_dead":
			_back_from_dead(notice)
	var buttons := UiKit.hbox(10)
	buttons.add_child(UiKit.spacer())
	var next := UiKit.button("Close", "NoticeNext")
	next.custom_minimum_size = Vector2(110, 0)
	next.pressed.connect(func() -> void:
		close()
		closed.emit())
	buttons.add_child(next)
	body.add_child(buttons)
	open()


func _week(week: Dictionary) -> void:
	body.add_child(UiKit.heading("Week %d summary" % week["week"]))
	var met: bool = week["quota_met"]
	body.add_child(UiKit.label("Quests completed: %d of %d. %s" % [
		week["completed"], week["quota"], "Quota met." if met else "Quota missed."],
		UiKit.TEXT if met else UiKit.WARN, UiKit.TITLE_SIZE))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 4)
	for row: Array in [
		["Failed", week["failed"]],
		["Expired", week["expired"]],
		["Walked out", week["walked_out"]],
		["Injuries", week["injuries"]],
		["Deaths", week["deaths"]],
		["Complaints", week["complaints"]],
		["Desk earnings", "%d copper" % week["desk_earnings"]],
		["Desk spending", "%d copper" % week["desk_spending"]],
	]:
		grid.add_child(UiKit.label(str(row[0]), UiKit.TEXT_FAINT))
		grid.add_child(UiKit.label(str(row[1])))
	body.add_child(grid)


func _month(month: Dictionary) -> void:
	body.add_child(UiKit.heading("Month summary"))
	var weeks: Array = month["weeks"]
	body.add_child(UiKit.label("Weeks the quota was met: %d of %d" % [month["weeks_quota_met"], weeks.size()],
		UiKit.TEXT, UiKit.TITLE_SIZE))

	var headers := ["", "Completed", "Failed", "Expired", "Walked out", "Injuries", "Deaths", "Complaints", "Earned", "Spent"]
	var keys := ["completed", "failed", "expired", "walked_out", "injuries", "deaths", "complaints", "desk_earnings", "desk_spending"]
	var table := GridContainer.new()
	table.columns = headers.size()
	table.add_theme_constant_override("h_separation", 18)
	table.add_theme_constant_override("v_separation", 4)
	for header: String in headers:
		table.add_child(UiKit.label(header, UiKit.TEXT_FAINT, UiKit.SMALL_SIZE))
	for week: Dictionary in weeks:
		var label := "Week %d" % week["week"]
		table.add_child(UiKit.label(label, UiKit.TEXT if week["quota_met"] else UiKit.WARN))
		for key: String in keys:
			table.add_child(UiKit.label(str(week[key])))
	var totals: Dictionary = month["totals"]
	table.add_child(UiKit.label("Total", UiKit.TEXT, UiKit.TITLE_SIZE))
	for key: String in keys:
		table.add_child(UiKit.label(str(totals[key]), UiKit.TEXT, UiKit.TITLE_SIZE))
	body.add_child(table)
	body.add_child(UiKit.label("Weeks in amber missed the quota.", UiKit.TEXT_FAINT, UiKit.SMALL_SIZE))

	var accuracy: Dictionary = month["rating_accuracy"]
	if int(accuracy["rated"]) == 0:
		body.add_child(UiKit.wrapped("Rating accuracy: no quests were debriefed, so there is nothing to compare."))
	else:
		body.add_child(UiKit.wrapped(
			"Rating accuracy: of %d debriefed quests, you rated %d exactly right (%d%%) and %d within one rank." % [
				accuracy["rated"], accuracy["exact"], accuracy["percent_exact"], accuracy["within_one"]]))
	body.add_child(UiKit.label("At month end the desk budget is %d copper and your purse holds %d copper." % [
		month["desk_budget"], month["purse"]], UiKit.TEXT_FAINT))


func _back_from_dead(notice: Dictionary) -> void:
	body.add_child(UiKit.heading("Back from the dead"))
	var paper := UiKit.paper(12)
	var names := PackedStringArray(notice["names"])
	var who := names[0] if names.size() == 1 else "%s and %s" % [
		", ".join(names.slice(0, names.size() - 1)), names[names.size() - 1]]
	paper.add_child(UiKit.wrapped(
		"%s walked into the hall, back from \"%s\". You had marked them dead.\n\nThe desk pays %d copper in back pay." % [
			who, notice["quest_title"], notice["back_pay"]], UiKit.INK))
	body.add_child(paper)
