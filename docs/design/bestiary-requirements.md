# Bestiary Requirements

Draft 2, 14 December 2026. For David, and for the Claude Code session that builds stage K5 of `docs/design/dispatch-puzzle-build-brief.md`. It extends redesign section 5 (the interview and missing lines) and replaces the thin bestiary record in K5.

Markers: **[D]** decided by David. **[P]** Claude's proposal, open to change.

Inventory checked against `Dewerwork/guild_game`, branch `claude/pensive-gauss-91me3q`: the 48 quests in `data/quests/`, the 87 beats of The Drive in `data/plots/the_drive/beats/`, its finale, and the region map's area notes.

---

## 1. What is decided

- **[D]** The bestiary is the clerk's tool for turning a client's facts (what, where, how many) into tags and levels (redesign 5).
- **[D]** It is **always right**. It can be incomplete, but nothing printed in it is ever wrong. The Drive's creatures do not contradict it.
- **[D]** About **90%** of the game's creatures are in the book, at different levels of completeness. Common creatures are complete. Uncommon ones are missing details such as folk names, the stake and group size.
- **[D]** The other **10%** (rare) appear by name only.
- **[D]** The book **fills in as the player completes quests**, so the player always knows at least something about whatever they are sending a party against.
- **[D]** Other ways to fill in entries, besides quests, are wanted (section 6).
- **[D]** The creature sets the tag's **counting rule** and its **default stake**.
- **[D]** Size variants are **separate entries** (wolf and worg, wyvern and young wyvern).
- **[D]** Traps and arcane phenomena go in a **second book** (section 9), which follows the **same rules** as the bestiary.
- **[D]** For the first 56 days (while clients still name creatures, `interview.name_creature_until_day`), ordinary jobs use **common creatures only**. **Plot jobs are exempt**, so The Drive's early hill giant, trolls and ogres stay as written.
- **[D]** **Text only** for now. Art is wanted later.
- **[D]** **Easy navigation:** letter tabs that turn the book to that letter's section, index lines that turn to the creature's page, and two bookmarks the player can place (section 2.1).
- **[D]** Creatures from the nine old threats are left out until those threats are revisited.
- **[D]** Asking adventurers about creatures is **not** a way to learn (cut from section 6).

## 2. The book at the desk

- **[P]** A physical book kept at the desk (with the field notes), opened by clicking it. Page turning, no search box, no computer interface.
- **[P]** Entries run **alphabetically** by name, to match the letter tabs. The kind (beast, flyer, undead and so on) is printed on each entry as a line, not used to order the book. Rare creatures sit in their letter's section like any other.
- **[P]** **Index of names** at the back, folk names included ("hooter, *see* owlbear").
- **[P]** **Index of signs** at the back ("Tracks, four-toed with a heel pad: owlbear, moor cat"). This is the tool for clients after day 56, who describe and do not name. It lists only signs that are known, so it grows as the book does.
- **[P]** Each entry leaves an empty **plate** at the top of the page, so art can be added later without changing the page layout.
- **[P]** Printed text is in book type. Everything the player learns is written in the **clerk's hand**, so the player can see what was printed and what they found out.

### 2.1 Navigation

- **[D]** **Letter tabs** run down the book's outer edge, one per letter that has entries (A, B, C …), plus a tab for each index. Clicking a tab turns the book to the first page of that section.
- **[D]** Every line in both indexes is a link: clicking "owlbear" in the name index, or a creature listed under a sign, turns to that creature's page.
- **[D]** **Two bookmarks** the player can place.
- **[P]** Each bookmark is a ribbon hanging out of the book, in two different colours. Clicking a ribbon turns to its page; dragging a ribbon onto the open page moves the bookmark there. Bookmarks are saved with the game.
- **[P]** A "not to be confused with" name on a page is also a link to that creature's page.
- **[P]** The book of perils (section 9) has the same tabs, index links and two bookmarks of its own.

## 3. What an entry holds

