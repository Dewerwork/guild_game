extends GutTest
## Promises (TLK-10): each kind kept and broken, their words on the file and
## the dispatch form, what offers them, and that a death or departure ends
## one without a word.

const H := preload("res://tests/helpers.gd")


## Three in town, nobody sociable enough to sit together, and an undead job
## posted for two. a trusts and likes the clerk.
func _sim(overrides: Dictionary = {}, a_fields: Dictionary = {}) -> Simulation:
	var a := {"name": "Linna Kesh", "trust": 60, "liking": 60, "temperament": {"sociability": 20}}
	a.merge(a_fields, true)
	var sim := H.quiet_sim({"visible_tags": ["undead"]}, [
		H.adventurer("a", "Fighter", "D", a),
		H.adventurer("b", "Cleric", "D", {"name": "Corvin Ashby", "temperament": {"sociability": 20}}),
		H.adventurer("c", "Rogue", "D", {"name": "Hal Dray", "temperament": {"sociability": 20}}),
	], overrides)
	H.post(sim, "q1", "D", 2)
	return sim


func _events(sim: Simulation, type: String) -> Array:
	return sim.events.events.filter(func(e: Dictionary) -> bool: return e["type"] == type)


func _kinds(adventurer: Adventurer) -> Array:
	return adventurer.promises.map(func(p: Dictionary) -> String: return str(p["kind"]))


func test_a_promise_is_written_once_with_its_terms() -> void:
	var sim := _sim()
	var a := sim.find_adventurer("a")
	assert_eq(sim.promise_clerk_words(a, "keep_apart", "b"), "You won't be sent out with Corvin before day 29. I promise you that.")
	var promise := sim.make_promise(a, "keep_apart", "b")
	assert_eq(promise["until"], 29, "promises.json's days for keep_apart")
	assert_eq(promise["words"], "to keep them from Corvin until day 29")
	assert_eq(_kinds(a), ["keep_apart"])
	assert_eq(sim.make_promise(a, "keep_apart", "b"), {}, "the same promise is not made twice")
	var made := _events(sim, "promise_made")
	assert_eq(made.size(), 1)
	assert_eq(made[0]["people"], {"a": "promised", "clerk": "promised_them"})
	assert_eq(made[0]["facts"]["person"], "b")
	assert_eq(int(made[0]["facts"]["until"]), 29)
	assert_true(sim.knowledge.knows_event(int(made[0]["id"])), "the terms are on file")
	assert_eq(sim.adventurer_view(a)["promises"], ["Promised to keep them from Corvin until day 29."])
	var on_file: Array = sim.knowledge.entries.filter(func(e: Dictionary) -> bool: return (e["events"] as Array).has(int(made[0]["id"])))
	assert_eq(on_file.size(), 1)
	assert_eq(on_file[0]["words"], "Promised Linna Kesh to keep them from Corvin until day 29.")


func test_send_with_is_kept_together_and_broken_apart() -> void:
	var together := _sim()
	var a := together.find_adventurer("a")
	together.make_promise(a, "send_with", "b")
	var trust := a.trust
	assert_true(H.send(together, "q1", ["a", "b"])["ok"])
	assert_eq(a.promises, [], "kept, and done with")
	assert_eq(a.trust, trust + 5, "promise.kept_trust")
	assert_eq(_events(together, "promise_kept").size(), 1)
	assert_eq(int(_events(together, "promise_kept")[0]["size"]), 2)

	var apart := _sim()
	a = apart.find_adventurer("a")
	apart.make_promise(a, "send_with", "b")
	trust = a.trust
	var liking := a.liking
	assert_true(H.send(apart, "q1", ["a", "c"])["ok"])
	assert_eq(a.promises, [])
	assert_eq(a.trust, trust - 12, "promise.broken_trust")
	assert_eq(a.liking, liking - 5, "promise.broken_liking")
	var broken := _events(apart, "promise_broken")
	assert_eq(broken.size(), 1)
	assert_eq(int(broken[0]["size"]), 3)
	assert_true(apart.knowledge.knows_event(int(broken[0]["id"])))

	var without := _sim()
	a = without.find_adventurer("a")
	without.make_promise(a, "send_with", "b")
	assert_true(H.send(without, "q1", ["b", "c"])["ok"], "b sent out without a")
	assert_eq(_events(without, "promise_broken").size(), 1)

	var late := _sim()
	a = late.find_adventurer("a")
	late.make_promise(a, "send_with", "b")
	a.promises[0]["until"] = late.calendar.day
	late.end_day()
	assert_eq(_events(late, "promise_broken").size(), 1, "the days ran out")


