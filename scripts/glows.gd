extends Node2D
## Soft glows drawn above the darkness: glowing mushrooms and fireflies.
## Cheaper than real lights, which matters on phones.

var mushrooms: Array = []
var fireflies: Array = []  # [base position, phase, speed]
var leaves: Array = []  # [offset in view, speed, phase, colour]
var mist: Array = []  # [offset, radius, speed]
var _t := 0.0


func setup(mushroom_points: Array, area: Rect2, firefly_count: int, rng: RandomNumberGenerator) -> void:
	mushrooms = mushroom_points
	fireflies = []
	for i in firefly_count:
		fireflies.append([
			Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y)),
			rng.randf() * TAU, rng.randf_range(0.4, 1.0)])
	leaves = []
	mist = []
	var leaf_cols := [Color(0.55, 0.4, 0.2), Color(0.4, 0.5, 0.2), Color(0.6, 0.3, 0.15)]
	for i in 14:
		leaves.append([Vector2(rng.randf_range(0, 900), rng.randf_range(0, 420)), rng.randf_range(10, 22),
			rng.randf() * TAU, leaf_cols[i % 3]])
	for i in 6:
		mist.append([Vector2(rng.randf_range(0, 900), rng.randf_range(0, 420)), rng.randf_range(40, 80), rng.randf_range(3, 8)])
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat


var _leaf_layer: Node2D


func _ready() -> void:
	# Leaves are drawn normally (not as light), on their own layer.
	_leaf_layer = Node2D.new()
	add_child(_leaf_layer)
	_leaf_layer.draw.connect(_draw_leaves)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	_leaf_layer.queue_redraw()


func _draw_leaves() -> void:
	if not is_instance_valid(Game.camera):
		return
	var view := Vector2(900, 420)
	var origin: Vector2 = Game.camera.get_screen_center_position() - view / 2.0
	for l in leaves:
		var o: Vector2 = l[0] + Vector2(sin(_t * 0.9 + l[2]) * 12.0 + _t * 6.0, _t * l[1])
		var p := origin + Vector2(fposmod(o.x - origin.x, view.x), fposmod(o.y - origin.y, view.y))
		var c: Color = l[3]
		var flat := sin(_t * 3.0 + l[2]) > 0.0
		_leaf_layer.draw_rect(Rect2(p.round(), Vector2(2, 1) if flat else Vector2(1, 2)), Color(c.r * 0.6, c.g * 0.6, c.b * 0.6, 0.85))


func _draw() -> void:
	# Falling leaves and drifting mist, wrapped around the camera's view.
	if is_instance_valid(Game.camera):
		var view := Vector2(900, 420)
		var origin: Vector2 = Game.camera.get_screen_center_position() - view / 2.0
		for m in mist:
			var o: Vector2 = m[0] + Vector2(_t * m[2], 0)
			var p := origin + Vector2(fposmod(o.x - origin.x, view.x), fposmod(o.y - origin.y, view.y))
			draw_circle(p, m[1], Color(0.25, 0.35, 0.35, 0.035))
			draw_circle(p, m[1] * 0.6, Color(0.25, 0.35, 0.35, 0.03))

	for g in mushrooms:
		var p: Vector2 = g[0]
		var c: Color = g[1]
		var pulse := 0.5 + 0.2 * sin(_t * 2.0 + p.x * 0.1)
		draw_circle(p, 8.0, Color(c.r * 0.4, c.g * 0.4, c.b * 0.4, 0.14 * pulse))
		draw_circle(p, 3.0, Color(c.r, c.g, c.b, 0.25 * pulse))
	for f in fireflies:
		var base: Vector2 = f[0]
		var ph: float = f[1]
		var sp: float = f[2]
		var pos := base + Vector2(sin(_t * sp + ph) * 30.0, sin(_t * sp * 1.7 + ph * 2.0) * 14.0)
		var blink := clampf(sin(_t * 2.3 * sp + ph * 3.0) * 1.5 + 0.5, 0.0, 1.0)
		if blink <= 0.0:
			continue
		draw_circle(pos, 5.0, Color(0.6, 0.9, 0.3, 0.12 * blink))
		draw_rect(Rect2(pos.round(), Vector2(1, 1)), Color(0.9, 1.0, 0.5, 0.9 * blink))
