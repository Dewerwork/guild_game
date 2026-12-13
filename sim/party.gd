class_name Party
extends RefCounted
## A group sent out on one quest. Its outcome is decided, in secret, the
## moment the dispatch form is stamped.

enum State { AWAY, WAITING_DEBRIEF, DEBRIEFED }

const KIND_QUEST := "quest"
const KIND_NEWS := "news"
const KIND_RESCUE := "rescue"

var id: int = 0
## "quest" for a party sent on a quest; "news" or "rescue" for one sent after
## another party (the target).
var kind: String = KIND_QUEST
var target_party_id: int = 0
var quest_id: String = ""
var member_ids: Array[String] = []
var depart_day: int = 0
## The only return date the player sees.
var expected_return_day: int = 0
## The real return date. Meaningless when returns is false.
var return_day: int = 0
var returns: bool = true
## Work days after the tier's multiplier.
var work_days: int = 0
var fit: Dictionary = {}
var roll: int = 0
var margin: int = 0
var tier: Dictionary = {}
## Adventurer id -> one of the Outcome.FATE_* values.
var fates: Dictionary = {}
var state: State = State.AWAY
var marked_missing: bool = false
var marked_dead: bool = false
## True once the quest's outcome has been settled without a debrief (the
## party was marked dead). A later debrief then changes nothing about the quest.
var quest_settled: bool = false
var report: Dictionary = {}
## Everyone's talents, combined when the party set out. See Talents.combine().
var talents: Dictionary = {}
## The id of whoever would not let the party turn back from a Retreat, or "".
var pressed_on_by: String = ""
## Each time a talent spared someone harm on the way: {"holder": id, "spared":
## id, "life": true if it saved a life}. Recorded as the harm is drawn.
var spared: Array[Dictionary] = []

# --- The road (quest resolution, Q2) ------------------------------------------------
## Each layer of the trip they reached, in order, as Resolver gave it: the
## road out, the work, the road home. Empty for a trip of one roll.
var layers: Array[Dictionary] = []
## The road taken, a road id, or "" for none.
var road_id: String = ""
## Member id -> the item id they carry from the armoury (B46).
var carried: Dictionary = {}
## False if the road turned them back before the work (B47).
var reached_work: bool = true
## True if the way home went badly enough that the loot was lost.
var loot_lost: bool = false
## Member id -> the tags of the layer where their worst harm happened, for the
## conditions they bring home.
var harm_tags: Dictionary = {}
## Member id -> fatigue gained on a hard road, added when they are home.
var road_fatigue: Dictionary = {}
## With medicine on (Q6), what the party did for its own: Medicine.result's
## {"treated", "dressed", "herbs", "used", "on_arrival"}, with the work of
## what waited for arrival (an antidote, a remedy) added then. The dispatch record of what was used (MED-9). Empty
## with medicine off.
var medicine: Dictionary = {}
## The routes (regional map M2): the plan the clerk gave them there and home,
## as cells [[x, y], ...], and its days on the desk's reckoning {"out",
## "back"}; whether that plan was the party's own, taken at the counter; the
## routes they really take, and whether they kept to the plan. Empty with
## routes off, or for a job with no place on the map.
var route_out: Array = []
var route_back: Array = []
var route_days: Dictionary = {}
var route_theirs: bool = false
var taken_out: Array = []
var taken_back: Array = []
var route_kept: bool = true
## The trip the party really walked (regional map M3, DAY-5): Navigation's
## record, out and home, cell by cell. Never shown (FIX-3).
var trip: Dictionary = {}
## With the dispatch puzzle on (K1), the slip as the party met it: "seen",
## each line covered as the clerk's file had them when they set out, and its
## "gauge" (Cover.gauge), for the debrief to set against the truth; and
## "rolled", each line as the truth covered and rolled it (never shown).
## Empty with the puzzle off.
var puzzle: Dictionary = {}
## The day word comes from the client that the job is done, for a party that
## did it and never came home (LAY-9), or 0.
var word_day: int = 0
## True once that word has come and the quest has been paid for.
var word_paid: bool = false

# --- Kit and loot ------------------------------------------------------------------
## Item ids of everything the party carried: gear lent and consumables handed out.
var kit: Array[String] = []
## Armoury uids of the gear lent, which comes back with the party.
var gear_uids: Array[int] = []
## Item ids of what they brought back, settled at the debrief.
var loot: Array[String] = []
## What they ask the guild for their loot, in copper.
var loot_price: int = 0
## The day the loot is on offer. After that day they sell it elsewhere.
var loot_day: int = 0
var loot_bought: bool = false
## How many steps of harm the kit's soak took off.
var soaked: int = 0
## The state of each piece of loot, in loot's order: "worn", "sound" or "fine". Hidden.
var loot_wear: Array[String] = []
## What the seller says of each piece's state. An honest seller says the
## truth; another calls worn pieces sound.
var loot_said: Array[String] = []
## True once the seller has told the clerk what state the haul is in.
var loot_told: bool = false
## Indices into loot of the pieces the clerk has ticked.
var loot_picks: Array[int] = []
## The price they named for the ticked pieces, once named; 0 before.
var loot_opening: int = 0
var loot_declined: bool = false
## True once a sale turned down has been taken to heart.
var loot_settled: bool = false
## The haggle over the loot, once they have named their price.
var bargain: Bargain = null

