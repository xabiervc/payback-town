extends Control
## Warm, code-drawn backdrop for the mobile vertical slice.

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = -10
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color("#f8f1df"))
	draw_circle(Vector2(w * 0.84, h * 0.11), 34.0, Color("#f5ca70"))
	for i in range(5):
		var x := w * (0.08 + i * 0.22)
		var y := h * (0.20 + float(i % 2) * 0.045)
		draw_circle(Vector2(x, y), 18.0, Color("#fffaf0"))
		draw_circle(Vector2(x + 20.0, y + 3.0), 14.0, Color("#fffaf0"))
		draw_circle(Vector2(x - 18.0, y + 5.0), 12.0, Color("#fffaf0"))
	var ridge := PackedVector2Array([
		Vector2(0, h * 0.42), Vector2(w * 0.16, h * 0.28), Vector2(w * 0.31, h * 0.40),
		Vector2(w * 0.50, h * 0.25), Vector2(w * 0.70, h * 0.39), Vector2(w * 0.86, h * 0.29), Vector2(w, h * 0.40),
		Vector2(w, h * 0.58), Vector2(0, h * 0.58)
	])
	draw_colored_polygon(ridge, Color("#d9e6c5"))
	draw_rect(Rect2(0, h * 0.58, w, h * 0.42), Color("#b7d69c"))
	for x in range(30, int(w), 95):
		draw_rect(Rect2(x, h * 0.49, 7, 42), Color("#84634c"))
		draw_circle(Vector2(x + 3, h * 0.46), 22, Color("#79a86c"))
		draw_circle(Vector2(x - 12, h * 0.49), 14, Color("#8cba77"))
	var path := PackedVector2Array([
		Vector2(w * 0.44, h), Vector2(w * 0.56, h), Vector2(w * 0.53, h * 0.60), Vector2(w * 0.47, h * 0.60)
	])
	draw_colored_polygon(path, Color("#d9bd8b"))
