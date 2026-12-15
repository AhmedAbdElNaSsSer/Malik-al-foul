You are the ORCHESTRATOR for the Godot 4.8 Android idle game in D:\game (git repo, branch main, HEAD b18ad1b). Godot console: D:\tools\godot\Godot_v4.8-stable_win64_console.exe.

START: read GEMINI.md, docs/AGENT_CONTEXT.md, docs/README.md. Do not scan the whole repository.

STRICT RULES (owner):
- Execution workers run on MEDIUM: gemini-4-hydrogen-medium. Escalate one sub-task to high only if medium output is clearly not good enough. You (Pro/high) plan and review.
- Every worker starts from docs/AGENT_CONTEXT.md plus the relevant .agents/skills/<name>/SKILL.md and reads ONLY the files those point to. Say this in each worker prompt and list the exact files it may open.
- Keep docs and skills updated in the same commit whenever behavior changes.
- No adb and NO phone install. No npm. No force-push/rebase of pushed main/amend of pushed commits (rebasing the unmerged branch wip-ground-pads-missions onto main is allowed; it is not on main). Backups outside the repo: D:\game_backups\<name>. Do not delete user files.
- Latin digits only in UI. No visual redesign (designer owns the look).
- Do NOT commit untracked design_ref/ or prompts/ files (they contain local paths / quota notes). Do not commit font .import line-ending noise.
- If quota runs out, stop cleanly and write remaining work to D:\game\logs\round3_notes.md.

DO IN ORDER:

1) TRACKED TESTS. Move the test suites flowtest.gd, touchtest.gd, upgrade_audit.gd, feature_audit.gd, menu_test.gd, economy_sim.gd (and the profile/screenshot helper scripts if useful) from the gitignored logs/ into a tracked folder tests/. IMPORTANT: the copies currently in logs/ are the PARKED copies from the unfinished branch work (they expect ground-pad-only upgrades and were modified 10:26-10:31). Main's own suite versions (matching current main, with the upgrades drawer) were run at 10:16-10:21; find them if a copy exists, otherwise take the suites from the parked copies in D:\game_backups\wip_pads_missions_tests and adapt them to current main, OR check out the WIP branch versions... simplest: use current logs/ copies and make them pass on CURRENT main by keeping drawer-based checks for now (step 2 will switch them to ground pads). Put the parked pad/missions versions aside in D:\game_backups\wip_pads_missions_tests (already there) for step 2. Make all suites runnable headless where possible from tests/ (windowed suites: run windowed --resolution 540x960 if they need a display; state which need windowed). Fix any path references (res://logs/..., output paths may stay in logs/ for outputs). Keep logs/ gitignored for outputs. Add tests/.gdignore? No: tests must be loadable by Godot as scripts; do not add .gdignore to tests. Update docs/testing.md, docs/README.md layout, .agents/skills/run-tests/SKILL.md to use tests/. Run all suites on main: they must be green (joystick round results were: upgrade_audit 139/139, feature_audit 41/41, menu_test 16/16, flowtest 27/27, touchtest 26/26, economy_sim pass). Commit "Move test suites into tracked tests/ folder" and push origin main.

2) FINISH BRANCH wip-ground-pads-missions (8e2d975). It adds: upgrades bought ONLY from ground pads (upgrades drawer/tab removed), a missions system, and a top HUD progress bar showing what is left until the next shop/stage opens. Rebase it onto current main (main has docs/skills and the conveyor upgrades; resolve conflicts keeping main's docs/skills/.uid files and main's joystick fix and conveyor code). Then:
   - Fix the failing check: feature_audit "Feature 7: Ground pad hold stops when cash runs out & when maxed -> poor=true maxed=false lvl=22". Ground pad hold-to-buy must stop when cash runs out AND when the upgrade is maxed (also when locked). Find the real cause (e.g. max check uses wrong cap, hold loop keeps buying past cap, station cap mini bug regression) and fix the game code, not the test, unless the test itself is wrong (explain).
   - Conveyor upgrades (per machine, from main) must ALSO be purchasable as ground pads, since the drawer is removed. Every purchase that was in the drawer must be reachable on a ground pad.
   - Upgrades drawer/tab and its HUD button must be gone; no dangling references.
   - Missions drive shop progress; the top progress bar shows % and what is missing.
   - All suites green (tests/ now): headless load, menu_test, flowtest, touchtest, upgrade_audit, feature_audit, economy_sim (keep >=50 h total, first helper < 5 min, max gap <= 20 min).
   - Update docs to describe the new behavior: docs/missions-and-progress.md (rewrite, remove the "In progress on another branch" / branch-only notes), docs/stations-pads-and-gating.md, docs/ui.md, docs/helpers.md if conveyors change, and .agents/skills/add-mission/SKILL.md, add-station-or-pad skill, run-tests skill as needed.
   - Merge into main (merge commit or fast-forward, no force), push origin main. After the merge, delete the branch locally and on origin (git branch -d, git push origin --delete wip-ground-pads-missions).
   - Screenshots (look at each): tests/ or logs/ output D:\game\logs\r3_hud_progress.png (HUD with the top progress bar visible, partial progress), r3_missions.png (missions UI open), r3_ground_pad.png (a ground pad upgrade with price/level; also one locked pad with requires text if easy: r3_ground_pad_locked.png).

3) FIXES.
   - Add assets/CREDITS.txt with proper attributions for what is actually used: CC0 assets get a thanks line (only if CC0 assets are actually in the project; check assets/), and the fonts actually bundled (check assets/fonts: e.g. Cairo, Lalezar, Inter — state their licence, SIL Open Font License 1.1, with copyright holders from the font files' name tables or OFL files). No Meshy yet. If the credits screen reads assets/CREDITS.txt, make sure it shows this content.
   - City names consistent between data/economy.json and stage_layouts.gd signs. Stages 1-10 must follow the plan: Minya / Cairo / Alexandria only for stages 11-16. Use economy.json as the source of truth and make the signs read the name from it (Game.get_stage_config) instead of hardcoded sign text. Check the plan names in docs/stages-and-world.md.
   - The sub_upgrade_completed signal: declare it properly in game.gd (signal sub_upgrade_completed(...)) if it is emitted/connected, or remove the dead checks (has_signal / is_connected guards that can never be true). Make sure sub-upgrade completion still refreshes pads/progress.
   - docs/android-live-sync.md and docs/economy_schema.md: make them follow the docs rules (English only, no local paths such as D:\..., no personal or computer names, no team notes), or fold them into the new docs and update docs/README.md links. Check ALL docs for violations of those rules.
   - Commit and push.

4) Export the debug APK headless: Godot --headless --path D:\game --export-debug Android D:\game\build\malik-el-foul-debug.apk. Do NOT install it anywhere.

5) STOP. Do not start any redesign work.

REPORT: write D:\game\logs\round3_report.md: per item done/partial/not done, commit hashes pushed, test results table, APK path and size, screenshot paths, branch deletion confirmation, anything left.