func test_keep_apart_breaks_when_sent_together_and_is_kept_by_time() -> void:
	var fine := _sim()
	var a := fine.find_adventurer("a")
	fine.make_promise(a, "keep_apart", "b")
	assert_true(H.send(fine, "q1", ["a", "c"])["ok"], "with someone else is fine")
	assert_eq(_kinds(a), ["keep_apart"])

	var sim := _sim()
	a = sim.find_adventurer("a")
	sim.make_promise(a, "keep_apart", "b")
	assert_true(H.send(sim, "q1", ["a", "b"])["ok"])
	assert_eq(a.promises, [])
	assert_eq(_events(sim, "promise_broken").size(), 1)

	var patient := _sim()
	a = patient.find_adventurer("a")
	patient.make_promise(a, "keep_apart", "b")
	a.promises[0]["until"] = patient.calendar.day
	patient.end_day()
	assert_eq(a.promises, [])
	assert_eq(_events(patient, "promise_kept").size(), 1)


func test_keep_together_minds_who_could_have_gone() -> void:
	var sim := _sim()
	sim.relations.pair_of("a", "b")["romance"] = "couple"
	var a := sim.find_adventurer("a")
	sim.make_promise(a, "keep_together", "b")
	assert_true(H.send(sim, "q1", ["a"])["ok"])
	assert_eq(_events(sim, "promise_broken").size(), 1, "sent out without a partner who could have come")

	var hurt := _sim()
	hurt.relations.pair_of("a", "b")["romance"] = "couple"
	a = hurt.find_adventurer("a")
	hurt.make_promise(a, "keep_together", "b")
	hurt.find_adventurer("b").injure(Adventurer.Condition.HURT, hurt.tuning, "", 0, hurt.knowledge)
	assert_true(H.send(hurt, "q1", ["a"])["ok"])
	assert_eq(_kinds(a), ["keep_together"], "the partner was hurt, so no promise broken")

	var left := _sim()
	left.relations.pair_of("a", "b")["romance"] = "couple"
	a = left.find_adventurer("a")
	left.make_promise(a, "keep_together", "b")
	assert_true(H.send(left, "q1", ["b"])["ok"], "the partner sent out without them")
	assert_eq(_events(left, "promise_broken").size(), 1)


func test_work_soon_rest_and_no_tag() -> void:
	var soon := _sim()
	var a := soon.find_adventurer("a")
	soon.make_promise(a, "work_soon", "")
	assert_true(H.send(soon, "q1", ["a"])["ok"])
	assert_eq(_events(soon, "promise_kept").size(), 1, "work soon, kept by sending them")
	var waited := _sim()
	a = waited.find_adventurer("a")
	waited.make_promise(a, "work_soon", "")
	a.promises[0]["until"] = waited.calendar.day
	waited.end_day()
	assert_eq(_events(waited, "promise_broken").size(), 1, "and broken by the days running out")

	var rest := _sim()
	a = rest.find_adventurer("a")
	rest.make_promise(a, "rest", "")
	assert_true(H.send(rest, "q1", ["a"])["ok"])
	assert_eq(_events(rest, "promise_broken").size(), 1, "rest, broken by sending them")
	var rested := _sim()
	a = rested.find_adventurer("a")
	rested.make_promise(a, "rest", "")
	a.promises[0]["until"] = rested.calendar.day
	rested.end_day()
	assert_eq(_events(rested, "promise_kept").size(), 1)

	var tagged := _sim()
	a = tagged.find_adventurer("a")
	tagged.make_promise(a, "no_tag", "undead")
	assert_eq(a.promises[0]["words"], "no undead work until day 29")
	assert_true(H.send(tagged, "q1", ["a"])["ok"])
	assert_eq(_events(tagged, "promise_broken").size(), 1, "an undead job")
	var kept := _sim()
	a = kept.find_adventurer("a")
	kept.make_promise(a, "no_tag", "beasts")
	assert_true(H.send(kept, "q1", ["a"])["ok"])
	assert_eq(_kinds(a), ["no_tag"], "the job showed no beasts")


func test_a_death_or_a_departure_ends_a_promise_without_a_word() -> void:
	var sim := _sim({"loyalty.leave_at": 15})
	var a := sim.find_adventurer("a")
	sim.find_adventurer("b").loyalty = 10
	sim.make_promise(a, "send_with", "b")
	sim.make_promise(a, "rest", "")
	sim.find_adventurer("c").promises.append({"kind": "work_soon", "person": "", "tag": "", "until": 40, "made": 1, "words": "x", "event": 0})
	H.end_days(sim, 7)
	assert_false(sim.find_adventurer("b").on_roster)
	assert_eq(_kinds(a), ["rest"], "the promise about b is gone; the other stands")
	assert_eq(_events(sim, "promise_kept").size() + _events(sim, "promise_broken").size(), 0)
	sim.find_adventurer("c").loyalty = 10
	H.end_days(sim, 7)
	assert_eq(sim.find_adventurer("c").promises, [], "their own promises go with them")


