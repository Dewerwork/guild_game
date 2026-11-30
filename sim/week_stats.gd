class_name WeekStats
extends RefCounted
## The running figures for one week, shown in its summary.

var week: int = 0
var completed: int = 0
var failed: int = 0
var expired: int = 0
var injuries: int = 0
var deaths: int = 0
var complaints: int = 0
var earnings: int = 0
var spending: int = 0


func _init(number: int) -> void:
	week = number


func to_dict(quota: int) -> Dictionary:
	return {
		"week": week,
		"completed": completed,
		"quota": quota,
		"quota_met": completed >= quota,
		"failed": failed,
		"expired": expired,
		"injuries": injuries,
		"deaths": deaths,
		"complaints": complaints,
		"desk_earnings": earnings,
		"desk_spending": spending,
	}
