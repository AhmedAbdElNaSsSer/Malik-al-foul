You are the execution worker fixing review findings for STEP 1 (import pipeline) of the redesign of the Godot 4.8 Android game in the current working directory (git repo, branch main, currently 920cc07 or later). Godot console executable: D:\tools\godot\Godot_v4.8-stable_win64_console.exe (call it "godot").

START: read docs/AGENT_CONTEXT.md, docs/testing.md, docs/import-pipeline.md, .agents/skills/import-asset/SKILL.md, .agents/skills/run-tests/SKILL.md. Open only the files named here plus what those docs point to. Do not scan the whole repository.

STRICT RULES:
- Every Godot test/command headless (--headless). Screenshots only offscreen: godot --path . --position -4000,-4000 --resolution 540x960 --script ... ; never leave a visible window on screen.
- No adb, no phone, no npm, NO Android export / APK build.
- git pull before starting and before every push. Normal commits only, no force-push/rebase/amend. Stage files explicitly by path (never git add -A or git add .). Other processes may edit the tree: do not revert changes you did not make (e.g. docs/tasks/005-task-docs-and-skills.md has an uncommitted edit by someone else: leave it unless the fix below requires touching docs/tasks/README.md).
- Do not commit untracked design_ref/, prompts/, font/icon .import line-ending noise.
- Docs: English, only code and system, no local paths, no personal/computer names, no team notes.
- Do NOT start step 2 (no Stage 1 world redesign).
- Do not change gameplay.

REVIEW FINDINGS TO FIX:

1. Preview props are NOT visible in the running game. scripts/world/stage1_world.gd places the ImportPipelinePreview group (bench at (5.6,0.12,-6.4), lantern at (4.5,0.12,-6.6), 3-crate MultiMesh around (4.8..6.3, -5.5..-5.7)) but logs/step1_props_in_game.png does not show any of them (they are probably hidden behind/inside the back buildings or outside the view). Also the capture script moves CameraRig.global_position, which the rig overwrites every frame because it follows the player. Move the preview group to a spot that IS clearly visible in the default Stage 1 camera view at game start, on open ground, not overlapping any station, pad, queue lane, player path or label, and not hidden by walls/awnings. Keep it behind the single flag IMPORT_PREVIEW_ENABLED. Keep the preview MultiMesh using the shared atlas material (the call currently passes apply_palette_swap=false; make sure the result still uses the shared atlas material, and verify). Make the capture script tests/capture_step1_props.gd frame the preview reliably without relying on moving the camera rig (e.g. move the player near the preview and let the rig follow, or capture the default start view if the preview is visible there). Save logs/step1_props_in_game.png and LOOK at the PNG yourself to confirm the bench, lantern and crates are visible and recognizable.

2. logs/step1_props_test_scene.png shows only the tomato crate and the lantern pole; the bench and the 6-crate MultiMesh are out of frame. Adjust the test scene camera (scenes/world/import_pipeline_test.tscn) so all 3 props and the 6-crate MultiMesh are visible, recapture logs/step1_props_test_scene.png and look at it.

3. Arrow fix evidence: the carry-over change bb418cf raised the guide arrow over upgrade pads (y 1.55 -> 2.45) and scaled it to 0.75 so it no longer covers the pad's «فرن العيش» label. Capture an offscreen screenshot logs/step1_arrow_pad.png of Stage 1 in the running game where the green guide arrow is pointing at a ground upgrade pad (give the player enough cash if needed so a pad is affordable and the arrow targets step "upgrade_pad"; print the arrow's current step in the capture output), and look at it to confirm the pad label and cost chip are fully readable. If the label is still covered, fix guide_arrow.gd for pad targets only.

4. Task doc numbering collision: docs/tasks/README.md lists two documents as 005 (005-redesign-step1-import-pipeline.md and 005-task-docs-and-skills.md). Rename docs/tasks/005-redesign-step1-import-pipeline.md to docs/tasks/006-redesign-step1-import-pipeline.md (git mv), change its heading to 006, and fix the README row. Add the commit hashes to the Commits column for the step 1 rows (004: bb418cf; 006: 585e0b5, 920cc07 and your new commit).

5. Godot .uid files for the new scripts are untracked while other scripts' .uid files are tracked: commit scripts/world/import_pipeline_test.gd.uid, scripts/world/palette_atlas.gd.uid, scripts/world/palette_swapper.gd.uid, scripts/world/prop_multimesh.gd.uid, tools/generate_palette_atlas.gd.uid, tools/import/palette_post_import.gd.uid (and tests/import_pipeline_test.gd.uid / tests/capture_step1_props.gd.uid only if other tests/*.uid are tracked). Also check whether assets/models/prp_street_lantern_tiny_treats_texture_1.png (untracked, extracted from the lantern glb) is needed: if the lantern imports/loads without it, delete it and its .import; if it is required, commit it.

6. Update docs/tasks/006-redesign-step1-import-pipeline.md with these fixes and the final results.

Then run headless, one at a time: load check, import_pipeline_test, feature_audit, upgrade_audit, flowtest, touchtest (x3), menu_test, economy_sim. Commit (one commit, or split logically) and push to origin main (pull first; if rejected, git pull --no-rebase then push).

Write D:\game\logs\step1_fix_report.md: commits pushed, what changed for each finding, what you saw in each screenshot, suite summary lines exactly as printed, leftovers. Then STOP.
