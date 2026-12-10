extends GutTest
## The conversation engine, on a small graph made for these tests.

const FIXTURE := "res://tests/fixtures/dialog_test.json"


## Stands in for a real conversation's context (Interview, HallTalk).
class FakeContext:
	extends RefCounted

	const SPEC := {
		"public": [],
		"private": ["knows"],
		"effects": ["bump"],
		"lookups": ["name", "count", "secrets"],
		"public_lookups": ["count"],
		"speakers": ["you", "them"],
		"end_reasons": ["goodbye", "walked_out"],
		"required_choices": ["bye"],
		"notes": true,
		"patience_costs": "test.cost",
	}

	var knows: bool = false
	var count: int = 0
	var notes: Array[String] = []

	func spec() -> Dictionary:
		return SPEC

	func pred_knows(arg: Variant) -> bool:
		return knows == bool(arg)

	func eff_bump(arg: Variant) -> void:
		count += int(arg)

	func lookup_name() -> String:
		return "Ada"

	func lookup_count() -> int:
		return count

	func lookup_secrets() -> Array:
		return ["The well is cursed."]

	func patience_cost(_name: String) -> int:
		return 1

	func note(text: String) -> void:
		notes.append(text)

	func speaker_name(role: String) -> String:
		return "You" if role == "you" else "Them"


## A context that offers topics only some of the time (plot P4 brief, 7.1).
class OfferingContext:
	extends FakeContext

	var offered: Array[Dictionary] = []

	func topic_choices() -> Array[Dictionary]:
		return offered

	func clerk_line(_topic_id: String, _approach: String) -> String:
		return ""

	func answer(topic_id: String, _approach: String) -> Array[Dictionary]:
		return [{"speaker": "them", "text": "About %s." % topic_id}]

	func talked_out() -> bool:
		return false


func _graph() -> DialogScript:
	return DialogScript.from_file(FIXTURE)


func _doc() -> Dictionary:
	return GameData.read_json(FIXTURE)


func _started(patience: int = -1, seed_text: String = "test") -> Conversation:
	var conversation := Conversation.new(_graph(), "test", seed_text, patience)
	conversation.start(FakeContext.new())
	return conversation


func _ids(choices: Array[Dictionary]) -> PackedStringArray:
	var out := PackedStringArray()
	for choice: Dictionary in choices:
		out.append(str(choice["id"]))
	return out


func _texts(conversation: Conversation) -> PackedStringArray:
	var out := PackedStringArray()
	for line: Dictionary in conversation.transcript:
		out.append(str(line["text"]))
	return out


func test_the_fixture_graph_is_valid() -> void:
	var tuning := Tuning.new({"test": {"cost": {"question": 1}}})
	assert_eq(_graph().validate(FakeContext.SPEC, tuning), [] as Array[String])


func test_starting_says_the_opening_and_stops_at_the_hub() -> void:
	var conversation := _started()
	assert_eq(conversation.transcript.size(), 1)
	assert_true(["Hi, Ada.", "Hello, Ada.", "Morning, Ada."].has(conversation.transcript[0]["text"]), "a variant, filled in")
	assert_eq(conversation.transcript[0]["name"], "Them")
	assert_eq(conversation.node_id, "hub")
	assert_eq(_ids(conversation.choices(FakeContext.new())), PackedStringArray(["weather", "count", "bye"]),
		"secret waits until weather is asked")


func test_a_once_choice_goes_and_unlocks_what_requires_it() -> void:
	var ctx := FakeContext.new()
	var conversation := Conversation.new(_graph(), "test", "test")
	conversation.start(ctx)
	assert_true(conversation.choose("weather", ctx))
	assert_eq(_texts(conversation).slice(1), PackedStringArray(["Nice weather?", "Lovely."]), "the player's line, then the answer")
	assert_eq(conversation.transcript[1]["speaker"], "you")
	assert_eq(PackedStringArray(ctx.notes), PackedStringArray(["Lovely."]), "a noted line is written down")
	assert_eq(_ids(conversation.choices(ctx)), PackedStringArray(["secret", "count", "bye"]))
	assert_false(conversation.choose("weather", ctx), "a once choice cannot be picked again")


