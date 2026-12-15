# The Book of Perils: Requirements

Draft 1, 14 December 2026. The bestiary's sister volume. Read with `docs/design/bestiary-requirements.md`, which it follows rule for rule unless this doc says otherwise. Section numbers such as "bestiary 2.1" point there.

Markers: **[D]** decided by David. **[P]** Claude's proposal, open to change.

Inventory checked against `Dewerwork/guild_game`, branch `claude/pensive-gauss-91me3q`: the 18 quests and 11 Drive jobs that carry Traps or Arcane, the hidden hazards and harms written on them, the region map's places, and the Traps and Arcane rumour lines in `data/classes.json`.

---

## 1. What is decided

- **[D]** A second book, separate from the bestiary, for Traps and Arcane that have no creature behind them: places, works and phenomena.
- **[D]** It follows the **same rules** as the bestiary: always right; common, uncommon and rare entries; filled in by quests and the other sources; plot jobs exempt from the 56-day rule.
- **[D]** Same navigation: letter tabs, index lines that turn to their page, two bookmarks of its own (bestiary 2.1).
- **[D]** Text only for now, with art wanted later.

## 2. What the book is for

A creature tells the player what fights back. A peril tells them **what the place does to people**: the floor that gives way, the clasp that numbs the hand, the ward that has put the last team in bed.

- **[P]** A job can carry a creature, a peril, or both. Fennick's tomb is a peril alone. St Aldo's crypt is ghouls (bestiary) plus grave-robbers' traps (this book). The player looks up each one and adds them together.
- **[D]** When a creature and a peril both name a tag, the job is **harder than either alone**.
- **[P]** The rule: take the higher of the two levels and **add 1**, up to the cap of 6. A trapped crypt (Tr 2) full of trap-setting goblins (Tr 1) is Tr 3. It stays one Traps line on the slip and is not summed (2 + 2 would jump two ranks at once).
- **[P]** The +1 is a fixed rule, like "a pack adds 1", so the player can work it out from the two pages. The debrief beat for that line names both causes.
- **[P]** Creatures that set their own traps (smugglers, kobolds, marsh goblins) keep Traps in their bestiary entry. This book is only for what the place holds.
- **[P]** Travel tags still come from the map, as now. A peril adds the job's own Traps or Arcane at the job.

## 3. The book at the desk

- **[P]** Title: *The Book of Perils*. Same size as the bestiary, a different binding, so the two are easy to tell apart on the desk.
- **[P]** Entries run alphabetically to match the letter tabs. Each page shows its kind as a line (section 4).
- **[P]** Three indexes at the back, each with its own tab, every line a link:
  - **Names**, with folk names ("blue lamps, *see* witch-light").
  - **Signs** ("A hand gone numb at a touch: cursed clasp").
  - **Places**: by kind of place on the map, what is found there ("Mines: collapsing workings, flooded galleries, bad air, tripwires and deadfalls"). This index has no match in the bestiary. A client who names only a place still points the player at a short list.
- **[P]** The places index, like the signs index, lists only what is known, so it grows as the book does.
- **[P]** Bookmarks: two ribbons in colours different from the bestiary's.

## 4. What an entry holds

The bestiary's fields, with three changes.

| Field | What it is | Changed from the bestiary |
| --- | --- | --- |
| Name, folk names | As the bestiary | |
| Kind | One of four: **Traps** (works made to hurt), **Ground and works** (things that give way), **Wards and curses**, **Strange places** | Different kinds |
| Signs | What a client notices: the locksmith's numb hand, ink that moves, a wall dropped two inches | |
| **Found in** | Kinds of place from the map: tomb, mine, abbey, tower, cellar, well, vault, cave, ruin, marsh | Replaces *Lives in*, and feeds the places index |
| Calls for | Tags and levels, with counting and stake per tag | |
| **How far it runs** | **One spot**, **through the place** (+1), or **everywhere** (+2) | Replaces *How many* |
| Not to be confused with | Names the look-alike, never the deciding sign | |
| **Salvage** | What can be brought out: springs, lock-work, wardstones, a cursed object. An arcane piece comes home **unidentified**, to be read at the desk (redesign 8). | Replaces *Parts* |
| Lore | A short paragraph in the house voice | |

