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
| `villain_lessons` | yes | `[{"id", "after_results", "requires", "excludes", "sets", "text"}]`. At a plot's end, a lesson whose `after_results` holds the finale's result, and whose flags hold, sets its `sets` flags (VIL-2; stage P8) |
| `hunt` | yes | `needs`: the fact ids the clerk must know before the guild can hunt the villain; `plot`: the plot that is the hunt, which follows no plot. `[]` and `""` for none |
| `draft` | no | `true` while it awaits approval |
| `writer` | no | The workbench's notes. The rules never read it |

An agent's fields:

| Field | Needed | What it is |
| --- | --- | --- |
| `id`, `name`, `short_name` | yes | As the villain's, and not the villain's or another agent's |
| `figure` | yes | As the villain's |
| `facts` | yes | Agent-scope facts; any plot may name them |
| `if_caught` | yes | `facts`: the villain's or agents' facts the agent gives up when caught; `scene`: the questioning, in lines as a visit's (see [beat.md](beat.md#a-visit)). Caught by a chase or a band, the agent is brought to the desk by the watch the next morning, named, and the clerk hears the scene, then sends them back to the cells; the `facts` are learned then, at reported, "Questioned at the desk". With no `scene` written, the `facts` are learned the morning after the catch. Once either way (stage P6) |
| `returns` | yes | Whether the villain sends the agent again in a later plot |
| `writer` | no | The workbench's notes |

## What checks it

`PlotChecks` (`sim/plot_checks.gd`), called by `GameData.validate`, for example:

- `data/villains/ holds 2 villains; there is one villain (DES-2).`
- `Villain vesper_marlow: the agent absalom_grieve is named "Bram Oxley", which is the name of an adventurer (data/cast/bram_oxley.json); a villain or agent needs a name of their own.`
- `Villain vesper_marlow: two awareness reactions are at level 2.`
- `Villain vesper_marlow, villain lesson watch_the_guild: after_results names town_lost, which is not a finale result of any plot.`

A family name shared with someone in the game is a warning, not a problem: `GameData.warnings` lists it, since families are real in the town.
