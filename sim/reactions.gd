class_name Reactions
extends RefCounted
## How loyalty, morale and the bond with the clerk move when something
## happens to an adventurer.
##
## The simulation names what happened, such as "paid" or "party_member_hurt".
## The adventurer's own sheet says how they take it, under "reactions"; anyone
## whose sheet says nothing takes it the way default_reactions in
## adventurers.json says. An entry is {"loyalty", "morale", "trust", "liking"},
## each a change and each optional, with "once": true if it only ever counts
## the first time.
##
## What the guild does to someone moves loyalty: whether they stay with the
## guild. What the clerk chose or said moves trust: whether they believe the
## clerk. Liking is how much they like the clerk as a person.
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
	# Asking for work, and sending money home.
	"request_granted", "refused_with_reason", "refused_no_reason", "sent_money_home_safely",
	# The armoury and loot.
	"given_kit", "loot_bought", "loot_haggled_hard", "loot_declined",
	# Going after a party, and coming back from the dead.
	"searched_for", "rescued", "rescue_saved_lives", "rescue_not_needed", "back_from_dead",
	"comrade_back_from_dead",
	# Sent out with someone dear, or apart from a partner.
	"sent_with_dear", "split_up",
	# The infirmary: signed fit over Sister Thole's advice, cared for at the
	# guild's cost, and a friend dying in town.
	"overrule_failed", "overrule_failed_party", "overrule_trusted", "cared_for", "friend_died_in_town",
	# Exams: a pass, a fail, and being stopped when they wanted to go on.
	"exam_passed", "exam_failed", "exam_called_against_wish",
	# Sent to the infirmary without asking (WAT-6, SOC-4): read through
	# temperament, as care or as distrust (see Simulation._react).
	"sent_to_infirmary_unasked",
	# Attribute tests (R4): tested often (WAT-6, SOC-4), read through
	# temperament as being sent to the infirmary unasked is; and a report
	# softened or kept on file rather than told straight (SOC-2), which
	# fires rating_explained.
	"tested_often", "reading_softened", "reading_kept",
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


## Events the ambitious feel more: a default reaction is scaled by ambition / 50.
const BY_AMBITION: Array[String] = ["exam_passed", "exam_failed"]

## Events about a friend's injury, which hit an empathetic adventurer harder.
const ABOUT_OTHERS: Array[String] = ["party_member_hurt", "party_member_badly_hurt", "friend_died_in_town"]
## Refusals, whose morale change lands by how much they trust the clerk.
const REFUSALS: Array[String] = ["refused_with_reason", "refused_no_reason"]
## The keys a reaction entry may have.
const ENTRY_KEYS: Array[String] = ["loyalty", "morale", "trust", "liking", "once"]
const NOTHING := {"loyalty": 0, "morale": 0, "trust": 0, "liking": 0}


## Applies the event to loyalty, morale, trust and liking, each kept between
## 0 and 100. options, all optional:
##   "empathy", "empathy_norm": a default reaction to a friend's injury is
##     scaled by empathy / empathy_norm. A sheet's own numbers are used as written.
##   "morale_cushion": percent taken off any morale loss.
##   "welcome_reason_at", "welcome_reason_morale": a refusal's morale change
##     is scaled by (100 - trust) / 50, so it lands softer the more they trust
##     the clerk; at trust of welcome_reason_at or more, a refusal with a reason
##     gives welcome_reason_morale instead.
## Returns the changes applied: {"loyalty", "morale", "trust", "liking"}.
static func fire(adventurer: Adventurer, event: String, defaults: Dictionary, options: Dictionary = {}) -> Dictionary:
	var entry := entry_for(adventurer, event, defaults)
	if entry.is_empty():
		return NOTHING.duplicate()
	var own: Variant = adventurer.sheet.get("reactions", {})
	var from_defaults := not (own is Dictionary and (own as Dictionary).has(event))
	if entry.get("once", false):
		if adventurer.fired_once.has(event):
			return NOTHING.duplicate()
		adventurer.fired_once.append(event)
	var morale_change := int(entry.get("morale", 0))
	var trust_change := int(entry.get("trust", 0))
	if from_defaults and (event == "sent_to_infirmary_unasked" or event == "tested_often"):
		# Care to the disciplined, distrust to the ambitious and wayward, and
		# nothing to anyone else.
		trust_change *= int(options.get("unasked_factor", 0))
	if morale_change < 0 and from_defaults and ABOUT_OTHERS.has(event) and int(options.get("empathy_norm", 0)) > 0:
		morale_change = roundi(float(morale_change) * float(options.get("empathy", 50)) / float(options["empathy_norm"]))
	if from_defaults and BY_AMBITION.has(event) and options.has("ambition"):
		morale_change = roundi(float(morale_change) * float(options["ambition"]) / 50.0)
	if REFUSALS.has(event):
		morale_change = refusal_morale(event, morale_change, adventurer.trust, options)
	var cushion := int(options.get("morale_cushion", 0))
	if morale_change < 0 and cushion > 0:
		morale_change = -floori(float(-morale_change * (100 - cushion)) / 100.0)
	var old := {"loyalty": adventurer.loyalty, "morale": adventurer.morale, "trust": adventurer.trust, "liking": adventurer.liking}
	adventurer.loyalty = clampi(adventurer.loyalty + int(entry.get("loyalty", 0)), 0, 100)
	adventurer.morale = clampi(adventurer.morale + morale_change, 0, 100)
	adventurer.trust = clampi(adventurer.trust + trust_change, 0, 100)
	adventurer.liking = clampi(adventurer.liking + int(entry.get("liking", 0)), 0, 100)
	return {
		"loyalty": adventurer.loyalty - int(old["loyalty"]),
		"morale": adventurer.morale - int(old["morale"]),
		"trust": adventurer.trust - int(old["trust"]),
		"liking": adventurer.liking - int(old["liking"]),
	}


## A refusal lands by trust: its morale change is scaled by (100 - trust) / 50,
## unchanged at trust 50, nothing at 100, doubled at 0. Someone who trusts the
## clerk enough takes a refusal with a reason as the clerk looking out for them.
static func refusal_morale(event: String, change: int, trust: int, options: Dictionary) -> int:
	var welcome_at := int(options.get("welcome_reason_at", 101))
	if event == "refused_with_reason" and trust >= welcome_at:
		return int(options.get("welcome_reason_morale", 0))
	return roundi(float(change) * float(100 - trust) / 50.0)


## Each morning, morale moves one step back toward where it settles.
static func drift(adventurer: Adventurer, step: int, settles_at: int) -> void:
	if adventurer.morale < settles_at:
		adventurer.morale = mini(adventurer.morale + step, settles_at)
	elif adventurer.morale > settles_at:
		adventurer.morale = maxi(adventurer.morale - step, settles_at)


## "high", "steady" or "low", by the thresholds in tuning.
static func morale_band(morale: int, tuning: Tuning) -> String:
	if morale >= tuning.get_int("morale.high_at"):
		return "high"
	if morale <= tuning.get_int("morale.low_at"):
		return "low"
	return "steady"
