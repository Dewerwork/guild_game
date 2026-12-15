class_name Interview
extends RefCounted
## The context for seeing a client at the front desk and filling in the
## posting form with them. Runs data/dialog/quest_intake.json.
##
## It holds no state of its own between calls: the form, the haggling and the
## client's hidden purse and beliefs live on the Quest; who said what, and
## patience, live on the Conversation.
##
## The client is a witness, not an oracle. What they say about trouble, about
## how hard the job is, and about how many hands it needs comes from their
## beliefs, drawn once when they arrive. Beliefs can be wrong or missing. The
## graph never reads the quest's true rank, hidden hazards or party size.
##
## The price: the client opens at the quest's reward at their own estimate of
## the rank. Each rank the clerk rates it above that estimate multiplies the
## price by (1 + rank_price_percent / 100), up to max_rank_steps_above_claim;
## each rank below divides it. Haggling moves offer_percent toward the client's
## hidden ceiling_percent.
##
## Asked about the road, the client says what they heard of it on the way in
## (RoadNotes.client_talk), and the desk notes it (Q7).
##
## With the facts on (K5), where the signs a client gave fit more than one
## creature in the bestiary, asked what it looks like they say more
## (FactsToTags.more_signs), and the desk notes it.
##
## A plot client's own questions are the hub's topics, asked in an approach
## (PlotInterview; plot P4 brief, 7.1). Anyone else offers none, and the hub
## shows no topics.

const SPEC := {
	"public": ["has_deadline", "fee_open", "fee_agreed", "rating_vs_claim", "guarded", "has_road", "has_more_signs"],
	"private": ["party_hint", "difficulty", "has_rumour", "haggle_result"],
	"effects": ["open_form", "open_fee", "haggle", "accept_fee", "hear_road"],
	"lookups": [
		"client_name", "client_about", "client_text", "greeting", "title", "distance_text", "work_text", "deadline_text",
		"claimed", "claimed_a", "rating", "rating_a", "offer", "agreed", "ask", "ask_small", "ask_big", "rumour",
		"guarded_line", "road_talk", "more_signs",
	],
	"public_lookups": ["client_name", "offer", "agreed", "ask_small", "ask_big"],
	"speakers": ["clerk", "client", "narrator"],
	"end_reasons": ["walked_out", "turned_away", "posted"],
	"required_choices": ["talk_fee", "haggle_small", "haggle_big", "accept_fee", "turn_away"],
	"notes": true,
	"patience_costs": "interview.patience_cost",
	"topics": true,
}

const NUMBER_WORDS: Array[String] = [
	"no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten",
	"eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty",
]

var data: GameData
var tuning: Tuning
var quest: Quest
var conversation: Conversation
## What the client would say of the road, if asked: {"road_id", "words",
## "line"} (RoadNotes.client_talk), or {} for none.
var road_talk: Dictionary = {}
## What they said of it this step, for the Simulation to note: road_talk once
## said, until RoadNotes.from_client takes it.
var heard_road: Dictionary = {}
## The simulation, for a plot client's questions; null where an Interview is
## made only to price the form.
var sim: Simulation = null


func _init(game_data: GameData, quest_value: Quest, talk: Conversation, road_value: Dictionary = {},
		sim_value: Simulation = null) -> void:
	data = game_data
	tuning = game_data.tuning
	quest = quest_value
	conversation = talk
	road_talk = road_value
	sim = sim_value


