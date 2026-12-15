You are the ORCHESTRATOR for the Godot 4.8 Android idle game "ملك الفول" in D:\game (git repo, branch main, HEAD a8f6066, freshly cloned). Godot console exe: D:\tools\godot\Godot_v4.8-stable_win64_console.exe.

RULES
- You orchestrate, integrate and review. Delegate implementation to up to 3 parallel worker agy sessions with model gemini-4-hydrogen-high, each owning separate files, with clear file ownership written down. Pass prompts to agy through stdin (Get-Content -Raw -Encoding UTF8 file | agy --model gemini-4-hydrogen-high --dangerously-skip-permissions --print-timeout 60m), never -p.
- Do NOT use adb and do NOT install anything on any phone. Do not run npm. Do not delete user files. Do not force-push, rebase or amend pushed commits.
- Backups go OUTSIDE the repo: D:\game_backups\<name> (a full backup already exists at D:\game_backups\before_round_0827). Never create backup folders inside D:\game.
- build/ and logs/ are gitignored; put test scripts, logs and screenshots in D:\game\logs. Keep the working tree free of stray files.
- Latin (English) digits only in all UI text, even Arabic text. Arabic must render correctly (connected letters, RTL).
- Target 120 fps, never below 60. Keep the approved gameplay cycle: bakery makes bread automatically; player takes taameya from the fryer; bread drop-off at the cart; assembly; output tray; serve customer at counter; customer walks to a table, sits on a free chair, eats, pays (cash on table), leaves. Trash bin. Guide arrow. Keep pinch zoom, touch fixes, smooth branch scrolling, level gating («يفتح في لفل N»), «زباين أكتر», and all previous upgrade-audit fixes working.
- Avoid generic / AI-looking visuals; match the existing warm Egyptian low-poly style of the game and make it richer.
- Commit to git at sensible milestones (e.g. after fixes+economy, after gameplay features, after final verification) and push to origin main with normal "git push origin main". Use clear English commit messages.
- If you hit a quota/availability error, write remaining work to D:\game\logs\round_notes.md and exit.

AHMED'S FEATURE LIST
1. A conveyor belt behind EVERY machine, and all conveyors linked to the cooking spot (cart), so items flow from each machine to the cooking/assembly spot.
2. A customer waiting area with a visible patience timer per waiting customer. Customers who wait too long leave angry, with a short Egyptian Arabic comment (varied, e.g. «أنا ماشي!», «استنيت كتير!», «فين الأكل؟») floating about 1 second above them, then fading out.
3. More helpers overall (add several new helper roles that do useful jobs), plus a NEW cook helper (طباخ) who must stand BEHIND the cart to cook. At the start of the game (before the cook is hired) the PLAYER must stand behind the cart to cook/assemble; standing elsewhere must not cook.
4. Redesign the scene so there are NO empty spaces: fill gaps with props, decor, stalls, plants, crates, street details, etc., consistent with the art style, without blocking walk paths or interaction zones.
5. Fix the frame drops that happen when everything is upgraded (profile first, then fix the cause).
6. Delivery riders and customers must walk away and disappear (despawn/return to pool) after an order, instead of staying visible.
7. Holding an upgrade button keeps upgrading repeatedly (fast repeat while held) without repeated taps; stop on release, when cash runs out, when maxed or when locked.
8. Prestige ("new generation" / جيل جديد) wipes ALL money and ALL cooked food (station buffers, trays, carried items) and starts fresh, keeping prestige stars/perks.
9. Sub-upgrades must be completed before the main upgrade can be bought (data-driven requires; locked main shows what is missing).
10. Character skins and outfits, an option to change the character itself, and a name for the character (saved; name shown in UI). Provide a small character/wardrobe screen in the game's style.
11. Somewhat better graphics overall (lighting, materials, details, UI polish), while avoiding a generic or AI look and keeping performance targets.

