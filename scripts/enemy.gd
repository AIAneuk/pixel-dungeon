class_name Enemy
extends CharacterBody2D
## Enemy: one script for every monster, built from simple behaviours.
##
## Each kind in KINDS mixes a behaviour (chaser, shooter, charger) with its
## own numbers. Every attack has a visible wind-up so deaths feel fair.

signal killed(enemy)

const KINDS := {
	# A zombie apprentice that shambles at you and claws.
	"acolyte": {
		"name": "Rotting Acolyte", "behaviour": "chaser", "sprite": "acolyte",
		"hp": 30, "speed": 52.0, "damage": 10, "range": 22.0,
		"windup": 0.5, "recover": 0.7, "radius": 6.0,
	},
	# A dead wizard that keeps its distance and throws green skull bolts.
	"mage": {
		"name": "Grave Mage", "behaviour": "shooter", "sprite": "mage",
		"hp": 24, "speed": 40.0, "damage": 9, "range": 120.0,
		"windup": 0.7, "recover": 1.5, "shot_speed": 115.0, "radius": 6.0,
	},
	# A bloated zombie with a chained spellbook that charges in a line.
	"hulk": {
		"name": "Plague Hulk", "behaviour": "charger", "sprite": "hulk",
		"hp": 65, "speed": 32.0, "damage": 18, "range": 140.0,
		"windup": 0.85, "recover": 1.1, "charge_speed": 235.0, "charge_time": 0.55,
		"radius": 9.0, "heavy": true,
	},
}

var kind := "acolyte"
var data: Dictionary
var hp := 1
var max_hp := 1
var dead := false

var state := "spawn"  # sleep, spawn, chase, windup, charge, recover, stunned
## Monsters placed in a level wait quietly until the hero comes close.
var starts_asleep := false
const WAKE_DISTANCE := 150.0
var state_time := 0.0
var lock_dir := Vector2.RIGHT
var knock := Vector2.ZERO
var flash := 0.0
var strafe_sign := 1.0
var charge_hit := false

var sprite: Sprite2D
var telegraph: Node2D


func setup(kind_name: String) -> void:
	kind = kind_name
	data = KINDS[kind]


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = Game.LAYER_ENEMIES
	collision_mask = Game.LAYER_WALLS | Game.LAYER_ENEMIES
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	max_hp = roundi(data.hp * Game.enemy_health_mult)
	hp = max_hp
	strafe_sign = 1.0 if Game.rng.randf() < 0.5 else -1.0

	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = data.radius
	shape.shape = circle
	add_child(shape)

	sprite = Art.sprite(data.sprite)
	add_child(sprite)

	# The telegraph lives on the overlay so it is visible even in the dark.
	telegraph = preload("res://scripts/telegraph.gd").new()
	telegraph.enemy = self
	Game.overlay.add_child(telegraph)

	if starts_asleep:
		state = "sleep"
		sprite.modulate = Color(0.75, 0.75, 0.8)
	else:
		state = "spawn"
		state_time = 0.7
		sprite.modulate.a = 0.0


func _exit_tree() -> void:
	if is_instance_valid(telegraph):
		telegraph.queue_free()


func _physics_process(delta: float) -> void:
	if dead:
		return
	flash = maxf(0.0, flash - delta * 6.0)
	(sprite.material as ShaderMaterial).set_shader_parameter("flash", flash)
	state_time -= delta
	var hero := Game.nearest_hero(global_position)
	var to_hero := Vector2.ZERO
	if hero:
		to_hero = hero.global_position - global_position

	velocity = Vector2.ZERO
	_anim_time += delta
	if state != "sleep" and state != "stunned":
		sprite.frame = int(_anim_time * (10.0 if state == "charge" else 5.0)) % sprite.hframes
	match state:
		"sleep":
			if hero and to_hero.length() < WAKE_DISTANCE:
				wake()
		"spawn":
			sprite.modulate.a = 1.0 - clampf(state_time / 0.7, 0.0, 1.0)
			if state_time <= 0.0:
				sprite.modulate.a = 1.0
				_set_state("chase", 0.0)
		"chase":
			if hero:
				_chase(to_hero)
		"windup":
			# Shake a little while winding up.
			sprite.position = Vector2(randf_range(-0.7, 0.7), 0)
			if data.behaviour == "shooter" and hero:
				lock_dir = to_hero.normalized()  # mages keep aiming until they let go
			if state_time <= 0.0:
				sprite.position = Vector2.ZERO
				_release_attack(hero)
		"charge":
			velocity = lock_dir * data.charge_speed
			if not charge_hit:
				for h in Game.living_heroes():
					if h.global_position.distance_to(global_position) < 14.0:
						Game.deal_damage_to_hero(h, data.damage, global_position)
						charge_hit = true
			if state_time <= 0.0:
				_set_state("recover", data.recover)
		"recover", "stunned":
			if state_time <= 0.0:
				_set_state("chase", 0.0)

	if hero and absf(to_hero.x) > 1.0 and state != "charge":
		sprite.flip_h = to_hero.x < 0.0
	velocity += knock
	knock = knock.move_toward(Vector2.ZERO, 800.0 * delta)
	var hit_wall := move_and_slide() and state == "charge"
	if hit_wall and get_slide_collision_count() > 0:
		var col := get_slide_collision(0)
		if col.get_collider() is StaticBody2D:
			# Brutes that slam into a wall are dazed for longer.
			Game.shake(3.0)
			_set_state("stunned", data.recover + 0.6)
	telegraph.queue_redraw()


var _anim_time := 0.0


