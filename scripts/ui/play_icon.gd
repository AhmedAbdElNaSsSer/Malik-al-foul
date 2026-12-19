extends Control

## Procedural play triangle icon with an ink outline.

const UIStyle := preload("res://scripts/ui/ui_style.gd")

@export var icon_color: Color = UIStyle.GOLD
@export var outline_color: Color = UIStyle.INK


func _draw() -> void:
	var m: float = minf(size.x, size.y)
	if m <= 2.0:
		return
	var c: Vector2 = size * 0.5
	var r: float = m * 0.5
	var outer := PackedVector2Array([
		c + Vector2(-r * 0.62, -r * 0.86),
		c + Vector2(r * 0.86, 0.0),
		c + Vector2(-r * 0.62, r * 0.86),
	])
	draw_colored_polygon(outer, outline_color)
	var inner := PackedVector2Array([
		c + Vector2(-r * 0.40, -r * 0.56),
		c + Vector2(r * 0.54, 0.0),
		c + Vector2(-r * 0.40, r * 0.56),
	])
	draw_colored_polygon(inner, icon_color)
