class_name WorkRequest
extends RefCounted
## The context for an adventurer who has come to the desk asking for work, or
## to go out with someone next time, or not to. Runs data/dialog/work_request.json.
##
## Asking for work, they may name a quest on the board they would like, or ask
## to sit their next exam (EXM-7, EXM-8). The clerk gives them it, refuses
## with a reason, refuses without one, or promises work soon. Asking about
## someone, the clerk promises it (send_with or keep_apart), or refuses. The
## answer is written on the Adventurer (request_answer) for the Simulation to
## act on: a reaction, a promise, and for a yes, the dispatch form opened
## with them on it.

const SPEC := {
	"public": ["names_quest", "asks_exam", "kind", "kind_names_someone"],
	"private": ["has_own_line"],
	"effects": ["answer"],
	"lookups": ["name", "ask_work", "ask_with", "ask_not_with", "refused", "promised", "quest_title", "quest_rating",
		"exam_rank", "exam_name", "exam_cost", "person", "promise_words"],
	"public_lookups": ["quest_title", "quest_rating", "exam_rank", "exam_name", "exam_cost", "person", "promise_words"],
	"speakers": ["clerk", "adventurer"],
	"end_reasons": ["granted", "refused", "ignored"],
	"required_choices": ["grant", "refuse_reason", "refuse_curt"],
	"notes": false,
	"patience_costs": "",
}

## What the clerk may answer, as written on Adventurer.request_answer.
const ANSWERS: Array[String] = ["granted", "refused_with_reason", "refused_no_reason", "promised", "promised_soon"]
## What they came for.
const KINDS: Array[String] = ["work", "with", "not_with", "train", "unwell"]

var data: GameData
var adventurer: Adventurer
var conversation: Conversation
## The quest they asked for, or null. Gone from the board means they no longer ask.
var quest: Quest
## "work", "with", "not_with", "train" or "unwell".
var kind: String = "work"
## Whom a with or not_with request names, or null.
var person: Adventurer
## The clerk's words for the promise that fits, filled, or "".
var promise_words: String = ""
## The rank of the exam they asked to sit, or "".
var exam_rank: String = ""


func _init(game_data: GameData, who: Adventurer, talk: Conversation, wanted: Quest = null, request_kind: String = "work",
		other: Adventurer = null, offer: String = "", exam: String = "") -> void:
	data = game_data
	adventurer = who
	conversation = talk
	quest = wanted
	kind = request_kind
	person = other
	promise_words = offer
	exam_rank = exam


func spec() -> Dictionary:
	return SPEC


func speaker_name(role: String) -> String:
	return adventurer.name if role == "adventurer" else "You"


# --- Conditions --------------------------------------------------------------


func pred_names_quest(arg: Variant) -> bool:
	return (quest != null) == bool(arg)


func pred_kind(arg: Variant) -> bool:
	return kind == str(arg)


func pred_kind_names_someone(arg: Variant) -> bool:
	return (kind == "with" or kind == "not_with") == bool(arg)
func pred_asks_exam(arg: Variant) -> bool:
	return (not exam_rank.is_empty()) == bool(arg)


## {"has_own_line": "ask_work"}: true if their sheet has voice lines of their own for it.
func pred_has_own_line(arg: Variant) -> bool:
	return not adventurer.voice_lines(str(arg)).is_empty()


# --- Effects -------------------------------------------------------------------


## {"answer": "granted" | "refused_with_reason" | "refused_no_reason"}
func eff_answer(arg: Variant) -> void:
	adventurer.request_answer = str(arg)


# --- Values ------------------------------------------------------------------------


func lookup_name() -> String:
	return adventurer.name


func lookup_ask_work() -> Array:
	var own := adventurer.voice_lines("ask_work")
	return own if not own.is_empty() else data.default_voice.get("ask_work", [])


func lookup_refused() -> Array:
	var own := adventurer.voice_lines("refused")
	return own if not own.is_empty() else data.default_voice.get("refused", [])


func lookup_ask_with() -> Array:
	return _voice("ask_with")


func lookup_ask_not_with() -> Array:
	return _voice("ask_not_with")


## What they say to a promise.
func lookup_promised() -> Array:
	return _voice("promised")


func lookup_person() -> String:
	return HallTalk.short_name(person.name) if person != null else "them"


func lookup_promise_words() -> String:
	return promise_words


func _voice(key: String) -> Array:
	var own := adventurer.voice_lines(key)
	return own if not own.is_empty() else data.default_voice.get(key, [])


func lookup_quest_title() -> String:
	return quest.title if quest != null else ""


func lookup_quest_rating() -> String:
	return data.rank_letter(quest.player_rating) if quest != null and quest.player_rating > 0 else ""


func lookup_exam_rank() -> String:
	return exam_rank


func lookup_exam_name() -> String:
	return str(data.exam_for_rank(exam_rank).get("name", "")) if not exam_rank.is_empty() else ""


func lookup_exam_cost() -> String:
	return str(data.tuning.get_int("exams.cost.%s" % exam_rank)) if not exam_rank.is_empty() else ""