## Draws the client's hidden temper, purse and beliefs when their slip arrives.
static func draw_client(target: Quest, game_data: GameData, seed_text: String, patience: String = "") -> void:
	var numbers := game_data.tuning
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_text.hash()
	target.client_patience = rng.randi_range(numbers.get_int("interview.patience_min"), numbers.get_int("interview.patience_max"))
	# A plot slip's client names their patience in words (INT-8; PB47). The
	# draw is made all the same, so the rest are drawn as for anyone.
	if not patience.is_empty():
		target.client_patience = int((numbers.value("interview.patience_words") as Dictionary)[patience])
	target.ceiling_percent = 100 + rng.randi_range(numbers.get_int("haggle.ceiling_percent_min"), numbers.get_int("haggle.ceiling_percent_max"))

	# A rumour: one of the real hidden hazards, if they heard of it; otherwise
	# sometimes a false one about a tag the slip does not mention.
	var heard: Array[String] = []
	for hazard: String in target.hidden_hazards:
		if rng.randi_range(1, 100) <= numbers.get_int("interview.rumour_true_percent"):
			heard.append(hazard)
	var tag := ""
	if not heard.is_empty():
		tag = heard[rng.randi_range(0, heard.size() - 1)]
	elif rng.randi_range(1, 100) <= numbers.get_int("interview.false_rumour_percent"):
		var others: Array[String] = []
		for candidate: String in game_data.tags:
			if not target.visible_tags.has(candidate) and not target.hidden_hazards.has(candidate):
				others.append(candidate)
		if not others.is_empty():
			tag = others[rng.randi_range(0, others.size() - 1)]
	target.belief_rumour_tag = tag
	target.belief_rumour = ""
	if not tag.is_empty():
		var own := str(target.rumour_lines.get(tag, ""))
		var generic: Array = game_data.rumour_lines.get(tag, [])
		if not own.is_empty():
			target.belief_rumour = own
		elif not generic.is_empty():
			target.belief_rumour = str(generic[rng.randi_range(0, generic.size() - 1)])

	# How hard they think it is. Someone who is right says so; someone who
	# does not know says the same as someone who thinks the slip is right.
	var gap := target.true_rank - target.claimed_rank
	var informed := gap != 0 and rng.randi_range(1, 100) <= numbers.get_int("interview.difficulty_true_percent")
	var misled := gap == 0 and rng.randi_range(1, 100) <= numbers.get_int("interview.difficulty_false_percent")
	if informed:
		target.belief_difficulty = "harder" if gap > 0 else "easier"
	elif misled:
		target.belief_difficulty = "harder" if rng.randi_range(0, 1) == 0 else "easier"
	else:
		target.belief_difficulty = "same" if rng.randi_range(0, 1) == 0 else "unsure"

	# How many hands they think it needs.
	var min_size := numbers.get_int("party.min_size")
	var max_size := numbers.get_int("party.max_size")
	target.belief_party = target.party_size
	if rng.randi_range(1, 100) > numbers.get_int("interview.party_hint_true_percent"):
		var off := -1 if rng.randi_range(0, 1) == 0 else 1
		var guess := target.party_size + off
		if guess < min_size or guess > max_size:
			guess = target.party_size - off
		target.belief_party = clampi(guess, min_size, max_size)


func spec() -> Dictionary:
	return SPEC


func speaker_name(role: String) -> String:
	match role:
		"clerk":
			return "You"
		"client":
			return quest.client_name
	return ""


func patience_cost(cost_name: String) -> int:
	return tuning.get_int("interview.patience_cost." + cost_name)


func note(text: String) -> void:
	if not quest.notes.has(text):
		quest.notes.append(text)


# --- A plot client's own questions (plot P4 brief, 7.1) ---------------------------


## The slip's questions open now, as topics; none for anyone else.
func topic_choices() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if sim != null:
		out = PlotInterview.choices(sim, quest, conversation)
	return out


func offers(topic_id: String) -> bool:
	return sim != null and PlotInterview.offers(sim, quest, conversation, topic_id)


## Nothing: a slip question's narration comes with its answer (PB70).
func clerk_line(_topic_id: String, _approach: String) -> String:
	return ""


