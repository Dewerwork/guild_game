# The Dispatch Puzzle: Redesign after the 11 December playtest

12 December 2026, draft 3 (14 December). David played The Drive and found the game too long (about 5 minutes a day, 164 days, about 13 hours) and, worse, not worth the time: most of it was filing paperwork. This document records the redesign talked through on 11 and 12 December. It replaces the fit-and-roll at the heart of `docs/design/quest-resolution-requirements.md` with a readable matching puzzle, and it rebuilds items, item identification, the day, the infirmary, staff and "something on their mind" around it. Draft 2 adds the day in three segments, the "on their mind" rules, class skills and the reagent ring (sections 12 to 16), and a list of fine tuning left for later (section 19). Draft 3 adds alchemy (section 20).

Markers: **[D]** decided by David. **[P]** Claude's proposal, open to change.

---

## 1. What the playtest found

- **[D]** Non-plot jobs are not interesting. David pushed them through without thinking, and that is how Odo died.
- **[D]** Dispatch is paperwork, not a puzzle. Not enough context, no real difference between adventurers.
- **[D]** Staff are a chore: setting people up means navigating forms.
- **[D]** The infirmary is a chore without a puzzle. It should be automatic, with options to pay for speed.
- **[D]** The debrief is boring: poorly explained facts, not a story.
- **[D]** Buying loot gives no useful information and the loot is not special.
- **[D]** "Something on their mind" is never interesting, fires too often, and is the weakest dialog in the game.
- **[D]** Items are not special. Found loot should sometimes be.

The common cause: the systems produce numbers that never become a puzzle at dispatch or a story at the debrief.

## 2. The dispatch puzzle

- **[D]** A quest slip lists **tags**, each with a **level** and a **counting rule**. The player builds a party whose skills cover every tag at its level.
- **[D]** **Full cover means the job succeeds.** Chance only enters when a tag is short.
- **[D]** The real choice is when the player must take a job (quota, the plot) and does not have the people or items to cover it, so they push their luck with a partial match.
- **[D]** Counting rules are a lever and differ by tag: **best member**, **sum of the party**, or **everyone** must meet the level.
- **[D]** Items are assigned to the party as a whole, one item per member. An item does not need to be carried by the right person to count.
- **[D]** The slip shows a **gauge**: the total levels short across all tags, and how many tags rest on an unproven claim (section 4). Each line also shows its own gap.
- **[D]** Early slips are fully filled in. Later slips show a **missing line** (the game shows that a line is missing) and the player fills it in from the interview (section 5).
- **[D]** Difficulty grows through which skills appear on slips and when: a small set early, more and different ones mixed in as the game goes on.

### 2.1 Tags, skills and cover

- **[D]** A tag is covered by the **best skill that maps to it**. Slips show tags only, never skills.
- **[D]** Classes grant skills (section 15). Any skill can be learned outside a class, in a room. Time is the only cost; there is no lower cap for learned skills.
- **[D]** Every tag has skills mapped to it, including combat and arcane. 24 skills, three per tag (section 9).
- **[D]** The eight quest tags stay: Heavy combat, Wilderness, Negotiation, Arcane, Undead, Beasts, Traps, Flying.

### 2.2 Levers

On a tag: counting rule, level, what the slip shows (tag and level, "?" level, or blank line), what a gap costs (section 3), which layer it bites in.
On a quest: number of tags, which skills, party size limits, deadline, time away, whether it can be refused.
On the board: how many jobs are open at once and how much they want the same people; who is hurt or away.
On items: grant or boost, how long it lasts (Hunger), one per member.

## 3. Shortfalls and stakes

- **[D]** Each level short on a tag is **8.33%** risk. A skill nobody in the party has counts as three levels short, **25%**.
- **[D]** Risk is **capped at 25% per tag**.
- **[D]** Each short tag is **rolled separately**, with its own consequence, so the debrief can say which gap caused what.
- **[D]** Every tag carries a **stake**, printed beside it:

| Stake | A failed roll means |
| --- | --- |
| Time | The party comes home days late |
| Reward | Less pay or loot |
| Blood | Someone is hurt; a missing skill can mean a death |
| The job | The quest fails |

