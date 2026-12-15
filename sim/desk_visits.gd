class_name DeskVisits
extends RefCounted
## Who comes to the desk each morning, and what happens to them overnight:
## clients with slips, applicants signing up, adventurers asking for work or
## to say goodbye, and the slips, clients, applicants and requests that run
## out of time. Also settling each kind of visit once it is over. Moved out
## of Simulation to make room for the town; the actions and views stay
## there and call in here.


## The desk's morning, in this order (each can draw on what the ones before
## it did): those still waiting since yesterday tire, a plot's clients come
## in (PlotDesk.receive), new slips come in (unless the guide took them, or
## a plot keeps the day quiet), applicants due today arrive, slips past
## their deadline lapse, then the family of anyone whose death the clerk
## learned of yesterday (KinVisits), anyone saying goodbye, and anyone
## asking for work.
static func open_desk(sim: Simulation) -> void:
	tire_clients(sim)
	tire_applicants(sim)
	PlotDesk.receive(sim)
	Seeding.morning(sim)
	if not Onboarding.took_slips(sim.onboarding):
		receive_slips(sim)
		Seeding.pace(sim)
	receive_applicants(sim)
	expire_quests(sim)
	KinVisits.receive(sim)
	receive_farewells(sim)
	receive_requests(sim)


## The desk at the day's end: complaints about parties overdue, then anyone
## still waiting for an answer goes home without one.
static func close_desk(sim: Simulation) -> void:
	count_complaints(sim)
	ignore_requests(sim)
	KinVisits.send_home(sim)
	PlotVisits.close_desk(sim)
	Minds.close_desk(sim)


static func receive_slips(sim: Simulation) -> void:
	if not PlotDesk.pool_day(sim):
		return
	var count := Repute.slips(sim, sim.rng.randi_range(sim.tuning.get_int("intake.min_slips_per_day"),
		sim.tuning.get_int("intake.max_slips_per_day")))
	for i: int in range(count):
		if sim.quest_pool.is_empty():
			return
		# Drawn evenly, unless a plot's mix is in force (WorldEffects.pick).
		var index := WorldEffects.pick(sim)
		var def_id := sim.quest_pool[index]
		sim.quest_pool.remove_at(index)
		# With the world seeded, its cause goes on the true map first (M8).
		if Seeding.on(sim.tuning):
			Seeding.plant(sim, def_id)
		else:
			receive_slip(sim, def_id)


## One ordinary quest comes in and waits at the desk with its client: from
## the pool, or a plot's posting (WorldEffects.morning).
static func receive_slip(sim: Simulation, def_id: String) -> void:
	var quest_id := Quest.instance_id(def_id, sim.calendar.month())
	var quest := Quest.from_def(sim.data.quest_def(def_id), sim.data, sim.calendar.day, quest_id)
	var key := Simulation.intake_key(quest_id)
	# The client names their patience by how badly they need the help
	# (INT-8; PB83): the quest's word, ordinary when it gives none.
	var patience := ""
	if bool(sim.tuning.value("interview.named_patience")):
		patience = str(sim.data.quest_def(def_id).get("patience", "ordinary"))
	Interview.draw_client(quest, sim.data, "%d|quest:%s" % [sim.rng_seed, quest_id], patience)
	Clients.at_intake(sim, quest)
	sim.quests[quest_id] = quest
	sim.conversations[key] = Conversation.new(sim.data.dialogs["quest_intake"], key, "%d|%s" % [sim.rng_seed, key], quest.client_patience)
	sim.intake.append(quest_id)
	Ripples.attach(sim, quest)
	sim._log("%s, %s, came in and is waiting at the desk." % [quest.client_name, quest.client_about])


## Everyone due today walks in to sign up and waits at the desk. Their
## patience comes from their sheet or a generator of its own, never the
## simulation's rolls.
static func receive_applicants(sim: Simulation) -> void:
	for adventurer: Adventurer in sim.adventurers:
		if adventurer.arrives_day != sim.calendar.day or not adventurer.is_applying():
			continue
		receive_applicant(sim, adventurer)