# --- The debrief talk ----------------------------------------------------------------
## Who speaks for the party, and who sells its loot. Settled at the debrief.
var lead_id: String = ""
var seller_id: String = ""
## Survivor id -> how they did, judged at the debrief: "carried", "held",
## "struggled" or "froze". Hidden; the party's words may shade it.
var member_bands: Dictionary = {}
## Survivor id -> their true rank against the rank on file: "above", "below" or "same". Hidden.
var file_gaps: Dictionary = {}
## Member id -> the band someone said they did, once asked.
var said_bands: Dictionary = {}
## Lines the clerk noted down during the debrief.
var debrief_notes: Array[String] = []

# --- Searches ----------------------------------------------------------------------
## For a news run or rescue: what it found and did, decided when it was sent and
## told at its debrief.
var finding: Dictionary = {}
## For a party searched for: what the desk has heard, once a search has reported.
var news: String = ""
## Ids the desk knows died, from a search's report.
var known_dead_ids: Array[String] = []
## The day a search said they would be back, or 0.
var known_return_day: int = 0
## True once a search found nobody alive. The party can then be marked dead at once.
var confirmed_lost: bool = false
## True once anyone has been sent after this party.
var searched: bool = false
## Ids a rescue saved from dying.
var rescued_ids: Array[String] = []

# --- The infirmary -----------------------------------------------------------------
## Members the clerk signed fit over Sister Thole's advice.
var overruled_ids: Array[String] = []
## Overruled member id -> what their conditions took off the fit when they set out.
var overrule_fit: Dictionary = {}
## Members Sister Thole had signed fit since they last went out.
var cleared_ids: Array[String] = []
## Member id -> how many ranks above their file the quest was rated (EXM-18).
var above_file_by: Dictionary = {}


## The outcome's name for the screen: the road tier's for a trip that ended on
## the road ("Turned back"), the main tier's otherwise (B47).
func outcome_name() -> String:
	return str(tier.get("road_tier_name", tier.get("name", "")))


func survivor_ids() -> Array[String]:
	var out: Array[String] = []
	for member_id: String in member_ids:
		if fates.get(member_id, Outcome.FATE_NONE) != Outcome.FATE_DEAD:
			out.append(member_id)
	return out


## Listed in the tracking book: still out, and not yet marked dead.
func in_tracking_book() -> bool:
	return state == State.AWAY and not marked_dead


func is_search() -> bool:
	return kind != KIND_QUEST


func is_overdue(day: int) -> bool:
	return state == State.AWAY and day > expected_return_day


func days_overdue(day: int) -> int:
	return maxi(0, day - expected_return_day)


func status_name(day: int) -> String:
	if marked_missing:
		return "Missing"
	if is_overdue(day):
		return "Overdue"
	return "Away"


## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"id": "meta", "kind": "now", "target_party_id": "now", "quest_id": "now", "member_ids": "now", "depart_day": "then",
	"expected_return_day": "clerk", "return_day": "now", "returns": "now", "work_days": "now", "fit": "then",
	"roll": "then", "margin": "then", "tier": "then", "fates": "then", "state": "now", "marked_missing": "clerk",
	"marked_dead": "clerk", "quest_settled": "now", "report": "clerk", "talents": "then", "pressed_on_by": "then",
	"spared": "then", "kit": "now", "gear_uids": "now", "loot": "now", "loot_price": "now", "loot_day": "then",
	"loot_bought": "now", "soaked": "then", "loot_wear": "then", "loot_said": "clerk", "loot_told": "temporary",
	"loot_picks": "temporary", "loot_opening": "temporary", "loot_declined": "temporary", "loot_settled": "now",
	"bargain": "holds", "lead_id": "temporary", "seller_id": "temporary", "member_bands": "then", "file_gaps": "then",
	"said_bands": "clerk", "debrief_notes": "clerk", "finding": "then", "news": "clerk", "known_dead_ids": "clerk",
	"known_return_day": "clerk", "confirmed_lost": "clerk", "searched": "clerk", "rescued_ids": "then",
	"overruled_ids": "clerk", "overrule_fit": "then", "cleared_ids": "clerk", "above_file_by": "then",
	"layers": "then", "road_id": "now", "carried": "now", "reached_work": "then", "loot_lost": "then",
	"harm_tags": "then", "road_fatigue": "then", "word_day": "now", "word_paid": "now",
	"medicine": "then", "route_out": "clerk", "route_back": "clerk", "route_days": "clerk", "route_theirs": "clerk",
	"taken_out": "then", "taken_back": "then", "route_kept": "then", "trip": "then", "puzzle": "then",
}
## Variables whose records mix two kinds, and what they mix. They are split
## when knowledge is built (architecture, phase 5).
const MIXED := {
	"fates": "decided when they leave, true only once they are back",
	"state": "the truth of where they are, on one object with the tracking book and the debrief sheet",
}
## The variables that hold other objects (SaveState).
const SAVE_OBJECTS := {"bargain": "Bargain"}


func snapshot() -> Dictionary:
	return SaveState.write(self)
