extends Control
## Code-drawn woodland village showing visible progression as the player decorates.
## Each purchased decoration type has a distinct, beautiful visual representation in the hollow.

var decoration_count: int = 0
var owned_decorations: Array = []


func set_decoration_count(value: int) -> void:
	decoration_count = value
	queue_redraw()


func set_decorations(owned: Array) -> void:
	owned_decorations = owned.duplicate()
	decoration_count = owned.size()
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 190)
	resized.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 0 or h <= 0:
		return

	# Sky / gentle horizon
	draw_rect(Rect2(0, 0, w, h * 0.65), Color("#c8e6b8"))
	draw_rect(Rect2(0, h * 0.65, w, h * 0.35), Color("#79af6a"))

	# Distant trees
	for x in range(30, int(w), 80):
		draw_rect(Rect2(x, h * 0.46, 8, 30), Color("#6d4c38"))
		draw_circle(Vector2(x + 4, h * 0.44), 20, Color("#4b8a5d"))

	# Central Cottage (The Player Hollow)
	var house_x := w * 0.42
	var house_w := w * 0.28
	var house_y := h * 0.40
	var house_h := h * 0.32

	# Chimney with smoke
	draw_rect(Rect2(house_x + house_w * 0.70, house_y - 20, 14, 26), Color("#8c4e43"))
	draw_circle(Vector2(house_x + house_w * 0.74, house_y - 26), 6, Color(1, 1, 1, 0.45))
	draw_circle(Vector2(house_x + house_w * 0.78, house_y - 34), 9, Color(1, 1, 1, 0.35))

	# House Body & Roof
	draw_rect(Rect2(house_x, house_y + house_h * 0.35, house_w, house_h * 0.65), Color("#c77f52"))
	var roof_pts := PackedVector2Array([
		Vector2(house_x - 10, house_y + house_h * 0.35),
		Vector2(house_x + house_w * 0.50, house_y),
		Vector2(house_x + house_w + 10, house_y + house_h * 0.35)
	])
	draw_colored_polygon(roof_pts, Color("#8e433b"))

	# Door & Warm Window
	draw_rect(Rect2(house_x + house_w * 0.40, house_y + house_h * 0.58, house_w * 0.22, house_h * 0.42), Color("#5c3629"))
	draw_rect(Rect2(house_x + house_w * 0.12, house_y + house_h * 0.48, house_w * 0.20, house_h * 0.25), Color("#fce492"))
	draw_rect(Rect2(house_x + house_w * 0.12 + 2, house_y + house_h * 0.48 + 2, house_w * 0.20 - 4, house_h * 0.25 - 4), Color("#fff5c0"))

	# Path leading to door
	var path_pts := PackedVector2Array([
		Vector2(house_x + house_w * 0.40, house_y + house_h),
		Vector2(house_x + house_w * 0.62, house_y + house_h),
		Vector2(w * 0.58, h),
		Vector2(w * 0.46, h)
	])
	draw_colored_polygon(path_pts, Color("#d6be8e"))

	# Render specific decorations owned by player (Visible Progression Hook)
	var counts: Dictionary = {}
	for id in owned_decorations:
		counts[id] = counts.get(id, 0) + 1

	# Def 0: Acorn Pile (near door/path)
	if counts.get(0, 0) > 0:
		var pile_x := house_x + house_w + 8
		var pile_y := h * 0.74
		draw_circle(Vector2(pile_x, pile_y), 9, Color("#d99f36"))
		draw_circle(Vector2(pile_x + 12, pile_y + 2), 8, Color("#e6ab3e"))
		draw_circle(Vector2(pile_x + 6, pile_y - 7), 8, Color("#f5be4e"))
		draw_circle(Vector2(pile_x + 6, pile_y - 12), 4, Color("#754b28"))

	# Def 1: Pinecone Fence (along bottom yard boundary)
	if counts.get(1, 0) > 0:
		for post in range(4):
			var fx := w * (0.05 + post * 0.07)
			var fy := h * 0.82
			draw_rect(Rect2(fx, fy - 18, 7, 26), Color("#7a523a"))
			draw_colored_polygon(PackedVector2Array([Vector2(fx, fy - 18), Vector2(fx + 3.5, fy - 24), Vector2(fx + 7, fy - 18)]), Color("#5e3a24"))
		draw_rect(Rect2(w * 0.05, h * 0.82 - 12, w * 0.24, 5), Color("#8f654b"))
		draw_rect(Rect2(w * 0.05, h * 0.82 - 3, w * 0.24, 5), Color("#8f654b"))

	# Def 2: Mud Puddle Trap (right side yard)
	if counts.get(2, 0) > 0:
		var mx := w * 0.76
		var my := h * 0.82
		draw_circle(Vector2(mx, my), 18, Color("#6d4d38"))
		draw_circle(Vector2(mx + 8, my - 2), 14, Color("#5e402d"))
		draw_circle(Vector2(mx - 4, my - 4), 6, Color("#9e7a60"))

	# Def 3: Berry Bush (left side garden)
	if counts.get(3, 0) > 0:
		var bx := w * 0.18
		var by := h * 0.68
		draw_circle(Vector2(bx, by), 22, Color("#3f7c46"))
		draw_circle(Vector2(bx + 14, by + 4), 16, Color("#4e8f56"))
		draw_circle(Vector2(bx - 10, by + 6), 15, Color("#3f7c46"))
		# Red berries
		draw_circle(Vector2(bx - 4, by - 6), 4, Color("#e63946"))
		draw_circle(Vector2(bx + 8, by - 2), 4.5, Color("#e63946"))
		draw_circle(Vector2(bx + 16, by + 8), 4, Color("#c72d39"))
		draw_circle(Vector2(bx - 10, by + 10), 3.5, Color("#e63946"))

	# Def 4: Treehouse Lookout (tall tree with ladder & lookout)
	if counts.get(4, 0) > 0:
		var tx := w * 0.86
		var ty := h * 0.36
		# Tree trunk
		draw_rect(Rect2(tx - 12, ty, 24, h * 0.45), Color("#573826"))
		# Foliage
		draw_circle(Vector2(tx, ty - 8), 34, Color("#3b7548"))
		draw_circle(Vector2(tx + 18, ty - 18), 24, Color("#488b57"))
		draw_circle(Vector2(tx - 16, ty - 22), 22, Color("#33693f"))
		# Cabin on tree
		draw_rect(Rect2(tx - 18, ty + 12, 36, 24), Color("#99583b"))
		draw_colored_polygon(PackedVector2Array([Vector2(tx - 22, ty + 12), Vector2(tx, ty), Vector2(tx + 22, ty + 12)]), Color("#753a29"))
		draw_rect(Rect2(tx - 4, ty + 18, 9, 12), Color("#fce492"))
		# Rope ladder
		for step in range(4):
			draw_rect(Rect2(tx - 8, ty + 38 + step * 8, 16, 2.5), Color("#bda47b"))

	# Def 5: Golden Acorn Statue (pride of the hollow)
	if counts.get(5, 0) > 0:
		var sx := w * 0.33
		var sy := h * 0.75
		# Carved stone pedestal
		draw_rect(Rect2(sx - 16, sy, 32, 20), Color("#8a9399"))
		draw_rect(Rect2(sx - 12, sy - 8, 24, 9), Color("#a1abb3"))
		# Golden statue
		draw_circle(Vector2(sx, sy - 22), 12, Color("#f3b728"))
		draw_circle(Vector2(sx, sy - 30), 6, Color("#c78916"))
		# Golden sparkle rays
		draw_line(Vector2(sx - 18, sy - 22), Vector2(sx - 24, sy - 22), Color("#ffe875"), 2.0)
		draw_line(Vector2(sx + 18, sy - 22), Vector2(sx + 24, sy - 22), Color("#ffe875"), 2.0)
		draw_line(Vector2(sx, sy - 40), Vector2(sx, sy - 46), Color("#ffe875"), 2.0)

	# Cute resident critter standing in the yard
	var critter_x := house_x - 18
	var critter_y := h * 0.77
	draw_circle(Vector2(critter_x, critter_y), 11, Color("#8b6f5a"))
	draw_circle(Vector2(critter_x - 4, critter_y - 2), 4, Color("#493b3b"))
	draw_circle(Vector2(critter_x - 5, critter_y - 3), 1.5, Color("#ffffff"))
	draw_circle(Vector2(critter_x + 8, critter_y + 2), 8, Color("#6d523f"))