## One applicant walks in and waits at the desk.
static func receive_applicant(sim: Simulation, adventurer: Adventurer) -> void:
	var key := Simulation.sign_up_key(adventurer.id)
	adventurer.applicant_patience = SignUp.draw_patience(adventurer, sim.data, "%d|applicant:%s" % [sim.rng_seed, adventurer.id])
	sim.conversations[key] = Conversation.new(sim.data.dialogs["sign_up"], key, "%d|%s" % [sim.rng_seed, key], adventurer.applicant_patience)
	sim.applicants.append(adventurer.id)
	sim._log("%s came in to sign up and is waiting at the desk." % adventurer.name)


## Each night, everyone waiting to sign up grows a little less patient.
## Anyone with none left goes away and does not come back.
static func tire_applicants(sim: Simulation) -> void:
	var loss := sim.tuning.get_int("sign_up.overnight_patience_loss")
	for adventurer_id: String in sim.applicants.duplicate():
		var conversation: Conversation = sim.conversations[Simulation.sign_up_key(adventurer_id)]
		conversation.spend_patience(loss)
		if conversation.patience > 0:
			continue
		var applicant := sim.find_adventurer(adventurer_id)
		conversation.finish("walked_out")
		sim._write_event("turned_away", 2, {applicant.id: "walked_out"}, {"how": "tired_of_waiting"})
		applicant.place = Adventurer.Place.LEFT
		sim.applicants.erase(adventurer_id)
		sim._current_week().applicants_lost += 1
		sim._log("%s got tired of waiting to sign up and left town." % applicant.name)


static func expire_quests(sim: Simulation) -> void:
	# A slip on the desk lapses just as one on the board does.
	for quest_id: String in sim.intake + sim.board + sim.desk_slips:
		var quest: Quest = sim.quests[quest_id]
		if not quest.is_past_deadline(sim.calendar.day):
			continue
		if sim.intake.has(quest_id):
			(sim.conversations[Simulation.intake_key(quest_id)] as Conversation).finish("expired")
		sim.intake.erase(quest_id)
		sim.board.erase(quest_id)
		sim.desk_slips.erase(quest_id)
		quest.status = Quest.Status.EXPIRED
		sim._current_week().expired += 1
		sim._log("\"%s\" passed its deadline and expired." % quest.title)


## Each night, everyone still waiting at the desk grows a little less patient.
## Anyone with none left goes home and does not come back.
static func tire_clients(sim: Simulation) -> void:
	var loss := sim.tuning.get_int("interview.overnight_patience_loss")
	for quest_id: String in sim.intake.duplicate():
		var conversation: Conversation = sim.conversations[Simulation.intake_key(quest_id)]
		conversation.spend_patience(loss)
		if conversation.patience > 0:
			continue
		var quest: Quest = sim.quests[quest_id]
		conversation.finish("walked_out")
		quest.status = Quest.Status.WALKED_OUT
		sim.intake.erase(quest_id)
		sim._current_week().walked_out += 1
		sim._log("%s got tired of waiting and went home. \"%s\" will not be posted." % [quest.client_name, quest.title])


## At the end of each day, every party more than the allowed days overdue and
## not marked missing draws a complaint. With town.kin_visits, whoever made
## it is named (complainant), and a complaint someone made is written as
## complained_overdue, so it travels in talk.
static func count_complaints(sim: Simulation) -> void:
	var limit := sim.tuning.get_int("overdue.complaint_after_days")
	for party: Party in sim.parties:
		if not party.in_tracking_book() or party.marked_missing or party.searched:
			continue
		var overdue := party.days_overdue(sim.calendar.day)
		if overdue <= limit:
			continue
		sim._current_week().complaints += 1
		var by := complainant(sim, party) if KinVisits.on(sim.tuning) else null
		if by == null:
			sim._carried_log.append("Overnight, a family complained that the party sent to \"%s\" is %d days overdue." % [
				sim._quest_title(party), overdue])
			continue
		sim._write_event("complained_overdue", 2, {by.id: "complained"}, {"overdue": overdue}, [], party.quest_id)
		sim._carried_log.append("Overnight, %s complained that the party sent to \"%s\" is %d days overdue." % [
			by.name, sim._quest_title(party), overdue])


