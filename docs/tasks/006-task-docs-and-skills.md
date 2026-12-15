# 006 - Task Documents, Skills and Small Documentation Fixes

Commits: `5be7467`, `023afa7`, `f6f8d20`, `6734f4c`, `26240ae`, `3889a99`, `03b35ab` (added this document as 004), `b1bb59a` (renumbered to 005), `920cc07`, and the commit that renumbers it to 006.

## What was done

- **Rule.** The documentation rules were added to the Conventions in `docs/AGENT_CONTEXT.md`, to a new section "Documentation and skills for tasks" in `docs/testing.md`, and to the agent guidance files `AGENTS.md` and `GEMINI.md`:
  1. Each task gets its own document, `docs/tasks/NNN-<slug>.md` (zero-padded number), recording what was done, why, the files touched, how to test (headless), problems hit and how and why they were fixed, and results. Each task document is linked from the task index.
  2. If a task produces a reusable procedure, it also gets its own workspace skill in `.agents/skills/<name>/SKILL.md`. Skills and docs stay separate files.
  3. Commit and push to `main` progressively as each piece lands, not only at the end, with normal commits only.
  4. Docs describe only code and the system.
- **Index.** `docs/tasks/README.md` was created as the task index (columns: number, task, document, commits). `docs/README.md` links to it, and `docs/AGENT_CONTEXT.md` points to the docs index.
- **Backfilled task documents** from git history and existing docs:
  - [001-round3-ground-pads-missions.md](001-round3-ground-pads-missions.md): round 3, ground upgrade pads, missions and top progress bar (`25619a7`, `43c473f`, merged by `0b6597f`).
  - [002-housekeeping.md](002-housekeeping.md): housekeeping (`a830517`, `29cd8a3`, `f9527dc`, `1e74e41`, `cb8df17`, merged by `41f7490`).
  - [003-touchtest-check-26.md](003-touchtest-check-26.md): touchtest check 26 fix and headless-only rule (`d63e23c`).
- **Skills.**
  - `.agents/skills/run-tests/SKILL.md` now lists the full headless run of all suites (load check, `feature_audit`, `upgrade_audit`, `economy_sim`, `flowtest`, `touchtest`, `menu_test`, `profile_upgraded`) and says to run every command for a full verification. `920cc07` added `import_pipeline_test`.
  - `.agents/skills/android-export-install/SKILL.md` was added from `docs/build-and-export.md` and `docs/android-live-sync.md`: command-line debug export, `adb` install, and editor Remote Deploy with scene and script sync. It describes the procedure only. The older `.agents/skills/export-and-install-apk/SKILL.md` still exists and covers command-line export and install only.
- **Small fixes.**
  - `tests/menu_test.gd`: the header run command used local absolute paths and a window; it now reads `godot --headless --path . --script tests/menu_test.gd`.
  - `data/economy.json`: the stale `_note` in `economy_tuning_placeholders` referred to an earlier round and a local file; it now describes the fitted balance (`>=50h` across 6 generations / 16 stages, `<5m` to the first helper, `<=20m` longest gap).
  - `docs/AGENT_CONTEXT.md`: the skills table lists `android-export-install`.

## Why

Each task needs a traceable record of its changes and results, reusable procedures need a skill, and pushed progress must be visible as each piece lands. The leftover fixes remove local paths and a stale note.

## Files touched

- Rules and index: `docs/AGENT_CONTEXT.md`, `docs/testing.md`, `AGENTS.md`, `GEMINI.md`, `docs/README.md`, `docs/tasks/README.md`
- Task documents: `docs/tasks/001-round3-ground-pads-missions.md`, `docs/tasks/002-housekeeping.md`, `docs/tasks/003-touchtest-check-26.md`, `docs/tasks/006-task-docs-and-skills.md`
- Skills: `.agents/skills/run-tests/SKILL.md`, `.agents/skills/android-export-install/SKILL.md`
- Fixes: `tests/menu_test.gd`, `data/economy.json`

