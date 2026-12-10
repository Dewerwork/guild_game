extends "res://ui/paper/paper.gd"
## One-off notices: the weekly, monthly and campaign summaries, a party
## coming back after being marked dead, an adventurer quitting or leaving
## the guild, a death in town, the visiting examiner's visit, seat list and
## reports, room and board the purse could not cover (L7), and word of a
## plot's job nobody took. The main
## screen shows them one at a time.

const InfirmaryDialog := preload("res://ui/views/rooms/infirmary_paper.gd")

signal closed
## Earlier or Later at the foot of a kept paper: -1 or 1.
signal kept_turned(step: int)


func _init() -> void:
	super("notice")
	name = "Notice"
	put_down.connect(func() -> void: closed.emit())


func show_notice(notice: Dictionary) -> void:
	clear_sheet()
	match str(notice["type"]):
		"week_summary":
			_week(notice["summary"])
		"month_summary":
			_month(notice["summary"])
		"campaign_summary":
			_campaign(notice["summary"])
		"departure":
			_departure(notice)
		"story":
			_story(notice)
		"back_from_dead":
			_back_from_dead(notice)
		"job_done_word":
			# Word from a client on a job whose party never came home (LAY-9).
			add_heading("Word from %s" % notice["client"])
			body.add_child(UiKit.wrapped("The job on \"%s\" is done. Nobody has seen %s since." % [
				notice["quest_title"], ", ".join(PackedStringArray(notice["names"]))], UiKit.INK))
			if int(notice["payment"]) > 0:
				body.add_child(UiKit.label("The client has paid %d copper." % int(notice["payment"]), UiKit.INK_FAINT))
		"plot_word":
			# Word of a job nobody took (plot P3 brief, 7.5; RUN-9a).
			add_heading("Word about \"%s\"" % notice["title"] if not str(notice["title"]).is_empty() else "Word from out of town")
			body.add_child(UiKit.wrapped(str(notice["text"]), UiKit.INK))
		"plot_notice":
			# A plot's ripple posted in the morning (plot P5 brief, 6.3; PB103).
			add_heading(str(notice["title"]) if not str(notice["title"]).is_empty() else "Posted in town")
			body.add_child(UiKit.wrapped(str(notice["text"]), UiKit.INK))
		"wedding":
			_wedding(notice)
		"rejoined":
			_rejoined(notice)
		"died_in_town":
			_died_in_town(notice)
		"examiner_visit":
			_examiner_visit(notice)
		"seat_list":
			_seat_list(notice)
		"exam_report":
			_exam_report(notice)
		"test_report":
			_test_report(notice)
		"staff_word":
			add_heading("%s would like a word" % notice["name"])
			body.add_child(UiKit.wrapped("In %s. Look in, or talk to them there." % Rooms.NAMES.get(str(notice["room"]), "their room"), UiKit.INK))
		"successor":
			add_heading("%s joins the staff" % notice["name"])
			body.add_child(UiKit.wrapped("%s, in %s, from today." % [notice["post"], Rooms.NAMES.get(str(notice["room"]), "their room")], UiKit.INK))
		"guide_left":
			# The outgoing clerk's last evening (the tutorial week's end).
			add_heading("%s has gone" % notice["name"])
			if not str(notice.get("line", "")).is_empty():
				body.add_child(UiKit.wrapped(UiKit.speech("\"%s\"" % notice["line"]), UiKit.INK))
			var saw_off: Array = notice.get("seen_off", [])
			if not saw_off.is_empty():
				body.add_child(UiKit.wrapped("%s saw her to the door." % ", ".join(PackedStringArray(saw_off)), UiKit.INK))
			body.add_child(UiKit.wrapped("Her crib book is in the drawer under the desk. The desk is yours.", UiKit.INK))
		"staff_left":
			add_heading("%s has left the staff" % notice["name"])
			body.add_child(UiKit.wrapped("Their room is without them from today.", UiKit.INK))
		"arrears":
			add_heading("Room and board unpaid")
			body.add_child(UiKit.wrapped("Your purse could not cover the week's room and board: %d copper short. %d copper is owed in all. Pay it at the strongbox in your room." % [
				int(notice["short"]), int(notice["arrears"])], UiKit.INK))
		"appointment":
			# The letter that opens the tutorial week: who the clerk is,
			# and who is waiting to show them the desk.
			add_heading(str(notice["title"]))
			for line: Variant in notice["lines"]:
				var paragraph := UiKit.wrapped(str(line), UiKit.INK)
				paragraph.add_to_group(Page.FLOWS)
				body.add_child(paragraph)
		"page":
			# A plain page: something on the wall or under the desk read
			# close (the calendar, the slate, the cash box, the pouch).
			add_heading(str(notice["title"]))
			for line: Variant in notice["lines"]:
				body.add_child(UiKit.wrapped(str(line), UiKit.INK))
		"chartered":
			add_heading("Chartered: %s" % notice["name"])
			body.add_child(UiKit.wrapped("%s passed the party exam and are chartered at %s as %s. Their name is on the board, and the dispatch form calls them over in one click." % [
				", ".join(PackedStringArray(notice["members"])), notice["rank"], notice["name"]], UiKit.INK))
	open()


