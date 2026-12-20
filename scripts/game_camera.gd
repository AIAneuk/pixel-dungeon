extends Camera2D
## Follows the heroes (all of them, so co-op can share a screen later)
## and shakes when something hits hard.

var trauma := 0.0
## The room's area. If the screen is bigger than the room on one side,
## the camera stays centred on that side instead of following.
var arena := Rect2()


func shake(strength: float) -> void:
	trauma = minf(trauma + strength, 8.0)


func _process(delta: float) -> void:
	var heroes := Game.heroes.filter(func(h): return is_instance_valid(h))
	if heroes.size() > 0:
		var center := Vector2.ZERO
		for h in heroes:
			center += h.global_position
		center /= heroes.size()
		var target := center
		if arena.size != Vector2.ZERO:
			var half := get_viewport_rect().size * 0.5 / zoom
			for axis in 2:
				var lo: float = arena.position[axis] + half[axis]
				var hi: float = arena.end[axis] - half[axis]
				target[axis] = arena.get_center()[axis] if lo >= hi else clampf(target[axis], lo, hi)
		global_position = global_position.lerp(target, 1.0 - exp(-8.0 * delta))
	trauma = move_toward(trauma, 0.0, 22.0 * delta)
	offset = Vector2(randf_range(-trauma, trauma), randf_range(-trauma, trauma)).round()
