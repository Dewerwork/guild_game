# The Book of Enchantments: Requirements

Draft 1, 16 December 2026. For David, and for the Claude Code sessions that build the reading and alchemy kits of `docs/design/desk-redesign.md` (draft 3, DR-30a) and stage K10 of `docs/design/dispatch-puzzle-build-brief.md`. It is the clerk's third book. It follows the bestiary's look and navigation (`docs/design/bestiary-requirements.md`, section 2) unless this doc says otherwise. It differs in one large way: it is a book of rules, not of creatures (section 2).

Markers: **[D]** decided by David. **[P]** Claude's proposal, open to change.

Built in desk stage DS7, without the alchemy section and the materials index (question 1). Section 11.1 of `docs/design/desk-build-brief.md` records where the build fills in or differs from this note: the book is its own view (`EnchantmentsBook`, `Simulation.enchantments_view()`), not a third book in `BookViews`, so the golden masters stand.

Checked against `Dewerwork/guild_game` at 8691c9c: `data/aspects.json`, `data/skills.json`, `data/reagents.json`, `data/reports/glass.json`, the enchantments in `data/items.json`, `sim/enchant.gd`, `sim/reading.gd`, `sim/book_views.gd`, `ui/desk/reading_paper.gd` and `ui/desk/clerk_book.gd`.

---

## 1. What is decided

- **[D]** The book of enchantments is the reference for reading items and for alchemy. It holds the rune kinds and aspects, which reagents light or flare on each, the marks and curses, and alchemy's recipes (desk-redesign DR-30a).
- **[D]** One book serves both kits, the reading kit and the alchemy kit (desk-redesign section 7).
- **[D]** It is built on the same book code as the bestiary (`ClerkBook`, `ui/desk/clerk_book.gd`).
- **[D]** It is the redesign's journal: "the item is the room, each rune is a piece of evidence, the book is the journal" (`dispatch-puzzle-redesign.md` section 8). The rune sheet stays the working page for one piece. The book is what the player reads to understand it.

## 2. What the book is for

The bestiary and the book of perils answer "what is out there?", and they fill in as quests are done. This book answers "what am I looking at?" under the glass, and "what can I make?" with the alchemy kit. What it prints is the game's own rules: the aspects, the grid, the ring, the curses, the processes. The reading puzzle is played against those rules. Its challenge is choosing tests, spending reagents and keeping stress off the piece. Finding out the rules is not part of it.

- **[P]** The rules are **printed in full from the start**. A player who has never read a piece can learn reading from the book alone.
- **[P]** What fills in is the record of what the guild has handled: the four spare cells of the grid, the materials, and the makers' marks (section 5). These follow the bestiary's rule. They are always right but may be incomplete, and they are written in the clerk's hand with the day and where from.
- **[P]** The book never tells the player what a particular piece is. The rune sheet crosses off what a piece could be; the book explains why.

## 3. The book at the desk

- **[P]** Title: *The Book of Enchantments*. The same size as the other two books, in a third binding: deep blue cloth, with the seven aspect runes stamped in silver down the spine. (The bestiary is tanned hide with raised bands, and the book of perils is black with brass corners, K-52.)
- **[P]** **Where it lives.** It stands on the kits' shelf under the desk (DR-38), between the two kits. It is reached through the lever, never from the drawer. Moving the lever to Reading or Alchemy raises it with the kit, closed, at the kit's left side. Going straight from one kit to the other, it stays up while the tools change (DR-30b). Going to Desk, it sinks with the kit, open at the pages it was left on (DR-30).
- **[P]** It is not opened in the talk view (DR-9a names only the bestiary and the book of perils) and does not lie on the desk at rest.
- **[P]** It is not alphabetical. Its sections run in the order a reading goes: aspects, runes, skills, curses, reading, reagents, then alchemy, then the index.
- **[P]** Text and rune shapes only. It has no plates: the runes it prints are its pictures, and they are drawn already.

### 3.1 Navigation

- **[P]** **Section tabs** down the outer edge, in place of letter tabs: Aspects, Runes, Skills, Curses, Reading, Reagents, Alchemy, Index. Each turns to its section's first page.
- **[P]** **Two ribbons**, used as the other books' ribbons are (K-53), and kept in the layout record under this book's name.
- **[P]** **Every name is a link.** A skill in the grid turns to its line under the tags, a reagent to its line in the ring, a curse to its entry, and a recipe's product to the reagent or item it makes.
- **[P]** **From the rune sheet.** Clicking a lit rune on the strip turns the book to that rune. Clicking a skill, a Boost or Grant count, or a mark on the sheet turns it to that line in the grid, under the impact runes or among the curses. This is how the book is mostly used, so it takes one click.
- **[P]** **From the alchemy kit.** Clicking a tool turns the book to its process. Clicking a product among the recipes shows that recipe.

## 4. What the book holds

