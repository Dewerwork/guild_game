class_name SimMath
extends RefCounted
## Rounding rules shared by the simulation.

## Guards against values such as 12.4999999 that should be exactly 12.5.
const EPSILON := 0.000001


## Rounds to the nearest whole number, with halves going up (12.5 -> 13, -12.5 -> -12).
static func round_half_up(value: float) -> int:
	return floori(value + 0.5 + EPSILON)


## Rounds up to the next whole number (2.25 -> 3, 3.0 -> 3).
static func round_up(value: float) -> int:
	return ceili(value - EPSILON)
