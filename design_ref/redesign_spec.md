# ملك الفول · مواصفات إعادة تصميم العالم والواجهة
Redesign spec · task-002 · Godot 4 · Android portrait 1080×1920 · design only (no implementation until the owner approves)

Status: design boards in this folder. Nothing was committed or pushed. No code in the game project was changed.

## 0. Inspiration and sources
- Mobbin MCP was tried for UI references and returned "Mobbin MCP requires a paid plan", so no Mobbin screens were used. Web search for Behance/Dribbble references returned nothing usable.
- the owner's two references were used as **inspiration only**:
  - REF 1: a warm, dense, cozy cartoon-3D restaurant with rounded models, lantern light and no bare floor.
  - REF 2: one plot that visibly evolves by tier, from a cart to a luxury restaurant.
  - Not copied: their layout, HUD, signs or assets. The generic restaurant identity is replaced by our ful & ta'meya identity (tin signs «ملك الفول», copper qidra, ta'meya fryer, mashrabiya).
- The earlier WDUU-7 art language (the reference files) and the audit of the current build (01-audit-current.png).

## 1. Boards index
| File | Content |
|---|---|
| 00-overview.png | Overview of all boards |
| 01-audit-current.png | Audit of the current build and its weaknesses |
| 02-art-direction.png | Art direction v1: palette, prop kit, rules |
| 02b-art-direction-v2.png | Art direction v2: warm cozy look, v1 vs v2 comparison, final-quality note |
| 03-world-stage01.png | Stage 1 world, عربية الفول (v2 look) |
| 04-world-stage06.png | Stage 6, المطعم الكبير |
| 05-world-stage10.png | Stage 10, السلسلة على النيل |
| 06-world-stage11-minya.png | Stage 11, Minya Nile corniche |
| 07-world-stage13-khan.png | Stage 13, Cairo Khan el-Khalili |
| 08-world-stage15-alex.png | Stage 15, Alexandria corniche and tram |
| 09-evolution-6-generations.png | Evolution board: 6 generations, same plot, same camera |
| 10-ui-hud.png | HUD with the in-game menu button |
| 11-ui-upgrade-drawer.png | Upgrade drawer and card states, with the locked-card fix |
| 12-ui-buttons-popups.png | Button states and popups |
| 13-ui-skins.png | Outfits and characters |
| 14-ui-naming.png | Naming screen |
| 15-ui-comment-bubbles.png | Comment bubbles, 36 lines, timing |
| 16-ui-menus.png | Main menu (save / no save), reset confirm, pause sheet |
| 20-stage-layouts-16.png | Top-down layouts for all 16 stages |

## 2. Palette
| Role | Hex |
|---|---|
| Ink / outlines of UI | #2A211B |
| Cream tin plate | #F4E8CC |
| Cream 2 | #E9D9B0 |
| Paper panel | #F7EEDA |
| Teal primary (brand) | #1F4F4C |
| Teal cart | #2E7A74 |
| Teal dark (shadow lip) | #143634 |
| Sign red | #B8402F |
| Red dark | #7E2A1E |
| Gold button / coin | #E0B23A |
| Gold light | #F2D27A |
| Gold dark | #8A6414 |
| Trim gold (Gen 5) | #D9B04A |
| Copper qidra | #B5703A |
| Warm grey (disabled) | #8C8278 |
| Light grey | #CFC3A6 |
| Sun at sunset (v2) | #FFC98A |
| Sky light (v2) | #FFD9A6 |
| Lantern | #FFB347 |
| Glow halo | #FF9640 |
| Warm shadow bounce | #7A5446 |

City accents: Minya sand #C2A070 / clay #B98E62 · Cairo burgundy #5A1F2A / Downtown grey-blue #8FA0A0 · Alexandria sea blue #2F6F9E / white #E6E0D0 · Nile teal-dark #143634.

Digits: Latin digits only (0–9) everywhere, including prices, timers and counters. Never use the banned ج-ر-ب word. Sample data is labelled «بيانات وهمية · Fake data».