- **[P]** Every quest has at least one Job tag. Nobody dies unless the player sent a party short on a Blood tag.
- **[P]** An unproven skill (section 4) that turns out false becomes a real gap at the worst moment.

## 4. What the player knows about adventurers

Each skill on a sheet is in one of three states: **Proven** (an exact level), **Claimed** (what they said at sign-up; marked questionable), or **Blank** (shown as an empty box).

- **[D]** **Appraisal stones** at sign-up read **attributes only**, exactly. Better stones cost money per use or need clerk rank.
- **[D]** A **trial bout** with the yard master at sign-up proves fighting skills.
- **[D]** The **guild card** is updated at the desk when a party comes home: any skill used on the job becomes proven, for free.
- **[D]** Room trials prove the rest, at a cost.
- **[D]** A few cast members get an **odd reading** the stone cannot make sense of; a mystery to work out.
- **[D]** The gauge counts a claimed skill as cover but marks it questionable; the sheet writes claimed skills in a different hand.

## 5. The interview and missing lines

- **[D]** The **bestiary is complete from the start**, so the player can look anything up. **[D]** It is always right: The Drive's creatures do not contradict it.
- **[D]** The client never hides a tag. They give **facts**: what it is, where it is, how many or how bad. The player turns facts into tags with the bestiary (creature to tags and levels), the map (place to travel tags) and fixed rules (a pack adds a level).
- **[D]** Difficulty: early clients name the creature; later ones only describe it, so the player matches signs to an entry; look-alike entries need one more question; some clients name one creature and describe another.
- **[D]** The debrief shows the true tags afterward.

## 6. The debrief as a story

- **[D]** One short beat per tag, in order (out, at the job, home), told by a party member. Each names who covered it, or which item did.
- **[D]** Each tag has two written lines: how it went when covered, how it went wrong. A short tag that passed its roll gets a near-miss line.
- **[D]** Hand-written quests carry custom lines. Everything else uses a stock pair per skill.
- **[D]** Guild cards update at the end.

## 7. Items

- **[D]** An item helps **one skill** (never a tag directly) in one of two ways, and can do both:
  - **Grants:** gives the skill at level 1 to one more member per Grant rune, to whoever it helps most.
  - **Improves +N:** anyone with the skill (including one the item just granted) counts N higher.
