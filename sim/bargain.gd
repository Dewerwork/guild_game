class_name Bargain
extends RefCounted
## One haggle, after Potion Craft: a few rounds, each one a case put in words
## and then a strike on the bar.
##
## The clerk makes a case (an argument). How it lands with the other side
## (strong, fair, weak, or backfire, never shown) sets the zones on the bar:
## one narrow big zone and a couple of wide small ones, fewer and narrower the
## worse it lands. A needle sweeps the bar on screen, faster each round, and
## the clerk stops it. Stopping it in a zone wins terms; a miss, or a case
## that lands badly, tries their temper. When their temper runs out they stop
## haggling and go back to their first price.
##
## Terms are the percent in the guild's favour, from 0. What that means in
## copper is up to whoever runs the haggle: off a party's asking price for
## their loot, or off what you pay and onto what you are paid on a bill of sale.
## The other side never gives more than their hidden limit.
##
## The bar runs from 0 to BAR. The zones are drawn from a generator seeded
## from the haggle and the round, and a strike draws nothing, so a haggle
## replays exactly and never moves the simulation's main rolls.

const BAR := 1000
const STRENGTHS: Array[String] = ["strong", "fair", "weak", "backfire"]
const MOODS: Array[String] = ["Easy", "Prickly", "Fed up"]

const ARGUE := "argue"
const STRIKE := "strike"
const FINAL := "final"
const ACCEPTED := "accepted"
const DECLINED := "declined"

## Gap kept between zones, so two zones never read as one.
const ZONE_GAP := 20
const PLACING_TRIES := 20

## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"key": "meta", "rounds": "temporary", "strikes": "temporary", "phase": "temporary", "argument": "temporary",
	"terms": "temporary", "zones": "temporary", "last": "temporary", "last_at": "temporary", "walked": "temporary",
	"limit": "temporary", "temper": "temporary", "temper_start": "temporary", "strength": "temporary",
	"shrink_percent": "temporary", "seed_text": "meta",
}

var key: String = ""
## Strikes allowed, and taken so far.
var rounds: int = 3
var strikes: int = 0
## argue: waiting for a case; strike: the needle is sweeping; final: no more
## haggling, the terms stand until accepted or declined.
var phase: String = ARGUE
## The case made this round, by its id ("halfway", "guild"...).
var argument: String = ""
## Percent in the guild's favour.
var terms: int = 0
## [{"from", "to", "kind": "big" | "small"}], in thousandths of the bar, sorted.
var zones: Array[Dictionary] = []
## How the last strike went: "big", "small", "miss", "limit" (they will go no
## further) or "walked" (they lost patience), and where on the bar it landed.
var last: String = ""
var last_at: int = -1
var walked: bool = false

# Hidden: never shown on screen.
## The most terms they will give.
var limit: int = 0
var temper: int = 0
var temper_start: int = 0
## How this round's case landed.
var strength: String = ""
## Percent narrower their zones are, for a sharp haggler.
var shrink_percent: float = 0.0
var seed_text: String = ""


func _init(bargain_key: String = "", limit_terms: int = 0, starting_temper: int = 1, shrink: float = 0.0,
		seed_value: String = "", tuning: Tuning = null) -> void:
	key = bargain_key
	limit = maxi(0, limit_terms)
	temper = maxi(1, starting_temper)
	temper_start = temper
	shrink_percent = shrink
	seed_text = seed_value
	if tuning != null:
		rounds = tuning.get_int("bargain.rounds")


func is_open() -> bool:
	return phase == ARGUE or phase == STRIKE or phase == FINAL


## The clerk makes a case. how is how it lands: strong, fair, weak or backfire.
## A weak or backfiring case tries their temper; if it runs out they stop
## haggling. Otherwise the bar is laid out for a strike.
func argue(argument_id: String, how: String, tuning: Tuning) -> void:
	if phase != ARGUE:
		return
	argument = argument_id
	strength = how if STRENGTHS.has(how) else "fair"
	if strength == "weak" or strength == "backfire":
		temper -= tuning.get_int("bargain.temper_cost.%s" % strength)
	if temper <= 0:
		_walk()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%s:%d" % [seed_text, strikes]).hash()
	zones = layout(widths(strength, shrink_percent, tuning), tuning, rng)
	last = ""
	phase = STRIKE


## The clerk stops the needle at `at` (0 to BAR). Returns how it went: "big",
## "small", "miss", "limit" or "walked"; "" if no strike was due.
func strike(at: int, tuning: Tuning) -> String:
	if phase != STRIKE:
		return ""
	last_at = clampi(at, 0, BAR)
	strikes += 1
	var kind := zone_at(last_at)
	match kind:
		"big":
			terms += tuning.get_int("bargain.big_terms")
			last = "big"
		"small":
			terms += tuning.get_int("bargain.small_terms")
			last = "small"
		_:
			temper -= tuning.get_int("bargain.temper_cost.miss")
			last = "miss"
	if terms >= limit and kind != "":
		terms = limit
		last = "limit"
		phase = FINAL
	if temper <= 0:
		_walk()
	elif phase != FINAL:
		phase = FINAL if strikes >= rounds else ARGUE
	return last


