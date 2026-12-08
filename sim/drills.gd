class_name Drills
extends RefCounted
## Party drills (R6; PTY-1 to PTY-7): how a party works together, read from
## the truth of its members (their feelings for each other, temperament,
## talents, skills, attributes and how worn they are) into incidents. Nothing
## is scripted for anyone: whoever the reading picks, it picks.
##
## Each read takes the members still in the drill and returns who it found,
## or null. The simulation runs the drills (Simulation.order_drill).

const HEALER_CLASSES: Array[String] = ["Cleric", "Druid"]


## How much someone takes charge, in practice: Charisma and Persuasion,
## courage and ambition, and the rank on file.
static func lead_score(adventurer: Adventurer, tuning: Tuning) -> int:
	return adventurer.attribute("charisma", tuning) - 10 + FieldSkills.rating(adventurer, "persuasion") * 2 \
		+ (adventurer.temperament("courage", tuning) + adventurer.temperament("ambition", tuning)) / 20 + adventurer.rank_on_file


## Who takes charge in practice: the highest lead score at drills.lead_at
## or more, or null.
static func leader(members: Array[Adventurer], tuning: Tuning) -> Adventurer:
	var best: Adventurer = _top(members, func(a: Adventurer) -> int: return lead_score(a, tuning))
	return best if best != null and lead_score(best, tuning) >= tuning.get_int("drills.lead_at") else null


## Who they say leads: the highest rank on file, the first named on a tie.
static func said_leader(members: Array[Adventurer]) -> Adventurer:
	return _top(members, func(a: Adventurer) -> int: return a.rank_on_file)


## Whom the others respect most, or null if nobody is respected above the start.
static func listened_to(members: Array[Adventurer], tuning: Tuning) -> Adventurer:
	var score := func(a: Adventurer) -> int: return _from_others(members, a, "respect")
	var best: Adventurer = _top(members, score)
	if best == null or members.size() < 2:
		return null
	var floor := tuning.get_int("relations.respect_start") * (members.size() - 1)
	return best if int(score.call(best)) > floor else null


## Whom the others trust most.
static func trusted(members: Array[Adventurer]) -> Adventurer:
	return _top(members, func(a: Adventurer) -> int: return _from_others(members, a, "trust")) if members.size() >= 2 else null


## Who takes the weight: the two strongest, by Strength and Athletics.
static func carriers(members: Array[Adventurer], tuning: Tuning) -> Array[Adventurer]:
	var ordered := members.duplicate()
	ordered.sort_custom(func(a: Adventurer, b: Adventurer) -> bool:
		return _carry_score(a, tuning) > _carry_score(b, tuning))
	var out: Array[Adventurer] = []
	for adventurer: Adventurer in ordered.slice(0, 2):
		out.append(adventurer)
	return out


static func _carry_score(adventurer: Adventurer, tuning: Tuning) -> int:
	return adventurer.attribute("strength", tuning) + FieldSkills.rating(adventurer, "athletics") * 2


## Who complains: the least disciplined and brave, below drills.complain_at,
## or anyone worn out.
static func complainer(members: Array[Adventurer], tuning: Tuning) -> Adventurer:
	var score := func(a: Adventurer) -> int:
		return (a.temperament("discipline", tuning) + a.temperament("courage", tuning)) / 2 - (40 if a.fatigue_band(tuning) >= 2 else 0)
	var worst: Adventurer = _top(members, func(a: Adventurer) -> int: return -int(score.call(a)))
	return worst if worst != null and int(score.call(worst)) < tuning.get_int("drills.complain_at") else null


## Whose pace sets the march: the lowest Constitution and Athletics.
static func pace_setter(members: Array[Adventurer], tuning: Tuning) -> Adventurer:
	return _top(members, func(a: Adventurer) -> int:
		return -(a.attribute("constitution", tuning) + FieldSkills.rating(a, "athletics") * 2))


## Who notices the wrong map: Perception, Lore and Intelligence, if the best
## reaches drills.notice_at.
static func noticer(members: Array[Adventurer], tuning: Tuning) -> Adventurer:
	var best: Adventurer = _top(members, func(a: Adventurer) -> int: return notice_score(a, tuning))
	return best if best != null and notice_score(best, tuning) >= tuning.get_int("drills.notice_at") else null


static func notice_score(adventurer: Adventurer, tuning: Tuning) -> int:
	return FieldSkills.rating(adventurer, "perception") * 2 + FieldSkills.rating(adventurer, "lore") \
		+ (adventurer.attribute("intelligence", tuning) - 10) / 2


