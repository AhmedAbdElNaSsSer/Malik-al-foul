extends Control

## Procedural faceted purple gem icon (decor tokens counter).

const UIStyle := preload("res://scripts/ui/ui_style.gd")

@export var outline_color: Color = UIStyle.INK


func _draw() -> void:
	var m: float = minf(size.x, size.y)
	if m <= 2.0:
		return
	var c: Vector2 = size * 0.5
	var r: float = m * 0.5

	var top_l := c + Vector2(-r * 0.58, -r * 0.72)
	var top_r := c + Vector2(r * 0.58, -r * 0.72)
	var side_l := c + Vector2(-r * 0.94, -r * 0.16)
	var side_r := c + Vector2(r * 0.94, -r * 0.16)
	var crown_l := c + Vector2(-r * 0.30, -r * 0.10)
	var crown_r := c + Vector2(r * 0.30, -r * 0.10)
	var bottom := c + Vector2(0.0, r * 0.88)

	var outline := PackedVector2Array()
	for p in [top_l, top_r, side_r, bottom, side_l]:
		outline.append(c + (p - c) * 1.12)
	draw_colored_polygon(outline, outline_color)

	var dark := Color("#8A2BB8")
	var mid := Color("#B44BE0")
	var light := Color("#DE8DFF")
	var highlight := Color("#F2C4FF")
	draw_colored_polygon(PackedVector2Array([top_l, top_r, side_r, bottom, side_l]), mid)
	draw_colored_polygon(PackedVector2Array([top_l, top_r, crown_r, crown_l]), highlight)
	draw_colored_polygon(PackedVector2Array([side_l, top_l, crown_l]), light)
	draw_colored_polygon(PackedVector2Array([top_r, side_r, crown_r]), light)
	draw_colored_polygon(PackedVector2Array([side_l, crown_l, bottom]), dark)
	draw_colored_polygon(PackedVector2Array([crown_r, side_r, bottom]), dark)
	draw_line(top_l, side_l, Color(1, 1, 1, 0.35), maxf(2.0, r * 0.05), true)
	draw_line(top_r, top_l, Color(1, 1, 1, 0.35), maxf(2.0, r * 0.05), true)
