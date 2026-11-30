class_name Calendar
extends RefCounted
## The month: days, weeks, and the time slots that stamped paperwork uses up.

var day: int = 1
var slots_left: int = 0
var days_in_month: int = 0
var days_per_week: int = 0
var slots_per_day: int = 0


func _init(tuning: Tuning) -> void:
	days_in_month = tuning.get_int("calendar.days_in_month")
	days_per_week = tuning.get_int("calendar.days_per_week")
	slots_per_day = tuning.get_int("calendar.slots_per_day")
	slots_left = slots_per_day


func week() -> int:
	return floori(float(day - 1) / float(days_per_week)) + 1


func day_of_week() -> int:
	return (day - 1) % days_per_week + 1


func weeks_in_month() -> int:
	return ceili(float(days_in_month) / float(days_per_week))


func is_week_end() -> bool:
	return day % days_per_week == 0


func is_last_day() -> bool:
	return day >= days_in_month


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
