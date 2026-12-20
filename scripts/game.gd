extends Node
## Game: shared rules and settings for the whole game.
##
## Kept in one place on purpose. If online co-op is added later, the host
## runs these rules (damage, random rolls) for every player.

## Collision layers (as bit values).
const LAYER_WALLS := 1
const LAYER_HEROES := 2
const LAYER_ENEMIES := 4

## Balance multipliers. Later these can scale with the number of players.
var enemy_health_mult := 1.0
var enemy_damage_mult := 1.0

## Light rules (the lantern twist).
const LIGHT_MAX := 100.0
const LIGHT_DRAIN_PER_SEC := 1.4
const LIGHT_RADIUS_MIN := 44.0
const LIGHT_RADIUS_MAX := 150.0
## Enemies standing inside a hero's light take extra damage.
const LIGHT_DAMAGE_BONUS := 0.3

## Seeded randomness: the same seed builds the same run.
var run_seed: int = 0
var rng := RandomNumberGenerator.new()

## Every hero in the run. Single-player today, but the code never assumes one.
var heroes: Array = []

## The node that holds telegraphs and damage numbers (drawn above the dark).
var overlay: Node2D
## The camera, so anything can ask for a screen shake.
var camera: Camera2D


func new_run(seed_value: int = -1) -> void:
	if seed_value < 0:
		randomize()
		seed_value = randi() % 1000000
	run_seed = seed_value
	rng.seed = run_seed
	heroes.clear()


func living_heroes() -> Array:
	return heroes.filter(func(h): return is_instance_valid(h) and not h.dead)


func nearest_hero(from: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for h in living_heroes():
		var d := from.distance_squared_to(h.global_position)
		if d < best_d:
			best_d = d
			best = h
	return best


func enemies() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(
		func(e): return is_instance_valid(e) and not e.dead)


## True if a point is inside any hero's lantern light.
func is_lit(point: Vector2) -> bool:
	for h in living_heroes():
		if point.distance_to(h.global_position) <= h.light_radius() * 0.8:
			return true
	for b in get_tree().get_nodes_in_group("campfires"):
		if b.lit and point.distance_to(b.global_position) <= b.LIGHT_RADIUS * 0.8:
			return true
	return false


## The one place where damage is worked out.
func deal_damage_to_enemy(enemy: Node, amount: float, from: Vector2, knockback := 120.0) -> void:
	if not is_instance_valid(enemy) or enemy.dead:
		return
	var final := amount
	var crit := false
	if is_lit(enemy.global_position):
		var mult := 1.0
		for h in living_heroes():
			mult = maxf(mult, h.light_bonus_mult)
		final *= 1.0 + LIGHT_DAMAGE_BONUS * mult
		crit = true
	enemy.take_hit(roundi(final), from, knockback, crit)


func deal_damage_to_hero(hero: Node, amount: float, from: Vector2) -> void:
	if not is_instance_valid(hero) or hero.dead:
		return
	hero.take_hit(roundi(amount * enemy_damage_mult), from)


# --- Saving -------------------------------------------------------------
# The run is saved every time the hero reaches a new level, so a phone call
# or a flat battery never costs progress. Dying deletes the save.

const SAVE_PATH := "user://run_save.json"


func save_run(data: Dictionary) -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func load_run() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}


func clear_run() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func shake(strength: float) -> void:
	if is_instance_valid(camera) and camera.has_method("shake"):
		camera.shake(strength)


func damage_number(pos: Vector2, amount: int, color: Color) -> void:
	if not is_instance_valid(overlay):
		return
	var n := preload("res://scripts/damage_number.gd").new()
	n.setup(str(amount), color)
	n.position = pos + Vector2(rng.randf_range(-4, 4), -10)
	overlay.add_child(n)


## A quick spray of particles: sparks, ichor, smoke or dust.
func burst(pos: Vector2, color: Color, amount := 8, speed := 60.0, life := 0.45, up := 0.0, size := 1.5) -> void:
	if not is_instance_valid(overlay):
		return
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = life
	p.spread = 180.0
	p.direction = Vector2(0, -1)
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, 140.0 - up)
	p.damping_min = 20.0
	p.damping_max = 60.0
	p.scale_amount_min = size * 0.6
	p.scale_amount_max = size * 1.4
	var fade := Gradient.new()
	fade.set_color(0, color)
	fade.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = fade
	overlay.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func float_text(pos: Vector2, text: String, color: Color) -> void:
	if not is_instance_valid(overlay):
		return
	var n := preload("res://scripts/damage_number.gd").new()
	n.setup(text, color)
	n.position = pos + Vector2(0, -14)
	overlay.add_child(n)
