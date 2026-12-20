extends Node
## Smoke test: a simple bot plays the game and checks nothing breaks.
##
## Run:  godot --headless --fixed-fps 60 res://tests/smoke_test.tscn
## Boss: SMOKE_BOSS=1 godot --headless --fixed-fps 60 res://tests/smoke_test.tscn
## Screenshots (needs a screen): SCREENSHOT_DIR=/some/folder

const MainScript := preload("res://scripts/main.gd")

var main: Node
var frames := 0
var boss_mode := false
var limit_frames := 60 * 150
var best_level := 0
var boss_start_hp := 0
var _shrine_frames := 0
var resume_mode := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # keep testing while a shrine pauses the game
	boss_mode = OS.get_environment("SMOKE_BOSS") == "1"
	resume_mode = OS.get_environment("SMOKE_RESUME") == "1"
	if not resume_mode:
		Game.clear_run()  # always start a fresh run
	MainScript.start_level = MainScript.LEVELS.size() - 1 if boss_mode else 0
	if boss_mode:
		limit_frames = 60 * 90
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)


func _physics_process(_delta: float) -> void:
	frames += 1
	if resume_mode:
		# A saved run must carry on from the level it reached, with its relics.
		var ok: bool = main.level_index >= 1 and main.hero.relics.size() >= 1
		print("SMOKE: mode=resume level=%d relics=%s" % [main.level_index, main.hero.relics])
		print("SMOKE PASS" if ok else "SMOKE FAIL")
		get_tree().quit(0 if ok else 1)
		return
	if frames == 2:
		# Take control away from the touch screen so the bot can play.
		for c in main.get_children():
			if c is PlayerController:
				c.queue_free()
		# The bot is here to find crashes, not to test balance: make it tough.
		main.hero.hp = 100000
	if frames > 2 and is_instance_valid(main.hero) and not main.hero.dead:
		_bot(main.hero)
	if main.hud.choosing:
		_shrine_frames += 1
		if _shrine_frames < 30:
			if _shrine_frames == 20 and OS.get_environment("SCREENSHOT_DIR") != "":
				get_viewport().get_texture().get_image().save_png(OS.get_environment("SCREENSHOT_DIR") + "/shrine.png")
			return
		_shrine_frames = 0
		main.hud.pick(frames % 3)  # the bot takes a relic at each shrine
	best_level = maxi(best_level, main.level_index)
	_maybe_screenshot()

	var done := frames >= limit_frames
	if not boss_mode and main.level_index >= 2:
		done = true
	if boss_mode and main.finished:
		done = true
	if done:
		_report()


func _bot(h: Node) -> void:
	var cmd := HeroCommand.new()
	var target: Node2D = null
	var best := INF
	for en in Game.enemies():
		var d: float = h.global_position.distance_to(en.global_position)
		var awake: bool = en.state != "sleep"
		if (awake and d < 200.0) or d < 110.0:
			if d < best:
				best = d
				target = en
	var goal := Vector2.ZERO
	if target:
		goal = target.global_position
		cmd.attack_held = best < 44.0
		cmd.dodge = target.state == "windup" and best < 70.0 and frames % 20 == 0
		cmd.skill = best < 30.0 and frames % 90 == 0
		if best < 22.0:
			goal = h.global_position
	else:
		var obj = main.objective()
		if obj != null:
			goal = obj
		else:
			goal = h.global_position + Vector2(40, 0)
			for p in main.level.path_points:
				if p.x > h.global_position.x + 24.0:
					goal = p
					break
	var dir: Vector2 = goal - h.global_position
	cmd.move = dir.normalized() if dir.length() > 4.0 else Vector2.ZERO
	h.command = cmd


func _maybe_screenshot() -> void:
	var shot_dir := OS.get_environment("SCREENSHOT_DIR")
	if shot_dir != "" and frames % 600 == 300:
		get_viewport().get_texture().get_image().save_png("%s/%s_%05d.png" % [shot_dir, "boss" if boss_mode else "run", frames])


func _report() -> void:
	var boss_info := ""
	for b in get_tree().get_nodes_in_group("bosses"):
		boss_info = " boss_hp=%d/%d state=%s" % [b.hp, b.max_hp, b.state]
	print("SMOKE: mode=%s frames=%d level=%d best=%d finished=%s light=%.1f enemies=%d%s" % [
		"boss" if boss_mode else "levels", frames, main.level_index, best_level, main.finished,
		main.hero.light, Game.enemies().size(), boss_info])
	var ok: bool = main.finished if boss_mode else best_level >= 1
	if boss_mode and not ok:
		# The boss is tough; it is enough that the fight ran and it took damage.
		for b in get_tree().get_nodes_in_group("bosses"):
			ok = b.hp < b.max_hp
	print("SMOKE PASS" if ok else "SMOKE FAIL")
	get_tree().quit(0 if ok else 1)
