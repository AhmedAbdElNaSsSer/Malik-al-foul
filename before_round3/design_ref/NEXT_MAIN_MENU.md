# ADDITIONAL REQUEST FROM THE OWNER (15 Dec 2026, 09:10) — MAIN MENU. Include it in this version.

Add a MAIN MENU shown at game launch:
- «كمل» (Continue): loads the current save. Show this button ONLY when a save file exists.
- «لعبة جديدة» (New Game): fully resets the save (delete/overwrite the save and reset ALL runtime state: cash, stages, upgrades, helpers, pads, decor, food, character customisation stays or resets — choose reset for a truly fresh start, keep nothing from the old run except maybe settings) AFTER a confirm dialog with the text «متأكد؟ هتبدأ من الأول» and confirm/cancel buttons.
- From inside the game, a menu button opens this main menu again (save first before showing it).
- Build the logic and a clean PLACEHOLDER look using the existing UI style. The final visual design will come from the UI/UX designer, so do NOT do visual design work.
- Latin digits only. Arabic rendered correctly.
- Make sure automated tests still work: tests that boot scenes/main.tscn must still reach gameplay (e.g. the menu is skipped in tests via a flag/env var, or tests press Continue/New Game). Do not let the menu break flowtest, touchtest or the audits.
- Add tests: menu shown at launch; Continue hidden with no save and shown with a save; Continue restores the saved state; New Game asks for confirmation, cancel keeps the save, confirm fully resets; in-game menu button opens the menu.
- Screenshots: D:\game\logs\r2_main_menu.png and r2_main_menu_confirm.png.
- Commit and push this with the round.

REMINDER: no redesign or visual-restyle work (see design_ref/STOP_REDESIGN.md). Do NOT install anything on the phone.