## How to test (headless)

```text
godot --headless --path . --quit
godot --headless --path . --script tests/feature_audit.gd
godot --headless --path . --script tests/upgrade_audit.gd
godot --headless --path . --script tests/economy_sim.gd
godot --headless --path . --script tests/flowtest.gd
godot --headless --path . --script tests/touchtest.gd
godot --headless --path . --script tests/menu_test.gd
godot --headless --path . --script tests/profile_upgraded.gd
godot --headless --path . --script tests/import_pipeline_test.gd
```

`data/economy.json` must parse as valid JSON.

## Problems hit and fixes

- **Earlier runs of some suites were made in a window.** The results recorded for round 3 and housekeeping mix headless and windowed runs. They are recorded in 001 and 002 with the mode stated; current headless results are below.
- **touchtest check 26 failure in windowed runs** was already fixed in `d63e23c` (see 003). It did not reappear in the headless runs for this task.
- **Number 004 was taken meanwhile.** Another change, `bb418cf` (Redesign Step 1 carry-overs), added `docs/tasks/004-redesign-step1-carryovers.md` and its index row while this task was in progress. This document was added as 004 in `03b35ab`, which left two 004 rows in the index. It was renumbered to 005, and the links in 001, 002 and the index were updated. The other document was not changed.
- **Number 005 was taken meanwhile.** Another change, `585e0b5` (shared-atlas 3D import pipeline), added `docs/tasks/005-redesign-step1-import-pipeline.md` and its index row, which left two 005 rows in the index. This document was renumbered to 006, and the links in 001, 002 and the index were updated. The other document was not changed.
- **A new suite was added.** `585e0b5` added `tests/import_pipeline_test.gd`. `920cc07` added it to the full headless run in the `run-tests` skill.
- **One flowtest run printed a parse error.** A flowtest run made while `585e0b5` was being committed printed `Parse Error: Function "_remap_surface_arrays()" not found in base self.` although its summary was 27/27. The function exists in `scripts/world/palette_swapper.gd`. The likely cause is that the other change was still writing files during the run, but this was not confirmed. A rerun right after, and the final run, printed no script errors.
- **Overlapping skills.** `export-and-install-apk` already covered export and install. The new `android-export-install` skill was added as a separate file and also covers editor Remote Deploy and sync; the older skill was left unchanged.

## Results

Final run on `920cc07`, all suites headless:

| Suite | Result |
| --- | --- |
| Load check | exit code 0, no errors |
| `feature_audit` | `passed=51 failed=0 total=51` |
| `upgrade_audit` | `passed=140 failed=0 total=140` |
| `economy_sim` | `SIM_TOTAL_HOURS=53.03` |
| `flowtest` | `passed=27 failed=0 total=27` |
| `menu_test` | `passed=16 failed=0 total=16` |
| `touchtest` | `passed=26 failed=0 total=26` in 4 of 4 runs |
| `profile_upgraded` | `avg_ms=8.33 p95_ms=8.51 worst_ms=9.12 frames_over_16ms=0/180 draw_calls=0` (headless dummy renderer) |
| `import_pipeline_test` | `passed=12 failed=0 total=12` |

Earlier run after `3889a99`, headless: load check exit 0 with no errors; `feature_audit` 51/51; `upgrade_audit` 140/140; `economy_sim` `SIM_TOTAL_HOURS=53.03`; `flowtest` 27/27; `menu_test` 16/16; `touchtest` 26/26 in 4 of 4 runs; `profile_upgraded` `avg_ms=8.76 p95_ms=8.43 worst_ms=93.39 frames_over_16ms=1/180 draw_calls=0`.

`data/economy.json` parsed as valid JSON. After the `_note` change, `economy_sim` gave `SIM_TOTAL_HOURS=53.03`, `upgrade_audit` 140/140, `feature_audit` 51/51 and `menu_test` 16/16.