func wake() -> void:
	if state != "sleep":
		return
	sprite.modulate = Color.WHITE
	Game.float_text(global_position, "!", Color("ff5a6a"))
	_set_state("chase", 0.0)
	# Wake up nearby friends too.
	for e in Game.enemies():
		if e != self and e.state == "sleep" and e.global_position.distance_to(global_position) < 90.0:
			e.wake()


func _chase(to_hero: Vector2) -> void:
	var dist := to_hero.length()
	var dir := to_hero.normalized()
	match data.behaviour:
		"chaser":
			if dist <= data.range:
				lock_dir = dir
				_set_state("windup", data.windup)
			else:
				velocity = dir * data.speed
		"shooter":
			var want: float = data.range
			if dist > want + 15.0:
				velocity = dir * data.speed
			elif dist < want - 35.0:
				velocity = -dir * data.speed
			else:
				velocity = dir.orthogonal() * strafe_sign * data.speed * 0.6
				if state_time <= -0.4:  # small pause before each shot
					lock_dir = dir
					_set_state("windup", data.windup)
		"charger":
			if dist <= data.range:
				lock_dir = dir
				_set_state("windup", data.windup)
			else:
				velocity = dir * data.speed


func _release_attack(hero: Node2D) -> void:
	match data.behaviour:
		"chaser":
			for h in Game.living_heroes():
				var to_h: Vector2 = h.global_position - global_position
				if to_h.length() <= data.range + 9.0 and absf(lock_dir.angle_to(to_h)) < deg_to_rad(70):
					Game.deal_damage_to_hero(h, data.damage, global_position)
			_set_state("recover", data.recover)
		"shooter":
			var p := preload("res://scripts/projectile.gd").new()
			p.direction = lock_dir
			p.speed = data.shot_speed
			p.damage = data.damage
			p.position = global_position + lock_dir * 8.0
			get_parent().add_child(p)
			_set_state("recover", data.recover)
		"charger":
			charge_hit = false
			_set_state("charge", data.charge_time)


func _set_state(new_state: String, time: float) -> void:
	state = new_state
	state_time = time


func stun(seconds: float) -> void:
	if dead:
		return
	sprite.position = Vector2.ZERO
	_set_state("stunned", seconds)
	Game.float_text(global_position, "stunned", Color("ffcf5a"))


func take_hit(amount: int, from: Vector2, knockback: float, bonus: bool) -> void:
	if dead or state == "spawn":
		return
	if state == "sleep":
		wake()
	hp -= amount
	flash = 1.0
	var kb := knockback * (0.4 if data.get("heavy", false) else 1.0)
	knock = (global_position - from).normalized() * kb
	Game.damage_number(global_position, amount, Color("ffe08a") if bonus else Color("ffffff"))
	Game.burst(global_position + Vector2(0, -10), Color(0.55, 1.0, 0.35, 0.9), 7, 70.0)
	if hp <= 0:
		_die()


func _die() -> void:
	dead = true
	remove_from_group("enemies")
	collision_layer = 0
	collision_mask = 0
	if is_instance_valid(telegraph):
		telegraph.queue_free()
	killed.emit(self)
	# A puff of grave smoke and green motes as the magic leaves the body.
	Game.burst(global_position + Vector2(0, -8), Color(0.45, 0.3, 0.6, 0.7), 16, 40.0, 0.9, 220.0, 3.0)
	Game.burst(global_position + Vector2(0, -8), Color(0.6, 1.0, 0.4, 0.9), 10, 50.0, 0.8, 200.0, 1.0)
	var t := create_tween()
	t.tween_property(sprite, "modulate", Color(1, 0.3, 0.3, 0.0), 0.35)
	t.parallel().tween_property(sprite, "scale", Vector2(1.3, 0.4), 0.35)
	t.tween_callback(queue_free)


## Draws this enemy's warning marker. Called by its telegraph node.
func draw_telegraph(ci: Node2D) -> void:
	if dead:
		return
	var pos := global_position
	# Glowing eyes in the dark, so the player can always see what is coming.
	if state != "spawn" and not Game.is_lit(pos):
		var eye_y: float = -sprite.texture.get_height() * 0.62 + 4.0
		var c := Color(0.55, 1.0, 0.35, 0.9)
		ci.draw_rect(Rect2(pos + Vector2(-2, eye_y), Vector2(1, 1)), c)
		ci.draw_rect(Rect2(pos + Vector2(1, eye_y), Vector2(1, 1)), c)
	if state == "sleep" and int(Time.get_ticks_msec() / 600) % 3 == 0:
		ci.draw_string(ThemeDB.fallback_font, pos + Vector2(4, -sprite.texture.get_height() + 2), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.7, 0.8, 1.0, 0.7))
	if state != "windup":
		return
	var progress := 1.0 - clampf(state_time / data.windup, 0.0, 1.0)
	var red := Color(1.0, 0.15, 0.2, 0.25 + 0.35 * progress)
	match data.behaviour:
		"chaser":
			var a := lock_dir.angle()
			var r: float = data.range + 9.0
			var pts := PackedVector2Array([pos])
			for i in 9:
				pts.append(pos + Vector2.from_angle(a - deg_to_rad(70) + deg_to_rad(140) * i / 8.0) * r * progress)
			ci.draw_colored_polygon(pts, red)
		"shooter":
			ci.draw_line(pos, pos + lock_dir * 70.0, Color(1, 0.2, 0.25, 0.3 + 0.6 * progress), 1.0)
		"charger":
			var length: float = data.charge_speed * data.charge_time
			var side := lock_dir.orthogonal() * 7.0
			var end := pos + lock_dir * length * progress
			ci.draw_colored_polygon(PackedVector2Array([pos + side, end + side, end - side, pos - side]), red)
