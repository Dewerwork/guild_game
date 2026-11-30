class_name Reactions
extends RefCounted
## How loyalty and morale move when something happens to an adventurer.
##
## The simulation names what happened, such as "paid" or "party_member_hurt".
## The adventurer's own sheet says how they take it, under "reactions"; anyone
## whose sheet says nothing takes it the way default_reactions in
## adventurers.json says. An entry is {"loyalty": change, "morale": change},
## with "once": true if it only ever counts the first time.
##
## Some events name someone else after a colon: "paired_with:maren_voss" is
## being sent out in the same party as Maren Voss.

## Every event the simulation fires, or will fire once later systems arrive.
const EVENTS: Array[String] = [
	# At the sign-up desk, when they are signed.
	"signed", "rated_below_claim", "rated_above_claim", "rating_explained", "filed_other_class",
	# Sent out.
	"dispatched_on_dread", "paired_with",
	# Back and debriefed.
	"first_completed_quest", "paid", "paid_less_than_slip", "hurt", "party_member_hurt",
	"party_member_badly_hurt", "found_dread",
	# At the counter: what they asked for, and what you did about it.
	"refused_with_reason", "refused_no_reason", "given_work", "request_ignored", "brushed_off",
	"heard_out", "talked_round", "idle",
	# The armoury and loot.
	"given_kit", "loot_bought",
	# Going after a party, and coming back from the dead.
	"searched_for", "rescued", "rescue_saved_lives", "rescue_not_needed", "back_from_dead",
	"comrade_back_from_dead",
	# Later: sending money home.
	"sent_money_home_safely",
]
## Events that take the id of another adventurer after a colon.
const NAMES_SOMEONE: Array[String] = ["paired_with"]


static func base_name(event: String) -> String:
	return event.get_slice(":", 0)


## True if the simulation knows the event. "paired_with" needs someone named.
static func is_known(event: String) -> bool:
	var base := base_name(event)
	if not EVENTS.has(base):
		return false
	return NAMES_SOMEONE.has(base) == event.contains(":")


## The entry that says how this adventurer takes the event, or {} if nothing changes.
static func entry_for(adventurer: Adventurer, event: String, defaults: Dictionary) -> Dictionary:
	var own: Variant = adventurer.sheet.get("reactions", {})
	if own is Dictionary and (own as Dictionary).get(event) is Dictionary:
		return own[event]
	if defaults.get(event) is Dictionary:
		return defaults[event]
	return {}


## Applies the event to loyalty and morale, each kept between 0 and 100.
## Returns the changes applied: {"loyalty": int, "morale": int}.
static func fire(adventurer: Adventurer, event: String, defaults: Dictionary) -> Dictionary:
	var entry := entry_for(adventurer, event, defaults)
	if entry.is_empty():
		return {"loyalty": 0, "morale": 0}
	if entry.get("once", false):
		if adventurer.fired_once.has(event):
			return {"loyalty": 0, "morale": 0}
		adventurer.fired_once.append(event)
	var old_loyalty := adventurer.loyalty
	var old_morale := adventurer.morale
	adventurer.loyalty = clampi(adventurer.loyalty + int(entry.get("loyalty", 0)), 0, 100)
	adventurer.morale = clampi(adventurer.morale + int(entry.get("morale", 0)), 0, 100)
	return {"loyalty": adventurer.loyalty - old_loyalty, "morale": adventurer.morale - old_morale}


## Each morning, morale moves one step back toward where it usually sits.
static func drift(adventurer: Adventurer, step: int) -> void:
	if adventurer.morale < adventurer.morale_base:
		adventurer.morale = mini(adventurer.morale + step, adventurer.morale_base)
	elif adventurer.morale > adventurer.morale_base:
		adventurer.morale = maxi(adventurer.morale - step, adventurer.morale_base)


## "high", "steady" or "low", by the thresholds in tuning.
static func morale_band(morale: int, tuning: Tuning) -> String:
	if morale >= tuning.get_int("morale.high_at"):
		return "high"
	if morale <= tuning.get_int("morale.low_at"):
		return "low"
	return "steady"
