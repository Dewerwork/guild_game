class_name TradeTalk
extends RefCounted
## The context for talking terms with a visiting tradesperson. Runs
## data/dialog/trade_talk.json.
##
## They greet the clerk. Once the clerk has ticked a bill, they can ask for
## better terms, once a visit: a haggle (see Bargain) over the whole bill,
## where each percent of terms won comes off what the guild pays and onto what
## it is paid. Each tradesperson haggles their own way (their bargain profile
## in traders.json): their temper, how far they will go, how sharp they are,
## and the cases they are soft or hard on. Signing the bill is still the
## stamped action; agreeing terms only fixes what the bill will say.
##
## After their greeting they say what they heard of a road on the way
## (RoadNotes.from_trader), which the desk notes.
##
## It holds no state between calls. The bill and the haggle live on the Trader.

const SPEC := {
	"public": ["bill_set", "price_named", "haggle_phase", "bargain_open", "haggled_today"],
	"private": ["strength", "strike", "walked_off"],
	"effects": ["open_price", "argue", "accept_price", "decline_price"],
	"lookups": ["greeting", "rival", "price_words", "name", "road_talk"],
	"public_lookups": ["rival", "price_words"],
	"speakers": ["clerk", "trader", "narrator"],
	"end_reasons": ["left"],
	"required_choices": ["talk_price", "accept_price", "decline_price"],
	"notes": false,
	"patience_costs": "",
}

var data: GameData
var trader: Market.Trader
var conversation: Conversation
## What the ticked bill comes to at their prices: what the guild pays, and
## what it is paid.
var list_spend: int = 0
var list_earn: int = 0
## Seed for the haggle's bar.
var bargain_seed: String = ""
## What they say of a road they came by, after their greeting (RoadNotes,
## Q7): set when the visit opens, "" with the layers off.
var road_talk: String = ""


## setting may hold "list_spend", "list_earn" and "bargain_seed".
func _init(game_data: GameData, who: Market.Trader, talk: Conversation, setting: Dictionary = {}) -> void:
	data = game_data
	trader = who
	conversation = talk
	list_spend = int(setting.get("list_spend", 0))
	list_earn = int(setting.get("list_earn", 0))
	bargain_seed = str(setting.get("bargain_seed", ""))


func spec() -> Dictionary:
	return SPEC


func speaker_name(role: String) -> String:
	match role:
		"clerk":
			return "You"
		"trader":
			return trader.name if trader != null else ""
	return ""


# --- The terms -----------------------------------------------------------------------


## What the guild pays for a bill's goods at these terms (percent in its favour).
static func spend_at(spend: int, terms: int) -> int:
	return SimMath.round_half_up(float(spend) * float(100 - terms) / 100.0)


## What the guild is paid for a bill's goods at these terms.
static func earn_at(earn: int, terms: int) -> int:
	return SimMath.round_half_up(float(earn) * float(100 + terms) / 100.0)


## The most terms they will give: their own limit, and more the better they
## like the guild.
static func limit_for(who: Market.Trader, profile: Dictionary, tuning: Tuning) -> int:
	return int(profile["limit_percent"]) + floori(float(who.standing) * tuning.get_float("trade_bargain.limit_per_standing_point"))


## How a case lands with a tradesperson: "strong", "fair", "weak" or "backfire".
## Their profile's soft and hard spots come first.
static func strength_of(argument: String, who: Market.Trader, profile: Dictionary, bill_total: int, tuning: Tuning) -> String:
	if (profile["soft_on"] as Array).has(argument):
		return "strong"
	if (profile["hard_on"] as Array).has(argument):
		return "backfire"
	match argument:
		"regular":
			match Market.attitude(who.standing, tuning):
				"warm":
					return "strong"
				"friendly":
					return "fair"
				"cool":
					return "weak"
			return "backfire"
		"bulk":
			return "strong" if bill_total >= tuning.get_int("trade_bargain.bulk_at") else "weak"
		"halfway":
			return "fair"
	return "weak"


# --- Conditions ------------------------------------------------------------------------


## True once the clerk has ticked something on the bill.
func pred_bill_set(arg: Variant) -> bool:
	return (not trader.bill_buys.is_empty() or not trader.bill_sells.is_empty()) == bool(arg)


func pred_price_named(arg: Variant) -> bool:
	return (trader.bargain != null) == bool(arg)


## {"haggle_phase": "argue" | "strike" | "final"}
func pred_haggle_phase(arg: Variant) -> bool:
	return trader.bargain != null and trader.bargain.phase == str(arg)


## True while a haggle is under way and nothing has been agreed or let go.
func pred_bargain_open(arg: Variant) -> bool:
	return (trader.bargain != null and trader.bargain.is_open()) == bool(arg)


## True once they have haggled this visit. They haggle once a visit.
func pred_haggled_today(arg: Variant) -> bool:
	return trader.haggled == bool(arg)


func pred_strength(arg: Variant) -> bool:
	return trader.bargain != null and trader.bargain.strength == str(arg)


func pred_strike(arg: Variant) -> bool:
	return trader.bargain != null and trader.bargain.last == str(arg)


func pred_walked_off(arg: Variant) -> bool:
	return (trader.bargain != null and trader.bargain.walked) == bool(arg)


# --- Effects -------------------------------------------------------------------------


## The clerk asks for better terms on the ticked bill, and the haggle opens.
func eff_open_price(_arg: Variant) -> void:
	if trader.bargain != null or trader.haggled:
		return
	var profile := Market.bargain_profile(data.trader_def(trader.id))
	trader.haggled = true
	trader.bargain = Bargain.new(conversation.key if conversation != null else "",
		limit_for(trader, profile, data.tuning), int(profile["temper"]), float(profile["shrink_percent"]),
		bargain_seed, data.tuning)


## {"argue": argument}: the clerk makes a case for better terms.
func eff_argue(arg: Variant) -> void:
	if trader.bargain == null:
		return
	var argument := str(arg)
	var profile := Market.bargain_profile(data.trader_def(trader.id))
	trader.bargain.argue(argument, strength_of(argument, trader, profile, list_spend + list_earn, data.tuning), data.tuning)


## The clerk agrees the terms. The bill is written up at them when it is signed.
func eff_accept_price(_arg: Variant) -> void:
	if trader.bargain != null:
		trader.bargain.accept()


## The clerk lets the haggle go: the bill stands at their prices.
func eff_decline_price(_arg: Variant) -> void:
	if trader.bargain != null:
		trader.bargain.decline()


# --- Values ------------------------------------------------------------------------------


func lookup_greeting() -> String:
	return trader.greeting


func lookup_road_talk() -> String:
	return road_talk


func lookup_name() -> String:
	return trader.name


## Another tradesperson's trade, to hold up against this one's prices.
func lookup_rival() -> String:
	var index := -1
	for i: int in range(data.traders.size()):
		if str(data.traders[i]["id"]) == trader.id:
			index = i
	if data.traders.size() < 2:
		return "next stall along"
	return str(data.traders[(index + 1) % data.traders.size()]["trade"])


## What the bill comes to at the terms now, in words.
func lookup_price_words() -> String:
	var terms := trader.bargain.terms if trader.bargain != null else 0
	var parts: Array[String] = []
	if list_spend > 0:
		parts.append("%d copper for my goods" % spend_at(list_spend, terms))
	if list_earn > 0:
		parts.append("%d for yours" % earn_at(list_earn, terms))
	if parts.is_empty():
		return "nothing"
	return ", and ".join(PackedStringArray(parts))
