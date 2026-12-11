class_name Calendar
extends RefCounted
## The campaign: months of days and weeks, and the time slots that stamped
## paperwork uses up.
##
## day counts from 1 across the whole campaign, so day 29 is the first day of
## month 2 in a 28-day month. Weeks are counted within each month and then
## numbered across the campaign, so a week never straddles two months.

## The seasons, as content names them (a quest's "season", for one), in the
## order they come. The campaign starts in spring (regional map MB3).
const SEASONS: Array[String] = ["spring", "summer", "autumn", "winter"]
## Months in a season.
const MONTHS_PER_SEASON := 3

## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"day": "now", "slots_left": "now", "days_in_month": "content", "days_per_week": "content",
	"slots_per_day": "content", "months_in_campaign": "content",
}
## The variables a save leaves out, and why (SaveState).
const SAVE_SKIP := {"days_in_month": SaveState.SETTINGS, "days_per_week": SaveState.SETTINGS,
	"slots_per_day": SaveState.SETTINGS, "months_in_campaign": SaveState.SETTINGS}

var day: int = 1
var slots_left: int = 0
var days_in_month: int = 0
var days_per_week: int = 0
var slots_per_day: int = 0
## How many months the campaign lasts, or 0 for no end.
var months_in_campaign: int = 0


func _init(tuning: Tuning) -> void:
	days_in_month = tuning.get_int("calendar.days_in_month")
	days_per_week = tuning.get_int("calendar.days_per_week")
	slots_per_day = tuning.get_int("calendar.slots_per_day")
	months_in_campaign = tuning.get_int("calendar.months_in_campaign")
	slots_left = slots_per_day


func month() -> int:
	return floori(float(day - 1) / float(days_in_month)) + 1


## The season of a month of the campaign (regional map MB3): months 1 to 3
## are spring, 4 to 6 summer, 7 to 9 autumn, 10 to 12 winter, and round
## again. The window in the clerk's room shows the same.
static func season_of_month(month_number: int) -> String:
	return SEASONS[posmod(floori(float(month_number - 1) / float(MONTHS_PER_SEASON)), SEASONS.size())]


## Today's season.
func season() -> String:
	return season_of_month(month())


## The season on a day of the campaign.
func season_on(on_day: int) -> String:
	return season_of_month(floori(float(on_day - 1) / float(days_in_month)) + 1)


## 1 to days_in_month.
func day_of_month() -> int:
	return (day - 1) % days_in_month + 1


## 1 to weeks_in_month().
func week_of_month() -> int:
	return floori(float(day_of_month() - 1) / float(days_per_week)) + 1


## The week's number across the whole campaign, starting at 1.
func week() -> int:
	return (month() - 1) * weeks_in_month() + week_of_month()


## The week a day falls in, numbered as week() numbers them.
func week_on(on_day: int) -> int:
	var in_month := (on_day - 1) % days_in_month
	return floori(float(on_day - 1) / float(days_in_month)) * weeks_in_month() + floori(float(in_month) / float(days_per_week)) + 1


func day_of_week() -> int:
	return (day_of_month() - 1) % days_per_week + 1


func weeks_in_month() -> int:
	return ceili(float(days_in_month) / float(days_per_week))


## The month a campaign week falls in.
func month_of_week(week_number: int) -> int:
	return floori(float(week_number - 1) / float(weeks_in_month())) + 1


func is_week_end() -> bool:
	return day_of_month() % days_per_week == 0 or is_month_end()


func is_month_end() -> bool:
	return day_of_month() == days_in_month


## True on the last day of the last month. Never, for a campaign without an end.
func is_campaign_end() -> bool:
	return months_in_campaign > 0 and day >= months_in_campaign * days_in_month


## Uses up slots for a stamped action. Returns false, using nothing, if there
## are not enough left.
func spend(cost: int) -> bool:
	if slots_left < cost:
		return false
	slots_left -= cost
	return true


func advance() -> void:
	day += 1
	slots_left = slots_per_day
