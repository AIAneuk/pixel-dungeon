extends Node2D
## Level: a stretch of dark forest the hero walks through, left to right.
##
## Each level is grown from the run's seed: a winding, mossy cobblestone
## road through dense woods, with ruined clearings where monsters wait. Clear them all and the
## waystone at the far end wakes up and takes you to the next level.
## The last level of the set is a big clearing with the boss.

const TILE := 16
const WIDTH := 96
const HEIGHT := 24
const BOSS_WIDTH := 52

enum { FOREST, GRASS, PATH }

var grid: Array = []  # grid[y][x]
var width := WIDTH
var height := HEIGHT
var is_boss_level := false
var hero_start := Vector2.ZERO
var exit_point := Vector2.ZERO
var path_points: Array = []  # along the middle of the path, left to right
var clearings: Array = []  # centres of the clearings (pixels)
var campfire_points: Array = []
var glow_points: Array = []  # [position, colour]: mushrooms and runes, drawn above the dark
var decor: Array = []  # [kind, position]
var rng := RandomNumberGenerator.new()


func build(seed_value: int, boss: bool) -> void:
	rng.seed = seed_value
	is_boss_level = boss
	width = BOSS_WIDTH if boss else WIDTH
	grid = []
	for y in height:
		var row := []
		row.resize(width)
		row.fill(FOREST)
		grid.append(row)

	if boss:
		_carve_boss_level()
	else:
		_carve_path_level()
	_place_decor()
	_build_walls()
	queue_redraw()


func size_px() -> Vector2:
	return Vector2(width * TILE, height * TILE)


func _carve_path_level() -> void:
	var cy := float(height) / 2.0
	var centres := []
	for x in range(1, width - 1):
		if x % 3 == 0:
			cy = clampf(cy + rng.randi_range(-1, 1), 7.0, height - 8.0)
		centres.append(cy)
		var half := 3 if rng.randf() < 0.7 else 4
		for y in range(int(cy) - half, int(cy) + half + 1):
			_put(x, y, GRASS)
		# An old cobblestone road down the middle, broken at the edges.
		for y in range(int(cy) - 1, int(cy) + 2):
			var edge := y != int(cy)
			if not edge or rng.randf() > 0.18:
				_put(x, y, PATH)
		if x % 2 == 0:
			path_points.append(_px(x, int(cy)))
	# Three clearings where monsters wait, plus a small one at each end.
	for cx in [24, 48, 72]:
		var c_y: int = int(centres[cx - 1])
		var r := rng.randi_range(6, 7)
		_carve_circle(cx, c_y, r)
		clearings.append(_px(cx, c_y))
	_carve_circle(4, int(centres[3]), 4)
	_carve_circle(width - 5, int(centres[width - 6]), 4)
	hero_start = _px(4, int(centres[3]))
	exit_point = _px(width - 5, int(centres[width - 6]))
	# A campfire in the middle clearing, slightly off-centre.
	campfire_points.append(clearings[1] + Vector2(0, -48))


func _carve_boss_level() -> void:
	var cy := height / 2
	for x in range(1, 27):
		for y in range(cy - 3, cy + 4):
			_put(x, y, GRASS)
		for y in range(cy - 1, cy + 2):
			_put(x, y, PATH)
		if x % 2 == 0:
			path_points.append(_px(x, cy))
	_carve_circle(32, cy, 10)
	clearings.append(_px(34, cy))
	path_points.append(_px(32, cy))
	hero_start = _px(3, cy)
	exit_point = _px(32, cy)
	campfire_points.append(_px(14, cy - 3))
	# The sanctum: a ring of broken pillars around the boss's clearing.
	for i in 10:
		var a := TAU * i / 10.0
		var p := _px(32, cy) + Vector2(cos(a) * 150.0, sin(a) * 118.0)
		if p.x > _px(24, cy).x:
			decor.append(["pillar_a" if i % 2 == 0 else "pillar_b", p])


func _carve_circle(cx: int, cy: int, r: int) -> void:
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r - 2, cx + r + 3):
			# Slightly wide ovals with ragged edges look more natural.
			var dx := (x - cx) / 1.2
			var dy := y - cy
			if dx * dx + dy * dy <= r * r - rng.randf_range(0, r):
				if get_tile(x, y) == FOREST:
					_put(x, y, GRASS)


