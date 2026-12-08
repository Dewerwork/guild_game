# Stage 1 Build Brief: Memory and Talk

30 November 2026. For a Claude Code session working in `Dewerwork/guild_game`.

This brief turns stage 1 of `conversation-system-requirements.md` (ORD-2) into work. Requirement IDs in brackets, such as (MEM-5), point at that document. Where the requirements left a detail open, this brief decides it and lists the decision in section 15, so David can overrule it before or during the build.

---

## 1. What stage 1 delivers

When it is done:

- Everything that happens to an adventurer is recorded once, as it really happened.
- Each adventurer remembers it in their own way: as good or bad, strongly or faintly, and the memory fades.
- Each adventurer has a bond with the clerk, made of trust and liking, kept apart from loyalty to the guild.
- Talking in the hall is done by picking a topic and an approach. Answers come from hand-written lines chosen by what is true, with fallback wording for anything the lines do not cover.
- People who have something on their mind say so when you talk to them.
- The clerk can recall what they know behind anything said.
- The F3 overlay shows why each line was chosen.

It covers only the twelve hand-written adventurers and the six generic ones already in `data/adventurers.json`. No townsfolk, coworkers, gossip, lies, relationships between adventurers, or typed input yet (section 14).

## 2. Where to start

- **Base branch:** `claude/pensive-gauss-91me3q`, which holds the newest merged work (commit `2f36ff8`, phase 3 of recruiting).
- **Merge first:** `claude/desk-trade-requests-searches` is open and touches the same files (`sim/simulation.gd`, the action list, requests for work, departures, `ui/debrief_dialog.gd`). It handles requests and departures differently from the base branch (`sim/spirits.gd`, `offer_work`, `refuse_request`). Merge it into the base branch before starting, and write stage 1 against whichever request and departure code survives. This brief names behaviours, not functions, wherever the two branches differ.
- **Before phase 4:** do stage 1 before the cast's story beats (phase 4 in the README). Phase 4's scenes are the curated tier of this system (LIN-2), and their conditions should be able to ask about events and memories.
- **Next to the rooms work:** stage 1 of `rooms-and-testing-requirements.md` replaces hurt and badly hurt with conditions. Store an injury in an event as the condition's name, a string, so events survive that change.

## 3. House rules this work must keep

These come from the existing code and README. Breaking any of them is a bug.

1. `sim/` stays plain GDScript with no nodes, testable headless.
2. Every player action is a method on `Simulation`, is listed in `ACTIONS`, is recorded with `_record()`, and replays through `apply_action()` (CON-2).
3. Randomness never moves the simulation's main generator. Each conversation keeps its own generator, seeded from its key as now.
4. The screen reads only `view()`, `adventurer_view()` and `conversation_view()`. None of them may hold a hidden value. Hidden values go to `debug_view()` for F3 and tests.
5. What the player is offered may depend only on what the clerk knows. Only what the other person says may depend on hidden state (CON-3). Check this at load time, as `DialogScript.validate()` does now.
6. Content lives in `data/`. `GameData.validate()` checks it on start, and `test_data.gd` fails on any problem (CON-7).
7. New tuning keys go in both `data/tuning.json` and `tests/fixtures/tuning_brief.json`; `test_data.gd` checks they match.
8. The README is kept current: the status table, the project layout, "Rules the brief left open", "Writing conversations" and "Writing a character sheet".
9. Tests are GUT tests in `tests/`, run headless.

## 4. What exists today

| Piece | Where | What stage 1 does with it |
| --- | --- | --- |
| Hall chat: greeting, "How are you keeping?", stories, kit, courier, goodbye | `data/dialog/adventurer_talk.json`, `sim/adventurer_chat.gd` | Replaced by topic talk. Kit and courier stay as they are, under a Business heading. |
| Stories (`hints`), three per sheet, told again each month | Cast sheets, `Adventurer.heard_hints`, `_start_month()` | Become backstory facts (section 5.4). No more monthly reset. |
| Voice lines (`greetings`, `goodbyes`, `voice.keeping`, `keeping_low`, `hurt`, `ask_work`, `success`, `failure`...) | Cast sheets, `default_voice` | Kept, and read by the new line bank as lines with conditions. |
| Reactions: events move loyalty and morale | `sim/reactions.gd`, `default_reactions`, each sheet's `reactions` | Kept as the immediate change. Gains `trust` and `liking`. Some entries move from loyalty to trust (section 5.3). |
| Morale drifts toward `morale_base` each morning | `Reactions.drift()`, `_settle_spirits()` | Drifts toward a resting point that memories move (section 5.2). |
| `Adventurer.history`: one row per debriefed quest | `simulation.gd` `debrief()` | Kept for the file. The event log becomes the full record. |
| Chemistry: how each of the twelve feels about the others | Sheets' `chemistry`, `sim/chemistry.gd` | Read as "how they feel about that person" for the People topic. Changing relationships are stage 2. |
| Conversation engine | `sim/conversation.gd`, `sim/dialog_script.gd` | Extended, not replaced (section 6). |
| Chat panel in the adventurer's file | `ui/file_dialog.gd`, `ui/conversation_view.gd` | Gains the topic picker, approaches and recall (section 9). |
| F3 overlay | `ui/debug_overlay.gd`, `ui/debug_text.gd` | Gains the memory table and the line inspector. |