## Who follows a bad plan all the way down: high Discipline against low
## Wisdom, at drills.follow_at or more; never whoever noticed.
static func followers(members: Array[Adventurer], spotted: Adventurer, tuning: Tuning) -> Array[Adventurer]:
	var out: Array[Adventurer] = []
	for adventurer: Adventurer in members:
		if adventurer != spotted and adventurer.temperament("discipline", tuning) - adventurer.attribute("wisdom", tuning) * 5 \
				>= tuning.get_int("drills.follow_at"):
			out.append(adventurer)
	return out


## Who opens the chest that is not part of the job: the least disciplined
## of those who know a lock, under drills.chest_discipline_under.
static func chest_opener(members: Array[Adventurer], tuning: Tuning) -> Adventurer:
	var able := members.filter(func(a: Adventurer) -> bool:
		return FieldSkills.rating(a, "locks_and_devices") >= 1 or a.talent_ids().has("quick_fingers"))
	var who: Adventurer = _top(able, func(a: Adventurer) -> int: return -a.temperament("discipline", tuning))
	return who if who != null and who.temperament("discipline", tuning) < tuning.get_int("drills.chest_discipline_under") else null


## Who sleeps on watch: the least disciplined and most tired, under drills.sleep_at.
static func sleeper(members: Array[Adventurer], tuning: Tuning) -> Adventurer:
	var score := func(a: Adventurer) -> int: return a.temperament("discipline", tuning) - a.fatigue / 2
	var who: Adventurer = _top(members, func(a: Adventurer) -> int: return -int(score.call(a)))
	return who if who != null and int(score.call(who)) < tuning.get_int("drills.sleep_at") else null


## Who jumps at every noise: the least brave, under drills.startle_courage_under.
static func startler(members: Array[Adventurer], tuning: Tuning) -> Adventurer:
	var who: Adventurer = _top(members, func(a: Adventurer) -> int: return -a.temperament("courage", tuning))
	return who if who != null and who.temperament("courage", tuning) < tuning.get_int("drills.startle_courage_under") else null


## Whom the healer is: the best at Medicine, or a Cleric or Druid on file.
static func healer(members: Array[Adventurer]) -> Adventurer:
	return _top(members, func(a: Adventurer) -> int:
		return FieldSkills.rating(a, "medicine") * 10 + (5 if HEALER_CLASSES.has(a.adventurer_class) else 0))


## Who makes a stranger welcome, and who will not trust one.
static func welcomer(members: Array[Adventurer], tuning: Tuning) -> Adventurer:
	return _top(members, func(a: Adventurer) -> int:
		return a.temperament("sociability", tuning) + a.temperament("empathy", tuning))


static func distruster(members: Array[Adventurer], tuning: Tuning) -> Adventurer:
	return _top(members, func(a: Adventurer) -> int:
		return -(a.temperament("sociability", tuning) + a.temperament("empathy", tuning)))


## Who cracks when it is rushed: the least brave and disciplined, if under
## drills.complain_at.
static func cracker(members: Array[Adventurer], tuning: Tuning) -> Adventurer:
	var score := func(a: Adventurer) -> int: return (a.temperament("courage", tuning) + a.temperament("discipline", tuning)) / 2
	var who: Adventurer = _top(members, func(a: Adventurer) -> int: return -int(score.call(a)))
	return who if who != null and int(score.call(who)) < tuning.get_int("drills.complain_at") else null


## Who keeps order in the dark: Discipline and Wisdom.
static func keeper(members: Array[Adventurer], tuning: Tuning) -> Adventurer:
	return _top(members, func(a: Adventurer) -> int:
		return a.temperament("discipline", tuning) + a.attribute("wisdom", tuning) * 5)


## How a purse is split: evenly if everyone is honest enough, else the
## greediest (Ambition against Honesty, more for anyone short of coin) takes
## the lion's share. {"kind": "even" | "greedy" | "debt", "who": id or "",
## "shares": {id: copper}}.
static func split(members: Array[Adventurer], purse: int, tuning: Tuning) -> Dictionary:
	var shares := {}
	if members.is_empty():
		return {"kind": "even", "who": "", "shares": shares}
	var weight := func(a: Adventurer) -> int:
		return maxi(10, 100 + a.temperament("ambition", tuning) - a.temperament("honesty", tuning) + (60 if a.coin < 10 else 0))
	var greedy: Adventurer = _top(members, func(a: Adventurer) -> int: return int(weight.call(a)))
	var even := members.all(func(a: Adventurer) -> bool: return int(weight.call(a)) <= 110)
	var total := 0
	for adventurer: Adventurer in members:
		total += 100 if even else int(weight.call(adventurer))
	var given := 0
	for adventurer: Adventurer in members:
		var part := purse * (100 if even else int(weight.call(adventurer))) / total
		shares[adventurer.id] = part
		given += part
	shares[(greedy if not even else members[0]).id] = int(shares[(greedy if not even else members[0]).id]) + purse - given
	if even:
		return {"kind": "even", "who": "", "shares": shares}
	return {"kind": "debt" if greedy.coin < 10 else "greedy", "who": greedy.id, "shares": shares}


