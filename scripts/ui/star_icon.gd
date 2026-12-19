extends Control

## Procedural five-point star icon with an ink outline.

const UIStyle := preload("res://scripts/ui/ui_style.gd")

@export var icon_color: Color = UIStyle.GOLD
@export var outline_color: Color = UIStyle.INK


func _draw() -> void:
	var m: float = minf(size.x, size.y)
	if m <= 2.0:
		return
	var c: Vector2 = size * 0.5
	var r: float = m * 0.46
	var pts := PackedVector2Array()
	for i in 10:
		var ang: float = -PI * 0.5 + float(i) * PI / 5.0
		var rr: float = r if i % 2 == 0 else r * 0.46
		pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, icon_color)
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	draw_polyline(closed, outline_color, maxf(3.0, m * 0.06), true)