- **[P]** No *By force / By bargain* split. A peril cannot be bargained with. (The witch who cursed the well is a person, in the bestiary; her curse is here.)
- **[P]** Counting leans toward **best single member** for Traps and Wards and curses (one person disarms or unpicks it), and **whole party** for Ground and works (everyone has to get across the bad floor).

### 4.1 Data record

`data/perils/<id>.json`:

```json
{
  "id": "grave_robbers_traps",
  "name": "Grave-robbers' traps",
  "kind": "traps",
  "rarity": "common",
  "folk_names": ["monks' tricks"],
  "signs": ["someone_hurt_inside_wont_say_how", "sealed_since_plague", "old_owner_mistrusted_locks"],
  "found_in": ["tomb", "abbey", "crypt"],
  "calls_for": [{"tag": "traps", "level": 2, "count": "best", "stake": "blood"}],
  "runs": "through",
  "look_alikes": ["tripwires_and_deadfalls"],
  "salvage": [{"id": "trap_spring", "aspect": "earth", "form": "raw"}],
  "lore": "...",
  "known_at_start": ["name", "kind", "found_in", "signs:3", "tags", "calls_for", "runs", "look_alikes", "salvage", "lore"],
  "draft": true
}
```

- **[P]** Signs live in `data/perils/signs.json`, separate from the bestiary's, so the two sign indexes stay separate.
- **[P]** Interview facts (K5) gain `"peril": id | null` and `"runs": "spot" | "through" | "everywhere"`, beside `creature` and `count`.

## 5. How it fills in

The same sources as the bestiary (bestiary 5 and 6), with *Salvage* in place of *Parts*.

| Source | Fills |
| --- | --- |
| Debrief | Levels, counting and stake for each tag the peril brought; two signs the party saw |
| Client interview | Folk names, and how far it runs, once the debrief confirms it |
| A job done with every tag covered | The look-alike note and the salvage |
| Bringing salvage home | That salvage line |
| The Collegium | A copied page, at a price that rises with rarity; rare pages need clerk rank |
| A scouting custom quest | Signs, how far it runs and where it is found; never levels |
| Hall talk | A folk name |

- **[P]** Nothing is written until the debrief confirms which peril it was, so a client's wrong guess never writes a wrong line.

## 6. Inventory

Levels use the shared scale (F 1 to A and S 6). **Tr** Traps, **Ar** Arcane, **Un** Undead, **Wi** Wilderness. Counting: **best** or **whole**. Stakes: **T** Time, **R** Reward, **B** Blood, **J** The job. Runs: **spot**, **through**, **everywhere**.

### 6.1 In the game now

