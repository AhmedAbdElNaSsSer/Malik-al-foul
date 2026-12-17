# 011 — Rollback of `main` to the base game `a8f6066`

## Decision

Ahmed chose the 14 Dec build (APK he sent, built from commit `a8f6066` "Malik El Foul: full game (10 stages, upgrades audit, touch/zoom fixes)") as the base to continue from, step by step, with every change shown first on his PC and then on his phone.

## How the APK was matched to `a8f6066`

- The APK (`malik-al-foul-base.apk`, 29,518,008 bytes, kept outside the repo in `D:\Files\aura\projects\archive\malik-al-foul\base-apk\`) was built on 14 Dec 15:58.
- Its `data/economy.json` (27,131 bytes) is byte-identical to the one in `a8f6066` and differs from every later commit.
- It contains the same 36 scripts; exporting `a8f6066` headless produced 36 compiled scripts (`.gdc`) byte-identical to the APK's.

## What was done

1. Backup branch `backup/round3-dbd4f65` was created from the previous `main` (`dbd4f65`, tasks 001-010: round 2/3, import pipeline, Stage 1 rebuild, task 009 upgrades panel, task 010 app lifecycle + boot splash) and pushed.
2. A normal commit on top of `main` (no force-push, no history rewrite) restored every game file to `a8f6066` (`git checkout a8f6066 -- .`) and removed the files added after it (scripts, scenes, assets, data, tests, tools, status).
3. Kept on purpose (not game content): `docs/` (system docs and `docs/tasks/`), `.agents/skills/`, `AGENTS.md`, `GEMINI.md`, `design_ref/` (Ahmed's reference images) and `.gitignore`.
4. A status note was added at the top of `docs/README.md` and `docs/AGENT_CONTEXT.md`: the system docs and skills still describe the round 2/3 code and will be re-synced to the base as work continues.

## Notes

- The headless test suites listed in `docs/testing.md` live on the backup branch; the base `a8f6066` has no `tests/` folder.
- To bring back any later feature, take it from `backup/round3-dbd4f65` in a new task.
