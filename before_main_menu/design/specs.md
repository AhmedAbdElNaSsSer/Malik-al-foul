# لعبة عربية الفول · Ful cart idle-arcade — Design specs (round 1)

Design only. No implementation, no commits. All digits Latin (0-9). All numbers shown in the mockups are sample values · بيانات وهمية · Fake data.

## 1. Deliverables
| File | Content |
|---|---|
| 01-art-direction.png | Art direction: palette, street props, tin signs, shading/light rules, avoid list (2400×1700) |
| 02-gameplay-stage1.png | Stage 1 gameplay, street ful cart, portrait 1080×1920 |
| 03-gameplay-restaurant.png | Stage 6 gameplay, big restaurant «6 المطعم الكبير», same camera angle, 1080×1920 |
| 04-characters.png | Seller + effendi + grandmother + schoolkid, front and 3/4 (3160×1560) |
| 05-hud.png | HUD sheet with sizes (2400×1720) |
| 06-overview.png | Overview board + 10-stage list + gameplay loop strip (3600×2000) |

All shots are real low-poly renders: three.js r170, handmade geometry, MeshStandardMaterial with flatShading, rendered in headless Chrome. The HUD is HTML/CSS composited on top. No AI-generated imagery.

## 2. Gameplay loop taken from the reference reel (gameplay only, not the look)
Source: /workspace/reels/fb-game-20261214/reel.mp4 (Foodstars ad, 720×1280, 57 s), reviewed at 1 frame every 3 s.
1. Portrait screen, fixed camera tilted down at a 3/4 angle, no camera rotation.
2. The player drags anywhere to move the character (virtual joystick appears under the thumb).
3. The character walks to the ingredient sources and carries raw ingredients to a station.
4. The station turns them into products, which stack as a tall tower on the character's back.
5. Customers queue in a line; each shows a round order bubble with the item and a quantity (x1, x2...).
6. Delivering to the front customer removes items from the tower; the customer drops cash on the ground.
7. Walking over cash collects it; the total shows in the top currency counter.
8. Floor unlock pads show a cost and fill up as the player stands on them and pays; when full they unlock a helper, a conveyor, more capacity or a new area.
9. The space grows from a small stall to a large restaurant with tables, several stations and conveyors.

Taken: the loop, the camera type, the stack-on-back mechanic, order bubbles, ground cash, floor unlock pads. Not taken: art style, characters, colours, UI shapes.

Our mapping: ingredients = dried ful + chickpeas (and herbs for ta'meya). Stations = copper qidra (ful) and frying pan / طاسة (ta'meya). Products = ful and ta'meya sandwiches in baladi bread.

## 3. Camera
- Perspective camera, portrait aspect 1080:1920.
- Elevation 50° above the ground, azimuth 22° (slightly turned, so the cart front and side both read).
- Vertical FOV 30° (near-orthographic feel, little perspective distortion).
- Stage 1: distance 24, target (-0.4, 0.6, -1.4).
- Restaurant: distance 28, target (0.5, 0.6, -1.0). Same angle and FOV.
- Design boards use a fixed camera. The plan (/workspace/games/foul-taameya/plan/plan.md) proposes a camera that follows the player with damping; the angle and FOV stay as above either way.
- Character sheets: orthographic camera at the same 50° elevation.

## 4. Palette
| Group | Name | Hex |
|---|---|---|
| Street | Alley asphalt | #9A8B78 |
| Street | Sidewalk | #B3A48C |
| Street | Faded yellow wall | #C9A063 |
| Street | Faded rose wall | #B97A66 |
| Street | Faded blue wall | #7E9AA3 |
| Street | Green wall tile | #3E7566 |
| Street | Blue wall tile | #3C6C8C |
| Cart | Cart green | #2E7A74 |
| Cart | Dark green | #1F4F4C |
| Cart | Cream | #EFE2C4 |
| Cart | Awning red | #B8402F |
| Cart | Qidra copper | #B5703A |
| Cart | Sheet steel | #9AA1A3 |
| Food/UI | Baladi bread | #D9A75E |
| Food/UI | Ful | #7A5230 |
| Food/UI | Ta'meya | #6B7A2E |
| Food/UI | Coin gold | #E0B23A |
| Food/UI | UI cream | #F4E8CC |
| Food/UI | Ink | #2A211B |
| Restaurant floor | Cream / red / green tiles | #E3D6BA / #8E4A3A / #3E7566 |
| Sign yellow | Painted lettering | #F2D27A |
| Bubble quantity | Badge red | #B8402F |

## 5. Materials, shading, lighting
- Flat shading on every mesh: visible facets, no smoothing.
- Matte: roughness 0.85–0.95, metalness 0. Copper and steel: roughness about 0.5, metalness about 0.3 (soft, not mirror).
- No outlines. Separation comes from colour and shadow only.
- Lighting: hemisphere light (sky warm, ground bounce), one warm directional sun from upper left, soft shadow maps (PCF soft). Cool fill optional.
- Light contact darkening under objects from the shadow map only. No bloom, no glow, no lens effects.
- Geometry budget: low-poly, cylinders 8 to 12 sides, spheres low-segment.
- Painted details (signs, tiles, paving, worn walls) are handmade canvas textures with slightly worn edges.
- Avoid: glossy mobile-game gradients, AI images with mushy detail, plastic shine, glass UI, copying the reference ad's look, characters or colours.

