class_name Money
extends RefCounted
## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"desk_budget": "now", "purse": "now",
}

## The desk budget and the player's purse, in copper.
##
## Guild fees are paid into the desk budget, and exams and back pay come
## out of it. The budget may go below zero from back pay, but an exam is
## refused if the budget cannot cover it.

var desk_budget: int = 0
var purse: int = 0


func _init(tuning: Tuning) -> void:
	desk_budget = tuning.get_int("money.starting_desk_budget")
	purse = tuning.get_int("money.starting_purse")


## What the client pays for a completed quest: the reward times the tier's pay multiplier.
static func client_payment(reward: int, tier: Dictionary) -> int:
	return SimMath.round_half_up(float(reward) * float(tier["pay_multiplier"]))


## The guild's share of a client payment, which goes to the desk.
static func guild_fee(payment: int, tuning: Tuning) -> int:
	return SimMath.round_half_up(float(payment) * tuning.get_float("money.guild_fee_percent") / 100.0)


func can_afford(amount: int) -> bool:
	return desk_budget >= amount


func earn(amount: int) -> void:
	desk_budget += amount


func spend(amount: int) -> void:
	desk_budget -= amount


func pay_commission(amount: int) -> void:
	purse += amount
