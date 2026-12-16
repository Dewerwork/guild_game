class_name Enchant
extends RefCounted
## An item's enchantment (dispatch puzzle K2; brief 4.4 and 7; redesign 7,
## 10 and 11). An item helps one skill, never a tag, in one of two ways or
## both: it grants the skill at level 1 to one member for each Grant rune,
## to whoever it helps most, and it raises everyone with the skill (a member
## it has just granted it to included) by its boost. The kit belongs to the
## party, one item a member at most, with nobody carrying any one of it. For
## each skill only one item counts on a line, the one that does the line the
## most good: items never stack.
##
## An item record's "enchant": {"skill", "grants", "boost", "mark", "name"},
## or "aspects" (a pair) in place of "skill" for an item on one of the grid's
## four spare cells, which helps no skill. The mark, one at most, is a
## maker's mark ({"kind": "maker", "text"}) or a curse:
##
##   tithe    the skill at the mirrored pair drops (mirror())
##   unlucky  1 to 3: the job's loot is cut by items.unlucky_loot_factor; from
##            2, a short line's chance rises by items.unlucky's per level
##            short and per gap, under the cap (Shortfall.chance)
##   hunger   the boost, or a grant-only item's grants, drops by one after
##            every job; at nothing the item breaks (after_job())
##   dawdle   1 to 3: items.dawdle_days more for each level, on each leg of
##            the road
##
## A levelled curse in the kit counts at the highest level any item has.
## Runes are derived (runes()), never stored. An item in the armoury keeps
## "hunger_left" (what Hunger has left of it) and "lifted" (the temple took
## its curse off) beside its record's enchantment.
##
## Only with items.enchant and resolution.puzzle both on (on()): the old fit
## never reads an enchantment, and with the switch off a kit is empty here.

const MAKER := "maker"
const TITHE := "tithe"
const UNLUCKY := "unlucky"
const HUNGER := "hunger"
const DAWDLE := "dawdle"
## The curses (redesign 11). A maker's mark is a mark, and no curse.
const CURSES: Array[String] = [TITHE, UNLUCKY, HUNGER, DAWDLE]
## The curses with a level, from 1 to MAX_LEVEL, a rune for each level.
const LEVELLED: Array[String] = [UNLUCKY, DAWDLE]
const MAX_LEVEL := 3
## The most Boost runes an item carries (redesign 10).
const MAX_BOOST := 3
## The level a Grant rune gives the skill at.
const GRANT_LEVEL := 1
const BOOST := "boost"
const GRANT := "grant"


## True with items.enchant and the dispatch puzzle both on.
static func on(tuning: Tuning) -> bool:
	return bool(tuning.value("items.enchant")) and Puzzle.on(tuning)


# --- An enchantment ------------------------------------------------------------------


## An item record's enchantment, or {} for an item with none.
static func of_item(item: Dictionary) -> Dictionary:
	var enchant: Variant = item.get("enchant")
	return enchant if enchant is Dictionary else {}


## An armoury item's enchantment as it is now, made of the runes it still
## has (present()): with "item" and "uid". A Boost or Grant gone takes a
## point off; a mark rune gone takes a level off a levelled curse, and the
## last takes the mark; a domain rune gone leaves the skill at the other
## one's double (K-10). {} for an item with none, or one that has lost its
## skill: both domain runes gone, or the double a spare cell. With nothing
## gone it is its record's.
static func of_entry(entry: Dictionary, data: GameData) -> Dictionary:
	var record := of_item(data.item_def(str(entry.get("item", ""))))
	if record.is_empty():
		return {}
	var out := record.duplicate(true)
	out["item"] = str(entry["item"])
	out["uid"] = int(entry.get("uid", 0))
	var all := runes(record, data)
	var kept := present(entry, data)
	if kept.size() == all.size():
		return out
	var domain: Array[String] = []
	var counts := {}
	for i: int in kept:
		if i < 2:
			domain.append(all[i])
		else:
			counts[all[i]] = int(counts.get(all[i], 0)) + 1
	out[BOOST] = int(counts.get(BOOST, 0))
	out["grants"] = int(counts.get(GRANT, 0))
	var marks := int(counts.get(mark_kind(record), 0)) if not mark_kind(record).is_empty() else 0
	if marks <= 0:
		out["mark"] = null
	elif LEVELLED.has(mark_kind(record)):
		out["mark"]["level"] = marks
	if domain.size() < 2:
		var skill := skill_at([domain[0], domain[0]], data) if domain.size() == 1 else ""
		if skill.is_empty():
			return {}
		out["skill"] = skill
		out.erase("aspects")
	return out


