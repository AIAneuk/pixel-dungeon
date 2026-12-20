extends Sprite2D
## A tree. Turns see-through while the hero is behind it, so you never lose
## sight of yourself in the woods.


func _ready() -> void:
	# Stand the tree on its roots.
	offset = Vector2(0, -texture.get_height() / 2.0 + 2.0)


func _process(_delta: float) -> void:
	var hidden := false
	for h in Game.heroes:
		if not is_instance_valid(h):
			continue
		var d: Vector2 = h.global_position - global_position
		# Hero is above the roots and inside the canopy's area.
		if d.y < 0 and d.y > -texture.get_height() + 6 and absf(d.x) < texture.get_width() * 0.45:
			hidden = true
	modulate.a = move_toward(modulate.a, 0.45 if hidden else 1.0, 0.1)
