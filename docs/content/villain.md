# The villain

The one villain behind every plot (DES-2): its name, the figure it is drawn with, its calling cards, its agents, how it reacts as it grows aware of the guild, the lessons it learns between plots, and the hunt at the end. The villain is never named on the screen until the clerk has learned it.

**Where it goes:** `data/villains/<id>.json`, one file. The workbench exports it; this page is for checking an export or mending one by hand. The plots that use it go in `data/plots/` (see [plot.md](plot.md)).

## Blank record

```json
{
  "format": 1,
  "id": "",
  "name": "",
  "short_name": "",
  "figure": "Elder",
  "facts": [],
  "agents": [],
  "awareness": {"reactions": []},
  "villain_lessons": [],
  "hunt": {"needs": [], "plot": ""},
  "draft": true,
  "writer": {"purpose": "", "notes": "", "plan": ""}
}
```

An agent:

```json
{
  "id": "",
  "name": "",
  "short_name": "",
  "figure": "Merchant",
  "facts": [],
  "if_caught": {"facts": [], "scene": []},
  "returns": true,
  "writer": {}
}
```

## Fields

| Field | Needed | What it is |
| --- | --- | --- |
| `format` | yes | `1`. A newer format than the game reads leaves the villain out, and so every plot, until the game is updated |
| `id` | yes | The file's name without `.json`. Lower case letters, digits and underscores |
| `name` | yes | The full name. Nobody in the game may have it, case ignored: not the cast, the starting six, the staff (Wenna included), the townsfolk or the other desks' clerks |
| `short_name` | yes | What people call them; the same rule |
| `figure` | yes | The code-drawn figure the villain is shown as, and its stand-in portrait: a key of `GRIDS` in `ui/art/figures.gd` (`Fighter`, `Cleric`, `Ranger`, `Wizard`, `Rogue`, `Barbarian`, `Bard`, `Druid`, `Monk`, `Paladin`, `Sorcerer`, `Warlock`, `Farmer`, `Merchant`, `Elder`) |
| `facts` | yes | Villain-scope facts, the calling cards and the dossier. Each as in [plot.md](plot.md#a-fact). Any plot may name them |
| `agents` | yes | The villain's agents, each as below |
| `awareness.reactions` | yes | `[{"level", "text"}]`. Awareness is a percentage, 0 to 100, carried from plot to plot as it is. Each reaction fires once, when awareness first reaches its `level` (1 to 100, each level once) |
| `villain_lessons` | yes | `[{"id", "after_results", "requires", "excludes", "sets", "text"}]`. At a plot's end, after the night, each lesson not learned yet whose `after_results` names the finale's result (any result when `[]`), and whose flags hold, is learned: its `sets` flags are set, among the plot's flags, and the plot's history lists it. Each once. The `text` is for the inspector (VIL-2; stage P8) |
| `hunt` | yes | `needs`: the fact ids the clerk must know before the guild can hunt the villain; `plot`: the plot that is the hunt, which follows no plot. `[]` and `""` for none. See "The hunt" below |
| `draft` | no | `true` while it awaits approval |
| `writer` | no | The workbench's notes. The rules never read it |

An agent's fields:

| Field | Needed | What it is |
| --- | --- | --- |
| `id`, `name`, `short_name` | yes | As the villain's, and not the villain's or another agent's |
| `figure` | yes | As the villain's |
| `facts` | yes | Agent-scope facts; any plot may name them |
| `if_caught` | yes | `facts`: the villain's or agents' facts the agent gives up when caught; `scene`: the questioning, in lines as a visit's (see [beat.md](beat.md#a-visit)). Caught by a chase or a band, the agent is brought to the desk by the watch the next morning, named, and the clerk hears the scene, then sends them back to the cells; the `facts` are learned then, at reported, "Questioned at the desk". With no `scene` written, the `facts` are learned the morning after the catch. Once either way (stage P6) |
| `returns` | yes | Whether the villain sends the agent again in a later plot. `false`: an agent still active when a plot ends is gone, and their visits never come (stage P8) |
| `reactions` | no | `[{"level", "text", "hall_talk": [{"who", "text"}], "effects": []}]`. Each fires once, the first time the villain's awareness reaches its `level` (1 to 100, each level once for the agent) while the agent is free (not caught, dead or gone): its `hall_talk` is heard in the hall from the next day, as a band's. `text` is for the inspector. `effects` are [world effects](plot.md#world-effects), applied when it fires; a road or a mix lasts until the plot running ends (between plots, until the next one ends) |
| `writer` | no | The workbench's notes |

## The hunt

Stage P8 (VIL-4, VIL-5):

- **It opens** the morning the clerk knows every fact in `hunt.needs`. A need is the villain's, an agent's or a plot's fact.
- **It comes next.** Open, the hunt plot starts the morning after the running plot ends (or the morning after it opens, between plots), at worse share 0. The plot that would have come next waits for it.
- **Its results end the villain's story.** A hunt result may carry `ending`: `caught`, `killed` or `escaped` (see [finale.md](finale.md#fields)). Caught or killed, no plot starts again and the game goes on. Escaped, which is what a result without one means, the plot written to follow the hunt (`start.after` the hunt) comes next, else the one that waited.
- **It runs once.** It never reopens.

## What checks it

`PlotChecks` (`sim/plot_checks.gd`), called by `GameData.validate`, for example:

- `data/villains/ holds 2 villains; there is one villain (DES-2).`
- `Villain vesper_marlow: the agent absalom_grieve is named "Bram Oxley", which is the name of an adventurer (data/cast/bram_oxley.json); a villain or agent needs a name of their own.`
- `Villain vesper_marlow: two awareness reactions are at level 2.`
- `Villain vesper_marlow, villain lesson watch_the_guild: after_results names town_lost, which is not a finale result of any plot.`
- `Villain vesper_marlow, agent absalom_grieve: two awareness reactions are at level 5.`

A family name shared with someone in the game is a warning, not a problem: `GameData.warnings` lists it, since families are real in the town.