## Who complains of an overdue party: kin of one of its members, alive and in
## town (KinVisits.TIES' first kinds), else the quest's client if they live
## in town, else nobody (null).
static func complainant(sim: Simulation, party: Party) -> Townsperson:
	var ids := sim.town.keys()
	ids.sort()
	for member_id: String in party.member_ids:
		for id: Variant in ids:
			var person: Townsperson = sim.town[id]
			if person.alive and person.reach == "town" and not KinVisits.tie_to(person, member_id, KinVisits.TIES[0]).is_empty():
				return person
	var quest: Quest = sim.quests.get(party.quest_id)
	var client: Townsperson = sim.town.get(quest.client_id) if quest != null else null
	return client if client != null and client.alive and client.reach == "town" else null


## Each morning a few adventurers in town may come to the desk asking for
## work: the more ambitious, the likelier. Drawn with a generator of the
## day's own, so it never moves the simulation's rolls.
static func receive_requests(sim: Simulation) -> void:
	var base := sim.tuning.get_int("work_requests.chance_percent")
	if base <= 0:
		return
	var picker := RandomNumberGenerator.new()
	picker.seed = ("%d|requests:%d" % [sim.rng_seed, sim.calendar.day]).hash()
	for adventurer: Adventurer in sim.adventurers:
		if sim.requests.size() >= sim.tuning.get_int("work_requests.max_per_day"):
			return
		if not adventurer.is_available() or sim.requests.has(adventurer.id):
			continue
		if sim.calendar.day - adventurer.last_request_day < sim.tuning.get_int("work_requests.cooldown_days"):
			continue
		# One thing on their mind (OnMind): a story scene due today comes first.
		if OnMind.on(sim.tuning) and not sim.due_beat(adventurer).is_empty():
			continue
		# Someone with a partner, a mentor or a close friend may ask to go out
		# with them; someone with a grudge, a feud or distrust may ask not to.
		var with_id := would_ask_with(sim, adventurer)
		if not with_id.is_empty() and picker.randi_range(1, 100) <= sim.tuning.get_int("work_requests.with_percent"):
			open_request(sim, adventurer, "with", with_id)
			continue
		var not_with_id := would_ask_not_with(sim, adventurer)
		if not not_with_id.is_empty() and picker.randi_range(1, 100) <= sim.tuning.get_int("work_requests.not_with_percent"):
			open_request(sim, adventurer, "not_with", not_with_id)
			continue
		var chance := base + floori(float(adventurer.temperament("ambition", sim.tuning) - 50) / 2.0)
		if picker.randi_range(1, 100) > chance:
			continue
		# The ambitious, with the coin for it, may ask to sit their next exam instead.
		var exam := exam_to_ask_for(sim, adventurer)
		if not exam.is_empty() and picker.randi_range(1, 100) <= sim.tuning.get_int("exams.ask_percent"):
			open_request(sim, adventurer, "work", "", exam)
			continue
		open_request(sim, adventurer)