- **[D]** A tag uses the best single item for its skill; items do not stack.
- **[D]** The card reads plainly: "Weapons. Grants 1. +2."
- **[D]** Rule-changers (items that change a tag's counting rule) are cut: too hard to communicate.
- **[D]** Grant and Improve are kept separate rather than a single "+N from zero", because a skill nobody has is the puzzle's most important state, and because it gives items two prices (narrow and strong, or wide and weak).
- **[D]** The eight quest tags are people-only: nothing but an adventurer covers Arcane or Heavy combat.
- **[P]** Plain gear shows its card at once. Magic, cursed or strange items come home **unidentified** (section 8).
- **[P]** The guild buys an item for the armoury at a set price or the party sells it in town; no haggling. A lent item is away with its party.

## 8. Reading an item

Phasmophobia's shape: the item is the room, each rune is a piece of evidence, the book is the journal.

- **[D]** The **magnifying glass** shows how many runes an item carries, as random rough shapes that give no clue to what they are. It never shows the hidden mark (8.3).
- **[D]** The player applies a **reagent to one rune at a time**. The right reagent lights the rune with its true shape.
- **[D]** Reading is done at the desk, costs no money, **uses up reagents** and spends a segment of the day (section 12). There is no Magic Room appraisal; the Magic Room is the training room for magic users.
- **[D]** The player has a **sheet** with sections (domain, impact, mark) listing everything the enchantment could be; as runes light, entries are crossed off automatically.
- **[D]** An Arcane party member identifies runes on the road: level 1 reveals one rune on one item per job; level 2, one rune on each of two items; level 3, two runes on each of two items. An unread item still works, good or bad.

### 8.1 Stress and condition

- **[D]** Every test puts **stress** on the item. A reagent **aligned** to the rune under test: low stress, the rune lights. **Neutral**: no stress, the rune does not light (cross it off). **Opposed**: double stress, the rune flares (it is one of the reagent's opposed aspects).
- **[D]** Each reagent is aligned to one aspect and **opposed to two** (section 16). The rest are neutral.
- **[D]** The item has a **durability bar** divided into as many segments as it has runes. When a segment is used up, **whatever rune is under test is destroyed**. Past the last segment the item breaks.
- **[D]** Destroying runes on purpose is allowed: it is how the player **modifies items subtractively** (burn a curse rune, drop a boost, change the skill). The item is more fragile afterward.
- **[D]** A wrong call at the end of a reading costs condition.

### 8.2 Reagents

- **[D]** Seven reagents, one per aspect. Common ones are bought from tradespeople; uncommon and rare ones come from gathering jobs and monster parts, which gives materials three uses: reagents, sale, or crafting.
- **[P]** Impact and mark runes light to any reagent once they are the only runes left, so the tray stays at seven.

### 8.3 The hidden mark

- **[D]** The mark slot (maker's mark or curse runes) is **not counted by the glass** and lights only once every other rune on the item is lit. Stopping a reading early is how a curse gets sent out unread.

### 8.4 Aspects and opposites

- **[D]** Seven aspects: **Fire, Water, Wind, Earth, Mind, Body, Soul**.
- **[D]** Opposites: Fire and Water, Wind and Earth, Mind and Body. **Soul is its own opposite.**
- **[D]** A skill is an **unordered pair** of aspects, including a rune paired with itself (the pure form). Seven mixed pairs plus seven doubles give 28 cells: 24 skills and four spare.

## 9. The skill grid

| | Fire | Water | Wind | Earth | Mind | Body | Soul |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Fire** | *spare* | *spare* | Archery | Hunting | Tactics | Weapons | Warding |
| **Water** | | *spare* | Deception | Survival | Insight | Medicine | *spare* |
| **Wind** | | | Falconry | Netting | Perception | Stealth | Persuasion |
| **Earth** | | | | Tracking | Pathfinding | Shield work | Grave lore |
| **Mind** | | | | | Ritual lore | Locks and devices | Spellcraft |
| **Body** | | | | | | Climbing | Animal handling |
| **Soul** | | | | | | | Holy rites |

By tag:

| Tag | Skills |
| --- | --- |
| Heavy combat | Weapons, Shield work, Tactics |
| Wilderness | Survival, Pathfinding, Climbing |
| Negotiation | Persuasion, Deception, Insight |
| Arcane | Spellcraft, Warding, Ritual lore |
| Undead | Holy rites, Grave lore, Medicine |
| Beasts | Animal handling, Tracking, Hunting |
| Traps | Locks and devices, Perception, Stealth |
| Flying | Archery, Netting, Falconry |

The spares (Fire+Fire, Fire+Water, Water+Water, Water+Soul) are for plot items: pure fire for the dragon, fire and water for the cursed stones, water and soul for the necromancer's work. Tactics replaces Brawling. The current field skills Lore and Athletics are folded into Ritual lore, Grave lore, Climbing and the rest.

## 10. The rune alphabet

| Kind | Runes | On an item |
| --- | --- | --- |
| Domain | Fire, Water, Wind, Earth, Mind, Body, Soul | Exactly two, including doubles; the pair is the skill |
| Impact | Boost, Grant | At least one. One Boost per +1 (up to three). One Grant per member granted |
| Mark | Maker's mark; Tithe; Unlucky; Hunger; Dawdle | At most one kind, in the hidden slot; levelled curses repeat their rune |

Smallest item: three runes. The rune count is two plus the impact, so the count on the glass is an honest signal of how much magic an item carries (but not of what kind, and never counting the mark).

**Maker's mark [P]:** the item is named. Hand-written items carry it with their own text and sometimes a plot fact. Not a curse.

## 11. Curses

Found, never bought. Each is a trade the player might take on purpose, read on the card and priced before dispatch. An unread curse still works, and the debrief says so.

| Curse | Levels | Effect |
| --- | --- | --- |
| **Tithe** [D] | none | Mirror the item's pair through the opposites (8.4); the skill at the mirrored pair drops. If the item boosts, it drops by the boost. If it grants, it drops by 1 on as many members as there are Grant runes. If the mirror lands on the item's own skill or a spare cell, the tithe takes nothing |
| **Unlucky** [D] | 1 to 3 | 1: loot from the job is reduced. 2: as 1, and each level short costs 1% more. 3: as 1, and each level short and each skill gap cost 5% more. The 25% cap per tag stays |
| **Hunger** [D] | none | The boost drops by one after every job; the item breaks at zero. A grant-only item loses a Grant rune per job. The countdown is visible on the card once read |
| **Dawdle** [D] | 1 to 3 | The trip takes one day longer per level, there and back |

Weight (raising a stake) and Clinging (an adventurer who won't give the item up) were rejected.

Removing a curse: burn its rune on the durability bar (8.1), or **[D]** pay the temple to lift it cleanly, at a high price.

## 12. The day in three segments

- **[D]** A day is three segments: morning, afternoon, evening. The player can end the day early.
- **[D]** A segment is spent by **dispatching a party**, **reading an item** at the desk, and **a custom quest**.
- **[D]** Free: interviews, posting, pinning, talking, debriefs, buying loot, room orders (training, exams, treatment), files, the map, the board, ending the day.
- **[P]** No skip-quiet-days button for now; a day with nothing to dispatch is simply a short day. Revisit after playing.
- This replaces the eight candles and the "every candle is used" rule. The tutorial week's candle plan (`onboarding-tutorial-week.md`, section 5, kept in the claude.ai project; built as `docs/design/onboarding-build-brief.md` section 5.3) needs reworking to three segments.

## 13. "Something on their mind"

- **[D]** Fires **only from an event** in the log about that person since the player last talked to them: a friend hurt or dead, a job gone wrong, a quarrel, a rumour about them, a downtime event, an item they want.
- **[D]** **Always leads somewhere**: every one ends in a choice for the player. A request (send me on that job, keep me off it, let me train), a confession (I lied on my sheet, I can't swim), or a lead (a fact for the map or the bestiary).
- **[D]** **At most one a day** across the hall, the one with the most at stake. The rest wait or are dropped.
- **[D]** Written as a short scene of three or four exchanges, not a line. Per event type with names filled in; hand-written for the cast's big moments.

## 14. Infirmary, staff and rooms

- **[D]** Treatment starts automatically; each wound has a set number of days. The player acts only to change that: pay the temple to shorten it, spend a healing item, or send the person out early.
- **[P]** Someone sent out hurt counts one level lower in every skill.
- **[D]** Rooms run themselves, with no forms or orders. Training is one choice: pick a skill for an adventurer, and they are away for some days while it rises.
- **[D]** Staff stay as people in the hall who tell the player things; they are not steps in a process.
- **[D]** The Magic Room is the training room for magic users (replaces Magic Room appraisal).

## 15. Class skills

- **[D]** Each class grants two or three skills from its two tags. A class with two starts one of them at level 2.

| Class | Skills |
| --- | --- |
| Barbarian | Weapons 2, Climbing |
| Bard | Persuasion 2, Insight |
| Cleric | Holy rites, Medicine, Persuasion |
| Druid | Animal handling, Tracking, Survival |
| Fighter | Weapons 2, Shield work |
| Monk | Tactics, Perception, Stealth |
| Paladin | Holy rites, Weapons, Shield work |
| Ranger | Archery, Netting, Pathfinding |
| Rogue | Locks and devices, Stealth, Deception |
| Sorcerer | Spellcraft 2, Warding |
| Warlock | Spellcraft, Grave lore, Ritual lore |
| Wizard | Spellcraft, Ritual lore 2 |

- **[P]** Which of the two starts at 2 is Claude's guess, open to change.
- **[D]** **Hunting** and **Falconry** are granted by no class; they go on hand-written characters. Skills granted by only one class (Insight, Tactics, Netting, Climbing, Grave lore, Medicine, Warding, Pathfinding, Perception, Deception, Locks and devices) are the ones the training room is for.

## 16. The reagent ring

- **[D]** Each reagent is opposed to its aspect's opposite and the next one round the ring Fire, Wind, Water, Earth. The three inner aspects each oppose the other two.

| Reagent | Opposed to |
| --- | --- |
| Fire | Water, Wind |
| Wind | Earth, Water |
| Water | Fire, Earth |
| Earth | Wind, Fire |
| Mind | Body, Soul |
| Body | Mind, Soul |
| Soul | Mind, Body |

The Tithe mirror (section 11) uses only the true opposites, so Soul stays its own.

## 17. What this replaces

- The hidden fit score and roll per layer (FIT-1 to FIT-9) become the tag gauge and per-tag shortfall rolls.
- Field skill pooling, support and softening (POL-1 to POL-4, SKL-1 to SKL-9) are replaced by skills that map to tags.
- The appraisal step and haggling at the counter are replaced by reading at the desk and a set price.
- Eight candles and the candle guard become three segments.
- Infirmary and room orders become automatic, with paid options.

## 18. Still open

1. Which skill starts at 2 for the two-skill classes (section 15).
2. The per-skill stock debrief lines.
3. The tutorial week reworked to three segments.
4. The event types that can trigger "on their mind", and their scenes.

## 19. Fine tuning for later

Reviewed against the playtest feedback on 12 December. These are not covered by the sections above, and David judged them fine tuning rather than design changes. Leave them until the redesign has been played.

1. **The ordinary pool.** It still runs in the plot's gaps. Options: cut it for The Drive and let the 87 plot jobs be the game, shrink it, or give ordinary jobs the same tag design as plot jobs.
2. **Clerical work by itself.** Posting, filing and stamping as confirmations rather than hand actions (walk to the board, pin, stamp, carry kit). The three segments limit what costs game time; this is about real time per action.
3. **What staff are for.** A short list of what each staff member tells the player that can't be learned another way, now that rooms run themselves.

## 20. Alchemy

Added 14 December 2026. Materials already come home from quests, reagents need a source, and half the healing items are plant stuff bought from tradespeople. Alchemy ties those together.

- **[D]** The player does alchemy **at the desk**. Everything it makes can also be bought from tradespeople.
- **[D]** All four tools are there from the start.
- **[D]** Every process is **always safe**: nothing fails or spoils.
- **[D]** **Recipes are constraints, not ingredients:** a recipe asks for an aspect in a form ("Essence of Body"), and any material of that aspect, in that form, satisfies it.
- **[P]** No mini game and no segment. Pick a process and materials, and it is done. The puzzle is which materials to spend on what.
- **[P]** Recipes are known from the start, in the same book as the bestiary and the rune sheet.

### 20.1 Materials

Every material record gains an **aspect** (one of the seven) and whether it is **dry** (grindable). Examples: troll blood Body, wyvern gall Fire, river amber Earth, deepwood mushrooms Water, ectoplasm Soul, griffin feathers Wind, old lockwork Mind.

### 20.2 Processes and forms

| Process | Tool | Makes | Takes |
| --- | --- | --- | --- |
| Grind | Mortar | Powder | One dry material |
| Steep | Kettle | Tincture | One material and water |
| Distil | Still | Essence | Two materials of the same aspect |
| Burn | Crucible | Ash | One material of any kind |

A **stock** is a form plus an aspect ("Powder of Fire"). Stocks are what recipes read.

### 20.3 Recipes [P]

| Product | Constraint |
| --- | --- |
| Common reagent (aspect X) | Powder of X |
| Uncommon reagent (aspect X) | Essence of X |
| Rare reagent (aspect X) | Essence of X and Ash of X's opposite (Soul: Ash of Soul) |
| Field dressings | Tincture of Body |
| Healing draught | Essence of Body and Tincture of Water |
| Restorative tea | Tincture of Wind |
| Antivenom | Powder of Water and Powder of the creature's aspect |
| Purging salts | Powder of Water and Ash of Earth |
| Holy water | Tincture of Soul |
| Fire oil | Essence of Fire |
| Monster remedies | Unchanged: a tradesperson makes them from the named part |

### 20.4 What it changes

- Materials have three real uses: sell, process, or craft with a tradesperson.
- Rare reagents are made from two aspects, which teaches the opposites the reading uses.
- Gathering jobs matter, since herbs and the like are stocks.
- The build brief needs a stage for it (K10, after K3, since it feeds reagents): `data/materials` gain aspects, `data/recipes.json`, `sim/alchemy.gd`, a bench paper beside the reading paper.