## 6. Proportions (world units, 1 unit ≈ 1 m)
- Seller height about 1.7; customers 1.6–1.75 (grandmother about 0.92× with a slightly bent posture; schoolkid smaller).
- Sandwich height 0.19 per layer in the tower; tower sits behind the shoulders from y ≈ 1.02.
- Stack capacity: stage 1 = 10, restaurant = 14 (upgradeable).
- Ful cart about 3.2 wide × 2.6 tall including the awning.
- Unlock pad 1.6 × 1.6, rotated 8° like a painted floor tile.
- Cash note stack about 0.5 × 0.3.

## 7. HUD measurements (1080×1920 px screen)
| Element | Size / position | Notes |
|---|---|---|
| Currency wallet | top-right, right 44, top 64; height about 104 | Tin plaque, cream fill, ink outline, gold coin, Inter 800 digits. Coin icon + number only, no currency word |
| Stage tag | top-left, left 44, top 74 | Dark green plaque, stage number badge + name «عربية الفول» / «المطعم الكبير» |
| Order bubble | 150 diameter, tail points to customer | Cream body, ink outline, sandwich icon; quantity badge 60, red. No patience ring: calm play, no timer, no losing |
| Stack badge | above tower, about 190 × 64 | Dark plaque: stack icon + «7 / 10» |
| Unlock pad cost chip | about 230 × 84, centred on pad | Coin + cost; grey «poor» state when the player can't afford it; label under pad («مساعد», «سير متحرك») |
| Pad states | locked with cost / filling (progress shown as fill on the pad, e.g. 45%) / unlocked (check) | |
| Floating cash | «+40» | Rises and fades when cash is collected |
| Upgrade button | 176 × 176, right 44, bottom 72 | Mustard plaque, arrow, «ترقية», coin + price, «Lv 2» badge; grey when not affordable |
| Drag stick | 200 diameter, knob 88, left 80, bottom 90 | Appears only while touching |

Typography: Lalezar for Arabic titles and signage, Cairo for Arabic labels, Inter for all digits.
Safe areas: keep 44 px side margins; keep bottom 300 px clear of important pads where possible for the thumb zone.

## 8. Characters
- Seller «بيّاع الفول»: young man, striped taqiyah, cream galabeya, navy apron with pocket, brown sandals. Silhouette = sandwich tower behind the head + striped cap.
- Effendi «الأفندي»: office worker, white shirt, red tie, dark trousers, glasses, combed hair, holds a newspaper/bag.
- Grandmother «الحاجة»: dark robe, purple shawl, black tarha, glasses.
- Helper (restaurant): same seller outfit family with a different apron colour, works the conveyor.

## 9. Stages (aligned with plan.md, section 2.1)
The game has 10 stages:

| # | Stage | Setting |
|---|---|---|
| 1 | عربية الفول | Street cart in a narrow popular alley (shown in 02) |
| 2 | الكشك | Wooden kiosk with awning |
| 3 | المحل الصغير | Tiled shopfront, counter inside |
| 4 | محل الحي | Shop + a few sidewalk tables |
| 5 | المطعم الشعبي | Indoor hall, fans, neon sign |
| 6 | المطعم الكبير | Big restaurant, family seating (shown in 03) |
| 7 | فرع وسط البلد | Downtown branch, older buildings |
| 8 | فرع مصر الجديدة | Heliopolis branch, wider cleaner streets |
| 9 | فرع المعادي | Maadi branch, modern café style |
| 10 | السلسلة على النيل | Chain HQ on the Nile corniche |

The stage badge shows the number and name, e.g. «1 عربية الفول» and «6 المطعم الكبير».

## 10. Signs and game name
- The game name is TBD.
- All 3D sign texts come from one object, `SIGN_TEXT` in `src/stage.js`: `cart: 'عربية الفول'` (placeholder until the name is chosen), `street: 'فول وطعمية'`, `restaurant: 'مطعم الفول'`. Changing a value swaps the sign texture everywhere it is used.
- Sign textures are canvas textures drawn with RTL shaping (Lalezar). They are mapped without any horizontal flip, so the text reads correctly on the front faces.

## 11. Calm play
- No timer, no losing, no patience ring on order bubbles (per plan.md feel rules). Customers who wait long may show a small comic impatient animation, which never punishes.
- Currency counter: coin icon + number only.

## 12. Performance budget (proposal: Godot 4, mid-range Android)
Rough targets, to confirm on a mid-range device:

| Item | Budget |
|---|---|
| Character (seller, customer, helper) | 600–1,200 tris each |
| Small prop (stool, sandwich, cash stack, sack) | 50–300 tris |
| Station / cart / conveyor | 800–2,500 tris |
| Building / wall module | 200–800 tris |
| Full scene on screen | ≤ 150k tris, ≤ 120 draw calls |
| Texture atlas | 1 × 2048×2048 for props/characters (flat colours can be vertex colours instead), signs as separate 512×160 textures or in the atlas |
| Materials | 2–3: one vertex-colour/atlas opaque material, one for sign textures, optional transparent one for glass |
| Lighting | 1 directional light with shadows (low shadow map, e.g. 1024), ambient/hemisphere; baked or blob shadows for small props if needed |
| Frame rate target | 30 fps minimum on mid-range, 60 fps where possible |

The art is compatible: flat-shaded low-poly meshes, matte materials, no outlines, no bloom, canvas-painted sign textures.

## 13. Open questions for Ahmed
1. Game name and logo text? (cart sign uses «عربية الفول» as placeholder)
2. Include the schoolkid «التلميذ» as a regular customer type? (now on the character sheet)
3. Confirm Godot 4 as the engine and the mid-range Android target.
