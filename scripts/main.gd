extends Node3D

## Root scene controller for Stage 1 ("ملك الفول").
## Configures high-refresh mobile frame pacing and keep-screen-on behavior,
## and shows the main menu overlay above the live world at boot.

@onready var _main_menu: CanvasLayer = $MainMenu


func _ready() -> void:
	Engine.max_fps = 120
	DisplayServer.screen_set_keep_on(true)
	if _main_menu != null and _main_menu.has_method("open_menu"):
		_main_menu.call_deferred("open_menu")


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if not (event is InputEventKey):
		return
	var key_ev := event as InputEventKey
	if not key_ev.pressed or key_ev.echo:
		return
	var target_stage: int = 0
	match key_ev.keycode:
		KEY_F1:
			target_stage = 1
		KEY_F2:
			target_stage = 2
		KEY_F3:
			target_stage = 4
		KEY_F4:
			target_stage = 6
		KEY_F5:
			target_stage = 8
	if target_stage > 0:
		var game := get_node_or_null("/root/Game")
		if game != null and game.has_method("debug_jump_to_stage"):
			game.call("debug_jump_to_stage", target_stage, 0)
			get_viewport().set_input_as_handled()
