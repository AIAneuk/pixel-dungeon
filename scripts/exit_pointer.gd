extends Node2D
## A small golden arrow by the hero that points to the waystone once it
## is awake, so you never get lost in the woods.

var main: Node


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(main) or not is_instance_valid(main.hero) or main.hero.dead:
		return
	var target = main.objective()
	if target == null:
		return
	var from: Vector2 = main.hero.global_position + Vector2(0, -10)
	var to_target: Vector2 = target - from
	if to_target.length() < 90.0:
		return
	var dir := to_target.normalized()
	var bob := sin(Time.get_ticks_msec() * 0.008) * 2.0
	var tip := from + dir * (30.0 + bob)
	var side := dir.orthogonal() * 4.0
	var back := tip - dir * 7.0
	draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), Color(1.0, 0.82, 0.4, 0.85))
