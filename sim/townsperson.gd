class_name Townsperson
extends Person
## Someone who is neither an adventurer nor staff: Hal's mother, the brewer
## at the Barley Mow, the landlady, a goatherd in the country who posts work
## (TWN-1, town design 1.1). They are never on the screen: they appear only
## as a name in a line (town-build-brief, rule 4).
##
## A written one's record lives in data/townsfolk/<id>.json and is content,
## as an adventurer's sheet is. A made one (TownMaker) is saved with the
## record they were made from, so a saved town stays the same when the
## templates change. Either way the record is their sheet: Person reads
## their temperament from it.

## What they are to the guild. Most have one.
const ROLES: Array[String] = ["client", "tradesperson", "landlord", "family"]
## How far they reach: town, or a client in the country round it, who has
## a record, memories and a view of the guild but no part in the day.
const REACHES: Array[String] = ["town", "country"]

## What they do: "goatherd", "innkeeper".
var work: String = ""
## Where they live and work: place ids, or "".
var lives_at: String = ""
var works_at: String = ""
## Who they are tied to, and how: [{"to", "kind", "words"}] (Townsfolk.TIE_KINDS).
var ties: Array[Dictionary] = []
## What they are to the guild (ROLES).
var roles: Array[String] = []
## "town" or "country" (REACHES).
var reach: String = "town"
## For a tradesperson: the id of their trader record, or "".
var trader_id: String = ""
## For a made person only: the record they were made from, which is their
## sheet. {} for a written one.
var made: Dictionary = {}
## Where they are now: a place id. Nothing moves them yet; the town's pull
## request 4 does.
var where: String = ""
## Their view of the guild (Repute), -repute.cap to +repute.cap, as worked
## out on guild_view_day. Hidden: the clerk hears it only in a greeting.
var guild_view: int = 0
## The day guild_view was worked out, or -1 when it must be worked out again.
var guild_view_day: int = -1
## Their memories of something the guild had a hand in that counts toward
## guild_view: [{"at": index in memories, "amount": n}] (Repute.on_formed).
var guild_memories: Array[Dictionary] = []


## A written townsperson, from their record in data/townsfolk/.
static func from_def(record: Dictionary) -> Townsperson:
	var person := Townsperson.new()
	person.sheet = record
	person.id = str(record["id"])
	person.name = str(record["name"])
	person.people = str(record.get("people", ""))
	person.age = int(record.get("age", 0))
	person.work = str(record.get("work", ""))
	person.lives_at = str(record.get("lives_at", ""))
	person.works_at = str(record.get("works_at", ""))
	person.ties.assign(record.get("ties", []))
	person.roles.assign(record.get("roles", []))
	person.reach = str(record.get("reach", "town"))
	person.trader_id = str(record.get("trader", ""))
	person.where = person.lives_at
	return person


## A made townsperson, from the record they were made from.
static func from_made(record: Dictionary) -> Townsperson:
	var person := from_def(record)
	person.made = record
	return person


## A saved townsperson, ready to be read into: from the record they were made
## from, which the save holds, or from the content. null if the content no
## longer has a written one (SaveFile.missing says so first).
static func from_save(data: GameData, saved: Dictionary, key: Variant) -> Townsperson:
	var made_from: Variant = saved.get("made", {})
	if made_from is Dictionary and not (made_from as Dictionary).is_empty():
		return from_made(made_from)
	var def := data.townsperson_def(str(key))
	return from_def(def) if not def.is_empty() else null


## What kind of thing each variable is (FieldKinds): the world now, what
## happened, the clerk's own record, content, work in progress, and so on.
const FIELD_KINDS := {
	"work": "content", "lives_at": "content", "works_at": "content", "ties": "content", "roles": "content",
	"reach": "content", "trader_id": "content", "made": "now", "where": "now",
	"guild_view": "temporary", "guild_view_day": "derived", "guild_memories": "derived",
}
## The variables a save leaves out, and why (SaveState).
const SAVE_SKIP := {
	"work": "from their record: in data/townsfolk/, or for a made person their saved made",
	"lives_at": "from their record: in data/townsfolk/, or for a made person their saved made",
	"works_at": "from their record: in data/townsfolk/, or for a made person their saved made",
	"ties": "from their record: in data/townsfolk/, or for a made person their saved made",
	"roles": "from their record: in data/townsfolk/, or for a made person their saved made",
	"reach": "from their record: in data/townsfolk/, or for a made person their saved made",
	"trader_id": "from their record: in data/townsfolk/, or for a made person their saved made",
	"guild_view": "today's view, worked out again from guild_memories on the first read of a day (Repute.of)",
	"guild_view_day": SaveState.DERIVED,
	"guild_memories": SaveState.DERIVED,
}