CTO CODE REVIEW FINDINGS (must fix)
Bugs:
- maxi bug in is_station_upgrade_maxed (scripts/autoload/game.gd ~line 320): it uses maxi(station max_level, stage_cap) which breaks station caps; use mini.
- switch_stage lets players go back to an earlier stage and buy at that stage's cheaper growth; scale costs by the HIGHEST stage reached (max_stage_unlocked), not current_stage.
- unlock_level only checks max_stage_unlocked, and pads have no requires. Add data-driven requires for pads and upgrades (see economy).
Performance:
- Pad payment calls try_spend almost every frame (scripts/pads/unlock_pad.gd ~103-146), and cash_changed storms the pads, the HUD cheapest-upgrade scan (scripts/ui/hud.gd ~559) and the drawer. Pay in batches every 0.1 s and update UI at 4-10 Hz.
- save_game runs on every purchase. Mark dirty and write every 5-10 s, and on pause/exit.
- build_stage fully rebuilds the world on decor or visual-tier changes (scripts/world/stage1_world.gd ~143/148/168). Toggle/update existing nodes instead.
- Cap visible customers at 8-10 on weak devices, and run helper AI at 10-20 Hz (movement stays smooth via interpolation).
- Update the guide arrow every 0.2 s, not every frame (scripts/loop/guide_arrow.gd ~58).
- Directional shadow map size 1024 (project.godot currently 2048).
Big numbers:
- int64 cash overflows and format_number only has M/B. Add a BigNumber type (mantissa + exponent) with suffixes K/M/B/T/aa/ab/..., saved as strings, save_version 2 (migrate old saves), and track lifetime_earnings. Use it for cash, costs, income where values can grow large.

ECONOMY (data-driven, placeholders for now)
A final level plan is coming: 6 prestige generations, 16 stages including new cities Minya, Cairo and Alexandria as stages 11-16, and much more expensive costs so 50 h is a minimum play time. Build the data-driven stage config in data/economy.json: per stage cost_scale, cost_growth_r, price_mult, milestones, unlocks[] and final_pad.requires[], plus sub_upgrades with requires[]. Add placeholder entries for stages 11-16 (names: Minya, Cairo, Alexandria cities) and 6 prestige generations, but keep the game playable; if stages 11-16 have no world layout yet, give them a layout derived from existing ones with distinct dressing, or keep them locked behind config — choose the safer option and document it.
Formulas (implement exactly, driven by data):
- Cost: round5(base × stage_cost_scale[s] × r^(n−1)).
- Income: base × price_mult^0.5 × (1 + a(lvl−1)), with ×2 milestones at levels 10, 25 and 50.
- Stars: floor(3 × sqrt(lifetime_earnings / 5e6)) − stars already earned, multiplier 1 + 0.10 per star.
Use sensible PLACEHOLDER values for cost_scale, r, price_mult, a (keep early game similar to the current curve) and put them in one clearly marked section so the final fitted numbers can be dropped in later. Document the schema in D:\game\docs\economy_schema.md (English).

TESTS AND VERIFICATION
The old test scripts in logs/ were lost. Recreate them:
- logs/flowtest.gd: the 27-check gameplay flow test using simulated touch.
- logs/touchtest.gd: touch/joystick/zoom/scroll checks.
- logs/upgrade_audit.gd: buy every upgrade/helper/pad/decor through the real purchase path and assert a real observable effect, exact cash deduction, persistence, and level gating (locked before level, buyable after).
- logs/feature_audit.gd: one or more checks per item 1-11 and per CTO fix: conveyors exist behind each machine and are linked; patience timer counts down, impatient customer leaves angry and a comment appears then fades; player cannot cook unless behind the cart, cook helper stands behind the cart and cooks; riders/customers despawn after orders; hold-to-upgrade repeats; prestige wipes cash and cooked food; main upgrade blocked until sub-upgrades done; character/skin/name change persists; maxi->mini cap; costs use highest stage reached; pad requires; batched pad payment; dirty save; no full rebuild on decor change; guide arrow throttled; shadow 1024; BigNumber arithmetic, formatting suffixes and save/load round trip with huge values; save migration to version 2.
Run: headless load (Godot --headless --path D:\game --quit) with no errors; all test suites. Delete the save %APPDATA%\Godot\app_userdata\ملك الفول\save.json before clean runs. Include a frame-time measurement with everything upgraded (windowed if possible) and report average/worst frame ms.
Screenshots (look at each one yourself and fix visible problems): D:\game\logs\r2_stage_01.png, r2_stage_05.png, r2_stage_10.png, r2_conveyors.png, r2_waiting_area.png, r2_angry_comment.png, r2_cook_behind_cart.png, r2_upgrades_drawer.png, r2_character_screen.png, r2_prestige.png.

EXPORT
Re-export the debug APK headless: Godot --headless --path D:\game --export-debug Android D:\game\build\malik-el-foul-debug.apk. Do NOT install it anywhere.

REPORT
Write D:\game\status\round2.md (English): per item 1-11 and per CTO fix: done / partial / not done with notes; test results with counts; screenshot list; frame-time numbers; commit hashes pushed; APK path and size; anything left.
