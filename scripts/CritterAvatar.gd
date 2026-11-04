extends Control
## Code-drawn placeholder raccoon used until the final art pass.

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(96, 96)
	queue_redraw()

func _draw() -> void:
	var center := Vector2(size.x * 0.5, size.y * 0.54)
	var scale_factor: float = min(size.x, size.y) / 96.0
	var fur := Color("#8b6f5a")
	var dark_fur := Color("#493b3b")
	var mask := Color("#d8c0a5")
	var eye := Color("#1d1720")
	draw_circle(center + Vector2(0, 8) * scale_factor, 31 * scale_factor, fur)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-28, -12) * scale_factor,
		center + Vector2(-25, -40) * scale_factor,
		center + Vector2(-7, -27) * scale_factor,
	]), dark_fur)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(28, -12) * scale_factor,
		center + Vector2(25, -40) * scale_factor,
		center + Vector2(7, -27) * scale_factor,
	]), dark_fur)
	draw_circle(center + Vector2(-13, 2) * scale_factor, 13 * scale_factor, mask)
	draw_circle(center + Vector2(13, 2) * scale_factor, 13 * scale_factor, mask)
	draw_circle(center + Vector2(-13, 2) * scale_factor, 4 * scale_factor, eye)
	draw_circle(center + Vector2(13, 2) * scale_factor, 4 * scale_factor, eye)
	draw_circle(center + Vector2(0, 17) * scale_factor, 7 * scale_factor, dark_fur)