## 5. The model

### 5.1 The event log (MEM-1, MEM-2, MEM-9, MEM-10)

New file `sim/event_log.gd`. One append-only list of events for the whole campaign, held by `Simulation` and included in `snapshot()`. Events are plain Dictionaries, like `history` rows today:

```json
{
  "id": 41,
  "day": 37,
  "type": "quest_returned",
  "size": 3,
  "people": {"bram_oxley": "member", "tamsin_ferrow": "member", "clerk": "debriefed"},
  "quest": "q_wolves_at_fold",
  "facts": {"tier": "Costly success", "posted_rank": "E", "true_rank": "D", "share": 14},
  "witnesses": ["bram_oxley", "tamsin_ferrow"],
  "clerk_knows": true
}
```

- `people` maps a person's id to their part in it. The clerk's id is `"clerk"`.
- `size` runs from 1 (small) to 5 (life-changing). It sets how strongly the event is felt and how slowly it fades.
- `witnesses` are the people who were there. Stage 1 only uses witnesses for memory; stage 3 uses them for gossip.
- `clerk_knows` is true when the clerk was there or was told, for example in the debrief report.
- An event is never edited or deleted after it is written. Hard facts (MEM-8, MEM-12) live here, so nothing can drift them.

Stage 1 records these events, from code that already runs. No new dice are rolled.

| Event | Written when | People and parts | Size | Clerk knows |
| --- | --- | --- | --- | --- |
| `signed_on` | An applicant is signed | them `signed`, clerk `signed_them` | 2 | Yes |
| `turned_away` | An applicant is turned away or walks out | them, clerk | 2 | Yes |
| `filed` | The file's class or rank changes, and at sign-up when the class or rank differs from their claim | them `filed`, clerk `filed_them`. Facts: field, claimed, filed, explained | 1, or 2 if filed away from their claimed class | Yes |
| `sent_out` | A party is dispatched | each member `member`, clerk `sent_them`. Facts: quest's visible tags, whether it carries a dread for anyone | 1 | Yes |
| `pressed_on` | At debrief, when someone would not let the party turn back | presser `pressed_on`, the rest `member` | 3 | Only if the report says so |
| `took_the_blow` | At debrief, when a talent spared someone an injury or a death | the talent's holder `shielded`, the one spared `spared` | 3, or 4 if a life was saved | Only if the report says so |
| `hurt` | At debrief, for each member hurt or badly hurt | them `hurt`, the rest `saw`. Facts: condition | 2 or 3 | Yes |
| `died` | At debrief, for each member who died on a quest | them `died`, the rest `saw` | 5 | Yes |
| `found_dread` | At debrief, when a hidden hazard was something they dread | them `faced` | 3 | Only if the report says so |
| `rose_a_rank` | When growth lifts someone a rank | them `grew` | 2 | No. They let it show; the clerk does not know why |
| `quest_returned` | A party is debriefed | each survivor `member`, clerk `debriefed`. Facts: tier, posted rank, true rank, their share, short pay, guild fee | 1 to 4 by tier | Yes |
| `marked_missing` | A party is marked missing | members `missing`, clerk `marked_them` | 3 | Yes |
| `marked_dead` | A party is marked dead | members `marked_dead`, clerk `marked_them` | 5 | Yes |
| `came_back` | Someone marked dead walks in | them `came_back`, clerk | 5 | Yes |
| `asked_for_work` | Someone asks for work and is answered or ignored | them `asked`, clerk `answered`. Facts: granted, refused with a reason, refused without one, ignored | 1, or 2 when refused without a reason | Yes |
| `kit_seen_to`, `pay_carried_home` | The Business topics are agreed | them, clerk | 1 | Yes |
| `sat_exam` | An exam's result is applied (the rank test became exams in rooms stage 2) | them `sat`, clerk `ordered_exam` when the clerk ordered it. Facts: rank, result | 2 | Yes |
| `left_guild` | Someone leaves the guild | them `left` | 4 | Yes |
| `confided` | They tell the clerk a guarded backstory fact (section 6.5) | them `confided`, clerk `heard` | 2 | Yes |
| `pressed_hard` | A pressing approach lands badly (section 6.4) | them `pressed`, clerk `pressed_them` | 1 | Yes |

