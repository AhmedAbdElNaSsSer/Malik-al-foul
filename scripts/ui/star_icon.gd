extends Control

## Procedural five-point star icon with an ink outline and optional glint sparkles.

const UIStyle := preload("res://scripts/ui/ui_style.gd")

@export var icon_color: Color = UIStyle.GOLD
@export var outline_color: Color = UIStyle.INK
@export var sparkle_color: Color = Color("#FFF8DC")
@export var sparkles: bool = false


func _draw() -> void:
	var m: float = minf(size.x, size.y)
	if m <= 2.0:
		return
	var c: Vector2 = size * 0.5
	var r: float = m * 0.44
	var pts := PackedVector2Array()
	for i in 10:
		var ang: float = -PI * 0.5 + float(i) * PI / 5.0
		var rr: float = r if i % 2 == 0 else r * 0.46
		pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, icon_color)
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	draw_polyline(closed, outline_color, maxf(3.5, m * 0.085), true)
	if sparkles:
		_draw_sparkle(c + Vector2(r * 1.02, -r * 0.92), r * 0.30, sparkle_color)
		_draw_sparkle(c + Vector2(-r * 1.02, r * 0.78), r * 0.22, sparkle_color)


func _draw_sparkle(center: Vector2, length: float, color: Color) -> void:
	var pts := PackedVector2Array([
		center + Vector2(0.0, -length),
		center + Vector2(length * 0.26, -length * 0.26),
		center + Vector2(length, 0.0),
		center + Vector2(length * 0.26, length * 0.26),
		center + Vector2(0.0, length),
		center + Vector2(-length * 0.26, length * 0.26),
		center + Vector2(-length, 0.0),
		center + Vector2(-length * 0.26, -length * 0.26),
	])
	draw_colored_polygon(pts, color)
