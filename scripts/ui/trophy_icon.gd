extends Control

## Procedural trophy icon for the main menu bottom bar.

const UIStyle := preload("res://scripts/ui/ui_style.gd")

@export var icon_color: Color = UIStyle.GOLD


func _draw() -> void:
	var m: float = minf(size.x, size.y)
	if m <= 2.0:
		return
	var c: Vector2 = size * 0.5
	var r: float = m * 0.5
	var col: Color = icon_color
	var w: float = maxf(5.0, r * 0.13)

	# Handles
	draw_arc(c + Vector2(-r * 0.50, -r * 0.42), r * 0.26, PI * 0.5, PI * 1.5, 14, col, w, true)
	draw_arc(c + Vector2(r * 0.50, -r * 0.42), r * 0.26, -PI * 0.5, PI * 0.5, 14, col, w, true)
	# Cup bowl
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-r * 0.52, -r * 0.74),
		c + Vector2(r * 0.52, -r * 0.74),
		c + Vector2(r * 0.34, r * 0.02),
		c + Vector2(-r * 0.34, r * 0.02),
	]), col)
	# Rim
	draw_line(c + Vector2(-r * 0.60, -r * 0.76), c + Vector2(r * 0.60, -r * 0.76), col, maxf(6.0, r * 0.17), true)
	# Stem and base
	draw_rect(Rect2(c.x - r * 0.11, c.y + r * 0.0, r * 0.22, r * 0.42), col)
	draw_rect(Rect2(c.x - r * 0.44, c.y + r * 0.38, r * 0.88, r * 0.24), col)
	draw_circle(c + Vector2(-r * 0.16, -r * 0.38), r * 0.08, Color(1, 1, 1, 0.35))
