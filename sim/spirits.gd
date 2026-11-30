class_name Spirits
extends RefCounted
## What adventurers' spirits lead them to do at the counter.
##
## Morale and loyalty themselves are Reactions' business: events move them,
## as each adventurer's sheet says. This file decides what someone does about
## how they feel: hand in their papers, take or turn down an offer, or pick a
## slip off the board.
##
## Adventurers judge work by the rating on the slip, measured against the
## rank they claim, not their true rank. So someone who overstates their rank
## asks for work that is too hard for them.


## Why they are handing in their papers, or "" if they are not.
static func leaving_reason(adventurer: Adventurer, tuning: Tuning) -> String:
	if adventurer.morale < tuning.get_int("morale.quit_below"):
		return "quit"
	if adventurer.loyalty < tuning.get_int("loyalty.leave_below"):
		return "left"
	return ""


## True if their spirits are high enough to reach for harder work.
static func is_eager(adventurer: Adventurer, tuning: Tuning) -> bool:
	return Reactions.morale_band(adventurer.morale, tuning) == "high"


## What they say to a quest offered at the counter: "accept", "beneath" (rated
## more than a rank below what they claim), or "beyond" (more than a rank
## above, or two ranks if they are eager). Someone whose sheet says they never
## refuse takes anything.
static func answer_offer(adventurer: Adventurer, quest: Quest, tuning: Tuning) -> String:
	if bool(adventurer.sheet.get("never_refuses", false)):
		return "accept"
	var gap := quest.player_rating - adventurer.claimed_rank
	var reach := 2 if is_eager(adventurer, tuning) else 1
	if gap < -1:
		return "beneath"
	if gap > reach:
		return "beyond"
	return "accept"


## The kinds of work they are good for: every tag they rate at least 1 in.
static func work_tags(adventurer: Adventurer) -> Array[String]:
	var out: Array[String] = []
	for tag: Variant in adventurer.skills:
		if adventurer.skill(str(tag)) >= 1:
			out.append(str(tag))
	out.sort()
	return out


## The posted quest they take off the board: one rated at their claimed rank,
## or a rank above if they are eager, with work they are good at. Ties are
## broken at random.
static func pick_slip(adventurer: Adventurer, board: Array[String], quests: Dictionary, data: GameData,
		rng: RandomNumberGenerator) -> String:
	var eager := is_eager(adventurer, data.tuning)
	var best: Array[String] = []
	var best_score := -1000
	for quest_id: String in board:
		var quest: Quest = quests[quest_id]
		var score := 0
		for tag: String in quest.visible_tags:
			if adventurer.skill(tag) >= 1:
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