Each section is built from the records the game already plays by, so nothing is written twice and the book cannot drift from the rules. Numbers (stress, the size of a segment, what a wrong call costs, the temple's price) are read from tuning, never written into the text.

| Section | What it prints | Built from |
| --- | --- | --- |
| Aspects | The seven aspects, each with its rune's shape, its opposite (Soul its own) and its reagent | `data/aspects.json`, `data/reagents.json`, the rune shapes |
| Runes | The alphabet in three kinds, each rune with its shape: domain (the seven aspects), impact (Boost, Grant) and mark (maker's mark and the four curses). A piece carries two domain runes plus its impact; the glass never counts the mark | Redesign 10; `Enchant`; the `kinds` in `data/reports/glass.json` |
| Skills | The grid of 28 cells by aspect pair: 24 skills and four spare. Beside it, the skills under each of the eight tags | `data/skills.json`; redesign 9 |
| What a piece does | Grant and Boost in plain words, as the card reads them ("Weapons. Grants 1. +2."), and that pieces never stack | Redesign 7; `Enchant` |
| Curses | The maker's mark, which is no curse; Tithe and its mirror through the opposites; Unlucky and Dawdle by level; Hunger. How a curse is taken off: by burning its rune under the glass, or by the temple, for `money.temple_curse` | Redesign 11; `Enchant`; tuning |
| Reading | The rules of the glass: a test lights a rune, makes it flare, or does nothing; stress and the condition's segments; a used-up segment burns the rune under test, except on the test that first lights it; the mark shows last; the call and what a wrong one costs; Arcane on the road | Redesign 8, 8.1 and 8.3; `Reading`; tuning `reading`; `road` in `data/reagents.json` |
| Reagents | The ring: each reagent's aspect, the two aspects it flares against, its rarity, who sells it, and the parts that serve for it | `data/reagents.json`; the items whose record names a `reagent` |
| Alchemy | The four processes (grind, steep, distil, burn), each with its tool, what goes in and what comes out; then the recipes, each a product and what it needs by form and aspect | K10's `data/processes.json` and `data/recipes.json` (question 1) |
| Index | Names (every rune, skill, curse, reagent, material and product); materials by aspect and form (5.3); makers' marks (5.4) | All of the above |

- **[P]** Each section opens with a short paragraph in the house voice, as the bestiary's lore does. These are the only new words besides headings and labels, and they are drafts for David.
- **[P]** The Reading section is the rules as the College teaches them, not a tutorial. The tutorial week's lessons stay where they are.

## 5. How it fills in

### 5.1 Printed in full

- **[P]** Everything in section 4 except the lines below is printed from day 1, in book type.

### 5.2 The spare cells

- **[P]** The four spare cells (Fire and Fire, Fire and Water, Water and Water, Water and Soul) belong to plot pieces: pure fire for the dragon, fire and water for the cursed stones, water and soul for the necromancer's work (redesign 9). The grid prints each as "Not known to the College" until the guild reads a piece on it. Then the clerk's hand writes what the piece was, with the day.
- **[P]** This is the one place where the rules fill in. It keeps the plot pieces a surprise and still never prints anything wrong.

### 5.3 Materials

- **[P]** Alchemy gives every material an aspect and whether it is dry (K10). The index lists materials by aspect and form. A material's line is written in the clerk's hand the first time the guild holds one: brought home by a party, bought, or handed over at the counter. For example: "Marsh rat tail. Body, raw. Day 12, from Dunmore's party."
- **[P]** A part the bestiary already shows in its parts line shows here too, and the other way round, so the two books never disagree about a part.

### 5.4 Makers' marks

- **[P]** When a call is right on a piece with a maker's mark, the maker's name and the mark's text are written into the makers' index, with the piece and the day.
- **[P]** A hand-written piece's mark can carry a plot fact. The fact still lands where the plot says (field notes or the map); the makers' index only keeps the mark's text at hand.

### 5.5 Nothing else

- **[P]** No piece's card and no reading notes are written into the book. The armoury ledger keeps each piece's card, and the rune sheet keeps the reading in progress.

## 6. Data and code

- **[P]** **Words:** `data/reports/enchantments_book.json` holds the headings, each section's opening paragraph, the line for each curse and each process, and "Not known to the College". Drafts for David.
- **[P]** **The view:** `BookViews` (`sim/book_views.gd`) gains the book as a third, `enchantments`, shown with `items.reading` on. Its alchemy section and the materials index are shown only with `items.alchemy` on as well. Its shape is the other books' (entries with rows, and indexes), with two new kinds of row: a table (the grid, the ring) and a rune, by its id.
- **[P]** **What it learns** is kept as the other books' learning is (`BookLearning`, `books_known`), under this book's own key, so a save gains at most one key.
- **[P]** **The screen:** `ClerkBook` gains section tabs in place of letter tabs, the table row and the rune row. The rune shapes move out of `ui/kits/reading_kit.gd` (the reading paper's, until DS5) into one place both use (`ui/art/runes.gd`), so the glass and the book draw a rune the same way.
- **[P]** **Tests:**
  - The book prints nothing the rules contradict: every skill's pair is the one in `data/skills.json`, and every reagent's opposed aspects are the ones in `data/reagents.json`.
  - Every number in it comes from tuning.
  - A spare cell stays blank until a piece on it is read.
  - A material's line appears only once the guild has held it.
  - A maker's line appears only after a right call.
  - Each link from the rune sheet turns the book to the right block.

## 7. Open questions

1. **Redesign section 20 is not in the repository.** K10 builds alchemy from it ("the table in redesign 20.3", `dispatch-puzzle-build-brief.md` section 15), and this book's Alchemy section prints its recipes. `docs/design/dispatch-puzzle-redesign.md` ends at section 19. Section 20 should be added from the claude.ai project before K10, or this book's Alchemy section, is built. **Answered:** K10 built the section from its own data (`dispatch-puzzle-build-brief.md` 15.2), and redesign draft 3 added section 20 on 17 December 2026; its recipes are in the section since 15.3. The book stays the book of enchantments, not the bestiary (K-69).
2. **Printed in full, or learned?** This draft prints the rules in full (section 2). If David wants the rules to fill in too (for example, the ring learned one reagent at a time), the rune sheet's crossing-off would have to stop using anything the book does not yet show. That is a bigger change to reading as built.
3. **Look.** The title, the binding and the order of sections (section 3) are proposals.
