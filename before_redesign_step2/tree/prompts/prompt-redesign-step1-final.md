You are the execution worker finishing STEP 1 (import pipeline + carry-overs) of the redesign of the Godot 4.8 Android game in the current working directory (git repo, branch main). Godot console executable: D:\tools\godot\Godot_v4.8-stable_win64_console.exe (call it "godot").

START: read docs/AGENT_CONTEXT.md, docs/testing.md, docs/import-pipeline.md, .agents/skills/import-asset/SKILL.md, .agents/skills/run-tests/SKILL.md, docs/tasks/README.md. Open only the files named here plus what those docs point to. Do not scan the whole repository.

STRICT RULES:
- HEADLESS ONLY. Every Godot run, including screenshot captures, must use --headless. NEVER run Godot without --headless, NEVER use --position -4000,-4000 or any window: an offscreen window still counts as a visible window and is forbidden. No adb, no phone, no npm, NO Android export / APK build.
- git pull before starting and before every push. Normal commits only, no force-push/rebase/amend. Stage files explicitly by path (never git add -A or git add .). Other processes may edit the tree: do not revert changes you did not make.
- Do not commit design_ref/ or prompts/ files, nor the font/icon .import line-ending noise.
- Docs: English, only code and system, no local paths, no personal/computer names, no team notes.
- Do NOT start step 2. Do not change gameplay.

CURRENT STATE: Part B is pushed (bb418cf) and Part A is pushed (585e0b5, 920cc07). The working tree has UNCOMMITTED edits from an interrupted fix attempt: scripts/world/stage1_world.gd (preview props moved), scenes/world/import_pipeline_test.tscn (camera), tests/capture_step1_props.gd (extra capture). Review them and keep, change or discard as needed.

TASKS:

1. Preview props visibility. The Stage 1 preview group (IMPORT_PREVIEW_ENABLED in scripts/world/stage1_world.gd) must show all imported props (bench, lantern, and the 3-crate MultiMesh) clearly in the default Stage 1 view at game start. The latest uncommitted placement shows only the crates at the right edge, overlapping a customer, and the bench and lantern are not visible. Place them together on visible open ground that does not overlap any station, customer, queue lane, pad, player path or label, and is not hidden behind walls/awnings. Keep them behind IMPORT_PREVIEW_ENABLED. The preview MultiMesh must use the shared atlas material. Keep the props at natural scale unless scaling is needed.

2. Test scene framing: scenes/world/import_pipeline_test.tscn must show the crate, the lantern, the bench and the 6-crate MultiMesh. Latest capture shows the bench tiny in the background and no 6-crate MultiMesh. Fix placement/camera.

3. Screenshots, headless only: make tests/capture_step1_props.gd runnable with  godot --headless --path . --script tests/capture_step1_props.gd . Headless uses the dummy renderer, so root viewport capture may be blank; try a SubViewport (e.g. render the scene inside a SubViewport with its own camera and save SubViewport.get_texture().get_image()) ONLY if it produces real images under --headless. Update the header comment to the headless command. Also capture logs/step1_arrow_pad.png only if the guide arrow is actually pointing at a ground upgrade pad (step "upgrade_pad"); print the arrow step. Look at every PNG you produce. If headless capture cannot render, skip screenshots and say so; do not use any window.

4. Remove every offscreen/--position -4000,-4000 instruction from docs (docs/tasks/005-redesign-step1-import-pipeline.md) and from tests/capture_step1_props.gd. Document headless capture, or that screenshots were skipped because headless cannot render.

5. Task doc numbering: docs/tasks/005-redesign-step1-import-pipeline.md is currently unique (the CTO's doc is 006). Pull and check docs/tasks/; if 005 collides, git mv it to the next free number, fix its heading and the README row. Fill the Commits column for the step 1 rows with their commit hashes.

6. Commit the Godot .uid files of the new scripts: scripts/world/import_pipeline_test.gd.uid, scripts/world/palette_atlas.gd.uid, scripts/world/palette_swapper.gd.uid, scripts/world/prop_multimesh.gd.uid, tools/generate_palette_atlas.gd.uid, tools/import/palette_post_import.gd.uid. Leave the untracked tests/*.gd.uid files alone (other tests' uid files are untracked too).

7. assets/models/prp_street_lantern_tiny_treats_texture_1.png: check whether it exists now. If it exists and is needed by the lantern, commit it and add a CREDITS entry; if it exists and is unused, delete it with its .import. Report which.

8. Working tree: the untracked prompts/*.ps1 and prompts/prompt-*.md files from recent rounds are scratch files with local paths. Add to .gitignore:
   prompts/*.ps1
   prompts/prompt-*.md
   (check first that no tracked file matches these patterns; tracked prompts files must stay tracked). Do not delete other people's files.

9. Update the step 1 task doc with these fixes and results.

Then run headless, one at a time: load check, import_pipeline_test, feature_audit, upgrade_audit, flowtest, touchtest (x3), menu_test, economy_sim. Commit and push to origin main (pull first; if rejected, git pull --no-rebase then push). Afterwards git status should show only the font/icon .import noise and design_ref files (and untracked tests/*.uid).

Write D:\game\logs\step1_final_report.md: commits pushed, what changed per task, what you saw in screenshots (or that they were skipped), suite summary lines exactly as printed, git status at the end. Then STOP.
