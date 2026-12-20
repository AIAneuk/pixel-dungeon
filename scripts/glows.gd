extends Node2D
## Soft glows drawn above the darkness: glowing mushrooms and fireflies.
## Cheaper than real lights, which matters on phones.

var mushrooms: Array = []
var fireflies: Array = []  # [base position, phase, speed]
var _t := 0.0


func setup(mushroom_points: Array, area: Rect2, firefly_count: int, rng: RandomNumberGenerator) -> void:
	mushrooms = mushroom_points
	fireflies = []
	for i in firefly_count:
		fireflies.append([
			Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y)),
			rng.randf() * TAU, rng.randf_range(0.4, 1.0)])
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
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