## Shows one of the papers kept in the morning tray, `index` of `count`
## (oldest first). With more than one kept, two lines at the foot turn to
## the earlier and the later paper.
func show_kept(notice: Dictionary, index: int, count: int) -> void:
	show_notice(notice)
	if count < 2:
		return
	var which := UiKit.label("Kept paper %d of %d" % [index + 1, count], UiKit.INK_FAINT, SMALL_PRINT)
	which.name = "KeptCount"
	which.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var earlier := UiKit.button("Earlier paper", "KeptEarlier")
	earlier.disabled = index <= 0
	earlier.pressed.connect(func() -> void: kept_turned.emit(-1))
	var later := UiKit.button("Later paper", "KeptLater")
	later.disabled = index >= count - 1
	later.pressed.connect(func() -> void: kept_turned.emit(1))
	# One line at the foot, so the page keeps its room.
	var row := add_buttons([earlier, later])
	row.add_child(which)
	row.move_child(which, 0)


func _week(week: Dictionary) -> void:
	add_heading("Month %d, week %d summary" % [week["month"], week["week_of_month"]])
	var met: bool = week["quota_met"]
	body.add_child(UiKit.label("Quests completed: %d of %d. %s" % [
		week["completed"], week["quota"], "Quota met." if met else "Quota missed."],
		UiKit.INK if met else UiKit.INK_WARN, UiKit.TITLE_SIZE))
	# In two blocks, so the second can go over the page when the paper has a
	# foot (a kept paper read again from the tray).
	var rows: Array = [
		["Failed", week["failed"]],
		["Expired", week["expired"]],
		["Walked out", week["walked_out"]],
		["Signed up", week["signed"]],
		["Applicants lost", week["applicants_lost"]],
		["Left the guild", week.get("departures", 0)],
		["Injuries", week["injuries"]],
		["Deaths", week["deaths"]],
		["Complaints", week["complaints"]],
		["Rescued", week.get("rescued", 0)],
		["Desk earnings", "%d copper" % week["desk_earnings"]],
		["Desk spending", "%d copper" % week["desk_spending"]],
		["Sold to traders", "%d copper" % week.get("sales", 0)],
		["Bought for the armoury", "%d copper" % week.get("purchases", 0)],
	]
	for part: Array in [rows.slice(0, 7), rows.slice(7)]:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 30)
		grid.add_theme_constant_override("v_separation", 0)
		for row: Array in part:
			var printed := UiKit.label(str(row[0]), UiKit.INK_FAINT)
			printed.custom_minimum_size = Vector2(210, 0)
			grid.add_child(printed)
			grid.add_child(UiKit.label(str(row[1])))
		body.add_child(grid)


func _month(month: Dictionary) -> void:
	add_heading("Month %d summary" % month["month"])
	var weeks: Array = month["weeks"]
	body.add_child(UiKit.label("Weeks the quota was met: %d of %d" % [month["weeks_quota_met"], weeks.size()],
		UiKit.INK, UiKit.TITLE_SIZE))

	var names := ["Done", "Failed", "Expired", "Walked out", "Hurt", "Dead", "Complaints", "Rescued", "Left", "Earned", "Spent",
		"Sold", "Bought"]
	var keys := ["completed", "failed", "expired", "walked_out", "injuries", "deaths", "complaints", "rescued", "departures",
		"desk_earnings", "desk_spending", "sales", "purchases"]
	for week: Dictionary in weeks:
		body.add_child(_figures("Week %d" % week["week_of_month"], names, keys, week, UiKit.INK if week["quota_met"] else UiKit.INK_WARN))
	body.add_child(_figures("Total", names, keys, month["totals"], UiKit.INK))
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
	var town: Dictionary = month.get("repute", {})
	if not town.is_empty():
		body.add_child(UiKit.label("%s: %s" % [town["name"], town["words"]], UiKit.INK))
	_review(month.get("review", {}))