func answer(topic_id: String, approach: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if sim != null:
		out = PlotInterview.ask(sim, quest, conversation, topic_id, approach)
	return out


## Out of patience: the graph's walk_out follows.
func talked_out() -> bool:
	return conversation.has_patience() and conversation.patience <= 0


# --- The rules -------------------------------------------------------------------


## True once the form has a rank, a party size and a fee shaken on.
func form_complete() -> bool:
	return quest.player_rating > 0 and quest.recommended_party_size > 0 and quest.agreed_reward > 0


## Ranks the clerk's rating stands above the client's estimate, as the price
## counts them: capped above, not below.
func rank_steps() -> int:
	var rating := quest.player_rating if quest.player_rating > 0 else quest.claimed_rank
	return mini(rating - quest.claimed_rank, tuning.get_int("interview.max_rank_steps_above_claim"))


## The copper the client would pay at a given percent of their opening.
func price(percent: int) -> int:
	var factor := pow(1.0 + tuning.get_float("interview.rank_price_percent") / 100.0, rank_steps())
	var step := tuning.get_int("haggle.round_to")
	var raw := float(quest.reward) * factor * float(percent) / 100.0
	return maxi(step, SimMath.round_half_up(raw / float(step)) * step)


func offer() -> int:
	return price(quest.offer_percent)


## Puts a rank on the form. Arguing it above the client's estimate wears on
## their patience, once for each rank step not argued before. Then they react.
func set_rating(rating: int) -> void:
	quest.player_rating = rating
	var above := rating - quest.claimed_rank
	if above > quest.argued_steps:
		conversation.spend_patience((above - quest.argued_steps) * tuning.get_int("interview.patience_per_rank_above"))
		quest.argued_steps = above
	conversation.interject("rank_react", self)


## One push for more money. step_percent is how much more the clerk asks for.
func haggle(step_percent: int) -> void:
	var ask_percent := quest.offer_percent + step_percent
	quest.last_ask = price(ask_percent)
	var ceiling := quest.ceiling_percent
	if quest.offer_percent >= ceiling:
		quest.haggle_result = "final"
		return
	var step := tuning.get_int("haggle.round_to")
	if ask_percent <= ceiling:
		var counter := quest.offer_percent + ceili(step_percent * tuning.get_float("haggle.concede_percent") / 100.0)
		counter = _rising(counter, ask_percent)
		if price(ask_percent) - price(counter) <= step:
			quest.offer_percent = ask_percent
			quest.agreed_reward = price(ask_percent)
			quest.haggle_result = "deal"
		else:
			quest.offer_percent = counter
			quest.haggle_result = "counter"
		return
	# Past their limit: they refuse, but edge a little way toward it.
	conversation.spend_patience(patience_cost("over_ceiling"))
	var edge := mini(ceiling, quest.offer_percent + maxi(1, floori(float(ceiling - quest.offer_percent) / 3.0)))
	edge = _rising(edge, ceiling)
	if price(edge) <= offer():
		quest.offer_percent = ceiling
		quest.haggle_result = "final"
	else:
		quest.offer_percent = edge
		quest.haggle_result = "refused"


## Moves a counter-offer up until it is worth more copper than the current
## offer, but never past limit.
func _rising(percent: int, limit: int) -> int:
	var out := percent
	while price(out) <= offer() and out < limit:
		out += 1
	return mini(out, limit)


# --- Conditions --------------------------------------------------------------


func pred_has_deadline(arg: Variant) -> bool:
	return quest.has_deadline() == bool(arg)


func pred_fee_open(arg: Variant) -> bool:
	return quest.fee_open == bool(arg)


func pred_fee_agreed(arg: Variant) -> bool:
	return (quest.agreed_reward > 0) == bool(arg)


## {"rating_vs_claim": "above" | "same" | "below"}: the clerk's rating against
## the client's own estimate.
func pred_rating_vs_claim(arg: Variant) -> bool:
	var rating := quest.player_rating if quest.player_rating > 0 else quest.claimed_rank
	var side := "same"
	if rating > quest.claimed_rank:
		side = "above"
	elif rating < quest.claimed_rank:
		side = "below"
	return side == str(arg)


func pred_party_hint(arg: Variant) -> bool:
	return quest.belief_party == int(arg)


func pred_difficulty(arg: Variant) -> bool:
	return quest.belief_difficulty == str(arg)


func pred_has_rumour(arg: Variant) -> bool:
	return (not quest.belief_rumour.is_empty()) == bool(arg)


## {"guarded": bool}: whether this client holds something back that only a
## kind word turns up (a curated quest's detail whose approach is "warm").
func pred_guarded(arg: Variant) -> bool:
	return (not lookup_guarded_line().is_empty()) == bool(arg)


func pred_haggle_result(arg: Variant) -> bool:
	return quest.haggle_result == str(arg)


## {"has_road": bool}: whether the work is down a road the client can speak of.
func pred_has_road(arg: Variant) -> bool:
	return (not road_talk.is_empty()) == bool(arg)


## {"has_more_signs": bool}: whether the client can say more of what the
## creature looks like, the signs they gave fitting another too (K5).
func pred_has_more_signs(arg: Variant) -> bool:
	return (not lookup_more_signs().is_empty()) == bool(arg)


# --- Effects -------------------------------------------------------------------


func eff_open_form(_arg: Variant) -> void:
	quest.form_open = true


func eff_open_fee(_arg: Variant) -> void:
	quest.fee_open = true


## {"haggle": "small" | "big"}
func eff_haggle(arg: Variant) -> void:
	haggle(tuning.get_int("haggle.%s_step_percent" % str(arg)))


func eff_accept_fee(_arg: Variant) -> void:
	quest.agreed_reward = offer()


## The client has said what they heard of the road: the desk notes it.
func eff_hear_road(_arg: Variant) -> void:
	heard_road = road_talk


# --- Values ------------------------------------------------------------------------


func lookup_client_name() -> String:
	return quest.client_name


func lookup_road_talk() -> String:
	return str(road_talk.get("line", ""))


func lookup_more_signs() -> String:
	return FactsToTags.more_signs(quest, data)


func lookup_client_about() -> String:
	return quest.client_about


func lookup_client_text() -> String:
	return quest.client_text


## How the client greets the clerk, with a space after it, or "".
func lookup_greeting() -> String:
	return quest.client_greeting + " " if not quest.client_greeting.is_empty() else ""


func lookup_title() -> String:
	return quest.title


func lookup_distance_text() -> String:
	if quest.distance_days == 1:
		return "a day's walk"
	return "%s days' walk" % _number(quest.distance_days)


func lookup_work_text() -> String:
	if quest.work_days == 1:
		return "a day's work"
	return "%s days' work" % _number(quest.work_days)


func lookup_deadline_text() -> String:
	if not quest.has_deadline():
		return ""
	return "a day" if quest.deadline_days == 1 else "%s days" % _number(quest.deadline_days)


func lookup_claimed() -> String:
	return data.rank_letter(quest.claimed_rank)


func lookup_claimed_a() -> String:
	return _article(lookup_claimed())


func lookup_rating() -> String:
	return data.rank_letter(quest.player_rating) if quest.player_rating > 0 else lookup_claimed()


func lookup_rating_a() -> String:
	return _article(lookup_rating())


func lookup_offer() -> int:
	return offer()


func lookup_agreed() -> int:
	return quest.agreed_reward


func lookup_ask() -> int:
	return quest.last_ask


func lookup_ask_small() -> int:
	return price(quest.offer_percent + tuning.get_int("haggle.small_step_percent"))


func lookup_ask_big() -> int:
	return price(quest.offer_percent + tuning.get_int("haggle.big_step_percent"))


## What they say only to a kind word, from the quest's record, or "".
func lookup_guarded_line() -> String:
	var block: Variant = data.quest_def(quest.def_id).get("onboarding", {})
	var detail: Variant = (block as Dictionary).get("detail", {}) if block is Dictionary else {}
	if not detail is Dictionary or str((detail as Dictionary).get("approach", "")) != "warm":
		return ""
	return str(detail.get("line", ""))


func lookup_rumour() -> String:
	return quest.belief_rumour


static func _number(count: int) -> String:
	return NUMBER_WORDS[count] if count >= 0 and count < NUMBER_WORDS.size() else str(count)


## "an F-rank job" but "a D-rank job".
static func _article(letter: String) -> String:
	return "an" if "FEAS".contains(letter) else "a"
