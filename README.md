# Guild Front Desk

A 2D, menu- and dialog-driven prototype about a clerk at an adventurers' guild.
You rate incoming quests, send parties out, track them while they are away,
and learn from their debriefs what each quest really was. The game never
shows a success chance.

**Status:** project scaffold only. The simulation (milestone 1), playable
screen (milestone 2), and files and feedback (milestone 3) are not built yet.
This README will be updated as each milestone lands.

## What you need

| Tool | Version | Why |
| --- | --- | --- |
| Godot Engine | 4.7.2 stable, **standard** build (not .NET) | Runs and edits the game |
| GUT (Godot Unit Test) | 9.7.1 | Runs the tests. Already included in `addons/gut`, nothing to install |
| Git | any recent version | Gets the code |

## 1. Install Godot

Godot is a single program with no installer.

1. Go to <https://godotengine.org/download> and pick your operating system.
2. Download **Godot Engine 4.7.2**, the standard version. Do **not** pick the
   ".NET" version. This project uses GDScript, not C#.
3. Unzip it somewhere permanent:
   - **Windows:** unzip to a folder such as `C:\Godot\`. You get two files:
     `Godot_v4.7.2-stable_win64.exe` (the editor) and
     `Godot_v4.7.2-stable_win64_console.exe` (the same editor, but it also
     shows a text console, which you need for running tests from the command line).
   - **macOS:** drag `Godot.app` into `Applications`.
   - **Linux:** unzip and keep `Godot_v4.7.2-stable_linux.x86_64`, then mark it executable
     (`chmod +x`).
4. Optional, but it makes the commands below easier: put Godot on your path as
   `godot`, so `godot --version` prints `4.7.2.stable...`.
   - **macOS:** `alias godot="/Applications/Godot.app/Contents/MacOS/Godot"` in your shell profile.
   - **Windows:** add the Godot folder to your `PATH`, and use the `_console.exe` file.
   - **Linux:** symlink the binary into a folder on your `PATH`, named `godot`.

## 2. Open the project

1. Get the code: `git clone` the repository, or pull the latest changes.
2. Start Godot. The **Project Manager** window opens.
3. Click **Import**, browse to this folder, select `project.godot`, and click
   **Import & Edit**. (In some versions the button is "Open" or "Import".)
4. The first time, Godot spends a few seconds importing files and creates a
   hidden `.godot/` cache folder. That folder is ignored by Git and is safe to delete.
5. The **GUT** panel should appear along the bottom of the editor. If it does
   not, open **Project → Project Settings → Plugins** and tick **Gut**.

## 3. Run the game

*Available from milestone 2.* Press **F5**, or click the ▶ play button in the
top-right of the editor. Press **F3** in the game to toggle the debug overlay.

## 4. Run the tests

### In the editor

Open the **GUT** panel at the bottom of the editor and click **Run All**.
Settings come from `.gutconfig.json`, which points GUT at the `tests/` folder.

### From the command line

Run these from the project folder, the one containing `project.godot`.
Import the project once first, so Godot has built its cache:

```bash
godot --headless --import --path .
```

Then run every test:

```bash
godot --headless -d -s addons/gut/gut_cmdln.gd --path .
```

**Read the output; do not rely on the exit code alone.** The end of the run
prints a summary with the number of scripts, tests, passing tests, and
failures. Check that the test count matches what you expect and that it
reports no failures or errors.

## 5. Change tuning values

*Available from milestone 1.* Every number the simulation uses lives in
`data/tuning.json`, under a descriptive name. Edit the value, save the file,
and run the game or tests again. Nothing else needs changing. Content lives
alongside it:

| File | Holds |
| --- | --- |
| `data/tuning.json` | Every simulation number: slots per day, fit adjustments, tier margins, injury lengths, fees, costs |
| `data/classes.json` | The 12 classes and the two demand tags each one covers |
| `data/quests.json` | Quest slips (45 or more, ranked F to C) |
| `data/adventurers.json` | The six placeholder adventurers and their lines |

## Project layout

```
addons/gut/   GUT test framework (third-party, MIT license, do not edit)
data/         JSON content and tuning numbers
sim/          The simulation: plain GDScript, no nodes or UI, testable headless
ui/           The main screen, its panels and dialogs, all built in code
tests/        GUT tests for everything in sim/
tools/        Headless helper scripts, such as the full-month random playthrough
project.godot Godot project settings (1280x720 window, nearest-neighbour textures)
.gutconfig.json  GUT settings used by both the editor panel and the command line
```

## Rules the brief left open

Where the design brief was silent, the simulation uses the simplest behaviour.
Each choice is listed here as it is made.

*None yet.*
