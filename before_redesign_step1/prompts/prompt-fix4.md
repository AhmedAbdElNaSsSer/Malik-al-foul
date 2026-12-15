You are fixing the Godot 4.8 game "ملك الفول" in D:\game (Android, portrait). Read D:\game\CONTRACT.md for context, but the NEW food cycle and customer flow below override it. Godot console exe: D:\tools\godot\Godot_v4.8-stable_win64_console.exe. Do not install anything, do not export, do not use adb, do not git push.

CONTEXT: On the phone the player walks with the drag joystick but nothing happens (no pickup, cooking, serving), and the customer stands far from the cart/counter. A desktop test that drives the player ONLY through simulated touch events (logs\joytest.gd) did complete pickup/deposit/tray/serve, so investigate carefully: check interaction radii vs where the player can physically stand (colliders: cart collider center (-1.6,1.1,-5.6) size 2.8x2.2x1.36; pan stand (1.6,0.75,-5.2) size 1.4x1.5x1.1; table (4.2,0.6,-4.2) size 1.6x1.2x1.6; player capsule radius 0.36), check that interaction points are reachable, check the joystick on touch devices, and check anything that could behave differently on Android (viewport stretch, touch vs emulated mouse, project settings). Make every interaction generous and forgiving: radius at least 1.8 around reachable standing spots in front of each station, and standing spots must be outside colliders. Report what you found, even if the cause is only discoverability.

NEW FOOD CYCLE (replaces raw ful -> qidra completely):
1. BAKERY station: produces bread (عيش) automatically by itself, slowly at first, stacking up to a small capacity. Its speed is an upgrade.
2. TAAMEYA station: the frying station (the taameya pan stand). The player makes/picks up taameya there by standing at the fryer.
3. The player takes bread from the bakery and carries it, together with the taameya, on the back stack (bread and taameya shown as distinct items on the stack).
4. BREAD DROP-OFF SPOT at the ful cart: a clearly marked spot where the player puts down the bread he carries.
5. At the ful cart the player assembles the sandwich from bread + taameya (taameya is deposited at the cart assembly spot; the cart combines bread from the drop-off and taameya into sandwiches).
6. SANDWICH OUTPUT TRAY at the cart: finished sandwiches come out onto this tray and the player picks them up from it to serve.
7. The player serves the sandwiches to the customer at the counter.
8. TRASH BIN: a visible trash bin. When the player walks onto it, extra items carried beyond the carry limit, or unneeded carried items, are thrown away (clear the carried items that are not needed / overflow).
Replace the raw ful sacks with the bakery (or add a bakery near them). Rework scripts and data\economy.json accordingly: remove raw-ful items, add bread, taameya, sandwich values, bakery production interval and capacity, bakery speed upgrade. Keep Latin digits only, coin icon next to numbers, no "جنيه".

UPGRADE PADS: keep existing upgrades that still make sense (carry capacity, production speed) and ADD a bakery speed upgrade pad that makes the bakery produce bread faster. Place pads in reachable open spots.

NEW CUSTOMER FLOW (must be exactly this):
1. A customer (الأفندي) walks in from the street to the COUNTER, which is the front of the ful cart (around x -0.2 to 0.6, z about -4.3, right in front of the cart, NOT out in the street). He stops at the counter and shows the order bubble (x1-x3).
2. The player prepares sandwiches as in the food cycle above.
3. The player walks to the counter where the customer waits and hands the sandwiches over one by one until the order is filled.
4. The served customer then walks to the plastic table on the right (table at about (4.2, 0, -4.2) with 3 stools), sits on a FREE stool (track chair occupancy; if all stools are busy he waits standing near the table until one is free), sits down (lower the body so it reads as sitting), eats for a short moment (about 2.5 s, no countdown UI, no fail), then pays: a cash stack drops on the table (or next to it, reachable), then he stands up, frees the stool, walks out and leaves.
5. The next customer walks in to the counter. Keep up to 2-3 customers in the system: while one is eating, the next can already be waiting at the counter (queue spots at the counter).
6. The player walks over the cash to collect it, then buys upgrade pads.
No timers that punish, no fail state.

GUIDE: add a clear guide arrow/highlight (as in the reference reel): a floating bouncing arrow or ring pointing to the next thing the player should do, following these steps: taameya fryer / bakery bread pickup -> bread drop-off spot at the cart -> cart assembly -> sandwich output tray -> customer at the counter -> cash -> affordable upgrade pad (and the trash bin when the player carries items he cannot use or is over the limit). It must follow the player's carried items and the world state. Cheap: one mesh, simple bobbing.

Keep the look consistent with design\ (low-poly, flat shaded, palette). Performance: target 60-120 fps, no per-frame allocations in hot loops, no extra lights.

TESTING: write logs\flowtest.gd (SceneTree script) that drives the player ONLY by simulated touch input (InputEventScreenTouch / InputEventScreenDrag through Input.parse_input_event, like logs\joytest.gd), never by setting the player position. It must complete the full new cycle: get taameya and bread, drop bread at the bread drop-off, assemble at the cart, pick sandwiches from the output tray, serve the customer at the counter, customer walks to table, sits, eats and pays, collect cash, buy a pad (including checking the bakery speed pad works), and a trash bin check (carry items, walk onto the bin, items discarded). Print a status line each second and save screenshots to D:\game\logs\flow_*.png at key moments (customer at counter with order, player carrying bread/taameya, bread drop-off and output tray visible, serving, customer seated eating, cash on table, trash bin, after pad). Run windowed (not headless): Godot --path D:\game --script D:\game\logs\flowtest.gd --resolution 540x960 . Delete the save file %APPDATA%\Godot\app_userdata\ملك الفول\save.json before each run. Also run: Godot --headless --path D:\game --quit to check for script/parse errors. Fix whatever fails until the full flow passes, and look at the screenshots yourself.

At the end write D:\game\status\fix2.md (English): root cause(s) found for the phone problems, what you changed (files), and the test output summary.