func _place_decor() -> void:
	# Ruins and graves in the clearings, away from the middle where you fight.
	if not is_boss_level:
		var ruin_kinds := ["pillar_a", "pillar_b", "ruin_wall", "grave_a", "grave_b", "rune_stone", "grave_a"]
		for c in clearings:
			for i in rng.randi_range(3, 5):
				for attempt in 8:
					var p: Vector2 = c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(50, 95)
					var tx := int(p.x / TILE)
					var ty := int(p.y / TILE)
					if get_tile(tx, ty) == GRASS and get_tile(tx, ty - 1) != FOREST and not _near_path(tx, ty):
						var kind: String = ruin_kinds[rng.randi() % ruin_kinds.size()]
						decor.append([kind, p])
						if kind == "rune_stone":
							glow_points.append([p + Vector2(0, -6), Color(0.75, 0.5, 1.0)])
						break
	for y in height:
		for x in width:
			var t := get_tile(x, y)
			if t == FOREST:
				# Trees along the edge of the woods give the path its shape.
				var touches_open := get_tile(x, y - 1) != FOREST or get_tile(x, y + 1) != FOREST \
					or get_tile(x - 1, y) != FOREST or get_tile(x + 1, y) != FOREST
				if touches_open and rng.randf() < 0.6:
					decor.append(["tree", _px(x, y) + Vector2(rng.randf_range(-4, 4), 6)])
				elif rng.randf() < 0.06:
					decor.append(["tree", _px(x, y) + Vector2(0, 6)])
			elif t == GRASS:
				var near_path := _near_path(x, y)
				var p := _px(x, y) + Vector2(rng.randf_range(-5, 5), rng.randf_range(-5, 5))
				var roll := rng.randf()
				if get_tile(x, y - 1) == PATH or get_tile(x, y + 1) == PATH:
					# Grass and moss creeping over the road's edge.
					if roll < 0.35:
						decor.append([["tallgrass_a", "tallgrass_b", "moss_clump"][rng.randi() % 3], p])
					continue
				if roll < 0.06:
					decor.append([["fern_a", "fern_b"][rng.randi() % 2], p])
				elif roll < 0.12:
					decor.append([["tallgrass_a", "tallgrass_b"][rng.randi() % 2], p])
				elif roll < 0.145:
					decor.append([["flowers_purple", "flowers_white"][rng.randi() % 2], p])
				elif roll < 0.165:
					decor.append(["moss_clump", p])
				elif roll < 0.185:
					decor.append(["mushroom", p])
					glow_points.append([p + Vector2(0, -3), Color(0.4, 0.8, 1.0)])
				elif roll < 0.192 and not near_path:
					decor.append(["rock", p])
				elif roll < 0.197 and not near_path:
					decor.append(["log", p])
				elif roll < 0.2 and not near_path:
					decor.append(["stump", p])


func _near_path(x: int, y: int) -> bool:
	for dy in range(-2, 3):
		if get_tile(x, y + dy) == PATH:
			return true
	return false


func _build_walls() -> void:
	var walls := StaticBody2D.new()
	walls.collision_layer = Game.LAYER_WALLS
	walls.collision_mask = 0
	add_child(walls)
	# Join neighbouring forest tiles in each row into one long box (faster).
	for y in height:
		var x := 0
		while x < width:
			if get_tile(x, y) != FOREST:
				x += 1
				continue
			var start := x
			while x < width and get_tile(x, y) == FOREST:
				x += 1
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2((x - start) * TILE, TILE)
			shape.shape = rect
			shape.position = Vector2((start + x) * TILE / 2.0, y * TILE + TILE / 2.0)
			walls.add_child(shape)
	# Solid walls around the whole map edge.
	for side in [Rect2(-TILE, -TILE, (width + 2) * TILE, TILE), Rect2(-TILE, height * TILE, (width + 2) * TILE, TILE),
			Rect2(-TILE, 0, TILE, height * TILE), Rect2(width * TILE, 0, TILE, height * TILE)]:
		var s := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = side.size
		s.shape = r
		s.position = side.get_center()
		walls.add_child(s)


func get_tile(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= width or y >= height:
		return FOREST
	return grid[y][x]


func _put(x: int, y: int, value: int) -> void:
	if x <= 0 or y <= 0 or x >= width - 1 or y >= height - 1:
		return
	grid[y][x] = value


func _px(x: int, y: int) -> Vector2:
	return Vector2(x * TILE + TILE / 2.0, y * TILE + TILE / 2.0)


func _draw() -> void:
	var tiles := Art.tex("forest_tiles")
	var margin := 22
	for y in range(-margin, height + margin):
		for x in range(-margin, width + margin):
			var t := get_tile(x, y)
			var h := absi((x * 73856093) ^ (y * 19349663))
			var index := 0
			match t:
				FOREST:
					index = 8 + h % 3
				GRASS:
					index = h % 4
				PATH:
					# More moss where the road meets the grass.
					var edge := get_tile(x, y - 1) != PATH or get_tile(x, y + 1) != PATH
					index = 4 + h % 4
					if edge:
						index = [6, 7, 11][h % 3]
			draw_texture_rect_region(tiles, Rect2(x * TILE, y * TILE, TILE, TILE), Rect2(index * TILE, 0, TILE, TILE))