func test_one_of_says_the_first_entry_whose_conditions_hold() -> void:
	var ctx := FakeContext.new()
	var conversation := Conversation.new(_graph(), "test", "test")
	conversation.start(ctx)
	conversation.choose("weather", ctx)
	conversation.choose("secret", ctx)
	assert_eq(_texts(conversation)[-1], "Nothing.")
	assert_eq(ctx.notes.size(), 1, "the fallback is not noted")

	var knowing := FakeContext.new()
	knowing.knows = true
	var other := Conversation.new(_graph(), "test", "test")
	other.start(knowing)
	other.choose("weather", knowing)
	other.choose("secret", knowing)
	assert_eq(_texts(other)[-1], "The well is cursed.", "an @list is looked up")
	assert_has(knowing.notes, "The well is cursed.")


func test_choice_text_is_filled_before_its_effects_and_lines_after() -> void:
	var ctx := FakeContext.new()
	var conversation := Conversation.new(_graph(), "test", "test")
	conversation.start(ctx)
	assert_eq(conversation.choices(ctx)[1]["text"], "The count is 0.")
	conversation.choose("count", ctx)
	assert_eq(_texts(conversation).slice(-2), PackedStringArray(["The count is 0.", "Now it is 1."]))
	assert_has(conversation.flags, "counted")
	assert_eq(conversation.node_id, "hub", "a node with no next returns to the hub")
	assert_true(conversation.choose("count", ctx), "a choice without once can be picked again")


func test_running_out_of_patience_says_the_answer_then_walks_out() -> void:
	var ctx := FakeContext.new()
	var conversation := Conversation.new(_graph(), "test", "test", 2)
	conversation.start(ctx)
	conversation.choose("weather", ctx)
	assert_eq(conversation.patience, 1)
	assert_false(conversation.ended)
	conversation.choose("secret", ctx)
	assert_eq(_texts(conversation).slice(-2), PackedStringArray(["Nothing.", "I'm off."]))
	assert_true(conversation.ended)
	assert_eq(conversation.end_reason, "walked_out")
	assert_eq(conversation.choices(ctx).size(), 0, "nothing more to say")


func test_without_patience_nobody_walks_out() -> void:
	var ctx := FakeContext.new()
	var conversation := Conversation.new(_graph(), "test", "test")
	conversation.start(ctx)
	conversation.choose("weather", ctx)
	conversation.choose("secret", ctx)
	assert_false(conversation.ended)
	assert_eq(conversation.mood(60, 30), "", "no mood without patience")


func test_an_interjection_speaks_and_returns_to_the_same_choices() -> void:
	var ctx := FakeContext.new()
	var conversation := Conversation.new(_graph(), "test", "test")
	conversation.start(ctx)
	var before := _ids(conversation.choices(ctx))
	conversation.interject("aside", ctx)
	assert_eq(_texts(conversation)[-1], "By the way.")
	assert_eq(_ids(conversation.choices(ctx)), before)


func test_an_end_node_closes_the_conversation() -> void:
	var ctx := FakeContext.new()
	var conversation := Conversation.new(_graph(), "test", "test")
	conversation.start(ctx)
	conversation.choose("bye", ctx)
	assert_true(conversation.ended)
	assert_eq(conversation.end_reason, "goodbye")
	assert_eq(_texts(conversation)[-1], "Bye, then.")


func test_the_same_seed_gives_the_same_words() -> void:
	var first := _started(-1, "seed-a")
	var second := _started(-1, "seed-a")
	assert_eq(_texts(first), _texts(second))
	var differs := false
	for i: int in range(20):
		if _texts(_started(-1, "seed-%d" % i)) != _texts(first):
			differs = true
	assert_true(differs, "other seeds pick other variants")


func test_mood_words_follow_the_patience_left() -> void:
	var conversation := Conversation.new(_graph(), "test", "test", 10)
	assert_eq(conversation.mood(60, 30), "Calm")
	conversation.spend_patience(5)
	assert_eq(conversation.mood(60, 30), "Edgy")
	conversation.spend_patience(3)
	assert_eq(conversation.mood(60, 30), "Fed up")