## The runes an armoury item still has, as indices into its record's
## runes(): every one but those a reading at the desk burnt out ("gone"),
## the mark's once the temple has lifted it, and, while its Hunger is on
## it, the hungry runes it has eaten (the last of them: its Boosts, or a
## grant-only item's Grants). With the curse lifted or burnt out, what it
## ate comes back (K2: nothing eats at it).
static func present(entry: Dictionary, data: GameData) -> Array[int]:
	var record := of_item(data.item_def(str(entry.get("item", ""))))
	var all := runes(record, data)
	var gone: Array = entry.get("gone", [])
	var lifted := bool(entry.get("lifted", false))
	var eaten := _full_hunger(record) - hunger_left(entry, data) \
		if mark_kind(record) == HUNGER and not lifted and not gone.has(all.size() - 1) else 0
	var hungry := BOOST if int(record.get(BOOST, 0)) > 0 else GRANT
	var out: Array[int] = []
	for i: int in range(all.size() - 1, -1, -1):
		if gone.has(i) or (lifted and i >= all.size() - mark_runes(record).size()):
			continue
		if eaten > 0 and i >= 2 and all[i] == hungry:
			eaten -= 1
			continue
		out.push_front(i)
	return out


## What Hunger has left of an armoury item: its boost, or a grant-only
## item's grants, less one for each job it has been on.
static func hunger_left(entry: Dictionary, data: GameData) -> int:
	return int(entry.get("hunger_left", _full_hunger(of_item(data.item_def(str(entry.get("item", "")))))))


static func _full_hunger(record: Dictionary) -> int:
	return int(record.get(BOOST, 0)) if int(record.get(BOOST, 0)) > 0 else int(record.get("grants", 0))


## The mark's kind ("maker", a curse) or "" for none.
static func mark_kind(enchant: Dictionary) -> String:
	var mark: Variant = enchant.get("mark")
	return str((mark as Dictionary).get("kind", "")) if mark is Dictionary else ""


## A levelled curse's level; 1 for any other mark, 0 for none.
static func mark_level(enchant: Dictionary) -> int:
	var kind := mark_kind(enchant)
	if kind.is_empty():
		return 0
	return int((enchant["mark"] as Dictionary).get("level", 1)) if LEVELLED.has(kind) else 1


static func is_cursed(enchant: Dictionary) -> bool:
	return CURSES.has(mark_kind(enchant))


## The pair of aspects an enchantment is made of: its skill's, or its own
## on a spare cell.
static func aspects_of(enchant: Dictionary, data: GameData) -> Array[String]:
	var out: Array[String] = []
	var pair: Variant = Skills.def_of(data, str(enchant.get("skill", ""))).get("aspects", enchant.get("aspects", []))
	for aspect: Variant in pair:
		out.append(str(aspect))
	return out


## The skill an enchantment helps, or "" for one on a spare cell.
static func skill_of(enchant: Dictionary, data: GameData) -> String:
	if enchant.has("skill"):
		return str(enchant["skill"])
	return skill_at(aspects_of(enchant, data), data)


## The skill at a pair of aspects, in either order, or "" for a spare cell.
static func skill_at(pair: Array, data: GameData) -> String:
	var cell := Skills.cell_of({"aspects": pair})
	for skill_id: String in data.skill_order:
		if Skills.cell_of(Skills.def_of(data, skill_id)) == cell:
			return skill_id
	return ""


