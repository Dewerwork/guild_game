class_name SignUp
extends RefCounted
## The context for signing up an applicant at the front desk and filling in
## their sign-up form. Runs data/dialog/sign_up.json.
##
## It holds no state of its own between calls. The form lives on the
## applicant's Adventurer; who said what, and patience, live on the
## Conversation. Everything the applicant says comes from their own sheet
## (its "sign_up" lines), so an honest applicant's answers are accurate and a
## boastful one's are not. The graph never reads their true rank, best class,
## skills, loyalty or morale.

const SPEC := {
	"public": ["class_set", "rank_set", "rating_vs_claim", "class_vs_claim", "sat_mark"],
	"private": ["has_line"],
	"effects": ["open_form", "explain_rating"],
	"lookups": [
		"name", "claimed_class", "claimed_class_a", "claimed_rank", "form_class", "form_class_a", "rating", "mark_result",
		"pitch", "experience", "motivation", "limits", "react_class_same", "react_class_other", "react_rank_same",
		"react_rank_above", "react_rank_below", "explained", "signed", "turned_away", "leave",
	],
	"public_lookups": ["name", "claimed_class", "claimed_rank", "form_class", "rating"],
	"speakers": ["clerk", "applicant", "narrator"],
	"end_reasons": ["walked_out", "turned_away", "signed"],
	"required_choices": ["turn_away"],
	"notes": true,
	"patience_costs": "sign_up.patience_cost",
}

## How The Mark went, by its band, for the narrator.
const MARK_WORDS := {
	"clear_pass": "passes clearly", "pass": "passes", "narrow_pass": "scrapes a pass",
	"fail": "fails", "clear_fail": "fails badly",
}

var data: GameData
var tuning: Tuning
var applicant: Adventurer
var conversation: Conversation


func _init(game_data: GameData, who: Adventurer, talk: Conversation) -> void:
	data = game_data
	tuning = game_data.tuning
	applicant = who
	conversation = talk


## An applicant's patience at the desk: their sheet's, or drawn from tuning
## with a generator of its own, so it never moves the simulation's rolls.
static func draw_patience(who: Adventurer, game_data: GameData, seed_text: String) -> int:
	var lines: Variant = who.sheet.get("sign_up", {})
	if lines is Dictionary and (lines as Dictionary).has("patience"):
		return int(lines["patience"])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_text.hash()
	return rng.randi_range(game_data.tuning.get_int("sign_up.patience_min"), game_data.tuning.get_int("sign_up.patience_max"))


func spec() -> Dictionary:
	return SPEC


func speaker_name(role: String) -> String:
	match role:
		"clerk":
			return "You"
		"applicant":
			return applicant.name
	return ""


func patience_cost(cost_name: String) -> int:
	return tuning.get_int("sign_up.patience_cost." + cost_name)


func note(text: String) -> void:
	if not applicant.form_notes.has(text):
		applicant.form_notes.append(text)


# --- The rules -------------------------------------------------------------------


## True once the form has a class and a rank.
func form_complete() -> bool:
	return not applicant.form_class.is_empty() and applicant.form_rating > 0


## Puts a class on the form, and the applicant reacts.
func set_class(cls: String) -> void:
	applicant.form_class = cls
	conversation.interject("class_react", self)


## Puts a rank on the form, and the applicant reacts.
func set_rating(rating: int) -> void:
	applicant.form_rating = rating
	conversation.interject("rank_react", self)


# --- Conditions --------------------------------------------------------------


func pred_class_set(arg: Variant) -> bool:
	return (not applicant.form_class.is_empty()) == bool(arg)


func pred_rank_set(arg: Variant) -> bool:
	return (applicant.form_rating > 0) == bool(arg)


## {"rating_vs_claim": "above" | "same" | "below"}: the rank on the form
## against the rank they claimed. "same" before any rank is written.
func pred_rating_vs_claim(arg: Variant) -> bool:
	var side := "same"
	if applicant.form_rating > applicant.claimed_rank:
		side = "above"
	elif applicant.form_rating > 0 and applicant.form_rating < applicant.claimed_rank:
		side = "below"
	return side == str(arg)


## {"class_vs_claim": "same" | "other"}: the class on the form against the
## class they say they are. "same" before any class is written.
func pred_class_vs_claim(arg: Variant) -> bool:
	var side := "same"
	if not applicant.form_class.is_empty() and applicant.form_class != applicant.class_claimed:
		side = "other"
	return side == str(arg)


## True once they have sat The Mark, the F exam, at the desk (D5).
func pred_sat_mark(arg: Variant) -> bool:
	return (not applicant.exams.is_empty()) == bool(arg)


## {"has_line": "react_class_same"}: true if their sheet has lines of their own for it.
func pred_has_line(arg: Variant) -> bool:
	return not applicant.sign_up_lines(str(arg)).is_empty()


# --- Effects -------------------------------------------------------------------


func eff_open_form(_arg: Variant) -> void:
	applicant.form_open = true


func eff_explain_rating(_arg: Variant) -> void:
	applicant.rating_explained = true


# --- Values ------------------------------------------------------------------------


func lookup_name() -> String:
	return applicant.name


func lookup_claimed_class() -> String:
	return applicant.class_claimed


func lookup_claimed_class_a() -> String:
	return _article_for_word(applicant.class_claimed)


func lookup_claimed_rank() -> String:
	return data.rank_letter(applicant.claimed_rank)


func lookup_form_class() -> String:
	return applicant.form_class


func lookup_form_class_a() -> String:
	return _article_for_word(applicant.form_class)


func lookup_rating() -> String:
	return data.rank_letter(applicant.form_rating) if applicant.form_rating > 0 else lookup_claimed_rank()


## How The Mark went, in words: "passes clearly", "fails", "is stopped".
func lookup_mark_result() -> String:
	if applicant.exams.is_empty():
		return ""
	var last: Dictionary = applicant.exams[applicant.exams.size() - 1]
	if last.get("called", false):
		return "is stopped before the end"
	return str(MARK_WORDS.get(str(last.get("band", "")), "sits it"))


func lookup_pitch() -> Array:
	return applicant.sign_up_lines("pitch")


func lookup_experience() -> Array:
	return applicant.sign_up_lines("experience")


func lookup_motivation() -> Array:
	return applicant.sign_up_lines("motivation")


func lookup_limits() -> Array:
	return applicant.sign_up_lines("limits")


func lookup_react_class_same() -> Array:
	return applicant.sign_up_lines("react_class_same")


func lookup_react_class_other() -> Array:
	return applicant.sign_up_lines("react_class_other")


func lookup_react_rank_same() -> Array:
	return applicant.sign_up_lines("react_rank_same")


func lookup_react_rank_above() -> Array:
	return applicant.sign_up_lines("react_rank_above")


func lookup_react_rank_below() -> Array:
	return applicant.sign_up_lines("react_rank_below")


func lookup_explained() -> Array:
	return applicant.sign_up_lines("explained")


func lookup_signed() -> Array:
	return applicant.sign_up_lines("signed")


func lookup_turned_away() -> Array:
	return applicant.sign_up_lines("turned_away")


func lookup_leave() -> Array:
	return applicant.sign_up_lines("leave")


## "an Archer" but "a Fighter".
static func _article_for_word(word: String) -> String:
	return "an" if not word.is_empty() and "AEIOU".contains(word[0].to_upper()) else "a"
