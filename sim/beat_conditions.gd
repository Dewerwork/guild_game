class_name BeatConditions
extends RefCounted
## When a story beat, a turning point or a question waits on something: its
## "when" conditions, checked against the adventurer and the game now (see
## Story.CONDITIONS for the list). Moved out of Simulation to make room for
## "on their mind" (dispatch puzzle K9). It takes the simulation, so no
## script that Simulation's declarations name may name this one in its own.


## True if every condition holds for this adventurer now. Conditions about a
## debrief only hold the morning after it.
static func hold(sim: Simulation, adventurer: Adventurer, beat: Dictionary, conditions: Dictionary) -> bool:
	var with_id := str(beat.get("with", ""))
	if not with_id.is_empty() and sim.find_adventurer(with_id) == null:
		return false
	var last := adventurer.last_debrief
	var fresh := not last.is_empty() and int(last["day"]) == sim.calendar.day - 1
	for key: String in conditions:
		var value: Variant = conditions[key]
		var holds := true
		match key:
			"fund_at_least":
				var total := 0
				for fund_id: Variant in adventurer.funds:
					total += int(adventurer.funds[fund_id])
				holds = total >= int(value)
			"completed_quests_at_least":
				holds = adventurer.completed_quests >= int(value)
			"loyalty_at_least":
				holds = adventurer.loyalty >= int(value)
			"loyalty_below":
				holds = adventurer.loyalty < int(value)
			"morale_at_least":
				holds = adventurer.morale >= int(value)
			"morale_below":
				holds = adventurer.morale < int(value)
			"rank_at_least":
				holds = adventurer.true_rank >= sim.data.rank_value(str(value))
			"filed_as":
				holds = adventurer.adventurer_class == str(value)
			"not_filed_as":
				holds = adventurer.adventurer_class != str(value)
			"days_signed_at_least":
				holds = sim.calendar.day - maxi(1, adventurer.signed_day) >= int(value)
			"after_beat":
				holds = adventurer.fired_beats.has(str(value))
			"quests_with":
				var pair := Chemistry.pair_key(adventurer.id, str(value["id"]))
				holds = int(sim.quests_together.get(pair, 0)) >= int(value.get("at_least", 1))
			"in_hall_with":
				var other := sim.find_adventurer(str(value))
				holds = other != null and other.is_in_town()
			"debrief_tag":
				holds = fresh and (last["tags"] as Array).has(str(value))
			"debrief_hidden":
				holds = fresh and (last["hidden"] as Array).has(str(value))
			"debrief_completed":
				holds = fresh and bool(last["completed"]) == bool(value)
			"debrief_self_hurt":
				holds = fresh and bool(last["self_hurt"]) == bool(value)
			"debrief_others_hurt":
				holds = fresh and bool(last["others_hurt"]) == bool(value)
			"debrief_badly_hurt":
				holds = fresh and (last["badly_hurt"] as Array).has(str(value))
			"debrief_with":
				holds = fresh and (last["partners"] as Array).has(str(value))
			"roster_death":
				var since := maxi(1, adventurer.signed_day)
				holds = sim.deaths_seen.any(func(death: Dictionary) -> bool:
					return int(death["day"]) >= since and death["id"] != adventurer.id) == bool(value)
			"board_quest":
				holds = sim.board.any(func(quest_id: String) -> bool:
					var quest: Quest = sim.quests[quest_id]
					return quest.visible_tags.has(str(value["tag"])) \
						and quest.distance_days >= int(value.get("distance_at_least", 0)))
			"kind_with":
				holds = sim.relations.kind_of(adventurer.id, str(value["with"])) == str(value["kind"])
			"romance_with":
				holds = str(sim.relations.pair_of(adventurer.id, str(value["with"])).get("romance", "")) == str(value["romance"])
			"liking_at_least_for":
				holds = sim._liking_for(adventurer, str(value["with"])) >= int(value["value"])
			"liking_below_for":
				holds = sim._liking_for(adventurer, str(value["with"])) < int(value["value"])
			"married":
				holds = _in_romance(sim, adventurer, "married") == bool(value)
			"in_feud":
				holds = _in_kind(sim, adventurer, "feud") == bool(value)
			"grieving":
				holds = Grief.is_grieving(adventurer, sim.calendar.day) == bool(value)
			"flag":
				holds = adventurer.flags.has(str(value))
			"not_flag":
				holds = not adventurer.flags.has(str(value))
			"kit_unfixed":
				holds = (adventurer.kit_fit() < 0) == bool(value)
			_:
				holds = false
		if not holds:
			return false
	return true


static func _in_romance(sim: Simulation, adventurer: Adventurer, romance: String) -> bool:
	for other_id: Variant in adventurer.relations:
		if str(sim.relations.pair_of(adventurer.id, str(other_id)).get("romance", "")) == romance:
			return true
	return false


static func _in_kind(sim: Simulation, adventurer: Adventurer, kind: String) -> bool:
	for other_id: Variant in adventurer.relations:
		if sim.relations.kind_of(adventurer.id, str(other_id)) == kind:
			return true
	return false