The incidents on the road (`pressed_on`, `took_the_blow`, `hurt`, `died`, `found_dread`) are MEM-10's shared memories, built only from what the simulation already decides.

Write the events next to the existing `_react()` calls. One action can write several events, and the order of writing must not depend on Dictionary ordering (CON-2).

### 5.2 Memories (MEM-2 to MEM-6, MEM-11)

New file `sim/memory.gd`. Each adventurer gains `memories`, a list of Dictionaries:

```json
{"event": 41, "via": "lived", "learned": 37, "valence": -35, "strength": 60, "floor": 0, "half_life": 14, "told_clerk": false}
```

- `via` is `lived` or `saw` in stage 1. Stage 3 adds `told`.
- `valence` runs from -100 (as bad as it gets) to 100. `strength` runs from 0 to 100.
- A memory is never removed (MEM-2).

**Forming a memory.** When an event is written, everyone in `people` or `witnesses` forms a memory of it. The dead form none. Someone away from town, such as a party marked dead that is still alive, forms it on the day they come back. `Memory.appraise(adventurer, event)` works out valence and strength from `data/memory/appraisal.json`:

1. **Base.** Valence and strength for this event type and this person's part, from the file. `quest_returned` gives a valence by tier. `filed` gives one for being filed below a claim and another for above it.
2. **Temperament.** Rules in the same file, for example: ambition makes rank and pay matter more; courage softens danger and sharpens being held back; empathy makes others being hurt hurt more; honesty makes being misfiled or short-paid sting more.
3. **Tastes.** A quest carrying something they seek adds valence. One carrying a dread subtracts it and adds strength. This uses the sheets' existing `preferences` and `dreads`.
4. **Closeness.** For events about someone else, valence and strength scale with how much they like that person, from `Chemistry.feeling()`.
5. **The sheet.** A sheet may hold an `appraisal` block that overrides any of this for one character, the way `reactions` does now.

Different people on the same quest must be able to come away with opposite feelings about it (MEM-4). A test proves it with the cast: Bram, who dreads heavy combat, and Hal Dray, who seeks a fight, on the same heavy-combat quest.

**Fading.** Effective strength on a day is `max(floor, strength × 0.5 ^ (days since learned / half_life))`. It is worked out when read, so nothing ticks each day.

- `half_life` comes from size, through `memory.half_life_days` in tuning, and grows with how strong the feeling was. A sheet's `holds_on` percent (default 100) stretches or shrinks it for people who brood or let go.
- Defining memories get a floor (MEM-6): a death of someone they liked, their own bad injury, being marked dead and coming back, their first finished quest. The floors are in tuning.
- A memory whose effective strength is below `memory.faded_below` is **faded**. Faded memories are never volunteered and no longer move morale, but they are still answered when asked about (MEM-5).

**Morale.** Today morale drifts back to `morale_base`. In stage 1 it drifts back to a resting point instead:

```
resting point = morale_base + clamp(sum over unfaded memories of valence × effective strength × memory.morale_pull_percent / 10000, -cap, +cap)
```

Reactions still make the immediate change when something happens. The memory then decides where morale settles while it is fresh, and that pull fades with it. Neither counts the same change twice (MEM-11). With fresh bad memories, morale recovers more slowly; once they fade, it settles back to its usual level.

**Backstory.** Formative facts with a `feeling` (section 5.4) are memories from before day 1. They never fade and add to the resting point in the same way.

### 5.3 The bond with the clerk (REL-13, REL-15, REL-17)

Stage 1 needs the person-to-clerk bond now, because patience and approaches depend on it. Relationships between adventurers wait for stage 2.

Each adventurer gains `trust` and `liking` toward the clerk, each 0 to 100, apart from `loyalty`, which stays loyalty to the guild.

- **Starting values.** Trust starts at `bond.trust_start`. Liking starts at `bond.liking_start`, plus their sociability above or below 50 divided by `bond.liking_per_sociability`. A sheet may set its own.
- **Reactions** gain two optional keys, `trust` and `liking`, beside `loyalty` and `morale`. `Reactions.fire()` applies and returns all four.
- **Which events move what (REL-17).** Change `default_reactions` and every sheet's `reactions` so that the clerk's decisions move trust and the guild's dealings move loyalty:

