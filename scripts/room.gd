extends Node2D
## Room: a hand-made arena. The layout is picked with the run's seed.
##
## Layouts are text grids so new rooms are easy to add:
##   #  wall      .  floor      B  brazier      P  hero start
##   E  enemy spawn point

const TILE := 16

const LAYOUTS := [
	[
		"##################################",
		"#................................#",
		"#..E..........................E..#",
		"#................................#",
		"#.......##..............##.......#",
		"#.......##..............##.......#",
		"#................................#",
		"#...........B......B.............#",
		"#................................#",
		"#.E.............P..............E.#",
		"#................................#",
		"#................................#",
		"#.......##..............##.......#",
		"#.......##..............##.......#",
		"#................................#",
		"#................................#",
		"#..E..........................E..#",
		"#................................#",
		"#................................#",
		"##################################",
	],
	[
		"##################################",
		"#................................#",
		"#.E.............E..............E.#",
		"#................................#",
		"#.....####............####.......#",
		"#................................#",
		"#.......B................B.......#",
		"#................................#",
		"#..............####..............#",
		"#.E............#..#............E.#",
		"#..............####..............#",
		"#...............P................#",
		"#................................#",
		"#.....####............####.......#",
		"#................................#",
		"#................................#",
		"#.E.............E..............E.#",
		"#................................#",
		"#................................#",
		"##################################",
	],
	[
		"##################################",
		"#.......#................#.......#",
		"#..E....#.......E........#....E..#",
		"#.......#................#.......#",
		"#.......#.......B........#.......#",
		"#................................#",
		"#................................#",
		"#####.......##......##.......#####",
		"#................................#",
		"#.E.............P..............E.#",
		"#................................#",
		"#####.......##......##.......#####",
		"#................................#",
		"#................................#",
		"#.......#.......B........#.......#",
		"#.......#................#.......#",
		"#..E....#.......E........#....E..#",
		"#.......#................#.......#",
		"#................................#",
		"##################################",
	],
]

var grid: Array = []
var hero_start := Vector2.ZERO
var spawn_points: Array = []
var brazier_points: Array = []
var floor_points: Array = []


func build(layout_index: int) -> void:
	grid = LAYOUTS[layout_index % LAYOUTS.size()]
	var walls := StaticBody2D.new()
	walls.collision_layer = Game.LAYER_WALLS
	walls.collision_mask = 0
	add_child(walls)
	for y in grid.size():
		var row: String = grid[y]
		for x in row.length():
			var ch := row[x]
			var center := Vector2(x * TILE + TILE / 2.0, y * TILE + TILE / 2.0)
			match ch:
				"#":
					var shape := CollisionShape2D.new()
					var rect := RectangleShape2D.new()
					rect.size = Vector2(TILE, TILE)
					shape.shape = rect
					shape.position = center
					walls.add_child(shape)
				"P":
					hero_start = center
				"E":
					spawn_points.append(center)
				"B":
					brazier_points.append(center)
			if ch != "#":
				floor_points.append(center)
	queue_redraw()


func size_px() -> Vector2:
	return Vector2(grid[0].length() * TILE, grid.size() * TILE)


func _draw() -> void:
	var floor_a := Art.tex("floor_a")
	var floor_b := Art.tex("floor_b")
	var wall := Art.tex("wall")
	# Solid rock around the room, so wide phone screens never show empty space.
	var margin := 24
	var rows := grid.size()
	var cols: int = grid[0].length()
	for y in range(-margin, rows + margin):
		for x in range(-margin, cols + margin):
			if x < 0 or y < 0 or x >= cols or y >= rows:
				draw_texture(wall, Vector2(x * TILE, y * TILE), Color(0.55, 0.55, 0.6))
	for y in grid.size():
		var row: String = grid[y]
		for x in row.length():
			var pos := Vector2(x * TILE, y * TILE)
			if row[x] == "#":
				draw_texture(wall, pos)
			else:
				draw_texture(floor_a if (x * 7 + y * 13) % 5 != 0 else floor_b, pos)
