class_name AdventurerChat
extends RefCounted
## The context for chatting with an adventurer in the hall: their greeting,
## how they are keeping, the stories of their past work (each told once a
## month), and their goodbye. Runs data/dialog/adventurer_talk.json.
##
## How they say they are keeping shows their spirits, unless their sheet says
## they hide them (masks_morale): then low spirits never show.
##
## It holds no state of its own between calls. What they have already told
## you lives on the Adventurer; the rest lives on the Conversation.

const SPEC := {
	"public": ["condition", "has_unheard_stories", "can_carry_pay", "has_kit_to_fix"],
	"private": ["has_story", "morale_band", "kit_fixed"],
	"effects": ["pick_story", "carry_pay", "see_to_kit"],
	"lookups": ["name", "greetings", "goodbyes", "hurt_lines", "badly_hurt_lines", "keeping_lines", "keeping_low_lines", "story",
		"kit_item", "kit_accept", "kit_refuse"],
	"public_lookups": ["name", "kit_item"],
	"speakers": ["clerk", "adventurer"],
	"end_reasons": ["goodbye"],
	"required_choices": ["goodbye"],
	"notes": false,
	"patience_costs": "",
}

var adventurer: Adventurer
var data: GameData
var conversation: Conversation
## The month now, for the courier: the guild carries someone's pay home once a month.
var month: int = 1
## Ids of everyone they have completed a quest with, for what they will agree to.
var quested_with: Array = []
## The item see_to_kit asked about, and whether they agreed, for the line
## that follows it in the same call.
var _kit_item: Dictionary = {}
var _kit_fixed: bool = false
## The story picked by pick_story, for the line that follows it in the same call.
var _story: String = ""


func _init(who: Adventurer, game_data: GameData, chat: Conversation, month_now: int = 1, partners: Array = []) -> void:
	adventurer = who
	data = game_data
	conversation = chat
	month = month_now
	quested_with = partners


func spec() -> Dictionary:
	return SPEC


func speaker_name(role: String) -> String:
	return adventurer.name if role == "adventurer" else "You"


# --- Conditions ----------------------------------------------------------------


## {"condition": "healthy" | "hurt" | "badly_hurt"}
func pred_condition(arg: Variant) -> bool:
	return adventurer.condition_name().to_lower().replace(" ", "_") == str(arg)


func pred_has_unheard_stories(arg: Variant) -> bool:
	return (adventurer.heard_hints.size() < adventurer.hints.size()) == bool(arg)


## True if they send their pay toward something at home, have earned some,
## and the guild has not carried it for them this month.
func pred_can_carry_pay(arg: Variant) -> bool:
	var can := not adventurer.fund_def().is_empty() and adventurer.earned > 0 and adventurer.courier_month != month
	return can == bool(arg)


## True if they carry something that could be seen to: an item with a fix,
## not yet fixed.
func pred_has_kit_to_fix(arg: Variant) -> bool:
	return (not _kit_to_fix().is_empty()) == bool(arg)


func pred_kit_fixed(arg: Variant) -> bool:
	return _kit_fixed == bool(arg)


func pred_has_story(arg: Variant) -> bool:
	return (not _story.is_empty()) == bool(arg)


## {"morale_band": "high" | "steady" | "low"}: their spirits as they let them show.
func pred_morale_band(arg: Variant) -> bool:
	var band := Reactions.morale_band(adventurer.morale, data.tuning)
	if adventurer.masks_morale and band == "low":
		band = "high"
	return band == str(arg)


# --- Effects -------------------------------------------------------------------


## Picks a story they have not told yet this month, and remembers it is told.
func eff_pick_story(_arg: Variant) -> void:
	var unheard: Array[int] = []
	for i: int in range(adventurer.hints.size()):
		if not adventurer.heard_hints.has(i):
			unheard.append(i)
	if unheard.is_empty():
		_story = ""
		return
	var index := unheard[conversation.rng.randi_range(0, unheard.size() - 1)]
	adventurer.heard_hints.append(index)
	_story = adventurer.hints[index]


