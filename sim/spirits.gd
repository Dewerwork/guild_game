class_name Spirits
extends RefCounted
## How adventurers feel, and what they do about it.
##
## Morale is how they feel about the adventuring life; loyalty is how they
## feel about the guild. Both run from 0 to 100 and are never shown as
## numbers. The file shows a mood word for morale; loyalty comes out only in
## what they say. Too little morale and they quit adventuring; too little
## loyalty and they leave for another guild.
##
## Adventurers judge work by the rating on the slip, measured against the
## rank they claim, not their true rank. So someone who overstates their rank
## asks for work that is too hard for them.


## Why they are handing in their papers, or "" if they are not.
static func leaving_reason(adventurer: Adventurer, tuning: Tuning) -> String:
	if adventurer.morale < tuning.get_int("spirits.quit_below_morale"):
		return "quit"
	if adventurer.loyalty < tuning.get_int("spirits.leave_below_loyalty"):
		return "left"
	return ""


## What they say to a quest offered at the counter: "accept", "beneath" (rated
## more than a rank below what they claim), or "beyond" (more than a rank
## above, or two ranks if they are eager).
static func answer_offer(adventurer: Adventurer, quest: Quest, tuning: Tuning) -> String:
	var gap := quest.player_rating - adventurer.claimed_rank
	var reach := 2 if adventurer.morale >= tuning.get_int("requests.ambitious_from_morale") else 1
	if gap < -1:
		return "beneath"
	if gap > reach:
		return "beyond"
	return "accept"


## How refusing them work moves their morale: from refused_morale_at_0 at no
## loyalty to refused_morale_at_100 at full loyalty, in a straight line.
static func refusal_morale(adventurer: Adventurer, tuning: Tuning) -> int:
	var at_0 := tuning.get_float("spirits.refused_morale_at_0")
	var at_100 := tuning.get_float("spirits.refused_morale_at_100")
	return SimMath.round_half_up(at_0 + (at_100 - at_0) * float(adventurer.loyalty) / 100.0)


## The posted quest they take off the board: one rated at their claimed rank,
## or a rank above if they are eager, with work their class covers. Ties are
## broken at random.
static func pick_slip(adventurer: Adventurer, board: Array[String], quests: Dictionary, data: GameData,
		rng: RandomNumberGenerator) -> String:
	var eager := adventurer.morale >= data.tuning.get_int("requests.ambitious_from_morale")
	var best: Array[String] = []
	var best_score := -1000
	for quest_id: String in board:
		var quest: Quest = quests[quest_id]
		var score := 0
		for tag: String in quest.visible_tags:
			if data.class_covers(adventurer.adventurer_class, tag):
				score += 2
				break
		var gap := quest.player_rating - adventurer.claimed_rank
		if gap == 0:
			score += 3
		elif gap == 1:
			score += 3 if eager else 1
		else:
			score -= absi(gap)
		if score > best_score:
			best_score = score
			best.clear()
		if score == best_score:
			best.append(quest_id)
	return best[rng.randi_range(0, best.size() - 1)]
