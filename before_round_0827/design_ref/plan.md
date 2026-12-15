# Foul & Taameya Idle-Arcade: Game Plan (Android)

Working title: TBD (see open decisions). Prepared for Ahmed AbdElNasser, 14 Dec 2026.
Status: plan only. No implementation, no code. All economy numbers are **design targets** to be tuned by playtesting, not measured data.

Reference: the Foodstars Facebook ad reel (`/workspace/reels/fb-game-20261214/reel.mp4`, 57 s, portrait 720x1280). Frames checked for this plan are in `../ref/`. The real genre reference is the "idle arcade" type (for example My Mini Mart); a 2023 PocketGamer.biz breakdown of My Mini Mart describes its tutorial flow, short first-cycle distances and heavy use of animation ([PocketGamer.biz](https://www.pocketgamer.biz/under-the-hood-deconstructing-the-top-hypercasual-games/)). Our game takes the **loop and feel** only: every model, character, name, layout and sound is original.

---

## 1. Core loop and moment-to-moment feel

**Loop (one cycle):**
1. **Sweep**: drag to walk the player through piles of raw goods (dried fava beans فول, chickpeas حمص, herbs خضرة, onions, bread). Small items are collected by proximity inside the tool radius; giant sacks are pushed.
2. **Process**: drop or push goods into a station (قدرة الفول, طاسة الطعمية, فرن العيش ...). The station cooks over a short timer and spawns finished items.
3. **Carry**: finished items stack on the player's back/tray as a wobbly tower.
4. **Serve**: walk to the counter; queued customers with thought bubbles are served automatically; they drop cash stacks (EGP-style notes).
5. **Collect & spend**: walk over cash to pick it up; stand on unlock pads (floating cost button fills as cash is paid) to buy upgrades, helpers, automation and the next area.
6. **Transform**: the last pad of a stage rebuilds the whole area into the next, bigger, cleaner version.

**Feel rules:**
- No fail state, no lives, no timers that punish. Customers wait forever but visibly get impatient (small comic animations), which nudges without punishing.
- Minimal HUD: only a cash counter and context buttons on pads. No menus in the first minutes.
- Early distances are short: the analysis above recommends keeping the first cycle to short walks; target under 3 seconds of walking between any two points of interest in stages 1-3.
- Teach by layout: unlock the **counter/serving spot before the source**, so the player sees where things go first (same analysis notes this ordering works well in My Mini Mart).
- Camera pans briefly to each newly available pad so the next goal is always visible.
- Every action has animation + sound: scooping, pouring, sizzling, stacking, cash flutter.
- The "satisfaction" comes from volume: hundreds of beans, a tall wobbly sandwich tower, and a growing pile of notes.

**Egyptian flavour in the loop:** the cart's brass bell rings when served, customers shout short Cairo lines ("واحد فول بالزيت يا معلم!"), and the final transformation of each stage is a street makeover (lights, awnings, plants, signage).

---

## 2. Progression map (full game)

### 2.1 Stages / areas (10 stages)

| Stage | Area | Setting look | New systems introduced | Menu unlocked |
|---|---|---|---|---|
| 1 | عربية الفول (street cart) | Narrow popular-alley, dirt ground, cart with brass pots | Sweep, process, carry, serve, pads | فول |
| 2 | الكشك (kiosk) | Wooden kiosk with awning | Helper worker, taameya station, first recipes | + طعمية, فول بالزيت الحار |
| 3 | المحل الصغير (small shop) | Tiled shopfront, counter inside | Conveyor belt, bread oven | + عيش بلدي / سندوتش طعمية |
| 4 | محل الحي (neighbourhood shop) | Shop + few sidewalk tables | Waiter helper, table service, tips | + بطاطس, بيض |
| 5 | المطعم الشعبي (popular restaurant) | Indoor hall, fans, neon sign | Managers (assign to stations), مخلل station | + مخلل, سندوتش مشكل |
| 6 | المطعم الكبير (big restaurant) | 2 floors, family seating | Second floor, family platters, delivery motorbike | + أطباق عائلية, فول إسكندراني |
| 7 | فرع وسط البلد (Downtown branch) | Downtown street, older buildings | Branch map, prestige (see 2.8) | + كبدة (optional), شكشوكة |
| 8 | فرع مصر الجديدة (Heliopolis branch) | Wider, cleaner streets | Cross-branch upgrades, decor sets | + فول بالسمنة البلدي, طعمية محشية |
| 9 | فرع المعادي (Maadi branch) | Modern café-style | VIP customers / big orders, events | + فول بالبسطرمة (premium tier) |
| 10 | السلسلة / المقر على النيل (chain HQ) | Nile corniche flagship | Chain finale, all branches visible | + full menu showcase |

Each stage ends with its **final transformation pad**; stages 7-10 are "branches" that reuse the loop with new layouts, customers and decor, so content scales without new core mechanics.

### 2.2 Stations and their upgrade levels

Every station has 3 upgrade axes; levels are bought one at a time and the cheapest available axis is highlighted.

| Station | Arabic | Appears | Speed axis | Capacity axis | Quality axis |
|---|---|---|---|---|---|
| Foul pot | قدرة الفول | Stage 1 | Cook time -6% per level | Input buffer +2 per level | Price per serving +8% per level (زيت, سمنة, دقة) |
| Taameya pan | طاسة / حلة الطعمية | Stage 2 | Fry time -6% | Batch size +1 | Price +8% (crispier, sesame) |
| Bread oven | فرن العيش | Stage 3 | Bake time -6% | Loaves per batch +2 | Price +6% |
| Sandwich assembly | ترابيزة السندوتشات | Stage 3 | Assembly -6% | Queue slots +1 | Price +8% (toppings) |
| Potato fryer | بطاطس | Stage 4 | -6% | +1 | +8% |
| Egg / omelette | بيض | Stage 4 | -6% | +1 | +8% |
| Pickles | مخلل | Stage 5 | -6% | +2 | +6% |
| Family platter counter | أطباق عائلية | Stage 6 | -6% | +1 | +10% |
| Serving counter | الكاونتر | Stage 1 | Serve time -5% | Queue length +1 | Tip chance +2% |
| Tables (dine-in) | الترابيزات | Stage 4 | Eat time -5% | +1 table per 2 levels | Tip +3% |
| Delivery | الدليفري | Stage 6 | Trip time -5% | +1 order | +5% |

Levels per station per stage: 8-13 (see economy table). Each 3rd level changes the station visually (new pot, bigger pan, better tiles), so upgrades are visible.

### 2.3 Player and tool tiers

| Track | Effect per level | Levels per stage |
|---|---|---|
| Tool radius (scoop/broom/tray) | +8% radius; every 3 levels a new tool model (مقشة → جاروف → صينية → عربية يد) | 7-16 |
| Tool power | Push giant sacks faster; later breaks sacks into many small items instantly | 7-16 |
| Player speed | +4% walk speed | 7-16 |
| Carry capacity | +2 items on the back stack | 7-16 |

### 2.4 Helpers, automation, managers

| Type | Role | Levels |
|---|---|---|
| صبي المحل (shop boy) helper | Sweeps raw goods into the nearest station | Speed, carry, radius (3-5 levels each) |
| عامل التقديم (server) | Carries finished items from station to counter | Speed, carry |
| جرسون (waiter) | Serves tables (stage 4+) | Speed, carry |
| دليفري | Runs delivery orders (stage 6+) | Speed, capacity |
| Conveyor belt | Moves goods between 2 points automatically | Speed, extra lanes |
| Auto-loader / hopper | Feeds a station from a pile | Speed |
| Manager (معلم) | Assigned to one station: station works while player is away, +income % | 3-5 levels |
| Branch manager | Stage 7+: boosts a whole branch while the player is in another | 3 levels |

### 2.5 Decor

Decor sets per stage (lights, awnings, plants, signs, tables, floor tiles). Each decor item gives a small customer-rate or tip bonus (+1-3%) and changes the look. Decor is also the main cosmetic surface for monetization (see section 4).

### 2.6 Menu items over time

فول سادة → فول بالزيت الحار → طعمية → عيش بلدي وسندوتش طعمية → بطاطس → بيض → مخلل → سندوتش مشكل → أطباق عائلية → فول إسكندراني → شكشوكة → فول بالسمنة البلدي → طعمية محشية → فول بالبسطرمة. Each new item is a new customer order type with a higher price and a new station or station variant.

### 2.7 Economy curve (full game)

Model assumptions (all tunable):
- Currency unit = value of one basic order in stage 1.
- Stage income I = target active minutes x 60 x income rate k.
- 40% of stage income goes to the 4 main pads (unlocks/expansion/final transformation), priced in a 1 : 2 : 4 : 8 ladder.
- 60% goes to upgrade tracks; 25% of that to the 4 player/tool tracks, the rest to station/helper/automation tracks.
- Upgrade cost grows by factor g per level; g rises from 1.35 early to 1.65 late so later levels take meaningfully longer.
- Income rate k grows slower than costs, which is what makes late stages slower.

| Stage | Area | Target active time | Income rate k (units/s) | Stage income I | Menu tiers | Pad 1 / 2 / 3 / final pad | Player-tool L1 cost | Player-tool top cost (levels) | Station L1 cost | Station top cost (levels) | Cost growth per level g | Next-gen target (prestige) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | عربية الفول - street cart, popular alley | 15 min | 1.00 | 900 | 1 | 24 / 48 / 96 / 192 | 1.6 | 10.0 (7) | 14 | 115 (8) | x1.35 | 11 min |
| 2 | الكشك - kiosk | 35 min | 1.10 | 2,310 | 3 | 62 / 123 / 246 / 493 | 3.0 | 25 (8) | 6.5 | 72 (9) | x1.35 | 26 min |
| 3 | المحل الصغير - small shop | 70 min | 1.25 | 5,250 | 4 | 140 / 280 / 560 / 1,120 | 4.0 | 59 (9) | 8.0 | 118 (9) | x1.4 | 52 min |
| 4 | محل الحي - neighbourhood shop + tables | 150 min | 1.45 | 13,050 | 5 | 348 / 696 / 1,392 / 2,784 | 5.5 | 156 (10) | 8.2 | 233 (10) | x1.45 | 111 min |
| 5 | المطعم الشعبي - popular restaurant | 240 min | 1.70 | 24,480 | 6 | 653 / 1,306 / 2,611 / 5,222 | 5.4 | 310 (11) | 11 | 415 (10) | x1.5 | 178 min |
| 6 | المطعم الكبير - big restaurant, 2 floors | 330 min | 2.00 | 39,600 | 7 | 1,056 / 2,112 / 4,224 / 8,448 | 4.3 | 530 (12) | 8.0 | 637 (11) | x1.55 | 244 min |
| 7 | فرع وسط البلد - Downtown branch | 420 min | 2.40 | 60,480 | 8 | 1,613 / 3,226 / 6,451 / 12,902 | 3.0 | 852 (13) | 9.3 | 1,026 (11) | x1.6 | 311 min |
| 8 | فرع مصر الجديدة - Heliopolis branch | 510 min | 2.90 | 88,740 | 9 | 2,366 / 4,733 / 9,466 / 18,931 | 2.8 | 1,250 (14) | 7.8 | 1,366 (12) | x1.6 | 378 min |
| 9 | فرع المعادي - Maadi branch, modern | 600 min | 3.50 | 126,000 | 10 | 3,360 / 6,720 / 13,440 / 26,880 | 1.7 | 1,862 (15) | 8.2 | 2,036 (12) | x1.65 | 444 min |
| 10 | السلسلة / المقر على النيل - chain HQ, Nile | 720 min | 4.20 | 181,440 | 11 | 4,838 / 9,677 / 19,354 / 38,707 | 1.5 | 2,681 (16) | 6.6 | 2,684 (13) | x1.65 | 533 min |

**Total target: about 51.5 hours of active play** for the first full run through all 10 stages (design target). Cumulative: stage 1 = 0.25 h, stage 3 = 2 h, stage 5 = 8.5 h, stage 7 = 21 h, stage 10 = 51.5 h.

Reading the curve: stage length grows from 15 min to 12 h. Within a stage the last upgrade levels cost many times the first ones (for station tracks, the top level costs about 8x the first level in stage 1 and about 400x in stage 10), so progress visibly slows late, but there is always a cheaper track to buy, so the player is never stuck with nothing to do.

**First 10 minutes and first session targets (stage 1):**

| Time | Target beat |
|---|---|
| 0:00-0:20 | Player spawns next to the cart; drag hint; first beans swept |
| 0:20-0:50 | First foul served to a customer, first cash dropped |
| 0:50-1:30 | First pad bought (tool radius) |
| 1:30-3:00 | Counter upgraded; first queue of 3 customers |
| 3:00-5:00 | Carry capacity and speed upgrades; cash piles get bigger |
| 5:00-8:00 | Larger bean piles / first giant sack; second pad of the stage |
| 8:00-12:00 | Stage 1 final pad: cart transforms into the kiosk (stage 2) |
| 12:00-30:00 (first session) | Stage 2: first helper unlocked, taameya station, start of stage 3 by end of session or next session |

Stage 1 target is 15 min active, so a first session of about 25-30 min reaches stage 2 and the helper.

---

## 2.8 Pacing and retention

| Lever | Design |
|---|---|
| Soft gates | Some pads require a station/helper level (for example "helper level 3") instead of only cash, so players alternate earning and upgrading. Never a hard timer wall. |
| New goal cadence | A new pad, station, helper or menu item appears at least every 1-2 min in stages 1-3, every 5-10 min in stages 4-6, and every 15-30 min in stages 7-10. |
| Always affordable | At least one upgrade is affordable within a short earning burst; the UI points at the cheapest useful upgrade. |
| Offline earnings | Stations with helpers/managers keep producing while away at a reduced rate (target 30-50% of active rate), capped at 2 h early and up to 4 h later. Optional rewarded ad doubles the offline haul (see section 4). |
| Daily goals | 3 small daily tasks (serve N customers, buy N upgrades, deliver N orders) paying cash and decor tokens. Streak bonus for consecutive days, capped and forgiving (one missed day does not reset). |
| Rush hours | Short timed "زحمة" events (breakfast rush) with more customers and a bonus multiplier; optional, never punishing. |
| Prestige / rebirth (فتح فرع جديد) | From stage 7: the player can "open a new branch", resetting stage cash and upgrade levels in exchange for a permanent chain multiplier and a prestige currency spent on permanent perks (start with a helper, +offline cap, decor). Target: each prestige generation completes in about 1/1.35 of the previous time (see last column of the table). Prestige is optional; the main path stays completable without it. |
| Branch map (stages 7-10) | Branches keep earning passively with managers; the player visits the branch that needs attention, which adds a light strategy layer late in the game. |
| No paywall | Every gate is passable by playing; ads and purchases only speed up or decorate. |

---

## 3. Controls, camera, juice/feedback

**Controls**
- One finger: touch anywhere and drag; a floating virtual joystick appears under the thumb. Release = stop.
- All actions are proximity-based: sweeping, picking up, dropping, serving, collecting cash, paying pads. No action buttons.
- Portrait orientation (matches the reference reel and one-hand play).

**Camera**
- Fixed angled (isometric-like) camera, follows the player with smooth damping, slight look-ahead in the movement direction.
- Short scripted pans to newly unlocked pads and to the transformation moment.
- Zoom out slightly in later, larger stages so the player sees the layout.

**Juice / feedback list**
- Beans and chickpeas bounce and scatter when swept; small pop sound per handful, pitched up as the combo grows.
- Giant sacks squash and roll when pushed; dust puff.
- Stations: steam from قدرة الفول, sizzling oil in طاسة الطعمية, oven glow, bread puffing.
- Finished items fly in an arc onto the back stack; the stack wobbles and leans with movement and turns, and sways when stopping.
- Customers: thought bubble with the ordered item; happy bounce + coin sound when served; small "impatient" tap-foot animation if waiting long.
- Cash: notes flutter out and pile up; pickup makes notes fly to the counter with a satisfying rustle and a rising pitch.
- Pads: cost button drains as the player stands on it; completion burst, confetti, camera shake is **not** used (smooth only).
- Unlock: new object pops in with scale-bounce; camera pan.
- Stage transformation: lights sweep across the area, old props swap for new ones, sign lights up, short musical sting.
- Haptics: light vibration on cash pickup and pad completion (toggle in settings).
- Audio: upbeat Egyptian-flavoured music loop (oud/tabla-inspired, original), layered ambience (street noise, chatter), clear SFX mix; mute toggles for music and SFX.

---

## 4. Monetization suited to Egypt (brief)

Principles: rewarded and optional only, no pay-to-win, no forced interstitials in the first sessions, nothing that blocks progress.

| Option | What it does | Notes |
|---|---|---|
| Rewarded ad: 2x offline earnings | Doubles the offline haul | Opt-in button on the return screen |
| Rewarded ad: short income boost | x2 income for a few minutes | Limited uses per day |
| Rewarded ad: instant helper | Temporary extra helper for a few minutes | |
| Rewarded ad: free decor token | Cosmetic currency | |
| One-time purchase: remove ads | Removes any non-rewarded ads; rewarded ads stay optional | |
| Cosmetic packs | Character outfits, cart/shop skins, decor sets | No gameplay advantage |
| Starter bundle (optional) | Cosmetics + small boost | Low price tier |

Policy facts to respect:
- Digital in-app purchases in Play-distributed apps must use Google Play's billing system ([Google Play Payments policy](https://support.google.com/googleplay/android-developer/answer/9858738?hl=en)).
- Rewarded ads must show a clear disclosure of the action and reward beforehand and (except rewarded interstitials) be served only after the user opts in; rewards must be non-monetary and non-transferable ([AdMob rewarded ads policies](https://support.google.com/admob/answer/7313578?hl=en)).
- New apps submitted to Google Play must target Android 16 (API level 36) or higher since 31 Aug 2026 ([Google Play target API requirement](https://developer.android.com/google/play/requirements/target-sdk)).

No market or revenue figures are claimed here; pricing tiers should be decided from Play Console's local pricing when the store listing is prepared.

---

## 5. Tech recommendation: Unity vs Godot 4

| Criterion | Unity 6 | Godot 4 |
|---|---|---|
| License / cost | Unity Personal is free only while total finances (revenue and/or funding) over the trailing 12 months are under $200,000; above that Pro is mandatory ([Unity Support](https://support.unity.com/hc/en-us/articles/28114350573460-Which-Unity-Editor-license-should-I-use-purchase)). Personal users on Unity 6 can disable the splash screen ([Unity Support](https://support.unity.com/hc/en-us/articles/212165803-How-do-I-remove-the-Splash-Screen-from-my-build)). | MIT license, free for any purpose, no revenue threshold; only the copyright notice must be kept ([Godot license](https://godotengine.org/license/)). |
| Android reach | Supports Android 7.1 (API 25) and above; Vulkan and OpenGL ES 3.x ([Unity manual](https://docs.unity3d.com/6000.4/Documentation/Manual/android-requirements-and-compatibility.html)). | Minimum OpenGL ES 3.0 compatible hardware, Vulkan 1.0 recommended ([Godot Android download](https://godotengine.org/download/android)). |
| Mid-range performance | Mature mobile pipeline (URP), strong profiling tools. | Mobile renderer is suitable for low-poly stylized 3D; profiling is adequate but less mature. Both can run this art style at 60 fps on mid devices if draw calls and physics bodies are kept in check; this must be proven with a device benchmark, not assumed. |
| Stacking physics | PhysX, proven for many rigid bodies. | Jolt Physics is built in since 4.4 and is the default for new projects ([Godot docs](https://docs.godotengine.org/en/stable/tutorials/physics/using_jolt_physics.html)). For the back-stack tower we recommend a **procedural spring/wobble stack** (items parented with spring offsets) rather than real rigid bodies, which is cheap and stable on both engines. Hundreds of ground beans should be lightweight (simple motion, instanced rendering), not full rigid bodies. |
| AI agents coding via CLI | Editor is GUI-centric; builds via batchmode; license activation needed ([Unity license CLI](https://docs.unity.com/en-us/engine/6000.0/manual/get-started/install-and-upgrade/licenses-and-activation/managing-your-unity-license)). Scene files are YAML and editable as text but fragile. | Project, scene (.tscn) and resource files are plain text; engine runs headless from the command line; Android export from CLI is documented, and 4.8 adds automatic Android SDK setup ([Godot Android export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html)). No license activation. |
| Ecosystem | Larger asset store and ad/IAP SDK support. | Smaller ecosystem; AdMob needs a plugin (community or official-partner), to be verified before milestone on ads. |

**Pick: Godot 4 (latest stable, 4.x with built-in Jolt).** Reasons:
1. Zero license cost and no revenue threshold.
2. Best fit for AI agents working from the command line: text-based scenes, headless runs and exports, no activation.
3. Jolt built in for any real physics needed; the stacking look is done procedurally anyway.
4. Low-poly stylized art keeps the performance gap small.

Fallback: if a device benchmark on a mid-range Android phone misses the frame-rate target, or the AdMob plugin proves unworkable, reconsider Unity 6 (still free under the $200K threshold).

---

## 6. Art direction brief and asset list

### 6.1 Art direction
- **Style:** low-poly stylized 3D, soft rounded shapes, hand-painted or flat-shaded textures with subtle gradients, warm lighting, soft shadows. Chunky readable silhouettes at phone size.
- **Palette (Cairo street):** warm sand and clay walls, faded turquoise and blue wooden shutters and doors, brass/copper pot tones, deep green herbs, golden fried taameya, red and white awning stripes, warm morning/late-afternoon light. Lava in the reference is replaced by our own hazard-free backdrop (for example a canal edge, railway, or just walls), no copying.
- **Characters:** original Egyptian characters with distinct silhouettes: the player (young shop worker with apron and taqiyah/cap), customers (school kid, office worker, umm in galabeya/abaya, tuk-tuk driver, elderly man with newspaper, delivery rider). Avoid caricature.
- **Avoid generic AI look:** no glossy plastic, no random neon gradients, no symmetric stock layouts, no AI-generated faces. Designs come from the team's UI/UX and art designer using references as inspiration only (Behance, Pinterest, photos of real foul carts), then modelled in 3D.
- **UI:** minimal, hand-drawn-feeling icons, chunky rounded cost buttons, Arabic and English support, **Latin digits only** in all UI numbers.

### 6.2 Asset list

| Category | Assets | Approach / source |
|---|---|---|
| Player | 1 player character (+ outfit variants for cosmetics) | Original, modelled in Blender by the designer/3D artist |
| Customers | 8-12 customer types across stages | Original Blender models, shared rig |
| Helpers | Shop boy, server, waiter, delivery rider, managers | Original, variants of shared rig |
| Raw goods | Fava beans, chickpeas, herbs, onions, tomatoes, bread loaves, giant sacks (فول, حمص) | Original low-poly, instanced |
| Finished goods | Foul portions, taameya pieces, sandwiches, fries, eggs, pickles, family platters | Original |
| Stations | قدرة الفول, طاسة الطعمية, فرن العيش, sandwich table, fryer, egg station, pickle barrels, platter counter, counter, tables, delivery point; 3 visual tiers each | Original |
| Environment per stage | 10 stage layouts: cart, kiosk, small shop, neighbourhood shop, popular restaurant, big restaurant, Downtown, Heliopolis, Maadi, Nile HQ; props (shutters, awnings, lamps, plants, tuk-tuk, street signs) | Original; blockout first with simple primitives |
| Pads & markers | Unlock pad, floating cost button, arrows, thought bubbles | Original |
| Cash | EGP-style note stacks (stylized, not exact copies of real notes) | Original |
| Conveyors / automation | Belt segments, corners, hoppers, lanes | Original modular kit |
| Animations | Walk, run, carry-walk, push, scoop, pour, serve, idle, happy, impatient, helper variants, transformation | Blender rigs; procedural wobble for stacks in engine |
| UI | Cash counter, pad buttons, upgrade panel, daily goals, offline earnings popup, settings, shop (cosmetics), branch map, prestige screen, tutorial hand | Designer-made, original |
| Icons | Menu item icons, upgrade icons, helper icons | Designer-made |
| SFX | Scoop, bean scatter, sack push, pour, steam, sizzle, oven, stacking pop, serve bell, cash flutter, cash pickup, pad fill tick, pad complete, unlock pop, transformation sting, customer voices (short Cairo lines), UI taps | Recorded/commissioned original or CC0 libraries with license check per file |
| Music | 2-3 upbeat original loops with Egyptian instrumentation, 1 transformation sting, menu theme | Commissioned / original composition |
| Fonts | Arabic + Latin UI font with clear digits | Open-license fonts (for example OFL), license checked |

---

## 7. Scope and milestones (order only)

**MVP: first playable**
- One area: عربية الفول, ending with the transformation into الكشك.
- 3 stations: قدرة الفول, طاسة الطعمية, counter/serving (sandwich assembly folded into the counter for MVP).
- Player sweep + carry stack, customers with thought bubbles, cash stacks, unlock pads.
- 1 helper (shop boy) and 1 conveyor belt.
- Core upgrades: tool radius, player speed, carry capacity, station speed.
- Placeholder low-poly art is acceptable for MVP gameplay, but the look must be approved by the designer before it is shown as final.

**Milestone order**
1. M0 Tech spike: Godot 4 project, Android export to a mid-range phone, joystick movement, follow camera, frame-rate benchmark with many beans on screen.
2. M1 Core loop greybox: sweep, process, carry stack, serve, cash, pads in stage 1.
3. M2 MVP complete: 3 stations, helper, conveyor, upgrades, stage 1 final transformation; first economy pass for the first 10 minutes.
4. M3 Art pass for MVP: designer-approved characters, stations, environment, UI, SFX, music.
5. M4 Stages 2-4: kiosk to neighbourhood shop, new menu items, waiter, tables, more helpers.
6. M5 Stages 5-6: managers, pickles, family platters, delivery, 2 floors.
7. M6 Stages 7-10: branches, branch map, prestige, decor sets, premium menu.
8. M7 Retention systems: offline earnings, daily goals, rush hours.
9. M8 Monetization: rewarded ads, remove-ads purchase, cosmetics (after ads plugin verified).
10. M9 Polish, localization (Arabic/English, Latin digits), performance on low/mid devices, Play Store release build targeting API 36.

---

## 8. Risks and open decisions

**Risks**
- Performance: hundreds of items + helpers + physics on mid-range phones. Mitigation: instancing, procedural stack, early device benchmark (M0).
- Originality: the reference is an ad for another game. Mitigation: original theme, layouts, characters, names, sounds; designer review.
- Economy tuning: the curve is a model; needs playtest data and an in-engine simulator that replays the economy.
- Long content: 10 stages need many layouts and assets; branches reuse kits to control scope.
- Cultural authenticity: food, characters and street details should feel genuinely Egyptian; Ahmed reviews.

**Open decisions for Ahmed (max 4)**
1. **Engine:** (a) Godot 4 (recommended) / (b) Unity 6.
2. **Game length target:** (a) about 50 h active play over 10 stages (as planned) / (b) shorter, about 20-25 h over 6-7 stages / (c) longer, 80 h+ with more branches and prestige generations.
3. **Monetization:** (a) rewarded ads + cosmetics + remove-ads / (b) rewarded ads only / (c) no ads, cosmetics only / (d) completely free, no monetization.
4. **Working title / publishing name:** (a) «عربية الفول» / (b) «معلم الفول» / (c) «فول وطعمية تايكون» / (d) another name Ahmed chooses. (Publishing under AURA or personal name to be confirmed.)
