extends Node3D

## Root scene controller for Stage 1 ("ملك الفول").
## Configures high-refresh mobile frame pacing, keep-screen-on behavior,
## and attaches the AppLifecycle node.

const AppLifecycleScript := preload("res://scripts/core/app_lifecycle.gd")

var _app_lifecycle: Node = null


func _ready() -> void:
	Engine.max_fps = 120
	DisplayServer.screen_set_keep_on(true)
	_app_lifecycle = AppLifecycleScript.new()
	_app_lifecycle.name = "AppLifecycle"
	add_child(_app_lifecycle)
	var ui_node := get_node_or_null("UI")
	if ui_node != null and _app_lifecycle.has_method("set_hud"):
		_app_lifecycle.call("set_hud", ui_node)


func get_app_lifecycle() -> Node:
	return _app_lifecycle
