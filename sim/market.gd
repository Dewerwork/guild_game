class_name Market
extends RefCounted
## Tradespeople and the prices they give.
##
## Each tradesperson has a standing with the guild, from 0 to 100, which the
## player never sees as a number. It shows in how they greet you (warm,
## friendly, cool, wary) and in their prices. What they pay for goods rises
## with standing, and what they charge falls, both in a straight line between
## the tuning's values at 0 and at 100. A tradesperson pays only for the
## categories they buy, at their own percentage of that price.

const ATTITUDES: Array[String] = ["warm", "friendly", "cool", "wary"]
const ATTITUDE_WORDS := {"warm": "Warm", "friendly": "Friendly", "cool": "Cool", "wary": "Wary"}
## The cases the clerk can make to a tradesperson when haggling over a bill.
const TRADE_ARGUMENTS: Array[String] = ["regular", "bulk", "elsewhere", "pressure", "halfway"]
## How a tradesperson haggles, for any field their entry in traders.json leaves
## out: how much they will put up with, the most they will give at standing 0
## (percent), how much they narrow the zones on the bar (percent), and the
## arguments they are soft on and hard on.
const BARGAIN_DEFAULTS := {"temper": 4, "limit_percent": 10, "shrink_percent": 0, "soft_on": [], "hard_on": []}


## One tradesperson's visit, and their standing, which lasts all month.
class Trader:
	extends RefCounted
	var id: String = ""
	var name: String = ""
	var trade: String = ""
	var standing: int = 0
	## True while they wait at the desk.
	var visiting: bool = false
	## The day of their current or last visit.
	var visit_day: int = 0
	## Bills signed this visit.
	var bills: int = 0
	## Their goods this visit: [{"uid": int, "item": String}].
	var stock: Array[Dictionary] = []
	## Furnishings for the clerk's own room this visit, by id (L7).
	var furnishings: Array[String] = []
	## The greeting they opened this visit with.
	var greeting: String = ""
	## The bill under discussion: stock uids to buy, armoury uids to sell.
	var bill_buys: Array[int] = []
	var bill_sells: Array[int] = []
	## The haggle over that bill, once the clerk has asked for better terms.
	var bargain: Bargain = null
	## True once a haggle has been had this visit: they haggle once a visit.
	var haggled: bool = false
	## True once walking out of a haggle has been taken to heart.
	var walk_noted: bool = false

	func snapshot() -> Dictionary:
		return {
			"id": id,
			"standing": standing,
			"visiting": visiting,
			"visit_day": visit_day,
			"bills": bills,
			"stock": stock.duplicate(true),
			"furnishings": furnishings.duplicate(),
			"greeting": greeting,
			"bill_buys": bill_buys.duplicate(),
			"bill_sells": bill_sells.duplicate(),
			"bargain": bargain.snapshot() if bargain != null else {},
			"haggled": haggled,
			"walk_noted": walk_noted,
		}


static func attitude(standing: int, tuning: Tuning) -> String:
	if standing >= tuning.get_int("trade.warm_from"):
		return "warm"
	if standing >= tuning.get_int("trade.friendly_from"):
		return "friendly"
	if standing >= tuning.get_int("trade.cool_from"):
		return "cool"
	return "wary"


## What a tradesperson charges for an item, in copper.
static func charge(item: Dictionary, standing: int, tuning: Tuning) -> int:
	var percent := _between(tuning.get_float("trade.charge_percent_at_0"), tuning.get_float("trade.charge_percent_at_100"), standing)
	return maxi(1, SimMath.round_half_up(float(item["value"]) * percent / 100.0))


## What a tradesperson pays for an item, in copper, or 0 if they do not buy its category.
## wear_percent is what the piece is worth against a sound one (worn goods fetch less).
static func pays(item: Dictionary, trader_def: Dictionary, standing: int, tuning: Tuning, wear_percent: float = 100.0) -> int:
	var category_percent := float((trader_def.get("buys", {}) as Dictionary).get(str(item["category"]), 0))
	if category_percent <= 0.0:
		return 0
	var percent := _between(tuning.get_float("trade.pay_percent_at_0"), tuning.get_float("trade.pay_percent_at_100"), standing)
	return maxi(1, SimMath.round_half_up(float(item["value"]) * wear_percent / 100.0 * percent / 100.0 * category_percent / 100.0))


## What an adventurer asks the guild for an item they brought back. wear_percent
## is what they say the piece is worth against a sound one; extra_percent is
## added to the asking percentage (a grasping seller asks more).
static func asking_price(item: Dictionary, tuning: Tuning, wear_percent: float = 100.0, extra_percent: float = 0.0) -> int:
	var percent := maxf(1.0, tuning.get_float("loot.asking_percent") + extra_percent)
	return maxi(1, SimMath.round_half_up(float(item["value"]) * wear_percent / 100.0 * percent / 100.0))


## What a piece in this state (worn, sound, fine) is worth against a sound one, in percent.
static func wear_value(wear: String, tuning: Tuning) -> float:
	var path := "loot.wear_value_percent.%s" % (wear if not wear.is_empty() else "sound")
	return tuning.get_float(path) if tuning.has(path) else 100.0


## How much a signed bill lifts standing: a little for any deal, more for a big one.
static func standing_for_bill(total_copper: int, tuning: Tuning) -> int:
	var lift := tuning.get_int("trade.standing_per_bill") + int(total_copper / 50.0) * tuning.get_int("trade.standing_per_50_copper")
	return mini(lift, tuning.get_int("trade.standing_most_per_bill"))


## A tradesperson's way of haggling: their bargain profile with the defaults filled in.
static func bargain_profile(trader_def: Dictionary) -> Dictionary:
	var out := BARGAIN_DEFAULTS.duplicate(true)
	var own: Variant = trader_def.get("bargain", {})
	if own is Dictionary:
		out.merge(own, true)
	return out


static func _between(at_0: float, at_100: float, standing: int) -> float:
	return at_0 + (at_100 - at_0) * float(clampi(standing, 0, 100)) / 100.0
