class_name Hero
extends CharacterBody2D
## Hero: the Warden. Sword and shield, tough and forgiving.
##
## The hero never reads the touch screen directly. It only follows the
## HeroCommand it is given each frame (see player_controller.gd).

signal died(hero)
signal health_changed(hero)

# --- Warden stats ---
const BASE_MAX_HP := 100
const SPEED := 88.0
const ATTACK_DAMAGE := 12.0
const ATTACK_RANGE := 34.0
const ATTACK_ARC_DEG := 130.0
const ATTACK_INTERVAL := 0.38
const AUTO_AIM_RANGE := 150.0
const DODGE_SPEED := 270.0
const DODGE_TIME := 0.2
const DODGE_INVULN := 0.3
const DODGE_COOLDOWN := 0.9
const BASH_COOLDOWN := 7.0
const BASH_DISTANCE := 56.0
const BASH_TIME := 0.16
const BASH_DAMAGE := 18.0
const BASH_STUN := 1.6
const POTION_HEAL := 35

var command := HeroCommand.new()
var max_hp := BASE_MAX_HP
var hp := BASE_MAX_HP
# Changed by relics (see relics.gd).
var relics: Array = []
var damage_mult := 1.0
var dodge_cd_mult := 1.0
var bash_cd_mult := 1.0
var stun_bonus := 0.0
var light_drain_mult := 1.0
var light_bonus_mult := 1.0
var heal_on_kill := 0
var light := Game.LIGHT_MAX
var potions := 2
var dead := false

var facing := Vector2.RIGHT
var aim := Vector2.RIGHT
var attack_timer := 0.0
var dodge_cd := 0.0
var bash_cd := 0.0
var invuln := 0.0
var state := "move"  # move, dodge, bash
var state_time := 0.0
var dash_dir := Vector2.ZERO
var swing_time := 0.0
var knock := Vector2.ZERO
var flash := 0.0

var sprite: Sprite2D
var lantern: PointLight2D


func _ready() -> void:
	add_to_group("heroes")
	collision_layer = Game.LAYER_HEROES
	collision_mask = Game.LAYER_WALLS
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	add_child(shape)

	sprite = Art.sprite("hero")
	add_child(sprite)

	lantern = PointLight2D.new()
	lantern.texture = Art.light_texture()
	lantern.color = Color(1.0, 0.86, 0.6)
	lantern.energy = 1.15
	lantern.position = Vector2(0, -8)
	add_child(lantern)
	_update_light_visual()


func light_radius() -> float:
	return lerpf(Game.LIGHT_RADIUS_MIN, Game.LIGHT_RADIUS_MAX, light / Game.LIGHT_MAX)


func _update_light_visual() -> void:
	# Gentle flicker so the lantern feels alive.
	var flicker := 1.0 + sin(Time.get_ticks_msec() * 0.011) * 0.015 + randf_range(-0.01, 0.01)
	lantern.texture_scale = light_radius() * 2.0 / 256.0 * flicker


func refill_light(amount: float) -> void:
	light = minf(Game.LIGHT_MAX, light + amount)


func _physics_process(delta: float) -> void:
	if dead:
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	dodge_cd = maxf(0.0, dodge_cd - delta)
	bash_cd = maxf(0.0, bash_cd - delta)
	invuln = maxf(0.0, invuln - delta)
	swing_time = maxf(0.0, swing_time - delta)
	flash = maxf(0.0, flash - delta * 6.0)
	light = maxf(0.0, light - Game.LIGHT_DRAIN_PER_SEC * light_drain_mult * delta)
	_update_light_visual()

	var cmd := command
	if cmd.move.length() > 0.1:
		facing = cmd.move.normalized()

	# Work out where to aim: the nearest enemy, or where we're facing.
	var target := _nearest_enemy(AUTO_AIM_RANGE)
	aim = (target.global_position - global_position).normalized() if target else facing

	match state:
		"move":
			velocity = cmd.move * SPEED
			if cmd.dodge and dodge_cd <= 0.0:
				_start_dodge(cmd.move.normalized() if cmd.move.length() > 0.1 else facing)
			elif cmd.skill and bash_cd <= 0.0:
				_start_bash()
			elif cmd.item:
				_drink_potion()
			elif cmd.attack_held and attack_timer <= 0.0:
				_swing()
		"dodge":
			state_time -= delta
			velocity = dash_dir * DODGE_SPEED
			if state_time <= 0.0:
				state = "move"
		"bash":
			state_time -= delta
			velocity = dash_dir * (BASH_DISTANCE / BASH_TIME)
			if state_time <= 0.0:
				state = "move"
				_bash_hit()

	velocity += knock
	knock = knock.move_toward(Vector2.ZERO, 900.0 * delta)
	move_and_slide()

	# Face left or right.
	var look_x := aim.x if (target or cmd.attack_held) else facing.x
	if absf(look_x) > 0.05:
		sprite.flip_h = look_x < 0.0
	# Blink while invulnerable after a dodge or hit.
	sprite.modulate.a = 0.45 if (invuln > 0.0 and state != "dodge" and int(invuln * 20) % 2 == 0) else 1.0
	if state == "dodge":
		sprite.modulate.a = 0.6
	(sprite.material as ShaderMaterial).set_shader_parameter("flash", flash)
	_animate(delta)
	queue_redraw()