func test_the_dispatch_form_warns_in_words() -> void:
	var sim := _sim()
	var a := sim.find_adventurer("a")
	sim.make_promise(a, "keep_apart", "b")
	assert_eq(Array(sim.promise_warnings("q1", ["a", "b"])), ["You promised Linna you would keep them from Corvin until day 29."])
	assert_eq(Array(sim.promise_warnings("q1", ["a", "c"])), [])
	sim.make_promise(a, "no_tag", "undead")
	assert_eq(Array(sim.promise_warnings("q1", ["a", "c"])), ["You promised Linna no undead work until day 29."])
	sim.make_promise(sim.find_adventurer("c"), "work_soon", "")
	assert_eq(Array(sim.promise_warnings("q1", ["b"])), [], "work soon has no warning: nothing on the form breaks it")


func test_promises_are_offered_from_what_the_clerk_knows() -> void:
	var sim := _sim({"refusal.dread_morale_at": 45}, {"dreads": ["undead"], "morale": 40})
	var a := sim.find_adventurer("a")
	assert_eq(sim.promise_offers(a), [], "nothing known, nothing to promise")
	# A refusal the clerk saw on the form offers a promise against the tag.
	var refused := H.send(sim, "q1", ["a"])
	assert_eq(refused.get("reason", ""), "dread")
	var offers := sim.promise_offers(a)
	assert_eq(offers.size(), 1)
	assert_eq(offers[0]["kind"], "no_tag")
	assert_eq(offers[0]["arg"], "undead")
	assert_eq(offers[0]["label"], "Promise them no undead work")
	sim.talk("a")
	var choices: Array = sim.conversation_view("adventurer:a")["choices"]
	var offered: Array = choices.filter(func(c: Dictionary) -> bool: return str(c["id"]).begins_with("promise:"))
	assert_eq(offered.size(), 1)
	assert_eq(offered[0]["id"], "promise:no_tag:undead")
	assert_eq(offered[0]["heading"], "Promises")
	var result := sim.ask("adventurer:a", "promise:no_tag:undead", "warm")
	assert_true(result["ok"])
	var transcript: Array = result["conversation"]["transcript"]
	assert_eq(transcript[-2]["text"], "No undead work for you until day 29. You have my word.", "the clerk's words")
	assert_true(str(transcript[-1]["text"]).contains("forget") or str(transcript[-1]["text"]).contains("hold you"), str(transcript[-1]))
	assert_eq(_kinds(a), ["no_tag"])
	assert_eq(sim.promise_offers(a), [], "made, so no longer offered")
	# Grief seen on the form offers rest.
	var c := sim.find_adventurer("c")
	c.grieving_until = sim.calendar.day + 7
	c.grieving_for = "b"
	assert_eq(H.send(sim, "q1", ["c"]).get("reason", ""), "grieving")
	assert_eq(sim.promise_offers(c)[0]["kind"], "rest")
	# A falling-out the clerk knows of offers to keep them apart.
	a.relations["c"]["trust"] = 30
	sim.ask("adventurer:a", "work", "warm")
	assert_eq(Array(sim.known_fallings_out("a")), ["c"])
	assert_true(sim.promise_offers(a).any(func(o: Dictionary) -> bool: return o["kind"] == "keep_apart" and o["arg"] == "c"))
	# A wedding the clerk saw offers to keep the couple together.
	sim.relations.pair_of("a", "b")["romance"] = "couple"
	assert_false(sim.promise_offers(a).any(func(o: Dictionary) -> bool: return o["kind"] == "keep_together"), "a couple the clerk has not heard of")
	Romance.marry(sim, a, sim.find_adventurer("b"))
	assert_true(sim.promise_offers(a).any(func(o: Dictionary) -> bool: return o["kind"] == "keep_together" and o["arg"] == "b"))
	# Turning down their request for work offers work soon.
	assert_false(sim.promise_offers(c).any(func(o: Dictionary) -> bool: return o["kind"] == "work_soon"))
	DeskVisits.open_request(sim, c)
	sim.choose(Simulation.request_key("c"), "refuse_reason")
	assert_true(sim.promise_offers(c).any(func(o: Dictionary) -> bool: return o["kind"] == "work_soon"))


func test_promises_replay_the_same() -> void:
	var first := _sim({"refusal.dread_morale_at": 45}, {"dreads": ["undead"], "morale": 40})
	H.send(first, "q1", ["a"])
	first.talk("a")
	first.ask("adventurer:a", "promise:no_tag:undead", "warm")
	first.choose("adventurer:a", "goodbye")
	first.end_day()
	H.send(first, "q1", ["a", "b"])
	H.end_days(first, 3)
	var replay := Simulation.new(first.data, first.rng_seed)
	for action: Dictionary in first.action_log:
		replay.apply_action(action)
	assert_eq(JSON.stringify(replay.snapshot()), JSON.stringify(first.snapshot()))
