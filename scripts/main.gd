extends Node2D
## Main: builds one arena and runs the waves.
##
## First playable build: one room, the Warden, three enemy types, the
## lantern light twist, and waves that get harder until you fall.

const DARKNESS := Color(0.17, 0.15, 0.22)

var world: Node2D
var room: Node2D
var hero: Hero
var hud: Control
var touch: Node2D
var wave := 0
var waves_cleared := 0
var between_waves := false


func _ready() -> void:
	Game.new_run()
	Game.enemy_health_mult = 1.0

	var dark := CanvasModulate.new()
	dark.color = DARKNESS
	add_child(dark)

	room = preload("res://scripts/room.gd").new()
	add_child(room)
	room.build(Game.rng.randi() % room.LAYOUTS.size())

	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)

	# Overlay: drawn above the darkness so warnings are always visible.
	var overlay_layer := CanvasLayer.new()
	overlay_layer.layer = 1
	overlay_layer.follow_viewport_enabled = true
	add_child(overlay_layer)
	var overlay := Node2D.new()
	overlay_layer.add_child(overlay)
	Game.overlay = overlay

	for p in room.brazier_points:
		var b := preload("res://scripts/brazier.gd").new()
		b.position = p
		world.add_child(b)

	hero = Hero.new()
	hero.position = room.hero_start
	world.add_child(hero)
	Game.heroes.append(hero)
	hero.died.connect(_on_hero_died)

	var cam := preload("res://scripts/game_camera.gd").new()
	cam.position = hero.position
	cam.arena = Rect2(Vector2.ZERO, room.size_px())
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

	if DisplayServer.is_touchscreen_available():
		hud.show_message("Survive the crypt", 2.5)
	else:
		hud.show_message("WASD move  J attack  K roll  L bash  Q potion", 6.0)
	_start_next_wave(2.5)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_P:
			hud.toggle_pause()


func _physics_process(_delta: float) -> void:
	if between_waves or hero.dead:
		return
	if wave > 0 and Game.enemies().is_empty() and _alive_spawns() == 0:
		waves_cleared = wave
		hud.show_message("Wave %d cleared" % wave, 2.0)
		for b in get_tree().get_nodes_in_group("braziers"):
			b.rearm()
		_start_next_wave(3.0)


func _alive_spawns() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.dead:
			n += 1
	return n


func _start_next_wave(delay: float) -> void:
	between_waves = true
	await get_tree().create_timer(delay, false).timeout
	if hero.dead:
		return
	wave += 1
	hud.wave = wave
	Game.enemy_health_mult = 1.0 + 0.1 * floorf((wave - 1) / 3.0)
	var pool := ["skeleton"]
	if wave >= 2:
		pool.append("archer")
	if wave >= 3:
		pool.append("brute")
	var count := 2 + wave
	var points: Array = room.spawn_points.filter(
		func(p): return p.distance_to(hero.global_position) > 100.0)
	if points.is_empty():
		points = room.spawn_points
	for i in count:
		var kind: String = pool[Game.rng.randi() % pool.size()]
		# Make sure each new enemy type shows up the wave it is introduced.
		if i == 0 and wave == 2:
			kind = "archer"
		if i == 0 and wave == 3:
			kind = "brute"
		var e := Enemy.new()
		e.setup(kind)
		var p: Vector2 = points[Game.rng.randi() % points.size()]
		e.position = p + Vector2(Game.rng.randf_range(-10, 10), Game.rng.randf_range(-10, 10))
		e.killed.connect(_on_enemy_killed)
		world.add_child(e)
	if wave > 1:
		hud.show_message("Wave %d" % wave, 1.5)
	between_waves = false


func _on_enemy_killed(e: Node2D) -> void:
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


func _on_hero_died(_h: Node) -> void:
	Game.shake(6.0)
	await get_tree().create_timer(1.2).timeout
	hud.show_death(waves_cleared, Game.run_seed)


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
