class_name Chemistry
extends RefCounted
## How well people work together. A pair's chemistry is the average of how
## each feels about the other. A sheet that does not mention someone falls
## back on both people's sociability. Talents such as Patter or Lecturer
## adjust it by the partner's temperament, and every pair warms up a little
## for each quest the two of them finish together.
##
## party_cohesion() is the average over every pair in a party; Fit turns it
## into points with fit.per_cohesion_point.


static func pair_key(a_id: String, b_id: String) -> String:
	return "%s|%s" % [a_id, b_id] if a_id < b_id else "%s|%s" % [b_id, a_id]


## How a feels about b, before talents and quests together. A stranger is
## judged by both people's sociability, and by b's Charisma.
static func feeling(a: Adventurer, b: Adventurer, tuning: Tuning) -> float:
	var bonus := float(a.chemistry_bonus.get(b.id, 0))
	var chemistry: Variant = a.sheet.get("chemistry", {})
	if chemistry is Dictionary and (chemistry as Dictionary).has(b.id):
		return float(chemistry[b.id]) + bonus
	var social := float(a.temperament("sociability", tuning) + b.temperament("sociability", tuning)) / 2.0
	return (social - 50.0) / tuning.get_float("chemistry.stranger_divisor") + Attributes.charisma_pull(b, tuning) + bonus


## What a's talents add to working with b, by b's temperament.
static func talent_adjustment(a: Adventurer, b: Adventurer, combined: Dictionary, tuning: Tuning) -> float:
	var total := 0.0
	for rule: Dictionary in combined["cohesion_by_trait"].get(a.id, []):
		var score := b.temperament(str(rule.get("trait", "")), tuning)
		total += float(rule.get("above", 0)) if score >= int(rule.get("at_least", 0)) else float(rule.get("below", 0))
	return total


## How much a pair has warmed up from quests finished together.
static func warmth(a: Adventurer, b: Adventurer, quests_together: Dictionary, combined: Dictionary, tuning: Tuning) -> float:
	var count := int(quests_together.get(pair_key(a.id, b.id), 0))
	if count == 0:
		return 0.0
	var speed := maxf(float(combined["warm_up"].get(a.id, 1.0)), float(combined["warm_up"].get(b.id, 1.0)))
	var per := tuning.get_float("chemistry.per_quest_together") * speed
	var most := tuning.get_float("chemistry.max_from_quests") * speed
	return minf(per * float(count), most)


## One pair's chemistry: both feelings averaged, plus talents and warmth.
static func pair(a: Adventurer, b: Adventurer, quests_together: Dictionary, combined: Dictionary, tuning: Tuning) -> float:
	var feelings := (feeling(a, b, tuning) + feeling(b, a, tuning)) / 2.0
	var talents := (talent_adjustment(a, b, combined, tuning) + talent_adjustment(b, a, combined, tuning)) / 2.0
	return feelings + talents + warmth(a, b, quests_together, combined, tuning)


## The average chemistry over every pair in the party. 0 for one person.
static func party_cohesion(members: Array[Adventurer], quests_together: Dictionary, combined: Dictionary, tuning: Tuning) -> float:
	var total := 0.0
	var pairs := 0
	for i: int in range(members.size()):
		for j: int in range(i + 1, members.size()):
			total += pair(members[i], members[j], quests_together, combined, tuning)
			pairs += 1
	return total / float(pairs) if pairs > 0 else 0.0