var _anim_time := 0.0

func _animate(delta: float) -> void:
	_anim_time += delta
	if velocity.length() > 10.0 and state == "move":
		sprite.frame = 2 + int(_anim_time * 9.0) % 4  # walking
	elif state == "move":
		sprite.frame = int(_anim_time * 1.6) % 2  # breathing


func _nearest_enemy(max_range: float) -> Node2D:
	var best: Node2D = null
	var best_d := max_range * max_range
	for e in Game.enemies():
		var d := global_position.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _swing() -> void:
	attack_timer = ATTACK_INTERVAL
	swing_time = 0.14
	var half_arc := deg_to_rad(ATTACK_ARC_DEG * 0.5)
	var hit_any := false
	for e in Game.enemies():
		var to_e: Vector2 = e.global_position - global_position
		if to_e.length() > ATTACK_RANGE + 6.0:
			continue
		if to_e.length() > 4.0 and absf(aim.angle_to(to_e)) > half_arc:
			continue
		Game.deal_damage_to_enemy(e, ATTACK_DAMAGE * damage_mult, global_position)
		hit_any = true
	if hit_any:
		Game.shake(1.5)


func _start_dodge(dir: Vector2) -> void:
	state = "dodge"
	state_time = DODGE_TIME
	dash_dir = dir
	dodge_cd = DODGE_COOLDOWN * dodge_cd_mult
	invuln = DODGE_INVULN
	Game.burst(global_position, Color(0.55, 0.5, 0.42, 0.6), 8, 30.0, 0.4, 120.0, 2.0)


func _start_bash() -> void:
	state = "bash"
	state_time = BASH_TIME
	dash_dir = aim
	bash_cd = BASH_COOLDOWN * bash_cd_mult
	invuln = BASH_TIME + 0.1


func _bash_hit() -> void:
	var hit_any := false
	for e in Game.enemies():
		if e.global_position.distance_to(global_position) <= 30.0:
			Game.deal_damage_to_enemy(e, BASH_DAMAGE * damage_mult, global_position, 260.0)
			e.stun(BASH_STUN + stun_bonus)
			hit_any = true
	Game.shake(3.5 if hit_any else 1.0)
	swing_time = 0.18
	Game.burst(global_position + aim * 14.0, Color(1.0, 0.9, 0.6, 0.9), 12, 90.0, 0.35)


func _drink_potion() -> void:
	if potions <= 0:
		Game.float_text(global_position, "no potions", Color("9c98a8"))
		return
	if hp >= max_hp:
		Game.float_text(global_position, "already fine", Color("9c98a8"))
		return
	potions -= 1
	var healed := mini(POTION_HEAL, max_hp - hp)
	hp += healed
	Game.float_text(global_position, "+%d" % healed, Color("7be07b"))
	health_changed.emit(self)


func take_hit(amount: int, from: Vector2) -> void:
	if dead or invuln > 0.0:
		return
	hp -= amount
	invuln = 0.6
	flash = 1.0
	knock = (global_position - from).normalized() * 140.0
	Game.damage_number(global_position, amount, Color("ff5a6a"))
	Game.burst(global_position + Vector2(0, -10), Color(1.0, 0.3, 0.35, 0.9), 8, 70.0)
	Game.shake(4.0)
	health_changed.emit(self)
	if hp <= 0:
		hp = 0
		_die()


func _die() -> void:
	dead = true
	velocity = Vector2.ZERO
	sprite.rotation = PI * 0.5
	sprite.modulate = Color(0.6, 0.6, 0.7)
	var t := create_tween()
	t.tween_property(lantern, "energy", 0.0, 1.2)
	died.emit(self)


func _draw() -> void:
	# Little shadow under the feet.
	draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 8.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO)
	# Sword swing arc.
	if swing_time > 0.0:
		var a := aim.angle()
		var half := deg_to_rad(ATTACK_ARC_DEG * 0.5)
		var r := ATTACK_RANGE
		draw_set_transform(Vector2(0, -8))
		draw_arc(Vector2.ZERO, r - 4.0, a - half, a + half, 14, Color(1, 1, 0.9, 0.85), 3.0)
		draw_arc(Vector2.ZERO, r - 9.0, a - half * 0.8, a + half * 0.8, 10, Color(1, 1, 1, 0.4), 2.0)
		draw_set_transform(Vector2.ZERO)
