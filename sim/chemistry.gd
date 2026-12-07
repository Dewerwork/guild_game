class_name Chemistry
extends RefCounted
## How well people work together. A pair's chemistry is the average of how
## each feels about the other, plus what their talents add by the partner's
## temperament. How each feels is their liking (see Relations), read on the
## scale the sheets wrote: a liking of 60 reads as 6. Before two people have
## feelings for each other, a sheet's chemistry number stands, or a stranger
## is judged by both people's sociability and the other's Charisma.
##
## party_cohesion() is the average over every pair in a party; Fit turns it
## into points with fit.per_cohesion_point.


static func pair_key(a_id: String, b_id: String) -> String:
	return "%s|%s" % [a_id, b_id] if a_id < b_id else "%s|%s" % [b_id, a_id]


## How a feels about b: their liking for them, over relations.liking_per_chemistry.
## Before they have feelings for each other, where those would start.
static func feeling(a: Person, b: Person, tuning: Tuning) -> float:
	if a.relations.has(b.id):
		return float(a.relations[b.id]["liking"]) / tuning.get_float("relations.liking_per_chemistry")
	return starting_feeling(a, b, tuning)


## Where a's feeling for b starts: the sheet's chemistry number, or, for a
## stranger, both people's sociability and b's Charisma. A townsperson has
## no attributes, so their Charisma counts 0 (town-build-brief 10.3).
static func starting_feeling(a: Person, b: Person, tuning: Tuning) -> float:
	var chemistry: Variant = a.sheet.get("chemistry", {})
	if chemistry is Dictionary and (chemistry as Dictionary).has(b.id):
		return float(chemistry[b.id])
	var social := float(a.temperament("sociability", tuning) + b.temperament("sociability", tuning)) / 2.0
	var pull := Attributes.charisma_pull(b, tuning) if b is Adventurer else 0.0
	return (social - 50.0) / tuning.get_float("chemistry.stranger_divisor") + pull


## What a's talents add to working with b, by b's temperament.
static func talent_adjustment(a: Person, b: Person, combined: Dictionary, tuning: Tuning) -> float:
	var total := 0.0
	for rule: Dictionary in combined["cohesion_by_trait"].get(a.id, []):
		var score := b.temperament(str(rule.get("trait", "")), tuning)
		total += float(rule.get("above", 0)) if score >= int(rule.get("at_least", 0)) else float(rule.get("below", 0))
	return total


## One pair's chemistry: both feelings averaged, plus talents.
static func pair(a: Person, b: Person, combined: Dictionary, tuning: Tuning) -> float:
	var feelings := (feeling(a, b, tuning) + feeling(b, a, tuning)) / 2.0
	var talents := (talent_adjustment(a, b, combined, tuning) + talent_adjustment(b, a, combined, tuning)) / 2.0
	return feelings + talents


## The average chemistry over every pair in the party. 0 for one person.
## friction_cut: the share of each pair's dislike the party's Persuasion
## talks away (quest resolution SKL-5): a pair below 0 keeps 1 - friction_cut
## of it, never turning to liking; a cut below 0 makes it worse.
static func party_cohesion(members: Array[Adventurer], combined: Dictionary, tuning: Tuning,
		friction_cut: float = 0.0) -> float:
	var total := 0.0
	var pairs := 0
	for i: int in range(members.size()):
		for j: int in range(i + 1, members.size()):
			var chemistry := pair(members[i], members[j], combined, tuning)
			if chemistry < 0.0 and friction_cut != 0.0:
				chemistry *= maxf(0.0, 1.0 - friction_cut)
			total += chemistry
			pairs += 1
	return total / float(pairs) if pairs > 0 else 0.0
