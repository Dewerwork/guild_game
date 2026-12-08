class_name WeekStats
extends RefCounted
## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"week": "meta", "month": "meta", "week_of_month": "meta", "completed": "derived", "failed": "derived",
	"expired": "derived", "injuries": "derived", "deaths": "derived", "complaints": "derived", "walked_out": "derived",
	"signed": "derived", "applicants_lost": "derived", "departures": "derived", "earnings": "derived",
	"spending": "derived", "rescued": "derived", "sales": "derived", "purchases": "derived",
}

## The running figures for one week, shown in its summary.

## The week's number across the campaign.
var week: int = 0
var month: int = 1
## 1 for the first week of its month.
var week_of_month: int = 1
var completed: int = 0
var failed: int = 0
var expired: int = 0
var injuries: int = 0
var deaths: int = 0
var complaints: int = 0
## Clients who left the desk before their quest was posted: out of patience, or tired of waiting.
var walked_out: int = 0
## Applicants signed onto the roster.
var signed: int = 0
## Applicants who left the desk without signing: out of patience, tired of waiting, or turned away.
var applicants_lost: int = 0
## Adventurers who left the guild: loyalty run out, or following someone gone.
var departures: int = 0
var earnings: int = 0
var spending: int = 0
## People a rescue saved from dying.
var rescued: int = 0
## Copper in from tradespeople, and out to them and for loot. Also counted in earnings and spending.
var sales: int = 0
var purchases: int = 0


func _init(number: int, month_number: int = 1, number_in_month: int = 0) -> void:
	week = number
	month = month_number
	week_of_month = number_in_month if number_in_month > 0 else number


func snapshot() -> Dictionary:
	return SaveState.write(self)


## The week's figures for its summary, with the quota and whether it was met.
func to_dict(quota: int) -> Dictionary:
	return {
		"week": week,
		"month": month,
		"week_of_month": week_of_month,
		"completed": completed,
		"quota": quota,
		"quota_met": completed >= quota,
		"failed": failed,
		"expired": expired,
		"injuries": injuries,
		"deaths": deaths,
		"complaints": complaints,
		"walked_out": walked_out,
		"signed": signed,
		"applicants_lost": applicants_lost,
		"departures": departures,
		"desk_earnings": earnings,
		"desk_spending": spending,
		"rescued": rescued,
		"sales": sales,
		"purchases": purchases,
	}
