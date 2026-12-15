extends Node3D

## Root scene controller for Stage 1 ("ملك الفول").
## Configures high-refresh mobile frame pacing and keep-screen-on behavior.


func _ready() -> void:
	Engine.max_fps = 120
	DisplayServer.screen_set_keep_on(true)