## The guild will carry their pay home this month. The Simulation charges the
## desk for the courier once the choice has been said.
func eff_carry_pay(_arg: Variant) -> void:
	adventurer.courier_month = month
	adventurer.courier_pending = true


## Offers to see to their flawed kit. They agree if its fix's "willing" rule
## holds: loyalty_at_least, or having completed a quest with or_quested_with.
## The Simulation charges the desk for any cost once the choice has been said.
func eff_see_to_kit(_arg: Variant) -> void:
	var item := _kit_to_fix()
	_kit_item = item
	_kit_fixed = false
	if item.is_empty():
		return
	var fix: Dictionary = item["fix"]
	if not willing(adventurer, fix.get("willing", {}), quested_with):
		return
	item["fixed"] = true
	adventurer.kit_cost_pending += int(fix.get("cost", 0))
	_kit_fixed = true


## Whether someone agrees to a fix: always, if the rule is empty; otherwise if
## their loyalty is high enough, or they have quested with the one it names.
static func willing(who: Adventurer, rule: Dictionary, partners: Array) -> bool:
	if rule.is_empty() or who.story_flags.has("kit_willing"):
		return true
	if rule.has("loyalty_at_least") and who.loyalty >= int(rule["loyalty_at_least"]):
		return true
	if rule.has("or_quested_with") and partners.has(str(rule["or_quested_with"])):
		return true
	return false


## Their first item with a fix not yet made, or {}.
func _kit_to_fix() -> Dictionary:
	for item: Dictionary in adventurer.kit:
		if item.get("fix") is Dictionary and not item.get("fixed", false):
			return item
	return {}


# --- Values and lists ----------------------------------------------------------


func lookup_name() -> String:
	return adventurer.name


func lookup_greetings() -> Array:
	return adventurer.greetings


func lookup_goodbyes() -> Array:
	return adventurer.goodbyes


func lookup_hurt_lines() -> Array:
	return _own_or(adventurer.voice_lines("hurt"), data.injury_lines.get("hurt", []))


func lookup_badly_hurt_lines() -> Array:
	return _own_or(adventurer.voice_lines("badly_hurt"), data.injury_lines.get("badly_hurt", []))


func lookup_keeping_lines() -> Array:
	return _own_or(adventurer.voice_lines("keeping"), data.default_voice.get("keeping", []))


func lookup_keeping_low_lines() -> Array:
	return _own_or(adventurer.voice_lines("keeping_low"), data.default_voice.get("keeping_low", []))


## What someone says when asked how they are keeping: a line about a wound if
## they carry one, else one that shows their spirits, unless they hide low
## spirits (then they sound well).
static func spirits_pool(who: Adventurer, game_data: GameData) -> Array:
	match who.condition:
		Adventurer.Condition.BADLY_HURT:
			return _own_or(who.voice_lines("badly_hurt"), game_data.injury_lines.get("badly_hurt", []))
		Adventurer.Condition.HURT:
			return _own_or(who.voice_lines("hurt"), game_data.injury_lines.get("hurt", []))
	var band := Reactions.morale_band(who.morale, game_data.tuning)
	if band == "low" and not who.masks_morale:
		return _own_or(who.voice_lines("keeping_low"), game_data.default_voice.get("keeping_low", []))
	return _own_or(who.voice_lines("keeping"), game_data.default_voice.get("keeping", []))


static func _own_or(own: Array, fallback: Variant) -> Array:
	if not own.is_empty():
		return own
	return fallback if fallback is Array else []


func lookup_story() -> String:
	return _story


## How the clerk refers to the item: its fix's "called", or its name.
func lookup_kit_item() -> String:
	var item := _kit_to_fix()
	if item.is_empty():
		return ""
	return str((item["fix"] as Dictionary).get("called", item.get("item", "")))


func lookup_kit_accept() -> Array:
	return _fix_lines("accept")


func lookup_kit_refuse() -> Array:
	return _fix_lines("refuse")


## Lines from the fix of the item just talked about, or the one still waiting.
func _fix_lines(key: String) -> Array:
	var item := _kit_item if not _kit_item.is_empty() else _kit_to_fix()
	if item.is_empty():
		return []
	return (item["fix"] as Dictionary).get(key, [])
