extends Control

## Procedural shopping cart icon for the main menu bottom bar.

const UIStyle := preload("res://scripts/ui/ui_style.gd")

@export var icon_color: Color = UIStyle.GOLD


func _draw() -> void:
	var m: float = minf(size.x, size.y)
	if m <= 2.0:
		return
	var c: Vector2 = size * 0.5
	var r: float = m * 0.5
	var col: Color = icon_color
	var w: float = maxf(5.0, r * 0.16)

	# Handle
	draw_line(c + Vector2(-r * 0.94, -r * 0.78), c + Vector2(-r * 0.62, -r * 0.78), col, w, true)
	draw_line(c + Vector2(-r * 0.62, -r * 0.78), c + Vector2(-r * 0.40, r * 0.14), col, w, true)
	# Basket
	var basket := PackedVector2Array([
		c + Vector2(-r * 0.50, -r * 0.48),
		c + Vector2(r * 0.88, -r * 0.48),
		c + Vector2(r * 0.58, r * 0.22),
		c + Vector2(-r * 0.36, r * 0.22),
	])
	draw_colored_polygon(basket, col)
	for i in 2:
		var x: float = c.x + r * (-0.12 + 0.34 * float(i))
		draw_line(Vector2(x, c.y - r * 0.34), Vector2(x + r * 0.07, c.y + r * 0.10), Color(0.28, 0.15, 0.04, 0.55), maxf(4.0, r * 0.12), true)
	# Wheels
	var wheel_l := c + Vector2(-r * 0.24, r * 0.62)
	var wheel_r := c + Vector2(r * 0.50, r * 0.62)
	draw_circle(wheel_l, r * 0.20, col)
	draw_circle(wheel_r, r * 0.20, col)
	draw_circle(wheel_l, r * 0.07, Color(0.28, 0.15, 0.04, 0.85))
	draw_circle(wheel_r, r * 0.07, Color(0.28, 0.15, 0.04, 0.85))
