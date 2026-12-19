extends Control

## Procedural speaker / volume icon. Shows a red X when muted.

const UIStyle := preload("res://scripts/ui/ui_style.gd")

@export var icon_color: Color = UIStyle.CREAM
@export var muted_color: Color = UIStyle.RED
@export var muted: bool = false:
	set(value):
		if muted != value:
			muted = value
			queue_redraw()


func _draw() -> void:
	var m: float = minf(size.x, size.y)
	if m <= 2.0:
		return
	var c: Vector2 = size * 0.5
	var r: float = m * 0.5
	var col: Color = icon_color

	# Body box + cone
	draw_rect(Rect2(c.x - r * 0.86, c.y - r * 0.26, r * 0.44, r * 0.52), col)
	var cone := PackedVector2Array([
		Vector2(c.x - r * 0.50, c.y - r * 0.26),
		Vector2(c.x - r * 0.10, c.y - r * 0.64),
		Vector2(c.x - r * 0.10, c.y + r * 0.64),
		Vector2(c.x - r * 0.50, c.y + r * 0.26),
	])
	draw_colored_polygon(cone, col)

	if muted:
		var mx: float = c.x + r * 0.44
		var my: float = c.y
		var k: float = r * 0.30
		var w: float = maxf(4.0, r * 0.16)
		draw_line(Vector2(mx - k, my - k), Vector2(mx + k, my + k), muted_color, w, true)
		draw_line(Vector2(mx - k, my + k), Vector2(mx + k, my - k), muted_color, w, true)
	else:
		var w: float = maxf(4.0, r * 0.14)
		for i in 2:
			var rr: float = r * (0.40 + float(i) * 0.28)
			draw_arc(Vector2(c.x - r * 0.10, c.y), rr, -PI / 3.0, PI / 3.0, 14, col, w, true)