| Field | What it is | Used by the puzzle |
| --- | --- | --- |
| Name | What the book calls it | Matching a named creature |
| Folk names | Local names clients use ("hill dogs", "hooter") | Matching a client's word to an entry |
| Kind | Beast, flyer, undead and so on, printed on the page | Browsing |
| Signs | Tracks, sounds, smells, damage, time of day, what goes missing, what it looks like | Matching a described creature |
| Lives in | Terrain kinds from the region map | Telling look-alikes apart by place |
| Calls for | Tags and levels, 0 to 6 | Filling the slip |
| Counting | Best single member, or the whole party, per tag | The gauge |
| Stake | Default stake per tag | The slip, unless the quest overrides it |
| How many | Alone, pair, few, pack, swarm; and what a larger count adds | Pack adds a level |
| Not to be confused with | Names the look-alike, never the deciding sign | Telling look-alikes apart |
| Parts | What it yields, with an aspect and a form | Loot, alchemy and reagents |
| Lore | A short paragraph in the house voice | Flavour, debrief lines |

- **[P]** No weakness changes a rule (no "fears fire, so a fire item counts +1"). Rule-changers were cut. Weaknesses can sit in the lore.
- **[D]** **Ways of dealing with it.** Some creatures can be dealt with by force or by bargaining, and The Drive already uses both (marsh goblins are Heavy combat in one job and Negotiation in another). An entry can print two lines under *Calls for*, labelled **By force** and **By bargain**. The client's want picks which line the slip uses, and the quest can override it. Most creatures have one line only.

### 3.1 Data record

`data/bestiary/<id>.json` replaces the K5 shape:

```json
{
  "id": "owlbear",
  "name": "Owlbear",
  "kind": "wood_moor_mountain",
  "rarity": "uncommon",
  "folk_names": ["hooter", "feather-bear"],
  "signs": ["hoot_after_dark", "fur_and_feathers_on_bark", "bark_scored_shoulder_high",
            "bones_crushed", "track_four_toe_heel_pad"],
  "lives_in": ["forest", "hills"],
  "calls_for": {
    "by_force": [{"tag": "beasts", "level": 3, "count": "best", "stake": "blood"},
                  {"tag": "heavy_combat", "level": 2, "count": "best", "stake": "blood"}]
  },
  "group": {"usual": "alone", "pair": 1, "pack": 2},
  "look_alikes": ["moor_cat"],
  "parts": [{"id": "owlbear_claw", "aspect": "body", "form": "raw"},
            {"id": "owlbear_feather", "aspect": "wind", "form": "raw"}],
  "lore": "...",
  "known_at_start": ["name", "kind", "lives_in", "signs:3", "tags"],
  "draft": true
}
```

- **[P]** `known_at_start` lists the fields printed in a new copy of the book. `signs:3` prints the first three signs only. `tags` prints which tags it calls for without their levels.
- **[P]** The clerk's save holds what has been learned: `bestiary_known[<id>] = {field: {"day": N, "source": "debrief" | "client" | ...}}`.
- **[P]** Signs are ids, with their wording in `data/bestiary/signs.json`, so the sign index can be built and two entries can share a sign.

## 4. How much is printed

| Level | Share | Printed at the start |
| --- | --- | --- |
| **Common** | most of the 90% | Everything |
| **Uncommon** | the rest of the 90% | Name, kind, where it lives, three signs, and which tags it calls for with the levels shown as "?". Folk names, counting, stake, group, the look-alike and parts are left blank. |
| **Rare** | 10% | Name only, and one line of old hearsay where there is one |

- **[P]** On a slip, a tag from an uncommon creature whose level is not yet known is shown as **"?"**. The player writes a level as they would on a missing line. The gauge counts what they wrote, and the debrief shows the truth.
- **[P]** A rare creature described after day 56 matches nothing in the sign index. That is the moment to send a scouting custom quest or a party over-strength. It is not a bug.
- **[P]** Proposed split of the inventory (section 8): 46 common, 22 uncommon and 8 rare, before the gap entries in 8.8.

## 5. How the book fills in from quests

Every source fills particular fields, so the player can tell why a line appeared.

