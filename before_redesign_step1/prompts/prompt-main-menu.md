You are the ORCHESTRATOR for the Godot 4.8 Android idle game "ملك الفول" in D:\game (git repo, branch main). Godot: D:\tools\godot\Godot_v4.8-stable_win64_console.exe.

RULES
- Delegate implementation to gemini-4-hydrogen-high workers if helpful; pass prompts via stdin, never -p.
- Do NOT use adb and do NOT install anything on any phone. No npm. Do not delete user files. Do not force-push/rebase/amend.
- Backups outside the repo only: D:\game_backups\<name> (make D:\game_backups\before_main_menu before editing).
- Latin digits only in UI; Arabic rendered correctly.
- NO visual redesign or restyle (see D:\game\design_ref\STOP_REDESIGN.md). The UI/UX designer owns the look. Build clean PLACEHOLDER UI using the existing UIStyle helpers.
- Keep all existing tests passing: logs/flowtest.gd (27), logs/touchtest.gd (18), logs/upgrade_audit.gd (132), logs/feature_audit.gd (37), logs/economy_sim.gd.
- Commit and push to origin main when done (normal push).

TASK: MAIN MENU (owner request, read D:\game\design_ref\NEXT_MAIN_MENU.md too) with these decisions from Ahmed:
1. At game launch show a MAIN MENU with the CURRENT game logo/title as it exists in the game now (no new logo).
2. «كمل» (Continue): loads the current save and enters gameplay. Shown ONLY when a valid save exists (missing/corrupt/empty save = no save; if corrupt keep a copy save.bak.json and treat as no save). When no save exists, «لعبة جديدة» is the only/primary button.
3. «لعبة جديدة» (New Game): if a save exists, first show a confirm dialog containing the text «متأكد؟ هتبدأ من الأول» with confirm and cancel (cancel / tap outside = keep the save). On confirm: fully reset the save and all runtime state and start fresh at stage 1, and write a fresh save. If no save exists, start directly.
4. From inside the game, a ☰ MENU BUTTON opens the menu again. Ahmed decided: the ☰ menu button REPLACES the settings gear in the HUD (if the HUD has a settings gear, remove it from the HUD). Pressing ☰ opens a pause sheet that pauses gameplay (freeze customers, helpers, conveyors, timers) with: «كمّل اللعب» (resume), settings that used to be behind the gear (sound/music toggles if they exist, otherwise placeholders), «القائمة الرئيسية» (autosave first, then return to the main menu; after returning, «كمل» is shown), and «الحقوق» (Credits).
5. CREDITS screen reachable from the menu (main menu and/or pause sheet): placeholder list for now (e.g. «ملك الفول», «الحقوق هتتضاف هنا»), with a back button. Asset attributions will be filled later; if assets/CREDITS.txt exists, show its contents.
6. Settings move inside the menu/pause sheet.
7. Designer flow reference (flows only, NOT visual design): D:\game\design_ref\redesign_spec.md section 10.2 and D:\game\design_ref\16-ui-menus.png. Where the spec conflicts with Ahmed's decisions above, Ahmed's decisions win (e.g. confirm text «متأكد؟ هتبدأ من الأول», keep current logo).
8. Offline-earnings popup, if due, appears after «كمل», not over the main menu.
9. Tests must still reach gameplay: add a way for automated tests to skip the menu (e.g. command-line/env flag, or tests press the right button) and update the test scripts in logs/ if needed without weakening checks.
10. Add logs/menu_test.gd covering: menu shown at launch; «كمل» hidden with no save and shown with a valid save; «كمل» restores saved state; New Game with save asks confirmation, cancel keeps save, confirm fully resets; ☰ replaces the gear and opens the pause sheet which pauses gameplay; «القائمة الرئيسية» autosaves and returns to the menu; Credits opens and closes. Use simulated touch for button presses where practical.

VERIFY: headless load with no errors; run menu_test, flowtest, touchtest, upgrade_audit, feature_audit. Delete %APPDATA%\Godot\app_userdata\ملك الفول\save.json before clean runs.
SCREENSHOTS (look at each): D:\game\logs\r2_main_menu_save.png (with save: كمل + لعبة جديدة), r2_main_menu_nosave.png, r2_main_menu_confirm.png, r2_pause_sheet.png, r2_credits.png, r2_hud_menu_button.png.
EXPORT debug APK headless to D:\game\build\malik-el-foul-debug.apk (do not install).
REPORT: append a "Main menu" section to D:\game\status\round2.md with what was done, test counts, screenshot list, commit hash pushed, APK size.