| Entry | Kind | Rarity | Calls for | Count | Stake | Runs | Found in | Look-alike | Appears in |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Tripwires and deadfalls | Traps | common | Tr 1 | best | B | through | cave, cove, mine | grave-robbers' traps | q025, q044 |
| Grave-robbers' traps | Traps | common | Tr 2 | best | B | through | tomb, abbey crypt | tripwires and deadfalls | q023, q027 |
| Old warding mechanism | Traps | uncommon | Tr 2, Ar 1 | best | B | spot | shrine, chapel | master's wards | q017 |
| Vault works | Traps | uncommon | Tr 4 | best | R | through | vault | grave-robbers' traps | q042 |
| Collapsing workings | Ground and works | common | Tr 3 | whole | B | through | mine | sinking ground | m5 Briar Glen |
| Flooded galleries | Ground and works | common | Tr 2 | whole | B | through | mine | flooding drains | Ashwell mine (map) |
| Flooding drains | Ground and works | common | Tr 2 | whole | B | through | culvert, cellar, sewer | flooded galleries | m4 south goblins |
| Sinking ground | Ground and works | common | Tr 2 | whole | B | spot | field, farm | collapsing workings | w44 |
| Undermined footings | Ground and works | common | Tr 1 | whole | J | spot | wall, tower | sinking ground | w07, finale (under the east wall, plot level) |
| Rotten floors | Ground and works | common | Tr 1 | whole | B | through | cellar, manor, ruin | undermined footings | w41 |
| Shafts and wells | Ground and works | common | Tr 1 | best | B | spot | well, mine | | w38 |
| Stacked stock | Ground and works | common | Tr 1 | whole | B | through | warehouse, store | | w32 |
| Fouled water | Ground and works | common | Tr 1 | whole | T | everywhere | well, pool | | w49 |
| Drowned building | Ground and works | uncommon | Tr 2, Wi 1 | whole | B | through | chapel, lake | flooded galleries | q036 |
| Cursed clasp | Wards and curses | uncommon | Tr 1, Ar 2 | best | B | spot | anywhere | master's wards | q004 |
| Hedge curse | Wards and curses | common | Ar 2 | best | J | spot | well, house, field | cursed clasp | q030 |
| Restless writing | Wards and curses | uncommon | Ar 2 | best | J | spot | anywhere | hedge curse | q038 |
| Master's wards | Wards and curses | uncommon | Ar 3, Tr 2 | best | B | through | library, vault, tower | old warding mechanism | q032, q042 |
| Witch-light | Strange places | common | Ar 1 | best | T | spot | barn, marsh, cairn | will-o'-wisp (bestiary) | q022, classes.json rumour |
| Left-behind workings | Strange places | common | Ar 1 | best | T | through | cottage, ruin | hedge curse | classes.json rumour |
| Unhallowed ground | Strange places | uncommon | Ar 2, Un 1 | whole | B | everywhere | graveyard, tower, barrow | witch-light | q022, q040 |

21 entries: 14 common, 7 uncommon, none rare.

- **[P]** *Restless writing* is the moving ink in the masquerade letters (q038). *Witch-light* is the "lamps burn blue" rumour. *Left-behind workings* is "an old woman lived there who knew things; she's gone, but her things aren't". *Undermined footings* covers both the badgers' wall (w07) and the finale's east wall, which sets its own level as a plot job.
- **[P]** The Drive's arcane jobs (cockatrices, blink dogs, harpies) get their Arcane from the creature, so they need nothing here.

### 6.2 Gaps to fill

The book has no rare entries yet, and little at the high ranks or on the open road. **[P]** Add these nine, making 30 entries (17 common, 10 uncommon, 3 rare, so rare is 10%):

| Entry | Kind | Rarity | Calls for | Runs | Found in |
| --- | --- | --- | --- | --- | --- |
| Pit and spike | Traps | common | Tr 2 | spot | tomb, ruin, cave |
| Needle locks | Traps | common | Tr 1 | spot | chest, door, vault |
| Bad air | Ground and works | uncommon | Tr 3 | through | mine, cave, well |
| Glyph of warding | Wards and curses | uncommon | Ar 3 | spot | temple, vault, tomb |
| Fairy ring | Strange places | uncommon | Ar 2, Wi 1 | spot | wood, meadow |
| Sucking bog | Ground and works | common | Wi 2 | through | marsh, fen |
| Deep works | Traps | rare | Tr 5 | through | old mine, under-ruin |
| Where the lines cross | Strange places | rare | Ar 4 | everywhere | cairn, standing stone, crag |
| Wild magic spill | Strange places | rare | Ar 5 | everywhere | ruin, tower |

- **[P]** *Sucking bog* is the one Wilderness entry. It covers a bog met at the job itself, which the map's travel tags do not.
- **[P]** The rare three are hearsay only at the start, as rare creatures are. Rare hearsay lines are still to be written.

## 7. Open questions

1. **The title.** Is *The Book of Perils* right for the game's voice, or would you like it named the way the town would name it?
2. **Rarity calls.** As with the bestiary, to come back to.