## The terms are agreed. Only while the haggle is open.
func accept() -> bool:
	if not is_open():
		return false
	phase = ACCEPTED
	return true


## The clerk lets it go. Only while the haggle is open.
func decline() -> bool:
	if not is_open():
		return false
	phase = DECLINED
	return true


## The kind of zone at a point on the bar, or "" for none.
func zone_at(at: int) -> String:
	for zone: Dictionary in zones:
		if at >= int(zone["from"]) and at <= int(zone["to"]):
			return str(zone["kind"])
	return ""


## How their temper shows: Easy, Prickly, or Fed up.
func mood(tuning: Tuning) -> String:
	if walked or temper_start <= 0:
		return MOODS[2]
	var percent := 100.0 * float(temper) / float(temper_start)
	if percent >= tuning.get_float("bargain.easy_percent"):
		return MOODS[0]
	if percent >= tuning.get_float("bargain.prickly_percent"):
		return MOODS[1]
	return MOODS[2]


## How long the needle takes to cross the bar this round, in milliseconds.
## It gets faster each round.
func sweep_ms(tuning: Tuning) -> int:
	var ms := tuning.get_int("bargain.sweep_ms_start") + tuning.get_int("bargain.sweep_ms_per_round") * strikes
	return maxi(tuning.get_int("bargain.sweep_ms_min"), ms)


## What the screen may see: never the limit, the temper, or how a case landed.
func public_view(tuning: Tuning) -> Dictionary:
	return {
		"terms": terms,
		"rounds": rounds,
		"rounds_left": maxi(0, rounds - strikes),
		"phase": phase,
		"argument": argument,
		"zones": zones.duplicate(true),
		"last": last,
		"last_at": last_at,
		"walked": walked,
		"sweep_ms": sweep_ms(tuning),
		"mood": mood(tuning),
	}


func snapshot() -> Dictionary:
	return SaveState.write(self)


## They have had enough: no more haggling, and back to their first price.
func _walk() -> void:
	walked = true
	terms = 0
	last = "walked"
	phase = FINAL


## How wide the zones are for a case that landed this way, in thousandths of
## the bar, made narrower by shrink_percent: {"big", "small"}.
static func widths(how: String, shrink: float, tuning: Tuning) -> Dictionary:
	var scale := maxf(0.0, 100.0 - shrink) / 100.0
	var base := "bargain.zone_width.%s" % (how if STRENGTHS.has(how) else "fair")
	return {
		"big": maxi(0, roundi(tuning.get_float(base + ".big") * scale)),
		"small": maxi(0, roundi(tuning.get_float(base + ".small") * scale)),
	}


## Lays the zones out on the bar: the big ones first, then the small ones,
## each somewhere it does not touch another. A zone with no width is left out.
static func layout(sizes: Dictionary, tuning: Tuning, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var wanted: Array[Dictionary] = []
	for i: int in range(tuning.get_int("bargain.big_zones")):
		wanted.append({"kind": "big", "width": int(sizes["big"])})
	for i: int in range(tuning.get_int("bargain.small_zones")):
		wanted.append({"kind": "small", "width": int(sizes["small"])})
	for want: Dictionary in wanted:
		var width := int(want["width"])
		if width <= 0 or width >= BAR:
			continue
		for attempt: int in range(PLACING_TRIES):
			var from := rng.randi_range(0, BAR - width)
			var zone := {"from": from, "to": from + width, "kind": str(want["kind"])}
			if not _overlaps(zone, out):
				out.append(zone)
				break
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["from"]) < int(b["from"]))
	return out


static func _overlaps(zone: Dictionary, placed: Array[Dictionary]) -> bool:
	for other: Dictionary in placed:
		if int(zone["from"]) <= int(other["to"]) + ZONE_GAP and int(other["from"]) <= int(zone["to"]) + ZONE_GAP:
			return true
	return false


## The middle of the first zone of this kind, or -1. For tests and the random player.
func middle_of(kind: String) -> int:
	for zone: Dictionary in zones:
		if str(zone["kind"]) == kind:
			return int((int(zone["from"]) + int(zone["to"])) / 2.0)
	return -1


## A point on the bar in no zone, or -1 if the zones cover it all.
func gap() -> int:
	for at: int in range(0, BAR + 1, 5):
		if zone_at(at).is_empty():
			return at
	return -1
