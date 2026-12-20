extends Node2D
## Draws one enemy's attack warning above the darkness.

var enemy: Node


func _draw() -> void:
	if is_instance_valid(enemy):
		enemy.draw_telegraph(self)
