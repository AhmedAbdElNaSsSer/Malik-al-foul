# ملك الفول - Phase 1 LIGHT BASE - Interface Contract (orchestrator)

Engine: Godot 4 (GDScript), Android, portrait 1080x1920. Project root: D:\game.
Scope: LIGHT base of the stage 1 (عربية الفول) core loop, ONE regular customer type (الأفندي). Solid and smooth, not over-built.
Loop: drag joystick -> player walks to raw ful source -> carries raw to قدرة الفول (cart) -> station produces ful sandwiches -> sandwiches stack on the player's back -> player walks to the customer -> customer is served automatically -> cash stack drops on the ground -> player walks over cash -> wallet increases -> stand on an unlock pad to pay -> first upgrade (e.g. carry capacity / tool).
No timers, no fail state, no ads. Latin digits only in all UI numbers. Coin icon next to numbers, never the word «جنيه».

## Look (must match designer)
Reference: D:\game\design\ (specs.md, 01-art-direction.png, 02-gameplay-stage1.png, 04-characters.png, 05-hud.png, src\stage.js + src\lib.js = the designer's three.js geometry, src\fonts).
- Low-poly, FLAT shading on every mesh, matte (roughness 0.85-0.95), copper/steel roughness ~0.5 metalness ~0.3, no outlines, no bloom/glow.
- Palette exactly from specs.md section 4.
- Camera: perspective, elevation 50 deg, azimuth 22 deg, vertical FOV 30 deg, stage 1 distance 24, follows the player with light damping (same angle/FOV).
- Characters: seller «بيّاع الفول» (striped taqiyah, cream galabeya, navy apron), customer «الأفندي» (white shirt, red tie, dark trousers, glasses) - see 04-characters.png. Simple primitive-built low-poly is OK if it reads like the sheet; no ugly grey placeholder look.
- HUD per 05-hud.png / specs section 7: wallet top-right (coin + number), stage tag top-left «1 عربية الفول», stack badge «7 / 10», order bubble with quantity badge, pad cost chip, floating «+40», upgrade button bottom-right, drag stick bottom-left only while touching.
- Fonts: Lalezar (Arabic titles), Cairo (Arabic labels), Inter (digits). Arabic text must render shaped and RTL correctly.

## Performance (hard targets)
- Target 120 fps, never below 60 fps on a Samsung Galaxy S23 Ultra (120 Hz).
- project.godot: run/max_fps = 120 (also check OS/display refresh handling), rendering mobile renderer, MSAA 2x max, 1 directional light with shadows (shadow atlas <= 2048), low-cost.
- Budget well under specs: <= 150k tris, <= 120 draw calls. Use MultiMeshInstance3D for repeated small items (raw beans, cash notes) and share materials (2-3 materials).
- No per-frame allocations in hot loops; no physics bodies for collectibles (distance checks instead). The back stack is a procedural spring/wobble, not rigid bodies.

## Ownership (do NOT edit files outside your ownership; if you need a change elsewhere, write it in your STATUS file)
| Worker | Owns |
|---|---|
| A scene/art/camera/project | project.godot, icon.svg, scenes/main.tscn, scripts/main.gd, scenes/world/**, scripts/world/**, assets/** (models, materials, fonts), export_presets.cfg, docs/android-live-sync.md |
| B player | scenes/player/**, scripts/player/** |
| C loop | scenes/loop/**, scripts/loop/** |
| D economy/pads/HUD | scripts/autoload/**, scenes/pads/**, scripts/pads/**, scenes/ui/**, scripts/ui/**, data/** |
Shared read-only: design/**, CONTRACT.md.

## Autoload
- `Game` (res://scripts/autoload/game.gd), owned by D.

## Signals on Game
- cash_changed(total: int)
- stack_changed(kind: String, count: int, capacity: int)   # kind: "raw" or "sandwich"
- order_changed(remaining: int)
- upgrade_changed(id: String, level: int)
- pad_completed(id: String)

## Game API
- Game.cash: int (read)
- Game.add_cash(amount: int)
- Game.try_spend(amount: int) -> bool
- Game.carry_capacity: int   (starts 10)
- Game.player_speed: float  (starts 4.0 units/s)
- Game.collect_radius: float (starts 1.2)
- Game.upgrade_level(id: String) -> int
- Game.upgrade_cost(id: String) -> int
- Game.buy_upgrade(id: String) -> bool
- Game.pad_cost(id: String) -> int
- Game.complete_pad(id: String)
- Game.sandwich_price: int (starts 10)
- Upgrades phase 1: "capacity", "speed", "radius". Pads phase 1: "upgrade_capacity" (first upgrade), optionally "upgrade_speed".

## Scene tree of res://scenes/main.tscn (built by A)
Main (Node3D) [scripts/main.gd]
- World (Node3D)            # A: ground, walls, cart, props, lights
- CameraRig (Node3D) [scripts/world/camera_rig.gd]  # A
  - Camera3D
- Player (instance res://scenes/player/player.tscn)   # B
- Loop (instance res://scenes/loop/loop.tscn)         # C: raw source, station, customer, serve point, cash drops
- Pads (instance res://scenes/pads/pads.tscn)         # D
- UI (instance res://scenes/ui/hud.tscn, CanvasLayer) # D, includes the drag joystick

If an instanced scene is missing when A builds main.tscn, A creates a stub scene at that path ONLY if it does not exist; the owner replaces it later.

## Node/script contracts
Player (B), root CharacterBody3D named Player, group "player":
- methods: get_stack_count(kind: String) -> int, add_to_stack(kind: String, n: int) -> int (returns added), remove_from_stack(kind: String, n: int) -> int (returns removed), get_carry_kind() -> String
- signals: stack_changed(kind, count, capacity)
- reads joystick vector from group "joystick" node method get_vector() -> Vector2 (joystick lives in HUD, D). If no joystick, also support keyboard WASD for desktop testing.
- exposes Marker3D "StackAnchor" behind shoulders at y ~1.02, z ~ -0.36.

Loop (C), root Node3D named Loop:
- RawSource area: player near it picks up raw (adds "raw" to stack).
- Station قدرة on the cart: player near it deposits raw; after short cook time sandwiches appear on the output tray; player near tray picks sandwiches ("sandwich").
- Customer (one type: effendi) at serve point with order bubble (quantity x1-x3). Player near serve point: sandwiches move from stack to customer until order filled; customer drops cash stack worth price * quantity; customer leaves and a new one comes.
- CashDrop: player within collect_radius collects; calls Game.add_cash; floating +N via UI (UI listens to Game.cash_changed or C emits cash_collected(amount, world_pos) on a node in group "loop").

Pads (D): Area3D pads 1.6x1.6 rotated 8 deg, cost chip, fills while player stands on it and pays gradually from Game.cash; on complete applies upgrade and emits Game.pad_completed.

## Status files
Each worker writes D:\game\status\<worker>.md at the end: files created, public API implemented, anything missing, deviations from contract.
Do not run installs, downloads, builds or exports. Do not run git push. Godot is not installed on this PC; do not try to install it.