## Puts someone at the desk: asking for work (with the quest they would
## like, or the exam they would sit), asking to go out with someone or not
## to, asking to train or saying they are unwell (settled by a stamp, see
## granted_by_stamp), or come to say goodbye. quest_id names the quest a
## request for work asks for, in place of the one they would choose.
static func open_request(sim: Simulation, adventurer: Adventurer, kind: String = "work", person_id: String = "", exam: String = "",
		quest_id: String = "") -> void:
	adventurer.last_request_day = sim.calendar.day
	OnMind.spend_day(sim, adventurer)
	if not adventurer.in_bed:
		# They come to the desk, so they spend the day in the hall.
		adventurer.room_today = "hall"
	adventurer.request_answer = ""
	var key := Simulation.request_key(adventurer.id)
	sim.request_kinds[adventurer.id] = kind
	sim.request_people[adventurer.id] = person_id
	sim.request_quests[adventurer.id] = wanted_quest(sim, adventurer) if kind == "work" and exam.is_empty() else ""
	if kind == "work" and exam.is_empty() and not quest_id.is_empty():
		sim.request_quests[adventurer.id] = quest_id
	if exam.is_empty():
		sim.request_exams.erase(adventurer.id)
	else:
		sim.request_exams[adventurer.id] = exam
	var graph: DialogScript = sim.data.dialogs["farewell" if kind == "farewell" else "work_request"]
	var asking := Conversation.new(graph, key, "%d|%s#%d" % [sim.rng_seed, key, sim.calendar.day])
	sim.conversations[key] = asking
	sim.requests.append(adventurer.id)
	asking.start(sim._context_for(key))
	var other := sim.find_adventurer(person_id)
	match kind:
		"with":
			sim._log("%s came to the desk asking to go out with %s next time." % [adventurer.name, other.name if other != null else "someone"])
		"not_with":
			sim._log("%s came to the desk asking not to be sent out with %s." % [adventurer.name, other.name if other != null else "someone"])
		"farewell":
			sim._log("%s came to the desk to say goodbye." % adventurer.name)
		"train":
			sim._log("%s came to the desk asking to train." % adventurer.name)
		"unwell":
			sim._log("%s came to the desk, not feeling right." % adventurer.name)
		_:
			if exam.is_empty():
				sim._log("%s came to the desk asking for work." % adventurer.name)
			else:
				sim._log("%s came to the desk asking to sit the %s exam." % [adventurer.name, exam])


## Whom they would ask to go out with: their partner (a couple, or married
## in together or never_split mode), their mentor, or a close friend; the
## one they like best. "" when nobody.
static func would_ask_with(sim: Simulation, adventurer: Adventurer) -> String:
	var best := ""
	var best_liking := -1000
	for other: Adventurer in sim.adventurers:
		if other == adventurer or not other.on_roster or not other.alive:
			continue
		var pair := sim.relations.pair_of(adventurer.id, other.id)
		var romance := str(pair.get("romance", ""))
		var kind := str(pair.get("kind", ""))
		var fits := romance == "couple" or (romance == "married" and str(pair.get("mode", "")) != "one_retires") \
			or (kind == "mentor" and str(pair.get("who", "")) == other.id) or kind == "close_friends"
		if fits and sim._liking_for(adventurer, other.id) > best_liking:
			best = other.id
			best_liking = sim._liking_for(adventurer, other.id)
	return best


## Whom they would ask not to be sent out with: a grudge they hold, a feud,
## or someone they distrust (shunned_by). "" when nobody.
static func would_ask_not_with(sim: Simulation, adventurer: Adventurer) -> String:
	var shunned := sim.shunned_by(adventurer)
	return shunned.id if shunned != null else ""


## Someone about to leave comes to the desk the next morning instead, when
## their trust in the clerk is farewell.trust_at or more or their liking
## farewell.liking_at or more (REL-18). Returns whether they will.
static func offer_farewell(sim: Simulation, adventurer: Adventurer, reason: String, follows: String) -> bool:
	if reason == "story" or not farewell_due(sim, adventurer):
		return false
	sim.farewells_pending[adventurer.id] = {"reason": reason, "follows": follows}
	return true


static func farewell_due(sim: Simulation, adventurer: Adventurer) -> bool:
	return adventurer.trust >= sim.tuning.get_int("farewell.trust_at") or adventurer.liking >= sim.tuning.get_int("farewell.liking_at")