## Who sits with whom at supper: each with the one they like best, if they
## like anyone; and who does the talking.
static func seating(members: Array[Adventurer]) -> Array[Array]:
	var pairs: Array[Array] = []
	for adventurer: Adventurer in members:
		var best: Adventurer = null
		var best_liking := 0
		for other: Adventurer in members:
			if other == adventurer:
				continue
			var liking := int((adventurer.relations.get(other.id, {}) as Dictionary).get("liking", 0))
			if liking > best_liking:
				best = other
				best_liking = liking
		pairs.append([adventurer, best])
	return pairs


static func talker(members: Array[Adventurer], tuning: Tuning) -> Adventurer:
	return _top(members, func(a: Adventurer) -> int: return a.temperament("sociability", tuning))


static func quietest(members: Array[Adventurer], tuning: Tuning) -> Adventurer:
	return _top(members, func(a: Adventurer) -> int: return -a.temperament("sociability", tuning))


## Where it rubs: the pair whose lower feeling for each other is lowest, if
## under drills.rub_liking_under. [a, b] or [].
static func rub(members: Array[Adventurer], tuning: Tuning) -> Array:
	var worst: Array = []
	var worst_liking := tuning.get_int("drills.rub_liking_under")
	for i: int in range(members.size()):
		for j: int in range(i + 1, members.size()):
			var a: Adventurer = members[i]
			var b: Adventurer = members[j]
			var liking := mini(int((a.relations.get(b.id, {}) as Dictionary).get("liking", 0)),
				int((b.relations.get(a.id, {}) as Dictionary).get("liking", 0)))
			if liking < worst_liking:
				worst_liking = liking
				worst = [a, b]
	return worst


## Jory's verdict on the rank of work they could take on: their true ranks
## on average, less a rank for each of a rub, a bad plan followed unnoticed,
## and sleeping on watch. With fighter_led, a rank more for a party led by
## a martial class. Returns {"rank": 0 for none, or a rank value,
## "fighter": bool}.
static func verdict(members: Array[Adventurer], incidents: Array, judge: Staff, practice_leader: Adventurer,
		tuning: Tuning, ranks: int) -> Dictionary:
	if members.is_empty():
		return {"rank": 0, "fighter": false}
	var total := 0
	for adventurer: Adventurer in members:
		total += adventurer.true_rank
	var rank := roundi(float(total) / float(members.size()))
	var kinds := incidents.map(func(incident: Dictionary) -> String: return str(incident["kind"]))
	if not rub(members, tuning).is_empty():
		rank -= 1
	if kinds.has("nobody_notices"):
		rank -= 1
	if kinds.has("sleeps"):
		rank -= 1
	var fighter := Bias.has(judge, "fighter_led") and practice_leader != null and Bias.is_martial(practice_leader, judge)
	if fighter:
		rank += 1
	return {"rank": clampi(rank, 0, ranks), "fighter": fighter}


## How someone stands with the others: the sum of a field of the others'
## feelings for them.
static func _from_others(members: Array[Adventurer], adventurer: Adventurer, field: String) -> int:
	var total := 0
	for other: Adventurer in members:
		if other != adventurer:
			total += int((other.relations.get(adventurer.id, {}) as Dictionary).get(field, 0))
	return total


## The member with the highest score, the first named on a tie, or null.
static func _top(members: Array, score: Callable) -> Adventurer:
	var best: Adventurer = null
	var best_score := 0
	for adventurer: Adventurer in members:
		var value := int(score.call(adventurer))
		if best == null or value > best_score:
			best = adventurer
			best_score = value
	return best


## The fit a recent Wrong Map adds on a long job (PTY-5, R6-3): for each
## member who drilled it in the last drills.map_days days, fit.per_drilled_member
## on a quest of drills.long_job_days work days or more.
static func map_fit(members: Array[Adventurer], quest: Quest, day: int, tuning: Tuning) -> float:
	if quest.work_days < tuning.get_int("drills.long_job_days"):
		return 0.0
	var drilled := 0
	for adventurer: Adventurer in members:
		if adventurer.map_drilled_day > 0 and day - adventurer.map_drilled_day <= tuning.get_int("drills.map_days"):
			drilled += 1
	return float(drilled) * tuning.get_float("fit.per_drilled_member")