| Event | Should move | Change to make |
| --- | --- | --- |
| `rated_below_claim`, `rated_above_claim`, `filed_other_class`, `rating_explained`, `dispatched_on_dread`, `refused_with_reason`, `refused_no_reason`, `request_granted` | Trust and morale | Move any loyalty number, in the defaults and on sheets, to trust. Where the default has none, add one: `rated_below_claim` -3, `rated_above_claim` +2, `filed_other_class` -2, `dispatched_on_dread` -3, `refused_with_reason` -1, `request_granted` +2 |
| `signed`, `paid`, `paid_less_than_slip`, `first_completed_quest`, `sent_money_home_safely` | Loyalty and morale | None |
| `hurt`, `party_member_hurt`, `found_dread` | Morale | None |
| `party_member_badly_hurt` | Loyalty and morale, plus trust when they blame the clerk | Add the blame rule below |

List every conversion in the pull request so David can check the twelve.

- **Blame.** Someone blames the clerk for a friend's bad injury or death when the debrief shows the quest's true rank above the rank the clerk posted it at. They can see both on the slip after the debrief, so the rule uses only what they know. The trust loss is `bond.blame_trust`.
- **Refusals land by trust (REL-15).** The morale change from `refused_with_reason` and `refused_no_reason` is multiplied by `(100 - trust) / 50`: unchanged at trust 50, nothing at trust 100, doubled at trust 0. At trust of `bond.welcome_reason_at` or more, a refusal with a reason gives `bond.welcome_reason_morale` instead, because they take it as the clerk looking out for them.
- **Leaving stays on loyalty.** Departures still read loyalty (and morale, if the merged branch's `Spirits.leaving_reason()` survives). Moving refusals to trust means fewer people leave over refusals. Run the random campaign before and after and report the change in departures.

### 5.4 Backstory facts (PPL-3, HON-3)

Each cast sheet gains `facts`:

```json
{
  "id": "bram.wolf_winter",
  "kind": "formative",
  "privacy": "open",
  "feeling": 40,
  "people": [],
  "places": ["Brindle"],
  "brief": "turned a wolf from the fold one winter by talking to it",
  "tell": ["A wolf came at the fold one winter. I stood in front of it and talked to it until it went home. I don't know what I said."]
}
```

- `kind` is one of: `origin`, `family`, `trade`, `formative`, `loss`, `debt`, `habit`, `secret`.
- `privacy` is `open` (told to anyone who asks), `guarded` (told only with enough trust, section 6.5), or `secret` (never told in stage 1; stage 4 adds holding back and lies).
- `feeling` is how they feel about it now, -100 to 100. Formative facts and losses with a feeling count as memories from before day 1.
- `brief` is in the clerk's words, in the third person. Recall and the file use it.
- `tell` is how they say it, one or more versions.
- The existing `hints`, on the cast sheets and on the six generic adventurers in `data/adventurers.json`, become `open` facts. Remove `hints`, `heard_hints` and the monthly reset in `_start_month()`. The generic adventurers get no other facts or lines in stage 1; they answer from the fallbacks.
- `docs/cast/*.md` stays the writers' source: History, Timeline, Family and home, Habits, likes and dislikes, Hidden dream, and Hidden factors. Hidden factors become `guarded` or `secret` facts.

### 5.5 What the clerk knows (CON-3, REC-1)

New file `sim/clerk_knowledge.gd`, held by `Simulation` and in `snapshot()`. It is the record of everything the clerk has seen, been told, or written down:

```json
{"day": 37, "how": "heard", "from": "bram_oxley", "event": 41, "fact": "", "about": ["tamsin_ferrow"], "conversation": "adventurer:bram_oxley", "line": 12, "words": "She went back for me. I'd not have."}
```

- `how` is `saw` (the clerk was there or did it), `report` (it was in a debrief report), `heard` (someone said it in a conversation), or `file` (it is on the file: history, stamps, notes).
- Every event with `clerk_knows` adds an entry. Every line said in a conversation adds one entry for each event, fact and person it refers to (section 7.4).
- Topics on offer are built only from this record, the roster, and the board (section 6.3). Nothing hidden can reach a topic.

## 6. Talking

### 6.1 Shape of a chat

`talk(adventurer_id)` still starts a chat. The chat runs as follows:

1. **Opening.** They greet the clerk. If they have an unfaded memory, not yet told to the clerk, at or above `memory.volunteer_at`, they open with it instead of a plain greeting (TLK-11). The strongest goes first. Someone who masks their morale (`masks_morale`) does not open with a bad memory.
2. **Topics.** The clerk picks a topic and an approach. They answer. Repeat.
3. **Ending.** The clerk says goodbye, or their patience runs out and they excuse themselves (TLK-2).

### 6.2 Patience (TLK-1, TLK-2)

- Each adventurer has a daily allowance, refilled each morning:

  ```
  allowance = talk.patience_base
            + (sociability - 50) / talk.patience_per_sociability
            + (liking - 50) / talk.patience_per_liking
            + talk.patience_by_morale[low | steady | high]
  clamped to talk.patience_min .. talk.patience_max
  ```

- It is spent across all of that day's chats, not reset by starting a new one. Store what is left on the adventurer with the day it was set.
- Each topic costs patience (`data/talk/topics.json`), adjusted by approach (section 6.4). Greetings, goodbyes and Business cost nothing.
- At zero they excuse themselves in their own voice and the chat ends with the reason `done`. If the clerk tries to talk again that day, they say so kindly and the chat ends.
- Running out never costs loyalty, trust, liking or morale (TLK-2). A test checks this.

### 6.3 Topics (TLK-4)

Stage 1 offers these. Every one is built from the clerk's knowledge (section 5.5).

| Heading | Topic | Offered when | Answer draws on | Cost |
| --- | --- | --- | --- | --- |
| Them | How are you keeping? | Always | Condition, morale band (masked if they hide it), the strongest unfaded memory | 1 |
| Them | Tell me about yourself | Always | The next fact by privacy (open first), then a reminder of one already told | 2 |
| Work | What work suits you? | Always | Preferences, dreads (section 6.5), the existing `ask_work` lines | 1 |
| Quests | "\<quest title\>" | Each quest the clerk knows they went on | Their memory of `quest_returned` and the incidents on it | 1 |
| People | "\<name\>" | Each person on the roster the clerk has seen them work with, plus anyone they have named in a chat | How they feel about that person (`Chemistry.feeling()` plus warmth from quests together) and their strongest shared memory | 1 |
| Business | Kit, courier | As today | As today | 0 |
| | That's all, thanks | Always | Goodbye lines | 0 |

The Quests and People lists can grow long. Show the five most recent and put the rest behind "Others...".

### 6.4 Approaches (TLK-5, TLK-10)

Three approaches: **warm**, **businesslike** and **pressing**. The chosen approach stays chosen between topics and between chats.

`data/talk/approaches.json` says, for each approach, its patience cost change and how different temperaments take it. Starting rules:

| Approach | Patience | Liking | Trust | Other |
| --- | --- | --- | --- | --- |
| Warm | +0 | +1 if sociability is 50 or more; -1 if under 30 | +0 | Lines may be tagged warm |
| Businesslike | -1 (never below 1) if discipline is 60 or more | +1 if discipline is 60 or more | +0 | |
| Pressing | +1 | -2, or +0 if courage is 70 or more | -1 | Lowers the trust needed for a guarded fact by `talk.pressing_trust_discount`. When liking falls, writes a `pressed_hard` event. |

- Liking and trust gained from talk are capped at `talk.bond_cap_per_day` each, per person per day, so a long chat cannot be farmed. Losses are not capped.
- The approach is part of the line query (section 7), so lines can answer warmth and pressure differently.

### 6.5 Guarded matters (HON-3)

- A `guarded` fact is told when trust is at least `talk.guarded_trust_at` (less the pressing discount). Telling it writes a `confided` event and adds `bond.confided_trust` to trust.
- A dread is said aloud, in the Work topic, when trust is at least `talk.dread_trust_at`. Below that they say only what they avoid, from `preferences.avoids`.
- Below the bar they decline politely in their own voice ("I'd rather not, if it's all the same."). This is not a dodge in the sense of HON-1; dodges and lies are stage 4 and are never marked in stage 1.
- `secret` facts are never offered or told in stage 1.

### 6.6 Engine changes

Keep `Conversation` and `DialogScript`. The frame of the chat (greeting, hub, Business choices, goodbye, out of patience) stays a graph in `data/dialog/adventurer_talk.json`. Add one thing to the engine: a hub may declare `"topics": true`. Then:

- `Conversation.choices()` adds the context's `topic_choices()` to the graph's own choices. Each is `{"id", "text", "heading"}`. Topic ids look like `quest:q_wolves_at_fold` or `person:tamsin_ferrow`.
- A new action, `ask(key, topic_id, approach)`, is recorded and replayed like `choose()`. It says the clerk's line for that topic and approach, spends patience, applies the approach's effects, and calls the context's `answer(topic_id, approach)`, which returns lines from the line bank.
- `DialogScript.validate()` checks a hub with `"topics": true` belongs to a context whose spec allows topics.
- `choose()` refuses topic ids; topics go through `ask()` only, so the approach is always recorded.

The new hall context replaces `AdventurerChat` (or grows from it; keep its kit and courier effects). Its topic list may read only the clerk's knowledge, the roster and the board. Its answers may read anything.

## 7. Lines

### 7.1 Where lines live

- `data/lines/generic.json` holds lines anyone may say: the fallbacks.
- Each cast sheet gains `lines`: that character's own.
- The existing voice fields (`greetings`, `goodbyes`, `voice.*`, `default_voice`, `injury_lines`) are read as lines with conditions, so nothing already written is lost. A loader turns each into a line entry: `voice.keeping_low` becomes kind `answer`, topic `keeping`, condition `morale_band: low`.

### 7.2 A line

```json
{
  "id": "bram.quest.dread.sore",
  "kind": "answer",
  "topic": "quest",
  "approach": ["warm", "businesslike"],
  "when": [{"tag": "heavy_combat"}, {"valence_at_most": -20}],
  "text": ["I did what was needed. I'd sooner not do it again, if there's other work."],
  "aside": "(He turns his crook over in his hands.)"
}
```

- `kind` is one of: `greeting`, `opener`, `answer`, `decline`, `excuse`, `goodbye`, `aside`.
- `topic` is a topic kind from section 6.3, or none for greetings and the like.
- `approach` limits a line to some approaches. With none, it suits all.
- `when` is a list of one-key conditions, all of which must hold. Stage 1's conditions: `valence_at_least`, `valence_at_most`, `strength_at_least`, `faded`, `tier`, `tag`, `role` (their part in the event), `person` (the subject), `feeling_at_least` and `feeling_at_most` (toward the subject), `morale_band`, `condition`, `trust_at_least`, `liking_at_least`, `patience_band`, `fact_kind`, `told_before`, `days_since_at_most`, `event_type`, `incident` (an incident on the quest), `clerk_posted_below_true`.
- `text` takes variants and `{placeholders}`, as conversation text does now. Placeholders in stage 1: `{name}`, `{quest}`, `{person}`, `{tier}`, `{days_ago}` (in words: "yesterday", "last week"), `{share}`, `{condition}`, `{place}`, `{fact}`.
- `aside` is shown in brackets after the line (LIN-7). Asides must not use italics: italics are kept for caught lies in stage 4 (HON-5).

### 7.3 Choosing a line (LIN-3, LIN-4, LIN-6, LIN-8)

New file `sim/line_bank.gd`. For each thing to say, the context builds a query (speaker, kind, topic, approach, and the facts of the memory or subject in hand) and asks the bank:

1. Gather the lines whose kind and topic match, whose speaker is this person or anyone, and whose `when` conditions all hold.
2. Drop any line, or text variant, the clerk heard from this person within `talk.repeat_days` (7). If that leaves nothing, keep the one heard longest ago.
3. Score each: one point per condition, two for being this person's own line, one for naming the approach. The highest score wins.
4. Break ties by the line heard longest ago, then with the conversation's generator.
5. Fill placeholders. Record the line id, variant, day and speaker in the heard history, which goes in `snapshot()`.

**Fallbacks (LIN-4).** `generic.json` must have, for every topic kind and every valence band (bad, mixed, good, faded), a line with no conditions beyond those, and for every event type in section 5.1, a line that can tell it. Validation fails if any is missing, so nothing the simulation produces is ever unsayable.

**Mood (LIN-6).** Generic asides by morale band, patience left and condition (for example "(She glances at the door.)" when patience is low) are added after a line when no line-specific aside applies, at most one per answer.

Assembled speech from fragments and sentence patterns (LIN-2's third tier) waits for stage 8. Stage 1's fallbacks are templates.

### 7.4 What a said line carries

Each transcript entry gains `line_id`, `aside`, and `refs`: the event ids, fact ids and person ids the line was about. When a line is said, its refs go into the clerk's knowledge (section 5.5) and the memory's `told_clerk` becomes true. `conversation_view()` includes `aside` and an index for recall, never the refs themselves.

## 8. Recall and the inspector

### 8.1 Recall (REC-1)

- `recall(key, line_index)` returns what the clerk knows that bears on that line: the clerk's knowledge entries sharing any of its refs, newest first, each with day, how known, from whom, and words (the `brief` for facts, the event's file wording for events, or the line said).
- It is a read, like `view()`, so it is not recorded and does not change anything.
- It must never return an entry the clerk does not hold. A test runs recall on every line of a random campaign and checks this.

### 8.2 The inspector (REC-2)

- `debug_view()` gains `talk_trace`: for the last 20 lines chosen in each open conversation, the query, every candidate with its score, which were dropped for repetition, the winner, and the values filled in.
- It also gains, for each adventurer, their memories with effective strength, valence and whether faded, their resting point, trust, liking, and patience left.
- The F3 overlay shows both for the person whose file is open.

## 9. Screen

All in the existing paper style, built in code like the rest of `ui/`.

- **Chat panel** (`ui/file_dialog.gd`, `ui/conversation_view.gd`): topics grouped under their headings; an approach selector of three small tabs (Warm, Businesslike, Pressing); the transcript as now, with asides in a lighter ink; keys 1 to 9 still pick choices.
- **Recall:** clicking one of their lines opens a small note beside it headed "You remember...", listing what `recall()` returns. Click elsewhere to close it.
- **The hall** (`ui/hall_scene.gd`): someone who would open with a memory (section 6.1) shows a small mark over their head until they have told the clerk. This is the only sign of it in the hall.

## 10. Data files and checks

| File | Holds | Checked for |
| --- | --- | --- |
| `data/memory/appraisal.json` | Base valence and strength by event type and part; temperament and taste rules | Every event type and part in section 5.1 is covered; rules name real traits and tags |
| `data/talk/topics.json` | Topic kinds, headings, patience costs | Every topic the context can offer is listed |
| `data/talk/approaches.json` | The three approaches and their rules | Traits and effects are known |
| `data/lines/generic.json` | Fallback lines and asides | The coverage rule in section 7.3 |
| Cast sheets: `facts`, `lines`, `appraisal`, `holds_on`, optional `trust` and `liking` | Each character's own | Ids unique across the game; conditions and placeholders known; every `guarded` fact has a decline line for its character, own or generic |

Also checked: no line uses an unknown condition or placeholder; no line can never be reached because its conditions contradict; topic choices use only public names (CON-3).

## 11. Tuning

New keys, with starting values. Add each to both tuning files.

| Key | Start | Meaning |
| --- | --- | --- |
| `memory.half_life_days` | `[4, 7, 14, 28, 56]` | Half-life by size 1 to 5 |
| `memory.strong_feeling_stretch_percent` | 50 | Extra half-life at valence ±100, scaled down to none at 0 |
| `memory.faded_below` | 15 | Effective strength below which a memory is faded |
| `memory.volunteer_at` | 40 | Effective strength at which they open with it |
| `memory.morale_pull_percent` | 20 | How hard fresh memories pull the resting point |
| `memory.morale_pull_cap` | 15 | The most memories can move the resting point either way |
| `memory.floor` | `{"own_badly_hurt": 20, "friend_died": 40, "came_back": 40, "first_completed_quest": 15}` | Floors for defining memories |
| `memory.friend_at` | 4 | Chemistry feeling at which someone counts as a friend for floors and closeness |
| `bond.trust_start` | 50 | |
| `bond.liking_start` | 50 | |
| `bond.liking_per_sociability` | 5 | Sociability points per point of starting liking |
| `bond.blame_trust` | -8 | Trust lost when they blame the clerk for a friend's harm |
| `bond.welcome_reason_at` | 80 | Trust at which a refusal with a reason lifts morale |
| `bond.welcome_reason_morale` | 2 | |
| `bond.confided_trust` | 2 | Trust gained by confiding |
| `talk.patience_base` | 6 | |
| `talk.patience_min`, `talk.patience_max` | 2, 12 | |
| `talk.patience_per_sociability` | 10 | Sociability points per point of patience |
| `talk.patience_per_liking` | 15 | Liking points per point of patience |
| `talk.patience_by_morale` | `{"low": -2, "steady": 0, "high": 1}` | |
| `talk.repeat_days` | 7 | LIN-8 |
| `talk.bond_cap_per_day` | 2 | Most trust, and most liking, gained from talk per person per day |
| `talk.guarded_trust_at` | 60 | |
| `talk.pressing_trust_discount` | 15 | |
| `talk.dread_trust_at` | 50 | |
| `talk.recent_topics_shown` | 5 | Quests and people shown before "Others..." |

## 12. Writing the content (AUT-1)

The build session drafts the content; David reviews and rewrites it, one character at a time. Mark drafted entries `"draft": true`. Validation reports drafts as warnings, not failures, so the game runs while they are reviewed.

Draft from `docs/cast/*.md`, in each character's voice as their Voice section describes, and from the existing lines on their sheet:

| Content | Per character | Total |
| --- | --- | --- |
| Backstory facts: open, guarded and secret | 6 to 10 | About 100 |
| Openers after a good, a bad and a mixed quest | 2 each | About 70 |
| Quest answers by valence band, plus lines for their own seeks, dreads and talents | 8 to 12 | About 120 |
| People answers: warm, cool, and for each named relationship on their sheet | 4 to 8 | About 70 |
| Work, declines, excuses, "not today" | 6 | About 70 |
| Generic fallbacks and asides | | About 150 |

About 580 lines in all. Keep the existing lines; add to them.

## 13. Tests and tools

New test files, all headless:

- `test_event_log.gd`: each source in section 5.1 writes its event with the right people, parts, size and `clerk_knows`; events are never changed afterwards.
- `test_memory.gd`: Bram and Hal come away from the same heavy-combat quest feeling opposite ways; fading follows the half-life; floors hold; faded memories are not volunteered but are answered; the resting point moves and returns.
- `test_bond.gd`: each event in the section 5.3 table moves what it should; refusals scale by trust; the blame rule; departures still follow loyalty.
- `test_talk.gd`: topics come only from the clerk's knowledge (an incident left out of a debrief report never becomes a topic); patience allowance, daily refill, excuse at zero, and no cost for running out; each approach's effects and the daily cap; guarded facts and dreads by trust; openers; Business still works.
- `test_lines.gd`: specificity wins; ties by recency; the 7-day rule; the fallback coverage rule; placeholders fill; validation catches unknown conditions.
- `test_recall.gd`: recall returns only what the clerk holds, over every line of a played month.
- Extend the replay test: the same seed and actions give the same transcripts, memories and bond.
- Extend `test_ui.gd`: the topic picker, approach tabs, recall note, hall mark, and F3 trace.

Tools:

- `tools/random_player.gd` learns to talk: some days it picks topics and approaches at random.
- `tools/play_month.gd` gains a line report (AUT-3): lines never used, lines repeated within 28 days, and the share of answers that came from fallbacks for each of the twelve. Aim for fallbacks under 30% of the twelve's answers.

## 14. Not in stage 1

| Waits for | What |
| --- | --- |
| Stage 2 | Relationships between adventurers changing; their behaviour (asking to work with or avoid someone); people talking to each other; overheard talk; promises (TLK-10) |
| Stage 3 | Gossip and rumour; memories learned by being told; the clerk's reputation |
| Stage 4 | Lies, dodges, holding back, misremembering, and catching lies by rank |
| Stage 5 | Townsfolk, places, downtime and advice; what they did with their time as a topic |
| Stage 6 | Friendship and romance with the clerk; gifts and favours; people asking about the clerk (PPL-8) |
| Stage 7 | Typed input |
| Stage 8 | Generated adventurers at full depth; assembled speech from fragments |
| Not yet scheduled | The clerk's background changing what can be said (TLK-13, TLK-15), which needs backgrounds in the game first; coworkers (PPL-6) |

## 15. Decisions this brief takes

The requirements left these open. Each is a default for the build; David can change any of them.

1. **Memories move morale by shifting where it settles**, not with a second jolt (section 5.2).
2. **Trust and liking start at 50**, with liking nudged by sociability (section 5.3).
3. **Blame** falls on the clerk only when the debrief shows the quest was posted below its true rank (section 5.3).
4. **Existing loyalty numbers** on clerk decisions move to trust unchanged, and the new default trust numbers in section 5.3 are a starting guess (section 5.3).
5. **Patience is shared across a day's chats**, not per chat (section 6.2).
6. **Stage 1's topics** are the seven in section 6.3. "What have you been up to?" waits for downtime in stage 5.
7. **The starting approach rules** in section 6.4, and the daily cap on what talk can gain.
8. **Guarded facts and dreads open by trust** with a polite decline below the bar (section 6.5).
9. **Stories are no longer retold each month.** Asking again gets a reminder that they already told it.
10. **The 7-day repeat rule applies to every line**, not only small talk.
11. **The hall shows a mark** over someone with something to tell (section 9).

## 16. Suggested pull requests

1. **The record:** event log, memories, the bond, reaction changes, tuning, and their tests. No screen changes.
2. **Talk:** clerk knowledge, the engine change, the hall context, the line bank, fallbacks, and their tests.
3. **Screen:** the topic picker, approaches, recall, the hall mark, and the F3 inspector.
4. **Content:** drafted facts and lines for the twelve, for David's review.
5. **Tools:** the talking random player and the line report.

Update the README in each.

## 17. Done when

- All tests pass headless, old and new.
- Played by hand: Bram is sent on a heavy-combat quest. He comes back, the hall shows his mark, and he opens with it. Asking about the quest warmly gets a different answer from asking it pressingly. In a second run where nobody talks to him, the mark is gone a fortnight later and he does not raise the quest, but still answers when asked. Recall on his line lists the debrief and what he said before.
- The random campaign's line report shows fallbacks under 30% of the twelve's answers, and no line repeated to the clerk within 7 days.
- The departures before and after the trust change are reported in the pull request.
- Every decision in section 15 that the build changed is noted in "Rules the brief left open" in the README.