## Each morning, anyone who was to say goodbye comes to the desk, before
## anyone asking for work. It costs no slot.
static func receive_farewells(sim: Simulation) -> void:
	var ids := sim.farewells_pending.keys()
	ids.sort()
	for id: Variant in ids:
		var adventurer := sim.find_adventurer(str(id))
		if adventurer == null or not adventurer.alive:
			sim.farewells_pending.erase(id)
			continue
		if adventurer.place != Adventurer.Place.IN_TOWN or sim.requests.has(str(id)):
			continue
		sim.farewell_reasons[str(id)] = sim.farewells_pending[id]
		sim.farewells_pending.erase(id)
		open_request(sim, adventurer, "farewell")


## After a farewell: they stay (loyalty up to farewell.stay_loyalty, and a
## promise if one was made) or go. Either way it writes farewell.
static func settle_farewell(sim: Simulation, adventurer: Adventurer, answer: String) -> void:
	var pending: Dictionary = sim.farewell_reasons.get(adventurer.id, {})
	sim.farewell_reasons.erase(adventurer.id)
	var reason := str(pending.get("reason", "loyalty"))
	var follows := str(pending.get("follows", ""))
	var stayed := answer.begins_with("stayed")
	var choice := answer.get_slice(":", 1) if answer.contains(":") else answer
	sim._write_event("farewell", 3, {adventurer.id: "leaving", EventLog.CLERK: "heard"},
		{"reason": reason, "stayed": stayed, "answer": choice, "words": "They stayed." if stayed else "They went."})
	if stayed:
		adventurer.loyalty = maxi(adventurer.loyalty, sim.tuning.get_int("farewell.stay_loyalty"))
		if reason == "grief":
			adventurer.grieving_bereaved = false
		if choice == "promise":
			sim.make_promise(adventurer, Farewell.promise_kind(reason), "")
		sim._log("%s came to say goodbye, and stayed." % adventurer.name)
	elif reason == "retired":
		sim._log("%s said goodbye to the roster." % adventurer.name)
	else:
		sim._leave_guild(adventurer, reason, "", follows)


## The exam someone ambitious would ask to sit now, or "": the rank on file
## to have it certified, or the next rank once it is. Only exams in the guild,
## and only if they can pay for it themselves.
static func exam_to_ask_for(sim: Simulation, adventurer: Adventurer) -> String:
	if sim.tuning.get_int("exams.ask_percent") <= 0 \
			or adventurer.temperament("ambition", sim.tuning) < sim.tuning.get_int("exams.ask_ambition_at"):
		return ""
	var rank := adventurer.rank_on_file + (1 if adventurer.is_examined() else 0)
	if rank < 1 or rank > sim.data.ranks.size():
		return ""
	var letter := sim.data.rank_letter(rank)
	if str(sim.data.exam_for_rank(letter).get("venue", "")) == "away":
		# Above D, they ask to be put forward while nominations are open.
		if not sim._nominations_open() or letter == "S" or not sim._nomination_problem(adventurer, letter).is_empty():
			return ""
	elif not sim._exam_problem(adventurer, letter).is_empty():
		return ""
	return letter if adventurer.coin >= sim.tuning.get_int("exams.cost.%s" % letter) else ""


## The quest on the board they would ask for, or "". The ambitious want the
## hardest job that uses their skills, even above their rank on file; the rest
## want the easiest job within it.
static func wanted_quest(sim: Simulation, adventurer: Adventurer) -> String:
	# Someone tied to a plot job's client asks for that job (plot P3 brief, 8.6).
	var tied := PlotResults.tied_quest(sim, adventurer)
	if not tied.is_empty():
		return tied
	var ambitious := adventurer.temperament("ambition", sim.tuning) >= sim.tuning.get_int("work_requests.ambitious_at")
	var best := ""
	var best_rating := 0
	for quest_id: String in sim.board:
		var quest: Quest = sim.quests[quest_id]
		if ambitious:
			var suits := false
			for tag: String in quest.visible_tags:
				if adventurer.skill(tag) >= 1:
					suits = true
			if suits and quest.player_rating > best_rating:
				best = quest_id
				best_rating = quest.player_rating
		elif quest.player_rating <= adventurer.rank_on_file and (best.is_empty() or quest.player_rating < best_rating):
			best = quest_id
			best_rating = quest.player_rating
	return best