## The month's review (Career): each part's mark in words, the result, and
## what follows. Nothing for a month without one.
func _review(review: Dictionary) -> void:
	if review.is_empty():
		return
	var ink := {"good": UiKit.INK, "fair": UiKit.INK, "poor": UiKit.INK_WARN}
	body.add_child(UiKit.title(str(review["result_words"]), ink[review["result"]]))
	for part: Dictionary in review["parts"]:
		body.add_child(UiKit.wrapped("%s: %s" % [part["name"], part["words"]], ink[part["mark"]]))
	for line: String in review["follows"]:
		body.add_child(UiKit.wrapped(line))


func _campaign(campaign: Dictionary) -> void:
	add_heading("Campaign summary")
	body.add_child(UiKit.label("Weeks the quota was met: %d of %d" % [campaign["weeks_quota_met"], campaign["weeks"]],
		UiKit.INK, UiKit.TITLE_SIZE))
	var names := ["Completed", "Failed", "Expired", "Walked out", "Signed up", "Injuries", "Deaths", "Earned"]
	var keys := ["completed", "failed", "expired", "walked_out", "signed", "injuries", "deaths", "desk_earnings"]
	for month: Dictionary in campaign["months"]:
		body.add_child(_figures("Month %d" % month["month"], names, keys, month["totals"], UiKit.INK))
	body.add_child(_figures("Total", names, keys, campaign["totals"], UiKit.INK))
	body.add_child(UiKit.label("At the end the desk budget is %d copper and your purse holds %d copper." % [
		campaign["desk_budget"], campaign["purse"]], UiKit.INK_FAINT))


## A block of figures under a small heading: each figure's name in faint
## print with the figure beside it, two to a row.
func _figures(heading: String, names: Array, keys: Array, figures: Dictionary, ink: Color) -> Control:
	var block := UiKit.vbox(0)
	block.add_child(UiKit.title(heading, ink, 14))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 0)
	for i: int in range(keys.size()):
		var printed := UiKit.label(str(names[i]), UiKit.INK_FAINT, SMALL_PRINT)
		printed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(printed)
		grid.add_child(UiKit.label(str(figures.get(keys[i], 0)), UiKit.INK, SMALL_PRINT))
	block.add_child(grid)
	return block


func _departure(notice: Dictionary) -> void:
	add_heading("Left the guild")
	var why := "%s has packed up and left the guild." % notice["name"]
	if notice["reason"] == "story" and not str(notice.get("why", "")).is_empty():
		# Their story's words may already start with their name.
		var words := str(notice["why"])
		var first_name := str(notice["name"]).get_slice(" ", 0)
		why = words if words.begins_with(first_name) else "%s %s" % [notice["name"], words]
	elif notice["reason"] == "follows":
		why = "%s has left the guild. With %s gone, there was nothing to keep them here." % [notice["name"], notice["follows"]]
	elif notice["reason"] == "grief":
		why = "%s has left the guild. Since %s died, there was nothing to keep them here." % [notice["name"], notice["follows"]]
	body.add_child(UiKit.wrapped(why, UiKit.INK))
	if not str(notice["line"]).is_empty():
		body.add_child(UiKit.wrapped("“%s”" % notice["line"], UiKit.INK_FAINT))


## A moment in someone's story: its title, and what was said.
func _story(notice: Dictionary) -> void:
	add_heading(str(notice["title"]) if not str(notice["title"]).is_empty() else str(notice["name"]))
	for line: Dictionary in notice["lines"]:
		if str(line["name"]).is_empty():
			body.add_child(UiKit.wrapped(str(line["text"]), UiKit.INK_FAINT))
		else:
			body.add_child(UiKit.wrapped("%s: “%s”" % [line["name"], line["text"]], UiKit.INK))


func _wedding(notice: Dictionary) -> void:
	add_heading("A wedding")
	var names: Array = notice["names"]
	body.add_child(UiKit.wrapped("%s and %s were married today, with the hall looking on." % [names[0], names[1]], UiKit.INK))
	var how := ""
	match str(notice["mode"]):
		"together":
			how = "They mean to go on working, and would sooner go out together."
		"never_split":
			how = "They have agreed that neither goes out without the other."
		"one_retires":
			how = "%s is hanging up their kit to keep house. The roster is one lighter, but they will still be about the hall." % notice["retires"]
	if not how.is_empty():
		body.add_child(UiKit.wrapped(how, UiKit.INK_FAINT))


func _rejoined(notice: Dictionary) -> void:
	add_heading("Back on the roster")
	body.add_child(UiKit.wrapped("%s has asked to be put back on the roster. With %s gone, keeping house is no life." % [
		notice["name"], notice["lost"]], UiKit.INK))


