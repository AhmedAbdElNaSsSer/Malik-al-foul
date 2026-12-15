extends Control

## Procedural gold coin icon with rim and ink outline (no external texture needed).

const UIStyle := preload("res://scripts/ui/ui_style.gd")

@export var affordable: bool = true:
	set(value):
		if affordable != value:
			affordable = value
			queue_redraw()


func _draw() -> void:
	var s: Vector2 = size
	var radius: float = minf(s.x, s.y) * 0.46
	if radius <= 1.0:
		return
	var center: Vector2 = s * 0.5

	var main_col: Color = UIStyle.GOLD if affordable else UIStyle.GREY_COIN
	var rim_col: Color = UIStyle.COIN_RIM if affordable else UIStyle.GREY_COIN_RIM
	var inner_col: Color = UIStyle.SIGN_YELLOW if affordable else UIStyle.GREY_COIN_INNER
	var outline_col: Color = UIStyle.INK if affordable else UIStyle.GREY_INK

	# Outer ink ring
	draw_circle(center, radius, outline_col)
	# Outer gold rim
	draw_circle(center, radius * 0.88, main_col)
	# Recessed inner rim
	draw_circle(center, radius * 0.68, rim_col)
	# Inner coin face
	draw_circle(center, radius * 0.58, inner_col)
	# Subtle top-left highlight crescent dot
	draw_circle(center + Vector2(-radius * 0.24, -radius * 0.24), radius * 0.14, Color(1.0, 0.98, 0.88, 0.55 if affordable else 0.25))
