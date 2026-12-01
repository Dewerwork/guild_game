class_name TestRun
extends RefCounted
## One run in one of the guild's rooms: an exam, an attribute test (kind
## "test", R4), a party drill (kind "drill") or the party exam ("party_exam",
## R6). It holds where it has got to, what happened in each round or
## step, and its own generator,
## seeded from the simulation seed and the run's id, so a run never moves
## the rolls of a quest (house rule 3).
##
## state: "booked" (not started), "running", "done" (finished, a result
## written), "called" (stopped before the end), or "away" (seated with the
## visiting examiner, played out and waiting to come home).

var id: int = 0
var kind: String = "exam"
## The exam's id in exams.json, its rank as a number, and its venue.
var def_id: String = ""
var rank: int = 0
var venue: String = "guild"
var day_booked: int = 0
## Ids of those sitting it. An exam has one.
var candidates: Array[String] = []
## Who runs it and who signs it: a staff id, or "clerk".
var proctor: String = ""
var signer: String = ""
## True if the clerk may make moves other than calling it.
var clerk_may_play: bool = false
## "clerk", or "self" for an exam someone asked for and pays for (D29).
var ordered_by: String = "clerk"
## "desk", or the id of whoever pays.
var paid_by: String = "desk"
## The part being sat, and rounds played in it so far, set and extra.
var part: int = 0
var in_part: int = 0
## Set rounds won in each part, and extra rounds won and played in each part.
var set_won: Array[int] = []
var extra_won: Array[int] = []
var extra_played: Array[int] = []
## Extra rounds a push has added, across the whole exam.
var extra_used: int = 0
## What happened, in order: {"part", "round", "label", "won", "harm", "note", "speaker", "line", "extra"},
## and for F3 "chance", "roll" and, for a lost round that could hurt, "harm_roll".
var log: Array[Dictionary] = []
var state: String = "booked"
## The worst harm so far: 0 none, 1 hurt, 2 badly hurt, 3 dead.
var worst_harm: int = 0
## Uids of the conditions the run gave its candidate.
var harm_uids: Array[int] = []
## True once the candidate has asked to stop.
var asked_to_stop: bool = false
## Who called it, if anyone: a staff id or "clerk".
var called_by: String = ""
## {"margin", "band", "passed", "reexam", "reasons", "part_margins"}.
var result: Dictionary = {}
var report: Dictionary = {}
## Away exams: the day they sat it, and the day they are back.
var seat_day: int = 0
var return_day: int = 0
## True once an away result has been applied at home.
var settled: bool = false
## True once the clerk has argued the result.
var argued: bool = false
## Attribute tests (R4): the attribute, the format now played (def_id is the
## format booked), the next step on the ladder, changes of tack, the formats
## played, the questions asked, and the morning the report reaches the desk.
var attribute: String = ""
var format_id: String = ""
var step: int = 0
var tacks: int = 0
var formats_used: Array[String] = []
var asked: Array[String] = []
var report_day: int = 0
var report_sent: bool = false
## Drills and the party exam (R6): {"present": [ids still in it], "twists":
## [twist ids set off], "pulled": {role: id}, "incidents": [{"kind", "a",
## "b", "beat", "words"}], "rushed": bool}.
var drill: Dictionary = {}
var rng := RandomNumberGenerator.new()


func candidate() -> String:
	return candidates[0] if not candidates.is_empty() else ""


func is_open() -> bool:
	return state == "booked" or state == "running"


func snapshot() -> Dictionary:
	return {
		"id": id,
		"kind": kind,
		"def_id": def_id,
		"rank": rank,
		"venue": venue,
		"day_booked": day_booked,
		"candidates": candidates.duplicate(),
		"proctor": proctor,
		"signer": signer,
		"clerk_may_play": clerk_may_play,
		"ordered_by": ordered_by,
		"paid_by": paid_by,
		"part": part,
		"in_part": in_part,
		"set_won": set_won.duplicate(),
		"extra_won": extra_won.duplicate(),
		"extra_played": extra_played.duplicate(),
		"extra_used": extra_used,
		"log": log.duplicate(true),
		"state": state,
		"worst_harm": worst_harm,
		"harm_uids": harm_uids.duplicate(),
		"asked_to_stop": asked_to_stop,
		"called_by": called_by,
		"result": result.duplicate(true),
		"report": report.duplicate(true),
		"seat_day": seat_day,
		"return_day": return_day,
		"settled": settled,
		"argued": argued,
		"attribute": attribute,
		"format_id": format_id,
		"step": step,
		"tacks": tacks,
		"formats_used": formats_used.duplicate(),
		"asked": asked.duplicate(),
		"report_day": report_day,
		"report_sent": report_sent,
		"drill": drill.duplicate(true),
		"rng_state": str(rng.state),
	}
