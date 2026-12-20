extends Node
## Smoke test: plays the game with a simple bot and checks nothing breaks.
## Run with:  godot --headless --fixed-fps 60 res://tests/smoke_test.tscn

var main: Node
var frames := 0
var max_wave := 0
var hits_taken := 0


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)


func _physics_process(_delta: float) -> void:
	frames += 1
	if frames == 2:
		# Take control away from the touch screen so the bot can play.
		for c in main.get_children():
			if c is PlayerController:
				c.queue_free()
	if frames > 2 and is_instance_valid(main.hero) and not main.hero.dead:
		var h: Hero = main.hero
		var cmd := HeroCommand.new()
		var e: Node2D = null
		var best := INF
		for en in Game.enemies():
			var d := h.global_position.distance_to(en.global_position)
			if d < best:
				best = d
				e = en
		if e:
			var dir := (e.global_position - h.global_position).normalized()
			cmd.move = dir if best > 22.0 else Vector2.ZERO
			cmd.attack_held = best < 40.0
			cmd.dodge = e.state == "windup" and best < 60.0
			cmd.skill = best < 30.0 and frames % 120 == 0
		if h.hp < 50:
			cmd.item = frames % 30 == 0
		h.command = cmd
	max_wave = maxi(max_wave, main.wave)
	# Optional screenshots when run with a screen: SCREENSHOT_DIR=/some/folder
	var shot_dir := OS.get_environment("SCREENSHOT_DIR")
	if shot_dir != "" and frames in [200, 900, 1500, 2400, 3600]:
		get_viewport().get_texture().get_image().save_png("%s/shot_%d.png" % [shot_dir, frames])
	if frames >= 60 * 90:
		print("SMOKE: frames=%d wave=%d cleared=%d hero_hp=%d dead=%s light=%.1f enemies=%d" % [
			frames, main.wave, main.waves_cleared, main.hero.hp, main.hero.dead, main.hero.light, Game.enemies().size()])
		if main.wave < 2:
			print("SMOKE FAIL: never got past wave 1")
			get_tree().quit(1)
		else:
			print("SMOKE PASS")
			get_tree().quit(0)