| Source | Fills |
| --- | --- |
| **Debrief** | Tag levels, counting and stake for every tag the creature brought (the debrief already shows the true tags). Two signs the party saw. |
| **Client interview** | Folk names the client used, and the group size they gave, once the debrief confirms the creature. |
| **A party that dealt with it well** (job done, every tag covered) | The look-alike note and the parts. |
| **Bringing a part home** | That part's line. |

- **[P]** Nothing is written in until the debrief confirms which creature it was, so a client who named the wrong creature never writes a wrong line into the book.
- **[P]** A rare creature becomes uncommon-level knowledge after the first debrief that meets it, and is complete after the second.
- **[P]** A filled field shows the day it was learned and where from, in small writing ("from Dunmore's party, day 40").

## 6. Other ways to learn

- **[P]** **The Collegium.** Magister Quell (already at the desk selling things) sells copied pages: one entry made complete for a set price that rises with rarity. Rare pages only from a set clerk rank, matching how better appraisal stones work.
- **[P]** **A traders' part.** Buying or handling a creature part from a tradesperson fills that part's line, and one sign.
- **[P]** **A scouting custom quest** aimed at a creature fills its signs, group size and where it lives, but never its levels. Only meeting it on a job does that.
- **[P]** **Hall talk** that mentions a creature can fill a folk name.

## 7. Rules linking an entry to a slip

- **[D]** Creature to tags and levels comes from the entry; the place adds travel tags from the map; a pack adds a level.
- **[P]** Count rule: *few* adds nothing, *pack* adds 1, *many* (a swarm, a clan, a horde) adds 2. An entry can mark itself as a swarm creature, where the base level already assumes many.
- **[P]** The entry's counting rule and stake are the default. A hand-written quest can override either, and the slip shows the quest's value.
- **[P]** Look-alikes are any two entries that share at least three signs. The build checks every pair and lists them, so a writer can see which entries need a deciding sign.
- **[P]** The Drive's true tags stay as written. Where a Drive job's tags do not match its creature's entry, the entry is changed to fit, not the job (the "always right" rule runs that way). Section 8 is written to fit them.

## 8. Creature inventory

The proposed rarity, tags and levels, with where each creature appears. Levels use the shared scale: F 1, E 2, D 3, C 4, B 5, A and S 6. Tags: **HC** Heavy combat, **Wi** Wilderness, **Ne** Negotiation, **Ar** Arcane, **Un** Undead, **Be** Beasts, **Tr** Traps, **Fl** Flying. Counting: **best** single member or **whole** party. Stakes: **T** Time, **R** Reward, **B** Blood, **J** The job.

Wilderness and most Traps come from the place, not the creature, so few creatures carry them.

### 8.1 Beasts of field and town (common)

| Entry | Folk names | Calls for | Count | Stake | Group | Look-alike | Appears in |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Red fox | | Be 1 | best | R | few | stoat, hill dog | q003, m1 east foxes, w47 |
| Hill goat | | Be 1 | whole | T | herd | | q001, w23 |
| Brown hare | | Be 1 | whole | R | swarm | | w05 |
| Stoat | | Be 1 | whole | R | pack | polecat | w06 |
| Polecat | | Be 1 | whole | R | pack | stoat | w18 |
| Wood mouse | | Be 1 | whole | R | swarm | field vole | w40 |
| Field vole | | Be 1 | whole | R | swarm | wood mouse | w35, w49 |
| River rat | | Be 1 | whole | R | swarm | marsh rat | w11, w46, w49 |
| Marsh rat | cat-rat | Be 2 | whole | B | swarm | river rat | q006, m1 morning glory, w01 |
| Great badger | | Be 2 | best | J | few | great mole | w07 |
| Great mole | | Be 2 | whole | J | few | great badger | w41 |
| Red deer | | Be 1 | whole | T | herd | | m4 crown meadow, w45 |
| Wild pony | | Be 1 | whole | T | herd | | m4 crown meadow, w25 |
| Wild boar | | Be 2 | best | B | sounder (few) | great boar | w27 |
| Grey wolf | | Be 2 | whole | B | pack | worg, hill dog | m2 Gothda's wolves, w14, w15, w16, w48 |
| Hill dog | yellow dog | Be 2 | whole | B | pack | grey wolf, giant hyena | m3 Upper Hennet goats |
| Giant hyena | | Be 3 | whole | B | pack | hill dog | w13 |
| Moor cat | | Be 3 | best | B | few | owlbear | m3 moor cats |
| Wood ant | red ant | Be 1 | whole | R | swarm | | w42 |
| Weaving-shed spider | dropper | Be 1, Tr 1 | whole | T | swarm | | q015 |
| Cave grub | | Be 2 | whole | B | swarm | ankheg | w44 |

