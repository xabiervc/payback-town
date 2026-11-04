extends Control
## Code-drawn woodland village placeholder for the first playable demo.

var decoration_count := 0

func set_decoration_count(value: int) -> void:
	decoration_count = value
	queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 180)
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(0, 0, w, h), Color("#bde0a3"))
	draw_rect(Rect2(0, h * 0.72, w, h * 0.28), Color("#83bb78"))
	for x in range(40, int(w), 130):
		draw_circle(Vector2(x, h * 0.44), 23, Color("#4f9364"))
		draw_rect(Rect2(x - 5, h * 0.44, 10, 42), Color("#76543f"))
	draw_rect(Rect2(w * 0.43, h * 0.43, w * 0.25, h * 0.27), Color("#c77b52"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(w * 0.39, h * 0.43), Vector2(w * 0.55, h * 0.18), Vector2(w * 0.72, h * 0.43)
	]), Color("#8d4f48"))
	draw_rect(Rect2(w * 0.53, h * 0.53, w * 0.07, h * 0.17), Color("#704735"))
	# Cap how many icons are drawn and wrap positions into a fixed 4x3 grid so a
	# long-term village with many decorations never draws icons outside the panel.
	const MAX_DRAWN_DECORATIONS := 12
	for i in range(mini(decoration_count, MAX_DRAWN_DECORATIONS)):
		var pos := Vector2(w * (0.12 + float(i % 4) * 0.12), h * (0.78 - float(i / 4) * 0.16))
		if i % 3 == 0:
			draw_circle(pos, 12, Color("#e4a63c"))
			draw_circle(pos + Vector2(0, -9), 8, Color("#f2c95c"))
		elif i % 3 == 1:
			draw_rect(Rect2(pos - Vector2(16, 5), Vector2(32, 10)), Color("#8c6247"))
		else:
			draw_circle(pos, 14, Color("#6b9d51"))
			draw_circle(pos + Vector2(-7, -5), 7, Color("#e17d67"))