func test_the_validator_rejects_a_private_condition_on_a_choice() -> void:
	var doc := _doc()
	doc["nodes"]["hub"]["choices"][0]["requires"] = [{"knows": true}]
	var problems := DialogScript.from_dict(doc, "bad").validate(FakeContext.SPEC)
	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "private")


func test_the_validator_rejects_a_private_value_in_choice_text() -> void:
	var doc := _doc()
	doc["nodes"]["hub"]["choices"][0]["text"] = "Hello, {name}."
	var problems := DialogScript.from_dict(doc, "bad").validate(FakeContext.SPEC)
	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "not a public value")


func test_the_validator_rejects_effects_on_a_line() -> void:
	var doc := _doc()
	doc["nodes"]["weather"]["say"][0]["effects"] = [{"bump": 1}]
	var problems := DialogScript.from_dict(doc, "bad").validate(FakeContext.SPEC)
	assert_eq(problems.size(), 1)
	assert_string_contains(problems[0], "Lines carry no effects")


func test_the_validator_finds_broken_links_and_unknown_names() -> void:
	var doc := _doc()
	doc["nodes"]["hub"]["choices"][0]["next"] = "nowhere"
	doc["nodes"]["hub"]["choices"][2]["effects"] = [{"explode": true}]
	doc["nodes"]["bye"]["next"] = "end:vanished"
	doc["nodes"]["counted"]["say"][0]["text"] = "{mystery}"
	doc["nodes"]["secret"]["say"][0]["one_of"][0]["when"] = [{"psychic": true}]
	var problems := DialogScript.from_dict(doc, "bad").validate(FakeContext.SPEC)
	assert_eq(problems.size(), 5, "\n".join(PackedStringArray(problems)))


func test_the_validator_wants_the_required_choices_and_patience_costs() -> void:
	var doc := _doc()
	(doc["nodes"]["hub"]["choices"] as Array).pop_back()
	var problems := DialogScript.from_dict(doc, "bad").validate(FakeContext.SPEC, Tuning.new({}))
	assert_eq(problems.size(), 3, "\n".join(PackedStringArray(problems)))
	var joined := "\n".join(PackedStringArray(problems))
	assert_string_contains(joined, "missing the choice bye")
	assert_string_contains(joined, "tuning has no test.cost.question")


func test_a_hub_may_offer_topics_only_while_the_context_has_some() -> void:
	# Plot P4 brief, 7.1 (PB69): "topics": "offered"; an empty clerk's line is not said.
	var doc := _doc()
	doc["nodes"]["hub"]["topics"] = "offered"
	var conversation := Conversation.new(DialogScript.from_dict(doc, "offered"), "test", "test")
	var ctx := OfferingContext.new()
	conversation.start(ctx)
	assert_false(conversation.has_topics(ctx), "none on offer")
	assert_eq(_ids(conversation.choices(ctx)), PackedStringArray(["weather", "count", "bye"]), "the hub as ever")
	assert_false(conversation.ask("about", "warm", ctx))
	ctx.offered = [{"id": "about", "text": "About it?", "heading": "Them", "topic": true}]
	assert_true(conversation.has_topics(ctx))
	assert_eq(_ids(conversation.choices(ctx)), PackedStringArray(["about", "weather", "count", "bye"]), "topics first")
	var before := conversation.transcript.size()
	assert_true(conversation.ask("about", "warm", ctx))
	assert_eq(_texts(conversation).slice(before), PackedStringArray(["About about."]), "no empty line for the clerk")
	var spec := FakeContext.SPEC.duplicate(true)
	spec["topics"] = true
	var tuning := Tuning.new({"test": {"cost": {"question": 1}}})
	assert_eq(DialogScript.from_dict(doc, "offered").validate(spec, tuning), [] as Array[String])
	doc["nodes"]["hub"]["topics"] = "sometimes"
	assert_has(DialogScript.from_dict(doc, "offered").validate(spec, tuning),
		"Dialog offered node hub has topics \"sometimes\"; it is true, or \"offered\" for topics only while the client has some.")
