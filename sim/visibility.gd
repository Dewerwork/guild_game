class_name Visibility
extends RefCounted
## What the screen must never be able to tell (architecture 2.1, rule 3).
## HIDDEN lists the truths with no way to the clerk: tests/test_scramble.gd
## changes each to something else, in the middle of a campaign, and no view
## may change. SHOWN lists truths the screen shows on purpose, as a word or
## as behaviour, with where and why. A field in neither is the clerk's own
## record, plain to anyone in the hall, or the desk's bookkeeping.
##
## It covers people, quests, parties, the staff, the town, tradespeople,
## haggles and the villain's plots.
## What kind of thing every variable is, hidden or not, is in each class's
## FIELD_KINDS (FieldKinds).

## Class -> {field: how the test may change it}: "percent" 0 to 100, "rank" a
## rank's number, "class" a class name, "ratings" tag -> 0 to 3, "scores"
## each score 3 to 20, "tags" some tags, "amount" a small number, "flag"
## true or false, "debts" a debt owed, "table" a dictionary and "list" a list
## with every value in them changed and one more entry.
const HIDDEN := {
	"Adventurer": {
		"class_best": "class",
		"true_rank": "rank",
		"potential": "rank",
		"xp": "amount",
		"skills": "ratings",
		"attributes": "scores",
		"loyalty": "percent",
		"morale": "percent",
		"morale_base": "percent",
		"trust": "percent",
		"liking": "percent",
		"coin": "amount",
		"dreads": "tags",
		"seeks": "tags",
		"avoids": "tags",
		"holds_on": "percent",
		"patience_left": "amount",
		"applicant_patience": "amount",
		"clerk_view": "amount",
		"debts": "debts",
		"kit_tended_day": "amount",
	},
	## While nobody has debriefed it.
	"Quest": {
		"true_rank": "rank",
		"hidden_hazards": "tags",
		"party_size": "amount",
		"ceiling_percent": "percent",
		"client_patience": "amount",
		"belief_party": "amount",
	},
	## While it is away.
	"Party": {
		"roll": "amount",
		"margin": "amount",
		"soaked": "amount",
		"return_day": "amount",
		"returns": "flag",
		"reached_work": "flag",
		"loot_lost": "flag",
		"word_day": "amount",
	},
	"Staff": {
		"loyalty": "percent",
		"morale": "percent",
		"trust": "percent",
		"liking": "percent",
	},
	## Everything: a townsperson is never on the screen (town-build-brief, rule
	## 4). They appear only as a name in a line.
	"Townsperson": {
		"loyalty": "percent",
		"morale": "percent",
		"trust": "percent",
		"liking": "percent",
		"coin": "amount",
		"where": "word",
		"clerk_view": "amount",
		"guild_view": "amount",
		"debts": "debts",
	},
	## While a haggle is on.
	"Bargain": {
		"limit": "amount",
		"strength": "word",
	},
	## Everything but the history of plots ended: the plot runs unseen (plot
	## build brief, 11.6).
	"PlotWorld": {
		"flags": "table",
		"running": "table",
		"next": "table",
		"awareness": "percent",
		"reactions_fired": "list",
		"lessons": "list",
		"agents": "table",
		"hunt": "word",
		"withdrawn": "list",
		"quests": "table",
		"causes": "table",
		"ripples": "table",
		"ripples_waiting": "list",
		"held": "table",
		"effects": "list",
	},
}

## Class -> {field: where the screen shows it, and why that is meant}.
const SHOWN := {
	"Adventurer": {
		"fatigue": "the file shows a word for it: anyone can see who is worn out",
		"memories": "something on their mind shows in the hall, as behaviour, until they have told it",
		"masks_morale": "whether what is on their mind shows in the hall",
		"alive": "who is in town is plain; a death away is not known until it is reported",
	},
	"Trader": {
		"standing": "their attitude at the counter, as a word",
	},
	"Bargain": {
		"temper": "the haggler's mood, as a word",
	},
	"Quest": {
		"true_rank": "the month's review scores the clerk's ratings against it: the guild's own channel, by design",
	},
}