func _back_from_dead(notice: Dictionary) -> void:
	add_heading("Back from the dead")
	var paper := UiKit.vbox(0)
	var names := PackedStringArray(notice["names"])
	var who := names[0] if names.size() == 1 else "%s and %s" % [
		", ".join(names.slice(0, names.size() - 1)), names[names.size() - 1]]
	if bool(notice.get("theirs", false)):
		# Someone else's dead (R8): never on your caseload, so no back pay.
		paper.add_child(UiKit.wrapped(
			"%s walked into the hall. Another desk marked her dead years ago; she was never on your caseload, so this desk owes no back pay. She is on your roster now." % who,
			UiKit.INK))
	else:
		paper.add_child(UiKit.wrapped(
			"%s walked into the hall, back from \"%s\". You had marked them dead.\n\nThe desk pays %d copper in back pay." % [
				who, notice["quest_title"], notice["back_pay"]], UiKit.INK))
	body.add_child(paper)


func _died_in_town(notice: Dictionary) -> void:
	var exam := str(notice.get("exam", ""))
	if not exam.is_empty():
		add_heading("Died in an exam")
		body.add_child(UiKit.wrapped("%s died in %s." % [notice["name"], exam], UiKit.INK, UiKit.TITLE_SIZE))
		body.add_child(UiKit.label("They are off the roster.", UiKit.INK_FAINT))
		return
	add_heading("Died in the infirmary" if notice["in_bed"] else "Died in town")
	body.add_child(UiKit.wrapped("%s died of %s." % [notice["name"], notice["cause"]], UiKit.INK, UiKit.TITLE_SIZE))
	if not str(notice.get("last_words", "")).is_empty():
		body.add_child(UiKit.wrapped("Their last words: %s" % UiKit.speech(str(notice["last_words"])), UiKit.INK))
	if not str(notice.get("staff_line", "")).is_empty():
		body.add_child(UiKit.wrapped("%s: %s" % [StaffNames.short("infirmary_keeper"), UiKit.speech(str(notice["staff_line"]))], UiKit.INK_FAINT))
	body.add_child(UiKit.label("They are off the roster.", UiKit.INK_FAINT))



func _examiner_visit(notice: Dictionary) -> void:
	add_heading("The visiting examiner")
	var per_month := int(notice["days_in_month"])
	var first := (int(notice["start_day"]) - 1) % per_month + 1
	var last := (int(notice["end_day"]) - 1) % per_month + 1
	var when := "days %d to %d of month %d" % [first, last, notice["month"]]
	if first != int(notice["start_day"]):
		when += " (days %d to %d of the campaign)" % [notice["start_day"], notice["end_day"]]
	body.add_child(UiKit.wrapped("%s will hold the C, B and A exams on %s." % [notice["name"], when], UiKit.INK, UiKit.TITLE_SIZE))
	body.add_child(UiKit.wrapped("Nominate from an adventurer's file until day %d. She seats them by seniority, three a day, with the other desks' nominees. Anyone certified A may be petitioned for S." % notice["close_day"], UiKit.INK))


func _seat_list(notice: Dictionary) -> void:
	add_heading("The examiner's seat list")
	# A row a day, each a block of its own, so that seven full days run on to
	# the next page; the day is printed a set width, so the names line up.
	for row: Dictionary in notice["days"]:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 24)
		var day := UiKit.label("Day %d" % row["day"], UiKit.INK_FAINT)
		day.custom_minimum_size = Vector2(64, 0)
		grid.add_child(day)
		var names: Array = row["names"]
		var seated := UiKit.wrapped(", ".join(PackedStringArray(names)) if not names.is_empty() else "No one", UiKit.INK)
		seated.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(seated)
		add_block(grid)
	var waiting: Array = notice["waiting"]
	if not waiting.is_empty():
		body.add_child(UiKit.wrapped("Waiting for her next visit: %s." % ", ".join(PackedStringArray(waiting)), UiKit.INK_WARN))
	body.add_child(UiKit.label("Your candidates leave for the quarry on their day.", UiKit.INK_FAINT, UiKit.SMALL_SIZE))


func _exam_report(notice: Dictionary) -> void:
	add_heading("The examiner's report")
	InfirmaryDialog.add_report(self, notice["report"])


## A test report laid on the desk the morning after (R4.4): signed by the
## proctor, not sealed by the clerk. It is kept in their file under Reports.
func _test_report(notice: Dictionary) -> void:
	add_heading("A report from %s" % str((notice["report"] as Dictionary).get("by", "the proctor")))
	body.add_child(UiKit.wrapped("Left on the desk overnight. It is in %s's file under Reports." % notice["name"],
		UiKit.INK_FAINT, UiKit.SMALL_SIZE))
	InfirmaryDialog.add_report(self, notice["report"])