### 8.2 Things of the water (common)

| Entry | Folk names | Calls for | Count | Stake | Group | Look-alike | Appears in |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Beaver | | Be 1 | best | T | family | river otter | q011 |
| River otter | | Be 1 | best | T | few | beaver | w36 |
| Marsh eel | | Be 1 | whole | R | swarm | great lamprey | w02 |
| Great lamprey | | Be 2 | whole | R | swarm | marsh eel | m2 lampreys |
| Great pike | | Be 2 | best | B | alone | | w09 |
| River crayfish | | Be 1 | whole | R | swarm | | w10 |
| Marsh toad | | Be 1 | whole | T | swarm | marsh frog | w04 |
| Marsh frog | | Be 1 | whole | T | swarm | marsh toad | w38 |
| Hill adder | zigzag | Be 1 | best | B | few | marsh snake | w22, w38 |
| Marsh snake | black snake | Be 2 | best | B | few | hill adder | m1 morning glory |

### 8.3 Things that fly (common)

| Entry | Folk names | Calls for | Count | Stake | Group | Look-alike | Appears in |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Grey heron | | Fl 1, Be 1 | whole | R | flock | | w03 |
| Mute swan | | Fl 1, Be 1 | whole | B | flock | | w12 |
| Bell wasp | | Fl 2 | whole | B | swarm | forest hornet | q009 |
| Forest hornet | | Fl 2, Be 1 | whole | B | swarm | bell wasp | w43 |
| Great vulture | | Fl 2, Be 1 | whole | R | flock | mountain eagle | w08 |
| Mountain eagle | | Fl 2 | best | B | alone | great vulture | w21 |
| Cave bat | | Fl 2, Be 1 | whole | B | swarm | stirge | m5 proving ground |

### 8.4 Goblins, giants and folk (common)

| Entry | Folk names | Calls for | Count | Stake | Group | Look-alike | Appears in |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Marsh goblin | | By force: HC 1, Tr 1. By bargain: Ne 1 | whole | T | pack | | m4 south goblins, w30 to w34, finale |
| Bandit | | By force: HC 2. By bargain: Ne 1 | best | R | few | moor raider | q013, q021 |
| Smuggler | | By force: HC 2, Tr 2. By bargain: Ne 2 | best | R | few | bandit | q025 |
| Moor raider | | HC 3 | whole | B | pack | bandit | q031 |
| Hedge witch | wise woman | Ne 2, Ar 2 | best | J | alone | | q030 |
| Thornwood elf | | Ne 3 | best | J | many | | q045 |

### 8.5 The restless dead (common)

| Entry | Folk names | Calls for | Count | Stake | Group | Look-alike | Appears in |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Risen dead | walkers | Un 2 | whole | B | pack | ghoul | q022, q040 |
| Restless spirit | ghost | Un 1, Ar 1 | best | T | alone | barrow wight | q007, q014, q036 |

### 8.6 Uncommon

