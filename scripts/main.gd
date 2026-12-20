extends Node2D
## Main: runs one expedition through the Gloomwood.
##
## The hero walks through a set of dark forest levels, one per wave of
## monsters. Clear a level's monsters and its waystone wakes; touch it to
## move on. The last level holds the boss. Dying sends you back to the
## start with nothing, so play carefully.

const DARKNESS := Color(0.16, 0.2, 0.23)

## The level set. The last one is always the boss.
const LEVELS := [
	{"name": "Gloomwood Edge", "pool": ["acolyte"], "per_clearing": 2},
	{"name": "The Sunken Graves", "pool": ["acolyte", "mage"], "per_clearing": 3},
	{"name": "Ruins of the Hex Order", "pool": ["acolyte", "mage", "hulk"], "per_clearing": 3},
	{"name": "The Deep Dark", "pool": ["acolyte", "mage", "hulk"], "per_clearing": 4},
	{"name": "Mossrot's Sanctum", "boss": true},
]

var world: Node2D
var level: Node2D
var hero: Hero
var hud: Control
var touch: Node2D
var cam: Camera2D
var glows: Node2D
var waystone: Node
var level_index := 0
var run_time := 0.0
var finished := false
var _changing := false

## Set before the scene starts to begin on a later level (used by tests).
static var start_level := 0


func _ready() -> void:
	var saved := Game.load_run() if start_level == 0 else {}
	Game.new_run(int(saved.get("seed", -1)))
	Game.enemy_health_mult = 1.0

	var dark := CanvasModulate.new()
	dark.color = DARKNESS
	add_child(dark)

	# Overlay: drawn above the darkness so warnings are always visible.
	var overlay_layer := CanvasLayer.new()
	overlay_layer.layer = 1
	overlay_layer.follow_viewport_enabled = true
	add_child(overlay_layer)
	glows = preload("res://scripts/glows.gd").new()
	overlay_layer.add_child(glows)
	var overlay := Node2D.new()
	overlay_layer.add_child(overlay)
	Game.overlay = overlay
	var pointer := preload("res://scripts/exit_pointer.gd").new()
	pointer.main = self
	overlay_layer.add_child(pointer)

	hero = Hero.new()
	Game.heroes.append(hero)
	hero.died.connect(_on_hero_died)

	cam = preload("res://scripts/game_camera.gd").new()
	add_child(cam)
	cam.make_current()
	Game.camera = cam

	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	touch = preload("res://scripts/touch_controls.gd").new()
	touch.hero = hero
	ui.add_child(touch)
	hud = preload("res://scripts/hud.gd").new()
	hud.hero = hero
	hud.restart_requested.connect(_restart)
	ui.add_child(hud)

	var controller := PlayerController.new()
	controller.hero = hero
	controller.touch = touch
	add_child(controller)

	level_index = start_level
	if not saved.is_empty():
		# Carry on from the last level reached.
		level_index = clampi(int(saved.level), 0, LEVELS.size() - 1)
		for r in saved.relics:
			Relics.apply(hero, r)
		hero.potions = int(saved.potions)
		hero.max_hp = int(saved.max_hp)
		hero.hp = int(saved.hp)
		hero.light = float(saved.light)
		run_time = float(saved.time)
	_load_level(level_index)
	if not saved.is_empty():
		hud.show_message("Run resumed", 2.0)
	if not DisplayServer.is_touchscreen_available():
		hud.show_message("WASD move  J attack  K roll  L bash  Q potion", 6.0)


