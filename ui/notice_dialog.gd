extends "res://ui/modal.gd"
## One-off notices: the weekly, monthly and campaign summaries, a party
## coming back after being marked dead, and an adventurer quitting or leaving
## the guild. The main screen shows them one at a time.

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
		"campaign_summary":
			_campaign(notice["summary"])
		"back_from_dead":
			_back_from_dead(notice)
		"departure":
			_departure(notice)
	var next := UiKit.button("Close", "NoticeNext")
	next.custom_minimum_size = Vector2(110, 0)
	next.pressed.connect(func() -> void:
		close()
		closed.emit())
	add_buttons([next])
	open()


func _week(week: Dictionary) -> void:
	add_heading("Month %d, week %d summary" % [week["month"], week["week_of_month"]])
	var met: bool = week["quota_met"]
	body.add_child(UiKit.label("Quests completed: %d of %d. %s" % [
		week["completed"], week["quota"], "Quota met." if met else "Quota missed."],
		UiKit.INK if met else UiKit.INK_WARN, UiKit.TITLE_SIZE))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 4)
	for row: Array in [
		["Failed", week["failed"]],
		["Expired", week["expired"]],
		["Walked out", week["walked_out"]],
		["Signed up", week["signed"]],
		["Applicants lost", week["applicants_lost"]],
		["Injuries", week["injuries"]],
		["Deaths", week["deaths"]],
		["Complaints", week["complaints"]],
		["Rescued", week.get("rescued", 0)],
		["Quit or left", week.get("departures", 0)],
		["Desk earnings", "%d copper" % week["desk_earnings"]],
		["Desk spending", "%d copper" % week["desk_spending"]],
		["Sold to traders", "%d copper" % week.get("sales", 0)],
		["Bought for the armoury", "%d copper" % week.get("purchases", 0)],
	]:
		grid.add_child(UiKit.label(str(row[0]), UiKit.INK_FAINT))
		grid.add_child(UiKit.label(str(row[1])))
	body.add_child(grid)


func _month(month: Dictionary) -> void:
	add_heading("Month %d summary" % month["month"])
	var weeks: Array = month["weeks"]
	body.add_child(UiKit.label("Weeks the quota was met: %d of %d" % [month["weeks_quota_met"], weeks.size()],
		UiKit.INK, UiKit.TITLE_SIZE))

	var headers := ["", "Done", "Failed", "Expired", "Walked", "Hurt", "Dead", "Compl.", "Rescued", "Left", "Earned", "Spent", "Sold", "Bought"]
	var keys := ["completed", "failed", "expired", "walked_out", "injuries", "deaths", "complaints", "rescued", "departures",
		"desk_earnings", "desk_spending", "sales", "purchases"]
	var table := GridContainer.new()
	table.columns = headers.size()
	table.add_theme_constant_override("h_separation", 12)
	table.add_theme_constant_override("v_separation", 4)
	for header: String in headers:
		table.add_child(UiKit.label(header, UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	for week: Dictionary in weeks:
		var label := "Week %d" % week["week_of_month"]
		table.add_child(UiKit.label(label, UiKit.INK if week["quota_met"] else UiKit.INK_WARN))
		for key: String in keys:
			table.add_child(UiKit.label(str(week.get(key, 0))))
	var totals: Dictionary = month["totals"]
	table.add_child(UiKit.title("Total"))
	for key: String in keys:
		table.add_child(UiKit.title(str(totals.get(key, 0))))
	body.add_child(table)
	body.add_child(UiKit.label("Weeks in amber missed the quota.", UiKit.INK_FAINT, UiKit.SMALL_SIZE))

	var accuracy: Dictionary = month["rating_accuracy"]
	if int(accuracy["rated"]) == 0:
		body.add_child(UiKit.wrapped("Rating accuracy: no quests were debriefed, so there is nothing to compare."))
	else:
		body.add_child(UiKit.wrapped(
			"Rating accuracy: of %d debriefed quests, you rated %d exactly right (%d%%) and %d within one rank." % [
				accuracy["rated"], accuracy["exact"], accuracy["percent_exact"], accuracy["within_one"]]))
	body.add_child(UiKit.label("At month end the desk budget is %d copper and your purse holds %d copper." % [
		month["desk_budget"], month["purse"]], UiKit.INK_FAINT))


func _campaign(campaign: Dictionary) -> void:
	add_heading("Campaign summary")
	body.add_child(UiKit.label("Weeks the quota was met: %d of %d" % [campaign["weeks_quota_met"], campaign["weeks"]],
		UiKit.INK, UiKit.TITLE_SIZE))
	var headers := ["", "Completed", "Failed", "Expired", "Walked out", "Signed up", "Injuries", "Deaths", "Earned"]
	var keys := ["completed", "failed", "expired", "walked_out", "signed", "injuries", "deaths", "desk_earnings"]
	var table := GridContainer.new()
	table.columns = headers.size()
	table.add_theme_constant_override("h_separation", 18)
	table.add_theme_constant_override("v_separation", 4)
	for header: String in headers:
		table.add_child(UiKit.label(header, UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	for month: Dictionary in campaign["months"]:
		table.add_child(UiKit.label("Month %d" % month["month"]))
		for key: String in keys:
			table.add_child(UiKit.label(str(month["totals"][key])))
	var totals: Dictionary = campaign["totals"]
	table.add_child(UiKit.title("Total"))
	for key: String in keys:
		table.add_child(UiKit.title(str(totals[key])))
	body.add_child(table)
	body.add_child(UiKit.label("At the end the desk budget is %d copper and your purse holds %d copper." % [
		campaign["desk_budget"], campaign["purse"]], UiKit.INK_FAINT))


func _back_from_dead(notice: Dictionary) -> void:
	add_heading("Back from the dead")
	var paper := MarginContainer.new()
	var names := PackedStringArray(notice["names"])
	var who := names[0] if names.size() == 1 else "%s and %s" % [
		", ".join(names.slice(0, names.size() - 1)), names[names.size() - 1]]
	paper.add_child(UiKit.wrapped(
		"%s walked into the hall, back from \"%s\". You had marked them dead.\n\nThe desk pays %d copper in back pay." % [
			who, notice["quest_title"], notice["back_pay"]], UiKit.INK))
	body.add_child(paper)


func _departure(notice: Dictionary) -> void:
	var quit := str(notice["reason"]) == "quit"
	add_heading("Quit adventuring" if quit else "Left the guild")
	body.add_child(UiKit.wrapped(UiKit.speech(str(notice["line"])), UiKit.INK))
	body.add_child(UiKit.wrapped(
		"%s has %s. Their file is closed." % [notice["name"], "put down their arms for good" if quit else "gone to work for someone else"],
		UiKit.INK_FAINT))