## After an answer to a request: they take it as their sheet says, and leave
## the desk. Returns the quest id if the answer was yes, otherwise "".
static func settle_request(sim: Simulation, adventurer: Adventurer) -> String:
	var conversation: Conversation = sim.conversations[Simulation.request_key(adventurer.id)]
	if not conversation.ended or not sim.requests.has(adventurer.id):
		return ""
	sim.requests.erase(adventurer.id)
	var kind := str(sim.request_kinds.get(adventurer.id, "work"))
	var answer := adventurer.request_answer
	adventurer.request_answer = ""
	if kind == "farewell":
		settle_farewell(sim, adventurer, answer)
		return ""
	var person := sim.find_adventurer(str(sim.request_people.get(adventurer.id, "")))
	if WorkRequest.ANSWERS.has(answer):
		write_asked_for_work(sim, adventurer, answer)
	match answer:
		"granted":
			sim._react(adventurer, "request_granted")
			var exam := str(sim.request_exams.get(adventurer.id, ""))
			if not exam.is_empty():
				sim.request_exams.erase(adventurer.id)
				return grant_exam(sim, adventurer, exam)
			var quest_id := str(sim.request_quests.get(adventurer.id, ""))
			sim._log("Told %s they could go on \"%s\"." % [adventurer.name, (sim.quests[quest_id] as Quest).title])
			return quest_id
		"promised":
			sim._react(adventurer, "request_granted")
			if person != null:
				sim.make_promise(adventurer, "send_with" if kind == "with" else "keep_apart", person.id)
		"promised_soon":
			sim._react(adventurer, "refused_with_reason")
			sim.make_promise(adventurer, "work_soon", "")
		"refused_with_reason", "refused_no_reason":
			sim._react(adventurer, answer)
			sim._log("Turned down %s's request%s." % [adventurer.name, ", with a reason" if answer == "refused_with_reason" else ""])
	return ""


## A request that ends in a stamp, not a word: asking to train is granted by
## sending them to a room, and saying they are unwell by having them
## assessed. Called when that stamp goes through; if they were waiting at
## the desk for it, the request is granted and they leave the desk. Returns
## whether they had asked.
static func granted_by_stamp(sim: Simulation, adventurer: Adventurer, kind: String) -> bool:
	if not sim.requests.has(adventurer.id) or str(sim.request_kinds.get(adventurer.id, "work")) != kind:
		return false
	var asking: Conversation = sim.conversations.get(Simulation.request_key(adventurer.id))
	if asking != null and not asking.ended:
		asking.finish("granted")
	sim.requests.erase(adventurer.id)
	adventurer.request_answer = ""
	write_asked_for_work(sim, adventurer, "granted")
	sim._react(adventurer, "request_granted")
	return true


## Books the exam someone asked to sit, at their own cost (EXM-7). Returns
## "exam:<run id>", or "" if it can no longer be booked.
static func grant_exam(sim: Simulation, adventurer: Adventurer, exam: String) -> String:
	var cost := sim.tuning.get_int("exams.cost.%s" % exam)
	if str(sim.data.exam_for_rank(exam).get("venue", "")) == "away":
		if not sim._nominations_open() or not sim._nomination_problem(adventurer, exam).is_empty():
			sim._log("%s could not be put forward for the %s exam after all." % [adventurer.name, exam])
			return ""
		sim._add_nomination(adventurer, exam, "self")
		sim._log("Put %s forward for the %s exam, at their own cost." % [adventurer.name, exam])
		return ""
	if not sim._exam_problem(adventurer, exam).is_empty() or adventurer.coin < cost \
			or sim.bookings_left(str(sim.data.exam_for_rank(exam).get("room", ""))) <= 0:
		sim._log("%s could not sit the %s exam after all." % [adventurer.name, exam])
		return ""
	adventurer.coin -= cost
	var run := sim._book_exam(adventurer, exam, "self", adventurer.id)
	sim._log("Told %s they could sit the %s exam, at their own cost." % [adventurer.name, exam])
	return "exam:%d" % run.id