## The runes an enchantment carries (redesign 10), in order: its two domain
## runes, a Boost for each point of boost, a Grant for each grant, then the
## mark's (mark_runes()).
static func runes(enchant: Dictionary, data: GameData) -> Array[String]:
	var out := aspects_of(enchant, data)
	for i: int in range(int(enchant.get(BOOST, 0))):
		out.append(BOOST)
	for i: int in range(int(enchant.get("grants", 0))):
		out.append(GRANT)
	out.append_array(mark_runes(enchant))
	return out


## The mark's runes, in the hidden slot: a maker's mark, or the curse's rune,
## once for each level of a levelled curse.
static func mark_runes(enchant: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for i: int in range(mark_level(enchant)):
		out.append(mark_kind(enchant))
	return out


## How many runes the glass counts: all but the mark's (redesign 8.3).
static func glass_count(enchant: Dictionary, data: GameData) -> int:
	return runes(enchant, data).size() - mark_runes(enchant).size()


## Tithe's mirror (redesign 11): the skill at the pair of the enchantment's
## aspects' opposites (Soul is its own), or "" when that is the
## enchantment's own skill or a spare cell, where the tithe takes nothing.
static func mirror(enchant: Dictionary, data: GameData) -> String:
	var pair: Array[String] = []
	for aspect: String in aspects_of(enchant, data):
		pair.append(str((data.aspects.get(aspect, {}) as Dictionary).get("opposite", aspect)))
	var skill := skill_at(pair, data)
	return "" if skill == skill_of(enchant, data) else skill


## What an enchantment is worth to the guild (brief 7), whole copper:
## items.price's base, per boost and per grant, and a maker's mark's worth;
## a curse takes it down to its curse_percent.
static func value(enchant: Dictionary, tuning: Tuning) -> int:
	var price: Dictionary = tuning.value("items.price")
	var worth := float(price["base"]) + float(price["per_boost"]) * float(enchant.get(BOOST, 0)) \
		+ float(price["per_grant"]) * float(enchant.get("grants", 0))
	if mark_kind(enchant) == MAKER:
		worth += float(price["maker"])
	elif is_cursed(enchant):
		worth *= float(price["curse_percent"]) / 100.0
	return SimMath.round_half_up(worth)


## The set price the guild pays for a piece (the armoury, brief 7): an
## enchanted item's value, or a plain one's, at the wear it is in.
static func price(item: Dictionary, wear: String, tuning: Tuning) -> int:
	var enchant := of_item(item)
	var worth := float(value(enchant, tuning)) if not enchant.is_empty() else Market.value_of(item, tuning)
	return maxi(1, SimMath.round_half_up(worth * Market.wear_value(wear, tuning) / 100.0))


## The card, as plainly as the redesign reads it: "Weapons. Grants 1. +2."
## and the mark (data/reports/enchant.json).
static func card(enchant: Dictionary, data: GameData) -> String:
	var words := words_of(data)
	var parts: Array[String] = []
	var skill := skill_of(enchant, data)
	parts.append(str(words.get("skill", "{skill}.")).format({"skill": Skills.def_of(data, skill).get("name", skill)})
		if not skill.is_empty() else str(words.get("no_skill", "")))
	if int(enchant.get("grants", 0)) > 0:
		parts.append(str(words.get("grants", "")).format({"grants": int(enchant["grants"])}))
	if int(enchant.get(BOOST, 0)) > 0:
		parts.append(str(words.get(BOOST, "")).format({"boost": int(enchant[BOOST])}))
	var kind := mark_kind(enchant)
	if not kind.is_empty():
		var marks: Dictionary = words.get("marks", {})
		var mirrored := mirror(enchant, data)
		var key := kind + ("_nothing" if kind == TITHE and mirrored.is_empty() else "")
		parts.append(str(marks.get(key, kind)).format({"level": mark_level(enchant),
			"text": str((enchant["mark"] as Dictionary).get("text", "")),
			"skill": Skills.def_of(data, mirrored).get("name", mirrored),
			"left": int(enchant.get(BOOST, 0)) if int(enchant.get(BOOST, 0)) > 0 else int(enchant.get("grants", 0))}))
	return " ".join(PackedStringArray(parts))


static func words_of(data: GameData) -> Dictionary:
	return data.reports.get("enchant", {})


# --- A party's kit -------------------------------------------------------------------


## A party's kit as enchantments, from the armoury's uids: each item that has
## one, as it is now. Empty with the switch off.
static func kit_of_uids(sim: Simulation, uids: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not on(sim.tuning):
		return out
	for uid: Variant in uids:
		var entry := sim.find_stored(int(uid))
		var enchant := of_entry(entry, sim.data)
		if not enchant.is_empty():
			if Reading.is_unread(entry, sim.data):
				enchant["unread"] = true  # It works all the same; the desk's views leave it out (K3).
			out.append(enchant)
	return out


## The kit as the desk knows it: the pieces read, or never needing it. An
## unread piece still works (K3), but nothing the desk sees counts on it.
static func known_only(kit: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for enchant: Dictionary in kit:
		if not bool(enchant.get("unread", false)):
			out.append(enchant)
	return out


## A kit from item ids alone, as their records have them: a kit with no
## armoury behind it (a test's, the balance tool's). Empty with the switch off.
static func kit_of_items(item_ids: Array, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not on(data.tuning):
		return out
	for item_id: Variant in item_ids:
		var enchant := of_item(data.item_def(str(item_id))).duplicate(true)
		if not enchant.is_empty():
			enchant["item"] = str(item_id)
			enchant["uid"] = 0
			out.append(enchant)
	return out


## The kit a resolver context carries: its "enchants" when the desk worked
## them out from the armoury, otherwise its kit's records.
static func of_context(ctx: Dictionary) -> Array[Dictionary]:
	if ctx.has("enchants"):
		var out: Array[Dictionary] = []
		out.assign(ctx["enchants"])
		return out
	return kit_of_items(ctx.get("kit", []), ctx["data"])


## The highest level of a levelled curse in the kit, 0 for none.
static func curse_level(kit: Array[Dictionary], kind: String) -> int:
	var most := 0
	for enchant: Dictionary in kit:
		if mark_kind(enchant) == kind:
			most = maxi(most, mark_level(enchant))
	return most


## The days Dawdle adds to each leg of the road.
static func dawdle_days(kit: Array[Dictionary], tuning: Tuning) -> int:
	return curse_level(kit, DAWDLE) * tuning.get_int("items.dawdle_days")


## Unlucky's extra percent on a short line (redesign 11): items.unlucky at
## the kit's level, per level short (a line short but not a gap) and per gap.
static func unlucky_percent(kit_level: int, covered: Dictionary, tuning: Tuning) -> float:
	if kit_level <= 0 or int(covered["short"]) <= 0:
		return 0.0
	var table: Dictionary = (tuning.value("items.unlucky") as Dictionary).get(str(kit_level), {})
	if bool(covered["gap"]):
		return float(table.get("per_gap", 0))
	return float(table.get("per_level", 0)) * float(covered["short"])


# --- Cover ---------------------------------------------------------------------------


## Takes each Tithe in the kit off the members' levels in a tag's skills, in
## place (redesign 11): one level off as many members as the item has Grant
## runes, those with the most of the mirrored skill first, then its boost off
## everyone with the skill; none below 0. levels: per member, skill id ->
## {"level", "unproven"}.
static func tithe(levels: Array[Dictionary], kit: Array[Dictionary], skills: Array[String], data: GameData) -> void:
	for enchant: Dictionary in kit:
		var mirrored := mirror(enchant, data) if mark_kind(enchant) == TITHE else ""
		if not skills.has(mirrored):
			continue
		var having: Array[int] = []
		for i: int in levels.size():
			if int(levels[i][mirrored]["level"]) > 0:
				having.append(i)
		having.sort_custom(func(a: int, b: int) -> bool:
			return int(levels[a][mirrored]["level"]) > int(levels[b][mirrored]["level"]) \
				or (int(levels[a][mirrored]["level"]) == int(levels[b][mirrored]["level"]) and a < b))
		for i: int in having.slice(0, int(enchant.get("grants", 0))):
			levels[i][mirrored]["level"] = int(levels[i][mirrored]["level"]) - 1
		for i: int in levels.size():
			levels[i][mirrored]["level"] = maxi(0, int(levels[i][mirrored]["level"]) - int(enchant.get(BOOST, 0)))


## Every way the kit could be used on a tag: for each of its skills, no item
## or one of the kit's for that skill (redesign 7: items never stack). Each
## way is {"levels": per member's skill levels with the items used, "items":
## the item ids used}; the first uses nothing. helpless: per member, true for
## one who counts 0 (badly hurt), whom no item helps.
static func ways(levels: Array[Dictionary], kit: Array[Dictionary], skills: Array[String], helpless: Array[bool],
		data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"levels": levels, "items": []}]
	for skill: String in skills:
		var next: Array[Dictionary] = []
		for way: Dictionary in out:
			next.append(way)
			for enchant: Dictionary in kit:
				if skill_of(enchant, data) == skill and int(enchant.get("grants", 0)) + int(enchant.get(BOOST, 0)) > 0:
					next.append({"levels": _use(way["levels"], enchant, skill, helpless),
						"items": (way["items"] as Array) + [str(enchant["item"])]})
		out = next
	return out


## One item used on one skill (brief 7): its grants to the members who lack
## the skill and have the least of the tag (the party's order on a tie), then
## its boost to everyone with the skill. A granted level is proven: the item
## gives it.
static func _use(levels: Array[Dictionary], enchant: Dictionary, skill: String, helpless: Array[bool]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for member: Dictionary in levels:
		out.append(member.duplicate(true))
	var lacking: Array[int] = []
	for i: int in out.size():
		if not helpless[i] and int(out[i][skill]["level"]) <= 0:
			lacking.append(i)
	lacking.sort_custom(func(a: int, b: int) -> bool:
		return _best(levels[a]) < _best(levels[b]) or (_best(levels[a]) == _best(levels[b]) and a < b))
	for i: int in lacking.slice(0, int(enchant.get("grants", 0))):
		out[i][skill] = {"level": GRANT_LEVEL, "unproven": false}
	for i: int in out.size():
		if not helpless[i] and int(out[i][skill]["level"]) > 0:
			out[i][skill]["level"] = int(out[i][skill]["level"]) + int(enchant.get(BOOST, 0))
	return out


static func _best(member: Dictionary) -> int:
	var best := 0
	for skill: Variant in member:
		best = maxi(best, int(member[skill]["level"]))
	return best


# --- The armoury ---------------------------------------------------------------------


## After a job, before the kit is put back on the counter: each hungry item
## the party took out loses one off its boost (a grant-only item, one of its
## grants), and one with nothing left breaks and is gone from the stores.
## Then whoever has the Arcane skills reads what they can on the unread
## pieces they carried (Reading.road).
static func after_job(sim: Simulation, party: Party) -> void:
	if not on(sim.tuning):
		return
	for entry: Dictionary in sim.armoury.duplicate():
		if int(entry["lent"]) != party.id or mark_kind(of_entry(entry, sim.data)) != HUNGER:
			continue
		var hungry := BOOST if int(of_item(sim.data.item_def(str(entry["item"]))).get(BOOST, 0)) > 0 else "grants"
		entry["hunger_left"] = hunger_left(entry, sim.data) - 1
		if int(of_entry(entry, sim.data).get(hungry, 0)) <= 0:
			sim.armoury.remove_at(sim._stored_index(int(entry["uid"])))
			sim._log(str(words_of(sim.data).get("broke", "")).format(
				{"item": str(sim.data.item_def(str(entry["item"])).get("name", "")).to_lower()}))
	Reading.road(sim, party)


## The temple lifts an item's curse (redesign 11; K-13), paid from the desk
## budget at money.temple_curse and costing none of the day: the curse is
## gone for good, and the rest of the enchantment stays.
static func lift_curse(sim: Simulation, uid: int) -> Dictionary:
	sim._record("lift_curse", [uid])
	if sim.campaign_over:
		return sim._refuse(Simulation.CAMPAIGN_OVER)
	if not on(sim.tuning):
		return sim._refuse("The temple does not lift curses yet.")
	var entry := sim.find_stored(uid)
	if entry.is_empty() or int(entry["lent"]) != 0 or bool(entry["lost"]):
		return sim._refuse("That is not in the guild's stores.")
	if not is_cursed(of_entry(entry, sim.data)) or (Reading.is_unread(entry, sim.data) and not bool(Reading.row(sim, entry)["cursed"])):
		return sim._refuse("There is no curse on that to lift.")
	var cost := sim.tuning.get_int("money.temple_curse")
	if not sim.money.can_afford(cost):
		return sim._refuse("The desk budget cannot cover the temple's price.")
	sim.money.spend(cost)
	sim._current_week().spending += cost
	entry["lifted"] = true
	sim._log(str(words_of(sim.data).get("lifted", "")).format(
		{"item": str(sim.data.item_def(str(entry["item"])).get("name", "")).to_lower(), "cost": cost}))
	return sim._done({"uid": uid, "spent": cost})


## An armoury row's card, set price and whether the temple could lift a
## curse, for Simulation._item_row to merge over the row: {"card", "does"
## (the card, where the stock ledger shows what a thing does), "price" (by
## what it is now), "cursed", "lift_cost"}; an unread piece's as the glass
## shows it (Reading.row). Empty for an item with no enchantment or with the
## switch off.
static func row(sim: Simulation, entry: Dictionary) -> Dictionary:
	if not on(sim.tuning):
		return {}
	if Reading.is_unread(entry, sim.data):
		return Reading.row(sim, entry)
	if of_item(sim.data.item_def(str(entry["item"]))).is_empty():
		return {}
	var enchant := of_entry(entry, sim.data)
	var wear := Market.wear_value(str(entry.get("wear", "sound")), sim.tuning)
	if enchant.is_empty():
		# Its skill burnt out under the glass (K3): plain gear, priced as a piece with no magic.
		var plain := str(Reading.words_of(sim.data).get("plain_card", ""))
		return {"card": plain, "does": plain, "cursed": false,
			"price": maxi(1, SimMath.round_half_up(float(value({}, sim.tuning)) * wear / 100.0))}
	return {"card": card(enchant, sim.data), "does": card(enchant, sim.data), "cursed": is_cursed(enchant),
		"price": maxi(1, SimMath.round_half_up(float(value(enchant, sim.tuning)) * wear / 100.0)),
		"lift_cost": sim.tuning.get_int("money.temple_curse")}


## Each enchanted piece's card and set price on a debrief's loot rows
## ({"item", ...}), so the clerk can see what keeping it means: "card" and
## "cursed" added; a found piece, with reading on, unread (K3). Nothing with
## the switch off.
static func add_cards(rows: Array[Dictionary], data: GameData) -> void:
	if not on(data.tuning):
		return
	for row: Dictionary in rows:
		var item := data.item_def(str(row["item"]))
		var enchant := of_item(item)
		if enchant.is_empty():
			continue
		if Reading.on(data.tuning) and Reading.found_unread(item):
			row["card"] = Reading.unread_card(glass_count(enchant, data), 0, data)
			row["cursed"] = false
			row["unread"] = true
		else:
			row["card"] = card(enchant, data)
			row["cursed"] = is_cursed(enchant)


## The set price the guild pays at a debrief for a piece the party found
## (DebriefTalk.asking): price(), or, with reading on, a found piece's as
## the glass shows it (K3).
static func found_price(item: Dictionary, wear: String, tuning: Tuning, data: GameData) -> int:
	if Reading.on(tuning) and Reading.found_unread(item):
		return Reading.unread_price(glass_count(of_item(item), data), wear, tuning)
	return price(item, wear, tuning)


## The old way with a cursed thing (R7.3): whoever carries it out takes a
## curse with them, unknown to all. pairing: member id -> uid (B46). With
## enchantments on, a curse is an item's mark and the kit has no carrier, so
## this is not done.
static func curse_carriers(sim: Simulation, pairing: Dictionary) -> void:
	if on(sim.tuning):
		return
	for member_id: Variant in pairing:
		var entry := sim.find_stored(int(pairing[member_id]))
		if not bool(sim.data.item_def(str(entry.get("item", ""))).get("cursed", false)):
			continue
		var carrier := sim.find_adventurer(str(member_id))
		var cond := carrier.add_condition(sim.data.condition_def("curse"), "body", sim.calendar.day,
			"item:%d" % int(pairing[member_id]))
		sim.knowledge.unfile_condition(cond)
		cond["hidden"] = true
		cond["aware"] = false


# --- Checks --------------------------------------------------------------------------


## The problems with the items' enchantments: a known skill, or a pair of
## known aspects on a spare cell; grants and a boost of 0 or more, the boost
## at most MAX_BOOST, and at least one of them; a known mark, a levelled
## curse from 1 to MAX_LEVEL, a maker's mark with its text; and an item's
## loot rank, if it has one, a rank.
static func validate(data: GameData) -> Array[String]:
	var problems: Array[String] = []
	for item_id: String in data.items:
		var item := data.item_def(item_id)
		if item.has("rank") and not data.ranks.has(str(item["rank"])):
			problems.append("The item %s has rank %s, which is no rank." % [item_id, item["rank"]])
		if not item.has("enchant"):
			continue
		var label := "The item %s's enchantment" % item_id
		var enchant := of_item(item)
		if enchant.is_empty():
			problems.append("%s is not a record." % label)
			continue
		if enchant.has("skill"):
			if Skills.def_of(data, str(enchant["skill"])).is_empty():
				problems.append("%s helps %s, which is not a skill." % [label, enchant["skill"]])
		else:
			var pair := aspects_of(enchant, data)
			if pair.size() != 2 or not pair.all(func(aspect: String) -> bool: return data.aspects.has(aspect)):
				problems.append("%s needs a skill, or a pair of aspects." % label)
			elif not skill_at(pair, data).is_empty():
				problems.append("%s sits on %s's cell: name the skill." % [label, skill_at(pair, data)])
		var grants: Variant = enchant.get("grants", 0)
		var boost: Variant = enchant.get(BOOST, 0)
		if not (grants is int or grants is float) or int(grants) < 0 or not (boost is int or boost is float) \
				or int(boost) < 0 or int(boost) > MAX_BOOST:
			problems.append("%s needs grants of 0 or more and a boost from 0 to %d." % [label, MAX_BOOST])
		elif int(grants) + int(boost) <= 0:
			problems.append("%s neither grants nor boosts." % label)
		var mark: Variant = enchant.get("mark")
		if mark == null:
			continue
		var kind := mark_kind(enchant)
		if kind != MAKER and not CURSES.has(kind):
			problems.append("%s has the mark %s, which is no mark." % [label, mark])
		elif LEVELLED.has(kind) and (int((mark as Dictionary).get("level", 0)) < 1 or int(mark["level"]) > MAX_LEVEL):
			problems.append("%s's %s needs a level from 1 to %d." % [label, kind, MAX_LEVEL])
		elif kind == MAKER and str((mark as Dictionary).get("text", "")).is_empty():
			problems.append("%s's maker's mark has no text." % label)
	return problems
