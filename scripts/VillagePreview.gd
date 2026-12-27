class_name VillagePreview
extends Control
## Code-drawn woodland village showing visible progression as the player decorates.
## Each purchased decoration type has a distinct, beautiful visual representation in the hollow.

var decoration_count: int = 0
var owned_decorations: Array = []
var animation_time: float = 0.0
var critter_anim_offset: float = 0.0
var seasonal_decor: String = ""
var prestige_level: int = 0


func set_decoration_count(value: int) -> void:
	decoration_count = value
	queue_redraw()


func set_decorations(owned: Array) -> void:
	owned_decorations = owned.duplicate()
	decoration_count = owned.size()
	queue_redraw()


func set_seasonal_decor(icon: String) -> void:
	seasonal_decor = icon
	queue_redraw()


func set_prestige_level(level: int) -> void:
	prestige_level = level
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 190)
	resized.connect(queue_redraw)
	queue_redraw()

	# Animation timer for living village
	var anim_timer := Timer.new()
	anim_timer.wait_time = 0.05
	anim_timer.autostart = true
	anim_timer.timeout.connect(_on_animation_tick)
	add_child(anim_timer)


func _on_animation_tick() -> void:
	animation_time += 0.05
	critter_anim_offset = sin(animation_time * 2.0) * 3.0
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

	# Cute resident critter standing in the yard (animated!)
	var critter_x := house_x - 18 + critter_anim_offset
	var critter_y := h * 0.77 + sin(animation_time * 3.0) * 1.5
	draw_circle(Vector2(critter_x, critter_y), 11, Color("#8b6f5a"))
	draw_circle(Vector2(critter_x - 4, critter_y - 2), 4, Color("#493b3b"))
	draw_circle(Vector2(critter_x - 5, critter_y - 3), 1.5, Color("#ffffff"))
	draw_circle(Vector2(critter_x + 8, critter_y + 2), 8, Color("#6d523f"))

	# Animated chimney smoke
	var smoke_x := house_x + house_w * 0.77
	var smoke_base_y := house_y - 30
	for i in range(3):
		var smoke_offset := fmod(animation_time * 30.0 + i * 20.0, 60.0)
		var smoke_y := smoke_base_y - smoke_offset
		var smoke_alpha := 1.0 - (smoke_offset / 60.0)
		var smoke_size := 6.0 + smoke_offset * 0.3
		if smoke_y > house_y - 50:
			draw_circle(Vector2(smoke_x + sin(animation_time + i) * 3.0, smoke_y), smoke_size, Color(1, 1, 1, smoke_alpha * 0.35))

	# Seasonal visual indicator (if seasonal event active)
	# This would be set by the main script based on GameState.get_current_seasonal_event()
	if seasonal_decor != "":
		var season_icon_y := h * 0.15
		draw_circle(Vector2(w * 0.5, season_icon_y), 20, Color(1, 1, 1, 0.2))
		var season_label := Label.new()
		season_label.text = seasonal_decor
		season_label.add_theme_font_size_override("font_size", 24)
		# Just draw the icon directly
		if seasonal_decor == "🍂":
			# Autumn leaves falling
			for j in range(5):
				var leaf_x := w * (0.3 + j * 0.1) + sin(animation_time * 2.0 + j) * 10.0
				var leaf_y := h * 0.1 + fmod(animation_time * 50.0 + j * 30.0, h * 0.5)
				draw_circle(Vector2(leaf_x, leaf_y), 4, Color("#d98c73"))
		elif seasonal_decor == "❄️":
			# Snowflakes
			for j in range(8):
				var snow_x := w * (0.1 + j * 0.11) + sin(animation_time + j) * 15.0
				var snow_y := fmod(animation_time * 30.0 + j * 40.0, h)
				draw_circle(Vector2(snow_x, snow_y), 3, Color(1, 1, 1, 0.8))
		elif seasonal_decor == "🌸":
			# Cherry blossoms
			for j in range(6):
				var blossom_x := w * (0.2 + j * 0.13)
				var blossom_y := h * 0.15 + sin(animation_time * 1.5 + j * 1.0) * 5.0
				draw_circle(Vector2(blossom_x, blossom_y), 5, Color("#ffb7c5"))
				draw_circle(Vector2(blossom_x + 4, blossom_y - 2), 4, Color("#ffb7c5"))
				draw_circle(Vector2(blossom_x - 3, blossom_y - 3), 4, Color("#ffb7c5"))

	# Active pet in the yard
	var pet: Dictionary = GameState.get_active_pet()
	if not pet.is_empty():
		var px := w * 0.62
		var py := h * 0.72 + sin(animation_time * 3.0) * 1.5
		draw_circle(Vector2(px, py), 13, Color("#8b6f5a"))
		draw_circle(Vector2(px - 5, py - 3), 5, Color("#493b3b"))
		draw_circle(Vector2(px - 6, py - 4), 2, Color("#ffffff"))

	# Fireflies at night (when many decorations placed)
	if decoration_count >= 4:
		for j in range(3):
			var fly_x := w * (0.2 + j * 0.25) + sin(animation_time * 1.2 + j * 2.0) * 20.0
			var fly_y := h * (0.35 + j * 0.1) + cos(animation_time * 1.5 + j) * 10.0
			var fly_alpha := 0.5 + sin(animation_time * 3.0 + j) * 0.5
			draw_circle(Vector2(fly_x, fly_y), 3, Color("#fff8e9", fly_alpha))

	# Prestige glow effect on cottage
	if prestige_level > 0:
		var prestige_glow := sin(animation_time * 2.0) * 0.15 + 0.85
		draw_rect(Rect2(house_x - 5, house_y - 5, house_w + 10, house_h + 10), Color("#e4b84f", prestige_glow * 0.1))
		# Prestige level indicator - draw stars above house
		for p in range(prestige_level):
			var star_x := house_x + house_w * 0.5 + (p - prestige_level * 0.5) * 14.0
			var star_y := house_y - 15 + sin(animation_time * 2.0 + p) * 3.0
			draw_circle(Vector2(star_x, star_y), 5, Color("#e4b84f", 0.9))
			draw_circle(Vector2(star_x, star_y), 3, Color("#fff8e9", 0.9))
