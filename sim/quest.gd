class_name Quest
extends RefCounted
## One quest, from the morning its slip lands in the intake tray.

enum Status { IN_TRAY, POSTED, AWAY, COMPLETED, FAILED, EXPIRED, REJECTED }

const STATUS_NAMES: Array[String] = ["In tray", "Posted", "Away", "Completed", "Failed", "Expired", "Rejected"]

var id: String = ""
var title: String = ""
var client_text: String = ""
var claimed_rank: int = 0
var true_rank: int = 0
var visible_tags: Array[String] = []
var hidden_hazards: Array[String] = []
var party_size: int = 0
var distance_days: int = 0
var work_days: int = 0
var reward: int = 0
## Days from arrival to the deadline, or -1 for no deadline.
var deadline_days: int = -1
var arrived_day: int = 0
var status: Status = Status.IN_TRAY
## The player's rating as a rank number, or 0 before it is rated.
var player_rating: int = 0
## True once a debrief has revealed the true rank and hidden hazards.
var debriefed: bool = false
var attempts: int = 0


static func from_def(def: Dictionary, data: GameData, day: int) -> Quest:
	var quest := Quest.new()
	quest.id = str(def["id"])
	quest.title = str(def["title"])
	quest.client_text = str(def["client_text"])
	quest.claimed_rank = data.rank_value(str(def["claimed_rank"]))
	quest.true_rank = data.rank_value(str(def["true_rank"]))
	quest.visible_tags.assign(def["visible_tags"])
	quest.hidden_hazards.assign(def["hidden_hazards"])
	quest.party_size = int(def["party_size"])
	quest.distance_days = int(def["distance_days"])
	quest.work_days = int(def["work_days"])
	quest.reward = int(def["reward"])
	var deadline: Variant = def.get("deadline_days")
	quest.deadline_days = -1 if deadline == null else int(deadline)
	quest.arrived_day = day
	return quest


func has_deadline() -> bool:
	return deadline_days >= 0


## The last day the quest can be done on, or -1 if it has no deadline.
func deadline_day() -> int:
	return arrived_day + deadline_days if has_deadline() else -1


func is_past_deadline(day: int) -> bool:
	return has_deadline() and day > deadline_day()


func status_name() -> String:
	return STATUS_NAMES[status]


func snapshot() -> Dictionary:
	return {
		"id": id,
		"status": status,
		"arrived_day": arrived_day,
		"player_rating": player_rating,
		"debriefed": debriefed,
		"attempts": attempts,
	}
