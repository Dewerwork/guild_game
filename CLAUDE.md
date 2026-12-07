# Guild Front Desk: notes for Claude

The README is the manual: what the game is, how to run it, the design
decisions. These notes are about how to work on it.

## Tests

The full suite takes about 30 minutes in one process. Run only the tests a
change touches:

```bash
godot --headless -s tools/run_tests.gd --path .
```

- It compares the branch with the default branch (from where the branch left
  it), uncommitted and untracked files included, picks the tests those
  changes touch from `tests/modules.json`, and runs them in several Godot
  processes at once. `--list` shows what it would run, and why, without
  running anything. `--since=HEAD` looks at uncommitted work only.
- **Before a pull request**, run it with `--slow` as well (the slow year at
  scale, when the change touches it). The tests a pull request touches must
  pass. This is the check for a pull request; it replaces "the full suite and
  the slow test" in the build briefs.
- **Run everything** when a change restructures the simulation, when the
  runner says it is running every test anyway, and with the last pull
  request of a build plan:

  ```bash
  godot --headless -s tools/run_tests.gd --path . -- --all --slow
  ```
- **Read the summary at the end**, not just the exit code: `FAILED`, `DID NOT
  RUN` (a test script that does not parse: GUT alone skips it with a warning
  and still reports a pass) and `PROBLEM` lines. Each process's whole output
  is in `tests/results/shard_N.log`.
- A new test script or source file needs a place in `tests/modules.json`: a
  test in a module's `tests`, a file in its `sources`. A new tuning section
  goes in the `tuning` of the modules whose tests read it.
  `tests/test_modules.gd` fails until it has one, and until then the runner
  runs every test for it.
- Keep scratch files out of the project folder: a file the map does not know
  makes the runner run every test.
- `--all --record-times` refreshes `tests/test_times.json`, which is used
  only to share scripts out between processes.
- Options go after a `--`: `godot --headless -s tools/run_tests.gd --path .
  -- --list`.

The README's section 4, "Run the tests", has the details: the golden master,
when to record it again, and the slow test.