## 3. Art direction v2 (warm, cozy, dense)
- **Shape:** soft, rounded, slightly chunky stylized models. Bevel or round radius 3–7 cm on hero props and 1–3 cm on small props. Smooth normals on rounded parts. The v1 flat-shaded facets are dropped for hero and mid props; small clutter may stay faceted.
- **Light:** golden-hour / early evening. One warm directional sun (#FFC98A, intensity about 1.2 in Godot), warm sky ambient (#FFD9A6) and warm ground bounce (#7A5446). Soft shadows.
- **Lanterns and bulbs:** emissive materials plus additive unshaded glow sprites (billboard quads with a radial gradient). **No swarm of real-time point lights.**
- **Density rule:** no bare floor anywhere. Every 2×2 m cell of visible ground holds at least one prop, decal or texture break (cracks, tiles, puddle, manhole, curb paint).
- **Identity:** tin and enamel signs, copper qidra, ta'meya fryer, baladi bread, mashrabiya, string lights, laundry, AC units, satellite dishes, tuk-tuk, bread bicycle, cats.
- **The three.js renders are blockouts** of composition, lighting and density, not final quality. Final quality comes from the ready-made and image-to-3D assets in section 9, unified by the style rule in 9.6.

## 4. Materials (Godot 4 StandardMaterial3D)
| Surface | albedo | roughness | metallic | notes |
|---|---|---|---|---|
| Plaster / walls | palette atlas | 0.80 | 0 | subtle gradient in atlas, AO baked |
| Wood | palette atlas | 0.70 | 0 | |
| Painted tin / enamel signs | palette atlas | 0.45 | 0.10 | slight clear wear in texture |
| Copper qidra | #B5703A | 0.40 | 0.60 | |
| Steel / fryer | #9AA1A3 | 0.45 | 0.50 | |
| Plastic stools | palette | 0.50 | 0 | |
| Fabric awnings | palette, stripes in atlas | 0.90 | 0 | cull disabled (two-sided) |
| Water (Nile / sea) | #4E86A8 | 0.20 | 0 | unshaded optional, scrolling normal off on low tier |
| Emissive bulbs / lantern glass | #FFD98A | 0.30 | 0 | emission #FFB347, energy 1.5–2.5 |
| Ground decals | decal texture | 0.90 | 0 | Decal nodes or transparent quads at y +0.01 |

- **Texture approach:** one shared 1024×1024 gradient/palette atlas for all props (KayKit-style). Each face's UVs point at a colour swatch, so recolouring means moving UVs or swapping the atlas.
- Baked AO goes in a second channel: vertex colour alpha or a 1024 AO atlas for hero props. Multiply it in the shader (`ao` via vertex colour) if no lightmap.
- Vertex colour is used for tint variation on repeated clutter.

## 5. Lighting
- 1 DirectionalLight3D (warm) with shadows on, max distance about 40 m, 2 splits on mobile.
- Ambient: sky colour or a flat ambient, warm. No SSAO on mid-range Android; use baked AO instead.
- Optional baked LightmapGI for static street and buildings (low quality, 1024–2048). Dynamic characters get vertex AO only.
- **Lantern light budget:** 0 real-time omni lights by default. At most 1–2 omni lights near the cart/counter on high tier only. Every other lantern = emissive + glow sprite. Glow sprites: max 40 on screen, additive, no depth write.
- Glow/bloom: off by default on mobile. Fake the glow with sprites.

## 6. Camera
- Perspective, tilt (elevation) 50°, azimuth 22°, FOV 36 vertical in portrait, so both street edges fit.
- Target around the counter (-0.2, 0.6, -1.0). Distance about 27 for street stages and about 31 for Nile/sea stages (target z -5) to bring the background in.
- Keep the play area (stations, conveyor, queue, player) inside the central 70% of the width. HUD safe zones: top 260 px, bottom 300 px.

## 7. Evolution system: 16 stages, 6 generations
Board: 09-evolution-6-generations.png. The plot stays the same: stations, conveyor behind machines, queue and player keep their positions in every generation, so the player always knows where things are. Street neighbours and vehicles stay, so the street never empties.

| Gen | Name | Stages | Facade module | Signage tier | Seating | Floor | Lighting | Decor density |
|---|---|---|---|---|---|---|---|---|
| 1 | عربية فول | 1 | Ful cart with striped awning, copper qidras | Small tin plate on the cart front | 1 plastic table + stools + umbrella | Cracked asphalt | Street lamp + 1 string | Low–medium |
| 2 | كشك / محل شعبي | 2–3 | + 1-storey kiosk/shop shell behind the cart, wider red awning, wooden door | Medium tin sign «المحل الشعبي» | 2 plastic tables | + red/white tiles in front of counter | + 2 lanterns | Medium |
| 3 | مطعم الحي | 4–5 | Wider facade with wooden shutters, teal awning | Medium–large sign «مطعم الحي» / neon for stage 5 | Wooden tables and chairs replace plastic | Green/white tiles | + extra string lights, facade lanterns | Medium–high |
| 4 | المطعم الكبير | 6–7 | 2-storey building with balcony, full-width awning | Large red sign | More wooden tables, family seating, terrace | Blue/white tiles | + strings across street | High: hedges, small fountain |
| 5 | السلسلة الفاخرة على النيل | 8–10 | Light facade with gold trim, gold arches on the upper floor, rooftop rail | Large dark sign with gold lettering | Lounge sofas + wood tables | Cream/gold tiles | More brass lanterns, gold accents | Highest: palms, fountain, hedges |
| 6 | فروع المدن | 11–16 | Gen 5 shell swapped per city: Minya mashrabiya + corniche; Cairo Islamic arches + mashrabiya + Downtown balconies; Alexandria white/blue seafront + tram | City subtitle on the sign (e.g. «فرع خان الخليلي») | Sofas, wooden benches (Minya mastaba) | City tile accent | Hanging fanous (Cairo), sea light (Alex) | Highest + landmarks |

Transitions between generations:
- **Kept:** stations and their positions, conveyors, queue rail, player path, neighbouring street life.
- **Added:** facade module, bigger sign, seating upgrades, floor tiles, lights, decor.
- **Swapped:** cart awning → shop awning → full-width awning; plastic → wood → sofa; sign tier.
- Stage unlock inside a generation changes props and decor; a new generation swaps the facade module. Suggested transition: a short 1.2 s "renovation" reveal (scaffold cloth drops) with the stage-complete popup.

Stage list and generation mapping:
| # | Stage | Gen |
|---|---|---|
| 1 | عربية الفول | 1 |
| 2 | الكشك | 2 |
| 3 | المحل الصغير | 2 |
| 4 | محل الحي | 3 |
| 5 | المطعم الشعبي | 3 |
| 6 | المطعم الكبير | 4 |
| 7 | فرع وسط البلد | 4 |
| 8 | فرع مصر الجديدة | 5 |
| 9 | فرع المعادي | 5 |
| 10 | السلسلة على النيل | 5 |
| 11 | المنيا · كورنيش النيل (feluccas, corniche) | 6 |
| 12 | المنيا · سوق المشربية (Upper-Egypt mashrabiya, market tents) | 6 |
| 13 | القاهرة · خان الخليلي (Islamic arches, lanterns) | 6 |
| 14 | القاهرة · بلكونات وسط البلد (Downtown balconies) | 6 |
| 15 | إسكندرية · الكورنيش والترام (tram, seafront) | 6 |
| 16 | إسكندرية · سوق السمك (fish market, harbour) | 6 |

Per-stage top-down layouts, prop lists with counts and tri budgets, accent colours and unlock order: 20-stage-layouts-16.png.

## 8. Modular prop kit and tri budgets
| Prop | Tris (budget) | Repeated? |
|---|---|---|
| Ful cart (hero) | 1,800 | no |
| Copper qidra | 450 | few |
| Ta'meya fryer | 900 | no |
| Bread rack | 500 | no |
| Salad / pickle station | 600 | no |
| Tea stand | 700 | no |
| Conveyor segment 1 m | 350 | yes (MultiMesh) |
| Queue stanchion + rope | 120 per post | yes |
| Plastic table / stool | 250 / 120 | yes |
| Wooden table / chair | 350 / 220 | yes |
| Sofa | 700 | few |
| Umbrella | 300 | few |
| Tin planter with plant | 300 | yes |
| Crate / sack / barrel | 80 / 150 / 180 | yes |
| Facade module 1 storey | 1,200 | few |
| Facade 2 storeys | 2,500 | no |
| Balcony / shutter window | 250 / 120 | yes |
| Mashrabiya panel | 300 | yes |
| Islamic arch | 800 | few |
| Koshk / juice / barber shop | 1,500 each | no |
| Lantern (fanous) | 350 | yes |
| String light bulb | 40 (or sprite) | yes |
| AC unit / satellite dish | 200 / 180 | yes |
| Tuk-tuk / bread bicycle / scooter | 1,800 / 1,200 / 1,200 | no |
| Felucca | 1,200 | few |
| Tram | 2,500 | no |
| Palm | 600 | few |
| Cat | 400 | few |
| Character (seller, customer) | 2,500–3,500 incl. outfit | few |

## 9. Real 3D assets (no Blender, no custom modelling)
Constraint from the project lead: **no Blender and no custom modelling.** Sources are free ready-made packs plus AI image-to-3D on free tiers. Licences were checked on the web on 15 Dec 2026.

### 9.1 Free packs (verified)
| Pack | URL | Licence | Attribution | Notes |
|---|---|---|---|---|
| KayKit · Restaurant Bits (1.0) | https://kaylousberg.itch.io/restaurant-bits · mirror https://github.com/KayKit-Game-Assets/KayKit-Restaurant-Bits-1.0 | CC0 1.0 (LICENSE.txt) | No (optional) | 140+ models, single 1024 gradient atlas, OBJ/FBX/glTF. Kitchen counters, stoves, pots, pans, crates of vegetables, tables, chairs, stools, fridge, menu board. |
| Kenney · Food Kit | https://kenney.nl/assets/food-kit | CC0 | No | 200 food/kitchen assets |
| Kenney · Furniture Kit | https://kenney.nl/assets/furniture-kit | CC0 | No | 140 furniture assets |
| Kenney · City Kit (Commercial / Suburban), Car Kit, Nature Kit | https://kenney.nl/assets | CC0 (Kenney assets are CC0) | No | Buildings, cars, plants. Confirm each pack page when downloading. |
| Quaternius | https://quaternius.com | CC0 or QAL (QAL only forbids reselling the assets) | No | FAQ: free for commercial use without attribution. Good for characters, animals (cat), street props. |
| Poly Pizza | https://poly.pizza | **Per model: CC0 1.0 or CC-BY 3.0** | **Yes for CC-BY models** | Checked examples: "Cat" by Quaternius = CC0; "Hanging Lantern" by Kay Lousberg = CC0; "Air Conditioner" by Quaternius = CC0; "Street Light" by Quaternius = CC0; "Bicycle" by Poly by Google = CC-BY 3.0; "Palm tree" by Poly by Google = CC-BY 3.0; "Sailboat" by Poly by Google = CC-BY 3.0; "Popcorn Cart" by Don Carson = CC-BY 3.0. Record the licence shown on each model page at download time. |

Attribution file: keep `CREDITS.txt` in the build listing every CC-BY model (title, author, link, licence) and Meshy if used. Show it in Settings → «الحقوق».

### 9.2 AI image-to-3D (free tiers), for Egyptian-specific props
| Tool | Free tier (verified) | Output licence / commercial use | Risk |
|---|---|---|---|
| Meshy | Free plan: 100 credits per month (reset on the 1st, 00:00 UTC). **10 downloads per month, and only untextured models generated with Meshy 6 Lite.** Textured models and newer models can't be downloaded on Free. | Free-plan models are **CC BY 4.0**: commercial use allowed **with credit to Meshy**. Paid plans own the assets with no attribution. | Medium: attribution required; only untextured meshes on Free, so colour must come from our palette atlas; 10 downloads a month. |
| Tripo | Free plan: 200 credits per month. 3D export on Free is limited to the H2.5 model version. | Tripo's pricing page (15 Oct 2026) says Free commercial use is "with attribution" but IP belongs to Tripo. Tripo's commercial-use help page says Tripo retains all rights to free users' outputs and commercial use is not granted. **The two pages conflict.** | **High: do not ship Tripo free-tier models in a commercial game until the owner confirms terms or a paid plan is used.** |

Recommendation: use Meshy Free for the Egyptian hero props (untextured → recolour with our atlas), credit Meshy, and treat Tripo Free as not cleared for commercial use. Paid tiers remove attribution.

### 9.3 Image-to-3D pipeline (no Blender)
1. **Reference image:** make one clean image per prop: 3/4 view, plain light background, our palette, rounded cozy style, no text on the object (text is added later as a sign texture). Use our own render from `src/` as the reference (e.g. the cart, qidra, fryer from 03-world-stage01.png, cropped), so the result matches our art direction and we own the input.
2. **Prompt (example, ful cart):** "stylized cozy cartoon 3D Egyptian ful cart, rounded chunky shapes, teal painted tin body with cream band, two copper bean pots on top, red and cream striped awning, small wheels, hand-painted look, no text, plain background".
3. **Generate** with image-to-3D, download GLB (Meshy Free: untextured).
4. **Decimate to the tri budget** without Blender. Options:
   - The generator's own low-poly / remesh option if it is available on the tier used.
   - `gltf-transform` CLI (`npx @gltf-transform/cli simplify in.glb out.glb --ratio 0.3 --error 0.01`), which uses meshoptimizer.
   - `gltfpack` (meshoptimizer) `-si 0.3`.
   - If a mesh needs real cleanup (holes, floating bits, flipped normals), flag it: the no-Blender options are mesh repair in the generator, or the free online editor at https://three.js.org/editor (basic transforms, material and deletion only). Otherwise ask the owner before any manual modelling.
5. **Recolour to our palette atlas in Godot:** import the GLB, assign one shared StandardMaterial3D with our 1024 palette atlas, and map each surface to a swatch. For untextured meshes, use per-surface materials with palette colours (split by loose parts if the GLB has them). No texture painting needed.
6. **glTF import settings in Godot 4:** Advanced Import dialog → meshes: generate LODs on, generate shadow meshes on, light baking = Static for props / Disabled for characters; compression off for small props; materials: extract none, override with the shared atlas material via a post-import script (`_subresources` or an EditorScenePostImport script that swaps materials). Scale: 1 unit = 1 m; check the pivot is at the bottom centre.
7. Name and store per section 12.

### 9.4 Signs
Hand-painted Arabic text is a **texture or decal on a simple quad or thin box**, never modelled letters. Make the textures from the existing canvas sign renderer (`lib.js signTexture`, Lalezar font, correct RTL shaping) exported to PNG, 512×256 or 1024×256. Never mirror the texture. Signs: «ملك الفول», «فول وطعمية», «كشك أبو علي», «عصير القصب», «حلاق», «مكوجي», city subtitles.

### 9.5 PROP → SOURCE table
| Prop | Stages | Source | Asset name / prompt | Licence | Attribution | Tri budget |
|---|---|---|---|---|---|---|
| Ful cart | 1–16 (counter) | Meshy image-to-3D (ref: our cart render) | "stylized cozy Egyptian ful cart, teal tin body, copper pots, striped awning, no text" | CC BY 4.0 (Free) | Yes (Meshy) | 1,800 |
| Copper qidra | 1–16 | Meshy image-to-3D | "rounded copper Egyptian ful pot with lid, cozy stylized" | CC BY 4.0 | Yes | 450 |
| Ta'meya fryer | 2–16 | Meshy image-to-3D | "street taameya deep fryer, round pan on gas burner, stylized cozy" | CC BY 4.0 | Yes | 900 |
| Bread rack / baladi bread | 1–16 | KayKit Restaurant Bits + Kenney Food Kit | crate_buns / bread pieces | CC0 | No | 500 |
| Pots, pans, stove | 1–16 | KayKit Restaurant Bits | pot_A, pot_large, pan_A, stove_single, stove_multi | CC0 | No | 300–700 |
| Kitchen counter | 3–16 | KayKit Restaurant Bits | kitchencounter_straight_A | CC0 | No | 400 |
| Salad / pickle jars | 1–16 | KayKit Restaurant Bits | jar_A_large, jar_B_medium, bowl | CC0 | No | 200 |
| Crates of vegetables | 1–16 | KayKit Restaurant Bits | crate, crate_tomatoes, crate_onions, crate_potatoes | CC0 | No | 80–250 |
| Tables / chairs / stools | 1–16 | KayKit Restaurant Bits + Kenney Furniture Kit | table_round_A, chair_A, chair_stool | CC0 | No | 120–350 |
| Sofa (Gen 5–6) | 8–16 | Kenney Furniture Kit | lounge sofa (pick from pack) | CC0 | No | 700 |
| Fridge / menu board | 4–16 | KayKit Restaurant Bits | fridge_A, menu | CC0 | No | 300 |
| Conveyor | 1–16 | Meshy image-to-3D or KayKit counter + belt texture | "short stylized conveyor belt segment, rounded rollers" | CC BY 4.0 if Meshy / CC0 | Yes if Meshy | 350 per segment |
| Queue stanchions + rope | 1–16 | Meshy image-to-3D | "brass queue stanchion with red velvet rope, stylized" | CC BY 4.0 | Yes | 120 per post |
| Signs (all) | 1–16 | Texture on quad (canvas PNG) | sign textures, section 9.4 | Own | No | 2 per sign |
| Mashrabiya panel | 11–13, Gen 6 | Meshy image-to-3D | "Egyptian mashrabiya wooden lattice window panel, warm brown wood, stylized" | CC BY 4.0 | Yes | 300 |
| Islamic arch | 13, Gen 5–6 | Meshy image-to-3D | "pointed Islamic stone arch, sandstone, stylized cozy" | CC BY 4.0 | Yes | 800 |
| Fanous lantern | 3–16 | Poly Pizza | "Hanging Lantern" by Kay Lousberg (/m/3jzk3YShv1) | CC0 1.0 | No | 350 |
| Koshk, juice shop, barber, ironing man | 1–16 street | Meshy image-to-3D | "Egyptian street kiosk / sugarcane juice shop / barber shop front, stylized cozy, no text" | CC BY 4.0 | Yes | 1,500 each |
| Facades / buildings | 1–16 | Kenney City Kit + recolour | building modules | CC0 | No | 1,200–2,500 |
| Balcony, shutters, AC, dishes | 1–16 | Poly Pizza / Quaternius | "Air Conditioner" by Quaternius (/m/0MdE89Ijtt) | CC0 | No | 120–250 |
| Street lamp | 1–16 | Poly Pizza | "Street Light" by Quaternius (/m/0lxF8Dl1jU) | CC0 1.0 | No | 250 |
| Tin planter / plants | 1–16 | Poly Pizza / Kenney Nature Kit | potted plant; tin can from Meshy if needed | CC-BY 3.0 for some Poly Pizza plants (e.g. Poly by Google) | Check per model | 300 |
| Tuk-tuk | 1–16 | Meshy image-to-3D | "Egyptian tuk-tuk three-wheeler, rounded stylized cozy" | CC BY 4.0 | Yes | 1,800 |
| Bicycle (bread tray) | 1–16 | Poly Pizza | "Bicycle" by Poly by Google (/m/0Lk0xuhWE3b) | CC-BY 3.0 | **Yes** | 1,200 |
| Scooter | 1–10 | Poly Pizza | "Scooter" by MiniPoly (/m/3vLV1QtLFP) | CC-BY 3.0 | **Yes** | 1,200 |
| Cat | 1–16 | Poly Pizza | "Cat" by Quaternius (/m/2f54vbV0In) | CC0 1.0 | No | 400 |
| Palm | 10, 11, 15 | Poly Pizza / Kenney Nature Kit | "Palm tree" by Poly by Google (/m/0wynxxLgrpX) | CC-BY 3.0 | **Yes** | 600 |
| Felucca (Nile sailboat) | 10, 11 | Meshy image-to-3D (Poly Pizza sailboats are generic) | "Egyptian felucca wooden sailboat with tall triangular lateen sail, stylized" | CC BY 4.0 | Yes | 1,200 |
| Alexandria tram | 15 | Meshy image-to-3D | "Alexandria vintage tram, blue and cream, rounded stylized" | CC BY 4.0 | Yes | 2,500 |
| Fish cart | 15, 16 | Meshy image-to-3D | "Egyptian fish cart with ice and fish, blue wood, stylized" | CC BY 4.0 | Yes | 900 |
| Fountain | 6–16 | Meshy image-to-3D | "small round stone fountain, stylized cozy" | CC BY 4.0 | Yes | 700 |
| Corniche railing | 10, 11, 15 | Kenney / simple boxes in Godot (CSGBox3D) | — | CC0 / own | No | 300 |
| Nile / sea water | 10, 11, 15, 16 | Plane + shader | — | Own | No | 2 |
| Characters (seller, customers) | 1–16 | Quaternius character packs (CC0) as base; outfits via Meshy only if needed | Quaternius characters | CC0 | No | 2,500–3,500 |
| Outfit pieces (galabeya, apron, taqiyah, vest) | skins | Meshy image-to-3D on the base body, or material swaps on Quaternius body | "Egyptian galabeya outfit, stylized" | CC BY 4.0 if Meshy | Yes if Meshy | +300–600 each |

Asset names from Poly Pizza link to model pages of the form https://poly.pizza/m/<id>. Pack asset names for Kenney sofas and similar must be confirmed inside the downloaded pack, because the pack contents were not listed online.

### 9.6 Style-unifying rule (mixed packs look cohesive)
1. **One atlas:** every asset uses the shared 1024 palette/gradient atlas with our palette (section 2). Replace pack textures with ours; never keep pack colours that fall outside the palette.
2. **Same bevel:** rounded edges, radius 3–7 cm on hero props. Pick pack models that are already rounded; decimate only, don't remodel.
3. **Same roughness:** matte 0.6–0.8 for wood/plaster/cloth, 0.4–0.5 for metal, per section 4.
4. **Same scale and proportions:** chunky proportions, 1 unit = 1 m; characters about 1.7 m.
5. **Same AO:** baked/vertex AO on everything, same strength.
6. **Same lighting:** one warm sun + warm ambient for all.
7. Meshy outputs are untextured on Free, which helps: they get our atlas directly.

## 10. UI components
Base 1080×1920. Minimum touch target 96 px.

### 10.1 HUD (10-ui-hud.png)
| Element | Position | Size | Style |
|---|---|---|---|
| Stage chip «1 عربية الفول» + small «ملك الفول» | top-left, 40/56 | h 96 | teal tin plate |
| Level pill (badge, xp bar, 620 / 1,000) | top-left, 40/176 | h 64 | cream pill |
| Wallet (coin + 1,250) | top-right, 40/56 | h 104 | cream tin plate |
| **Menu button (☰)** | top-right, 40/184 under the wallet | 104×104 | cream icon button; opens the pause sheet |
| Side buttons مهام / الفروع / اللبس | right, from y 320 | 132×140 | cream plates |
| Upgrade button ترقيات | bottom-right | 184×184 | gold |
| Joystick | bottom-left | 200 | |

The settings gear moved into the pause sheet and the main menu, so the in-game top corner holds one menu button.

### 10.2 Main menu, reset confirm, pause (16-ui-menus.png)
**Save detection at launch**
- On boot, load `user://save.json` (or the existing save slot). A save **exists** only if the file is present, parses, has the current or an older `version` that migrates, and has `progress_started = true` (first action done or any coins earned). A missing, corrupt or empty file = **no save**. If corrupt, keep a backup copy `save.bak.json`, treat as no save, and don't show an error popup on the menu.
- Detection runs behind the splash/logo, so the menu appears with the right buttons already; buttons never pop in late.

**Main menu states**
| State | Buttons | Notes |
|---|---|---|
| Save exists | «كمل» primary (gold, 700×136) at y 1180; «لعبة جديدة» secondary (teal) at y 1340 | Line under: «آخر حفظ: المرحلة 6 · المطعم الكبير» + coins |
| No save | «لعبة جديدة» only, **primary** (gold) at y 1260 | «كمل» is not shown at all (not disabled) |
| Both | Settings entry: small gear icon button 112×112 top-left + label «الإعدادات» | Opens settings (sound, music, credits) |

Backdrop: dense rendered street/cart scene (stage 1 v2 render), dark gradient at top and bottom for contrast. Logo «ملك الفول» tin plate placeholder at y 250, marked LOGO PLACEHOLDER, to be replaced by the Senior Graphic Designer's logo.

**Flows**
- «كمل» → load save → gameplay in the saved stage. If an offline-earnings popup is due, show it after loading.
- «لعبة جديدة», no save → start stage 1 → naming screen («سمّي المحل») if no name yet.
- «لعبة جديدة», save exists → **reset confirm dialog**:
  - Modal 880×960 over a dimmed menu (66% dark).
  - Header «لعبة جديدة؟», warning triangle, title «هيتمسح تقدمك كله», body «لو بدأت لعبة جديدة، المراحل والترقيات والفلوس واللبس اللي فتحته هيتمسحوا ومش هتقدر ترجعهم.»
  - Card «الحفظ الحالي» showing stage and coins, so the player sees what will be lost.
  - Destructive button «امسح وابدأ من جديد» (red, top), cancel «إلغاء» (ghost, below). Cancel is the safe default; tapping outside or Android Back = cancel.
  - Confirm → delete save (keep settings such as sound) → new game at stage 1 → write a fresh save immediately.

**In-game menu button and pause sheet**
- The ☰ button at the top-right opens a bottom sheet (920 wide, 960 tall) and pauses gameplay (timers, customers, conveyors freeze; no punishing timers anyway).
- Sheet contents: title «إيقاف مؤقت», primary «كمّل اللعب», toggles «الصوت» and «الموسيقى», secondary «القائمة الرئيسية» with a home icon, note «تقدمك بيتحفظ قبل الرجوع للقائمة الرئيسية».
- «كمّل اللعب», Back button or swipe down → close and resume.
- «القائمة الرئيسية» → **autosave first**, then go to the main menu. Autosave writes coins, stage, upgrades, workers, decor, outfits, name, xp and timestamp (for offline earnings) to `user://save.json` atomically (write temp file, then rename), and updates `save.bak.json`. If the write fails, stay in the sheet and show a small message «مقدرناش نحفظ، حاول تاني» with «حاول تاني» and «ارجع للقائمة من غير حفظ».
- After returning, the main menu runs save detection again, so «كمل» appears as primary.
- Autosave also runs: every 30 s, on stage complete, on purchase, and on app pause/quit (`NOTIFICATION_APPLICATION_PAUSED`).

### 10.3 Buttons (12-ui-buttons-popups.png)
Height 112 (min 96), radius 28, border 6, bottom lip shadow 10. Pressed: moves down 8, lip becomes 2. Disabled: warm grey, not transparent.
- Primary gold #E0B23A / ink text; secondary teal #1F4F4C / gold text; tertiary cream; destructive red #B8402F / light text.

### 10.4 Upgrade drawer (11-ui-upgrade-drawer.png)
Bottom sheet «الترقيات», tabs المحطات / العمال / الديكور / التوسعة. Cards with thumbnail, name, level pips, price button.
- Available: gold price.
- Can't afford: warm grey price, readable.
- Locked: readable dark text, dashed requirement pill with lock + «يفتح في المرحلة N», lock badge on the thumbnail, thumbnail only slightly desaturated. Fixes the faint locked cards in audit_locked_cards.png.
- Maxed: green «مكتمل».
- «الأرخص» ribbon on the cheapest affordable card.

### 10.5 Popups
Stage complete / new city unlocked, offline earnings «وإنت مش موجود», confirm purchase. Modal cream, teal border 7, header plate.

### 10.6 Skins (13-ui-skins.png) and naming (14-ui-naming.png)
Outfits: galabeya, apron, taqiyah, shirt + vest, etc. States: ملبوس / عندك / selected / locked (silhouette + «يفتح في المرحلة N» or price). Naming: Arabic-friendly field, 18-char limit, suggestion chips, system keyboard.

### 10.7 Comment bubbles (15-ui-comment-bubbles.png)
6 variants: praise, thanks, asking, crowd, waiting, neutral. 36 short friendly lines, e.g. «الفول ده تحفة!», «تسلم إيدك يا معلم», «زحمة أوي النهارده», «فين الطعمية؟». Timing: appear 0.2 s pop, stay 2.0–2.8 s, fade 0.25 s; max 2 on screen; at least 4 s gap per customer; never cover order bubbles or HUD.

### 10.8 9-slice tin plaques
Source plate 96×96, margins 28 px (border + rivets), content padding 20 px.

Fonts: Lalezar (titles, signs), Cairo (UI body, weights 700–900), Inter (Latin digits).

## 11. Performance budget (60+ fps, mid-range Android)
| Item | Budget |
|---|---|
| Draw calls | ≤ 150 per frame |
| Triangles | ≤ 120k visible (stage budgets 48k–115k in the layout board) |
| Repeated props | MultiMeshInstance3D per prop type (bulbs, crates, stools, stanchions, mashrabiya, planters) |
| Materials | 1 shared atlas material per category (opaque, foliage, emissive, decal) → ≤ 8 materials |
| Atlas | 1024×1024 palette atlas (can downscale to 512), ASTC/ETC2 compression |
| Shadows | 1 directional, 2048 shadow map on mid-range |
| Lights | 1 directional + ambient; ≤ 2 omni on high tier; glow via sprites |
| LOD | Godot auto LOD on; distant street props LOD at 50% |
| Culling | Visibility ranges on background clutter; occlusion via simple occluder boxes for buildings |
| Particles | ≤ 200 (steam from qidra/fryer) |

## 12. Asset naming
- Models: `prp_<category>_<name>_<variant>.glb` (e.g. `prp_station_qidra_copper.glb`, `prp_street_tuktuk_green.glb`).
- Modules: `mod_facade_gen<1-6>_<city>.glb`.
- Textures: `tex_atlas_palette_1024.png`, `tex_sign_<name>.png`, `tex_decal_<name>.png`.
- UI: `ui_<component>_<state>.png`, 9-slice `ui_tin_plate_9s.png`.
- Scenes: `stg_<nn>_<name>.tscn`.
- Source and licence record: `assets/CREDITS.txt`.

## 13. Build order for Gemini (after the owner approves)
1. Import pipeline: shared atlas material, post-import material swap, MultiMesh helper.
2. Stage 1 blockout with sourced assets, v2 lighting and lantern sprites; density pass.
3. HUD with menu button, pause sheet, autosave.
4. Main menu (save detection), reset confirm.
5. Upgrade drawer with fixed locked cards; buttons; popups.
6. Evolution modules Gen 2–5 on the same plot.
7. City stages 11–16 (Meshy landmarks).
8. Skins, naming, comment bubbles.
9. Performance pass on a mid-range device.

## 14. Open questions
- Tripo free tier: terms conflict; OK to exclude it and use Meshy Free (CC BY 4.0, credit required)?
- Is attribution in a credits screen acceptable for the owner (Meshy, CC-BY Poly Pizza models)?
- Should the in-game menu button replace the settings gear (as designed), or should both stay?
- Final logo from the Senior Graphic Designer to replace the placeholder.
