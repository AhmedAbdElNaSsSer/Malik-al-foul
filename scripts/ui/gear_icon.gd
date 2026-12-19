extends Control

## Procedural settings gear icon.

const UIStyle := preload("res://scripts/ui/ui_style.gd")

@export var icon_color: Color = UIStyle.CREAM


func _draw() -> void:
	var m: float = minf(size.x, size.y)
	if m <= 2.0:
		return
	var c: Vector2 = size * 0.5
	var r: float = m * 0.5
	var col: Color = icon_color
	var teeth: int = 8
	var line_w: float = maxf(4.0, r * 0.16)
	for i in teeth:
		var ang: float = TAU * float(i) / float(teeth)
		var dir := Vector2(cos(ang), sin(ang))
		draw_line(c + dir * r * 0.40, c + dir * r * 0.84, col, line_w * 1.6, true)
	draw_arc(c, r * 0.50, 0.0, TAU, 28, col, line_w * 1.9, true)
	draw_arc(c, r * 0.16, 0.0, TAU, 16, col, line_w * 1.1, true)