func _load_level(index: int) -> void:
	var info: Dictionary = LEVELS[index]
	var boss_level: bool = info.get("boss", false)
	if is_instance_valid(world):
		# Keep the hero; throw away everything else from the old level.
		world.remove_child(hero)
		world.queue_free()
		level.queue_free()
	for n in Game.overlay.get_children():
		n.queue_free()

	level = preload("res://scripts/level.gd").new()
	add_child(level)
	move_child(level, 1)
	level.build(Game.run_seed * 31 + index * 977, boss_level)

	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	move_child(world, 2)

	for d in level.decor:
		var kind: String = d[0]
		var pos: Vector2 = d[1]
		match kind:
			"tree":
				var t := Sprite2D.new()
				t.set_script(preload("res://scripts/tree.gd"))
				t.texture = Art.tex(["tree_a", "tree_b", "tree_c", "tree_d"][level.rng.randi() % 4])
				t.position = pos
				t.flip_h = level.rng.randf() < 0.5
				world.add_child(t)
			"rock", "stump", "log", "pillar_a", "pillar_b", "ruin_wall", "grave_a", "grave_b", "rune_stone":
				# Solid things you have to walk around.
				var body := StaticBody2D.new()
				body.collision_layer = Game.LAYER_WALLS
				var shape := CollisionShape2D.new()
				var tex := Art.tex(kind)
				var r := RectangleShape2D.new()
				r.size = Vector2(tex.get_width() - 4, 6)
				shape.shape = r
				shape.position = Vector2(0, -3)
				body.add_child(shape)
				var s := Sprite2D.new()
				s.texture = tex
				s.offset = Vector2(0, -tex.get_height() / 2.0 + 1.0)
				body.add_child(s)
				body.position = pos
				world.add_child(body)
			_:
				var s := Sprite2D.new()
				s.texture = Art.tex(kind)
				s.position = pos
				s.offset = Vector2(0, -s.texture.get_height() / 2.0 + 2.0)
				world.add_child(s)

	for p in level.campfire_points:
		var f := preload("res://scripts/campfire.gd").new()
		f.position = p
		world.add_child(f)

	waystone = preload("res://scripts/waystone.gd").new()
	waystone.position = level.exit_point
	waystone.reached.connect(_on_waystone_reached)
	if not boss_level:
		world.add_child(waystone)

	hero.position = level.hero_start
	world.add_child(hero)
	hero.refill_light(40.0)
	cam.arena = Rect2(Vector2.ZERO, level.size_px())
	cam.global_position = hero.position
	cam.reset_smoothing()

	glows.setup(level.glow_points, Rect2(Vector2.ZERO, level.size_px()), 28, level.rng)

	if boss_level:
		var b := Boss.new()
		b.setup("archmage")
		b.position = level.clearings[0]
		b.killed.connect(_on_boss_killed)
		world.add_child(b)
		hud.boss = b
	else:
		hud.boss = null
		Game.enemy_health_mult = 1.0 + 0.08 * index
		for c in level.clearings:
			for i in info.per_clearing:
				var e := Enemy.new()
				e.setup(info.pool[level.rng.randi() % info.pool.size()])
				e.starts_asleep = true
				e.position = c + Vector2(level.rng.randf_range(-40, 40), level.rng.randf_range(-24, 24))
				e.killed.connect(_on_enemy_killed)
				world.add_child(e)

	hud.level_text = "Level %d/%d  %s" % [index + 1, LEVELS.size(), info.name]
	_save()
	hud.show_message(info.name, 2.5)


func _save() -> void:
	Game.save_run({
		"seed": Game.run_seed, "level": level_index, "hp": hero.hp, "max_hp": hero.max_hp,
		"potions": hero.potions, "light": hero.light, "relics": hero.relics, "time": run_time,
	})


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_P:
			hud.toggle_pause()


func _physics_process(delta: float) -> void:
	if hero.dead or finished:
		return
	run_time += delta
	var left := Game.enemies().size()
	hud.enemies_left = left
	if left == 0 and is_instance_valid(waystone) and waystone.is_inside_tree() and not waystone.awake:
		waystone.wake()
		hud.show_message("The waystone wakes", 2.0)


func objective() -> Variant:
	## Where the little arrow points: the waystone once it is awake.
	if is_instance_valid(waystone) and waystone.is_inside_tree() and waystone.awake and not waystone.done:
		return waystone.global_position
	return null


func _on_waystone_reached() -> void:
	if _changing:
		return
	_changing = true
	# A shrine offers a relic before the next level.
	hud.show_shrine(Relics.offer(Game.rng, hero.relics))
	var id: String = await hud.relic_chosen
	Relics.apply(hero, id)
	hud.fade_through(func():
		level_index += 1
		_load_level(level_index)
		_changing = false)


func _on_enemy_killed(e: Node2D) -> void:
	if hero.heal_on_kill > 0 and not hero.dead and hero.hp < hero.max_hp:
		hero.hp = mini(hero.max_hp, hero.hp + hero.heal_on_kill)
		Game.float_text(hero.global_position, "+%d" % hero.heal_on_kill, Color("7be07b"))
	var roll := Game.rng.randf()
	var kind := ""
	if roll < 0.1:
		kind = "potion"
	elif roll < 0.25:
		kind = "oil"
	if kind != "":
		var p := preload("res://scripts/pickup.gd").new()
		p.kind = kind
		p.position = e.global_position
		world.add_child.call_deferred(p)


func _on_boss_killed(_b: Node) -> void:
	finished = true
	Game.clear_run()
	Game.shake(8.0)
	hud.show_message("Archmage Mossrot crumbles", 3.0)
	await get_tree().create_timer(2.5).timeout
	hud.show_victory(Game.run_seed, run_time / 60.0)


func _on_hero_died(_h: Node) -> void:
	Game.clear_run()  # death takes everything
	Game.shake(6.0)
	await get_tree().create_timer(1.2).timeout
	hud.show_death(LEVELS[level_index].name, Game.run_seed)


func _restart() -> void:
	Game.clear_run()
	get_tree().paused = false
	start_level = 0
	get_tree().reload_current_scene()
