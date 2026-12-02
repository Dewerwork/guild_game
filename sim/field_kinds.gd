class_name FieldKinds
extends RefCounted
## What kind of thing each piece of state is (architecture 2.1). Every state
## class lists its variables in a FIELD_KINDS const, each with one of KINDS.
## The kind says what a variable is, not whether it is saved: work in
## progress is saved too, since the game can be saved in the middle of a day.

const KINDS := {
	"now": "the truth of the world at present",
	"then": "a record of what happened",
	"clerk": "what the clerk wrote, filed, was told or saw: true as a record, whether or not it is right",
	"content": "set from the data",
	"temporary": "paperwork or talk in progress, cleared when it is done or the day ends",
	"derived": "worked out from the rest: a cache, or a tally of what the Journal holds",
	"holds": "holds other state objects, which have kinds of their own",
	"meta": "the game's own bookkeeping: ids and their counters, seeds, the action log",
}


## An object's class's FIELD_KINDS.
static func of(object: Object) -> Dictionary:
	return (object.get_script() as Script).get_script_constant_map().get("FIELD_KINDS", {})


## An object's class's MIXED: variable -> the two kinds its records mix.
static func mixed_of(object: Object) -> Dictionary:
	return (object.get_script() as Script).get_script_constant_map().get("MIXED", {})
