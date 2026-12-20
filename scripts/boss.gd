class_name Boss
extends Enemy
## The Rotwood Stag: the boss at the end of the forest level set.
##
## Attack patterns, each with a clear warning:
##  1. Root burst: red rings appear under and around you, then roots erupt.
##  2. Antler charge: a long red bar shows its path, then it charges.
##     If it hits a tree it is stunned for a while: your best chance.
##  3. (below half health) Call of the wood: summons Hollows, and every
##     attack gets a little faster.

const BOSS_DATA := {
	"name": "The Rotwood Stag", "behaviour": "boss", "sprite": "stag",
	"hp": 650, "speed": 38.0, "damage": 16, "range": 0.0,
	"windup": 1.0, "recover": 0.9, "charge_speed": 260.0, "charge_time": 0.8,
	"radius": 14.0, "heavy": true,
}

var pattern := 0
var root_targets: Array = []
var root_burst_time := 0.0
var enraged := false
var summon_points: Array = []


func setup(_kind_name: String) -> void:
	kind = "stag"
	data = BOSS_DATA


func _ready() -> void:
	starts_asleep = true
	super._ready()
	sprite.scale = Vector2(2, 2)
	add_to_group("bosses")


func phase_speed() -> float:
	return 0.75 if enraged else 1.0


func _physics_process(delta: float) -> void:
	if dead:
		return
	flash = maxf(0.0, flash - delta * 6.0)
	(sprite.material as ShaderMaterial).set_shader_parameter("flash", flash)
	root_burst_time = maxf(0.0, root_burst_time - delta)
	state_time -= delta
	_anim_time += delta
	var hero := Game.nearest_hero(global_position)
	var to_hero := Vector2.ZERO
	if hero:
		to_hero = hero.global_position - global_position
	if not enraged and hp < max_hp * 0.5:
		enraged = true
		Game.float_text(global_position + Vector2(0, -50), "The wood answers!", Color("ff8a5c"))
		Game.shake(5.0)

	velocity = Vector2.ZERO
	if state != "stunned" and state != "sleep":
		sprite.frame = int(_anim_time * (10.0 if state == "charge" else 4.0)) % sprite.hframes
	match state:
		"sleep":
			if hero and to_hero.length() < 210.0:
				wake()
		"chase":  # stalk towards the hero, then pick an attack
			if hero:
				velocity = to_hero.normalized() * data.speed
			if state_time <= 0.0 and hero:
				_next_pattern(hero, to_hero)
		"windup":
			sprite.position = Vector2(randf_range(-1, 1), 0)
			if state_time <= 0.0:
				sprite.position = Vector2.ZERO
				_release(hero)
		"charge":
			velocity = lock_dir * data.charge_speed
			if not charge_hit:
				for h in Game.living_heroes():
					if h.global_position.distance_to(global_position) < 22.0:
						Game.deal_damage_to_hero(h, 22, global_position)
						charge_hit = true
			if state_time <= 0.0:
				_set_state("recover", data.recover * phase_speed())
		"recover", "stunned":
			if state_time <= 0.0:
				_set_state("chase", 1.1 * phase_speed())

	if hero and absf(to_hero.x) > 2.0 and state != "charge":
		sprite.flip_h = to_hero.x < 0.0
	velocity += knock
	knock = knock.move_toward(Vector2.ZERO, 800.0 * delta)
	var moved := move_and_slide()
	if moved and state == "charge" and get_slide_collision_count() > 0:
		Game.shake(6.0)
		Game.float_text(global_position + Vector2(0, -40), "stuck!", Color("ffcf5a"))
		_set_state("stunned", 1.8)
	telegraph.queue_redraw()


func wake() -> void:
	if state != "sleep":
		return
	sprite.modulate = Color.WHITE
	Game.shake(4.0)
	_set_state("chase", 1.2)


func _next_pattern(hero: Node2D, to_hero: Vector2) -> void:
	var choices := ["roots", "charge"]
	if enraged:
		choices.append("call")
	pattern = (pattern + 1) % choices.size()
	var pick: String = choices[pattern]
	if pick == "charge" and to_hero.length() < 40.0:
		pick = "roots"
	match pick:
		"roots":
			root_targets.clear()
			root_targets.append(hero.global_position)
			var extra := 4 if enraged else 2
			for i in extra:
				root_targets.append(hero.global_position + Vector2.from_angle(Game.rng.randf() * TAU) * Game.rng.randf_range(30, 60))
			lock_dir = Vector2.ZERO
			_set_state("windup", 1.0 * phase_speed())
		"charge":
			lock_dir = to_hero.normalized()
			_set_state("windup", 0.9 * phase_speed())
		"call":
			summon_points = [global_position + Vector2(-40, -20), global_position + Vector2(40, 20)]
			lock_dir = Vector2.ONE  # marks a summon
			_set_state("windup", 0.8)


func _release(_hero: Node2D) -> void:
	if lock_dir == Vector2.ZERO:  # roots
		for p in root_targets:
			for h in Game.living_heroes():
				if h.global_position.distance_to(p) <= 20.0:
					Game.deal_damage_to_hero(h, data.damage, p)
		root_burst_time = 0.35
		Game.shake(3.0)
		_set_state("recover", data.recover * phase_speed())
	elif lock_dir == Vector2.ONE:  # summon
		for p in summon_points:
			var e := Enemy.new()
			e.setup("hollow")
			e.position = p
			get_parent().add_child(e)
		summon_points.clear()
		_set_state("recover", data.recover)
	else:
		charge_hit = false
		_set_state("charge", data.charge_time)


func stun(seconds: float) -> void:
	# Too big to be stunned for long by a shield.
	super.stun(seconds * 0.3)


func draw_telegraph(ci: Node2D) -> void:
	if dead:
		return
	var pos := global_position
	if state != "spawn" and not Game.is_lit(pos):
		var c := Color(1.0, 0.45, 0.25, 0.9)
		var eye := pos + Vector2(14 if not sprite.flip_h else -16, -50)
		ci.draw_rect(Rect2(eye, Vector2(2, 2)), c)
	if root_burst_time > 0.0:
		for p in root_targets:
			for i in 6:
				var a := TAU * i / 6.0
				ci.draw_line(p, p + Vector2.from_angle(a) * 16.0 + Vector2(0, -6), Color("8a6244"), 2.0)
	if state != "windup":
		return
	var total := 1.0 * phase_speed()
	var progress := 1.0 - clampf(state_time / total, 0.0, 1.0)
	var red := Color(1.0, 0.15, 0.2, 0.25 + 0.4 * progress)
	if lock_dir == Vector2.ZERO:
		for p in root_targets:
			ci.draw_arc(p, 20.0, 0, TAU, 24, red, 2.0)
			ci.draw_circle(p, 20.0 * progress, Color(1.0, 0.15, 0.2, 0.18))
	elif lock_dir == Vector2.ONE:
		for p in summon_points:
			ci.draw_arc(p, 10.0 + 6.0 * progress, 0, TAU, 16, Color(0.6, 1.0, 0.5, 0.6), 1.5)
	else:
		var length: float = data.charge_speed * data.charge_time
		var side := lock_dir.orthogonal() * 14.0
		var end := pos + lock_dir * length * progress
		ci.draw_colored_polygon(PackedVector2Array([pos + side, end + side, end - side, pos - side]), red)
