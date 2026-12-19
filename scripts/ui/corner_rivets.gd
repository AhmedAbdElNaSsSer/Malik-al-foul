extends Control

## Draws small beveled rivets on the corners (and optional side centers) of a frame control.

@export var rivet_color: Color = Color("#F7E6BC")
@export var outline_color: Color = Color("#3A2113")
@export var inset: float = 26.0
@export var radius: float = 8.0
@export var side_mids: bool = true


func _draw() -> void:
	var s: Vector2 = size
	if s.x < 24.0 or s.y < 24.0:
		return
	var pts: Array[Vector2] = [
		Vector2(inset, inset),
		Vector2(s.x - inset, inset),
		Vector2(inset, s.y - inset),
		Vector2(s.x - inset, s.y - inset),
	]
	if side_mids:
		pts.append(Vector2(inset, s.y * 0.5))
		pts.append(Vector2(s.x - inset, s.y * 0.5))
	for p in pts:
		draw_circle(p, radius + 3.0, outline_color)
		draw_circle(p, radius, rivet_color)
		draw_circle(p + Vector2(-radius * 0.3, -radius * 0.3), radius * 0.35, Color(1.0, 1.0, 1.0, 0.65))
