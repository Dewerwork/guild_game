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
## Clients who left the desk before their quest was posted: out of patience, or tired of waiting.
var walked_out: int = 0
var earnings: int = 0
var spending: int = 0
## Adventurers who quit or left the guild.
var departures: int = 0
## People a rescue saved from dying.
var rescued: int = 0
## Copper in from tradespeople, and out to them and for loot. Also counted in earnings and spending.
var sales: int = 0
var purchases: int = 0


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
		"walked_out": walked_out,
		"desk_earnings": earnings,
		"desk_spending": spending,
		"departures": departures,
		"rescued": rescued,
		"sales": sales,
		"purchases": purchases,
	}