| Entry | Folk names | Calls for | Count | Stake | Group | Look-alike | Appears in |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Great boar | sickle-tusk | Be 3 | best | B | alone | wild boar | q018 |
| Owlbear | hooter, feather-bear | Be 3, HC 2 | best | B | alone (pair +1) | moor cat | q035, m3 Brindle, m6 Hennet children, finale |
| Worg | | Be 3, HC 1 | whole | B | pack | grey wolf | w19 |
| Blink dog | | Be 2, Ar 2 | whole | T | pack | grey wolf | w24 |
| Stirge | | Fl 2, Be 1 | whole | B | swarm | cave bat | w20 |
| Cockatrice | | Be 2, Ar 2, Fl 1 | best | B | few | basilisk | w17 |
| Basilisk | | Be 3, Ar 2 | best | B | alone | cockatrice | q037 |
| Ankheg | | Be 3, HC 2 | best | B | few | cave grub | w37 |
| Rust monster | | Be 2 | best | R | alone | | w39 |
| Harpy | | Fl 2, Ar 1 | whole | B | flock | | q028, w26 |
| Hippogriff | | Fl 2, Be 2 | whole | T | herd | gryphon | w28 |
| Gryphon | griffin | Fl 3, Be 3 | best | B | few | hippogriff | q024, m4 Openshaw's, m6 Wendle flour, finale |
| Young wyvern | wyvern calf | Fl 3, Be 3, HC 2 | best | B | alone | wyvern | q029, m4 wyvern |
| Wyvern | | Fl 4, HC 4, Be 3 | best | B | alone | young wyvern | finale |
| Ogre | | By force: HC 3. By bargain: Ne 1 | best | B | few | troll | q026, m2 Gallows, m5 Huge Covert, finale |
| Troll | | By force: HC 4. By bargain: Ne 2 | best | B | clan (many) | ogre | q034, m2 bridge, m5 trolls gone, w50, finale |
| Hill giant | | By force: HC 4. By bargain: Ne 2 | best | B | alone | ogre | q039, m1 Kell giant, m4 Marshle, m6 abbey beds, finale |
| Manticore | | By force: Fl 3, HC 4, Be 3. By bargain: Ne 2 | best | B | alone | | q041, m3 manticore, finale |
| Ghoul | | Un 3 | whole | B | pack | risen dead | q027 |
| Barrow wight | | Un 3, Ar 1 | best | B | alone | restless spirit | q033 |
| Will-o'-wisp | marsh light | Ar 2 | best | T | few | | q020 |
| Walking scarecrow | | Ar 1 | best | T | alone | | q010 |

### 8.7 Rare (name and hearsay only)

| Entry | Hearsay line | Calls for | Appears in |
| --- | --- | --- | --- |
| Dragon | "Said to sleep for a lifetime and wake hungry." | Fl 6, HC 6, Ar 4 | q047, m2 Coldwater, m6 Wastes fire, finale |
| Young dragon | | Fl 4, HC 4, Ar 2 | q044 |
| Sand wyrm | "The Sandfall moves, and not with the wind." | HC 6, Be 5, Tr 3 | The Drive (T12) |
| Siege golem | | HC 5, Ar 3 | q046 |
| Vampire | | Un 4, Ne 3, Ar 2 | q043 |
| Faceless choir | | Un 4, Ar 4, Ne 3 | q048 |
| Hedge necromancer | | Ar 4, Un 3 | q040 |
| Lady under the Fen | "Crays Fen has a lady, and she is not a lady." | Ar 5, Un 3 | region map (Crays Fen) |

That makes 76 entries: 46 common, 22 uncommon, 8 rare.

### 8.8 Gaps to fill from 5e

Coverage is thin in four places. **[P]** Add these twelve, making 88 entries (53 common, 27 uncommon, 8 rare, so rare is 9%):

- **Undead at low ranks:** skeleton (Un 1, common), crawling claw (Un 1, common), shadow (Un 2, uncommon), wraith (Un 4, uncommon), banshee (Un 3, Ar 2, uncommon).
- **Traps from creatures:** kobold (Tr 2, HC 1, common), mimic (Tr 3, uncommon), piercer (Tr 2, common).
- **Arcane at low ranks:** imp (Ar 1, Ne 1, common), pixie (Ar 1, common).
- **Negotiation at middle ranks:** gnoll (HC 3, Ne 1, common), green hag (Ar 3, Ne 3, uncommon).

## 9. The book of perils

**[D]** A second book, with the same rules, for Traps and Arcane with no creature behind them. Its requirements and inventory are in `docs/design/perils-book-requirements.md`.

## 10. Open questions

1. **Rarity calls** (section 8). David will come back to these.