## At the end of the day, anyone still waiting for an answer takes the silence
## as a refusal without a reason.
static func ignore_requests(sim: Simulation) -> void:
	for adventurer_id: String in sim.requests.duplicate():
		var adventurer := sim.find_adventurer(adventurer_id)
		(sim.conversations[Simulation.request_key(adventurer_id)] as Conversation).finish("ignored")
		sim.requests.erase(adventurer_id)
		if str(sim.request_kinds.get(adventurer_id, "work")) == "farewell":
			# Nobody heard them out: they go as they meant to.
			settle_farewell(sim, adventurer, "ignored")
			continue
		write_asked_for_work(sim, adventurer, "ignored")
		sim._react(adventurer, "refused_no_reason")
		var asked := "about the %s exam" % sim.request_exams[adventurer_id] if sim.request_exams.has(adventurer_id) else "about work"
		sim.request_exams.erase(adventurer_id)
		sim._carried_log.append("%s waited all day for an answer %s, and went home without one." % [adventurer.name, asked])


## Someone asked for work and was answered: "granted", "refused_with_reason",
## "refused_no_reason", or "ignored".
static func write_asked_for_work(sim: Simulation, adventurer: Adventurer, answer: String) -> void:
	var curt := answer == "refused_no_reason" or answer == "ignored"
	sim._write_event("asked_for_work", 2 if curt else 1, {adventurer.id: "asked", EventLog.CLERK: "answered"},
		{"answer": answer, "wanted": str(sim.request_quests.get(adventurer.id, "")), "kind": str(sim.request_kinds.get(adventurer.id, "work")),
		"person": str(sim.request_people.get(adventurer.id, ""))})


## The quest they asked for, while it is still on the board.
static func request_context(sim: Simulation, asking: Adventurer, conversation: Conversation) -> Object:
	var kind := str(sim.request_kinds.get(asking.id, "work"))
	if kind == "farewell":
		var pending: Dictionary = sim.farewell_reasons.get(asking.id, {})
		var reason := str(pending.get("reason", "loyalty"))
		var promise := Farewell.promise_kind(reason)
		return Farewell.new(sim.data, asking, conversation, sim.tuning, reason, str(pending.get("follows", "")),
			sim.promise_clerk_words(asking, promise, "") if not promise.is_empty() else "")
	var wanted: Quest = null
	var quest_id := str(sim.request_quests.get(asking.id, ""))
	if sim.board.has(quest_id):
		wanted = sim.quests[quest_id]
	var person := sim.find_adventurer(str(sim.request_people.get(asking.id, "")))
	var promise_kind := "send_with" if kind == "with" else ("keep_apart" if kind == "not_with" else "")
	return WorkRequest.new(sim.data, asking, conversation, wanted, kind, person,
		sim.promise_clerk_words(asking, promise_kind, person.id) if person != null else "", str(sim.request_exams.get(asking.id, "")))


## After anything said at the desk: if the applicant has walked out or been
## turned away, they leave for good.
static func settle_sign_up(sim: Simulation, applicant: Adventurer) -> void:
	var conversation: Conversation = sim.conversations[Simulation.sign_up_key(applicant.id)]
	if not conversation.ended or not sim.applicants.has(applicant.id):
		return
	match conversation.end_reason:
		"walked_out":
			sim._log("%s lost heart and walked out without signing." % applicant.name)
			sim._write_event("turned_away", 2, {applicant.id: "walked_out"}, {"how": "walked_out"})
		"turned_away":
			sim._log("Turned away %s." % applicant.name)
			sim._write_event("turned_away", 2, {applicant.id: "turned_away", EventLog.CLERK: "turned_them_away"},
				{"how": "turned_away"})
		_:
			return
	applicant.place = Adventurer.Place.LEFT
	sim.applicants.erase(applicant.id)
	sim._current_week().applicants_lost += 1


## After anything said at the desk: if the client has walked out or been
## turned away, their quest leaves the desk for good.
static func settle_interview(sim: Simulation, quest: Quest) -> void:
	var conversation: Conversation = sim.conversations[Simulation.intake_key(quest.id)]
	if not conversation.ended or not sim.intake.has(quest.id):
		return
	match conversation.end_reason:
		"walked_out":
			quest.status = Quest.Status.WALKED_OUT
			sim.intake.erase(quest.id)
			sim._current_week().walked_out += 1
			sim._log("%s lost patience and walked out. \"%s\" will not be posted." % [quest.client_name, quest.title])
		"turned_away":
			quest.status = Quest.Status.REJECTED
			sim.intake.erase(quest.id)
			sim._log("Turned away %s and their \"%s\"." % [quest.client_name, quest.title])


# --- Tradespeople ---------------------------------------------------------------


## On some mornings a tradesperson comes in (trade.visit_chance_percent), never
## the same one twice running, drawn on a generator of the day's own.
static func trader_visit(sim: Simulation) -> void:
	if sim.traders.is_empty():
		return
	var draw := RandomNumberGenerator.new()
	draw.seed = ("%d|trader:%d" % [sim.rng_seed, sim.calendar.day]).hash()
	if draw.randi_range(1, 100) > sim.tuning.get_int("trade.visit_chance_percent"):
		return
	var candidates: Array[Market.Trader] = []
	for trader: Market.Trader in sim.traders:
		if trader.id != sim._last_trader_id or sim.traders.size() == 1:
			candidates.append(trader)
	open_trader_visit(sim, candidates[draw.randi_range(0, candidates.size() - 1)], draw)


## A tradesperson comes in with a few of their goods, drawn on the generator
## given, and waits at the desk.
static func open_trader_visit(sim: Simulation, trader: Market.Trader, draw: RandomNumberGenerator) -> void:
	var def := sim.data.trader_def(trader.id)
	sim._last_trader_id = trader.id
	trader.visiting = true
	trader.visit_day = sim.calendar.day
	trader.bills = 0
	trader.stock.clear()
	for entry: Dictionary in def["sells"]:
		if trader.standing < int(entry.get("min_standing", 0)):
			continue
		# Goods that only a resolution switch brings in (Q6's healing items).
		if entry.has("needs") and not bool(sim.tuning.value(str(entry["needs"]))):
			continue
		for i: int in range(draw.randi_range(1, sim.tuning.get_int("trade.stock_most_of_each"))):
			trader.stock.append({"uid": sim._new_uid(), "item": str(entry["item"])})
	sim._stock_furnishings(trader)
	Reading.offer(sim, trader)  # Reagents, with reading at the desk on (K3).
	var greetings: Array = (def["greetings"] as Dictionary).get(Market.attitude(trader.standing, sim.tuning), [])
	trader.greeting = sim._pick_line(draw, greetings)
	trader.bill_buys.clear()
	trader.bill_sells.clear()
	trader.bargain = null
	trader.haggled = false
	trader.walk_noted = false
	var key := Simulation.trade_key(trader.id)
	var terms_talk := Conversation.new(sim.data.dialogs["trade_talk"], key, "%d|trade_talk:%s:%d" % [sim.rng_seed, trader.id, sim.calendar.day])
	sim.conversations[key] = terms_talk
	var talk := sim._trade_context(trader, terms_talk)
	# What they heard of a road on the way, which the desk notes (Q7).
	talk.road_talk = RoadNotes.from_trader(sim, trader)
	terms_talk.start(talk)
	sim._log("%s, the %s, came in to trade." % [trader.name, trader.trade])
	# MED-8: with medicine on, what they can make from a part the guild holds.
	Remedies.offer(sim, trader)
