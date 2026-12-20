extends StaticBody2D
## A brazier. Walk up to it to light it and refill your lantern.
## Each brazier can only be used once per wave.

const LIGHT_RADIUS := 70.0

var lit := false
var used := false
var sprite: Sprite2D
var glow: PointLight2D


func _ready() -> void:
	add_to_group("braziers")
	collision_layer = Game.LAYER_WALLS
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 5.0
	shape.shape = c
	shape.position = Vector2(0, 4)
	add_child(shape)
	sprite = Sprite2D.new()
	add_child(sprite)
	glow = PointLight2D.new()
	glow.texture = Art.light_texture()
	glow.color = Color(1.0, 0.65, 0.35)
	glow.texture_scale = LIGHT_RADIUS * 2.0 / 256.0
	add_child(glow)
	_refresh()


func rearm() -> void:
	used = false
	_refresh()


func _physics_process(_delta: float) -> void:
	if used:
		return
	for h in Game.living_heroes():
		if h.global_position.distance_to(global_position) < 22.0:
			used = true
			lit = true
			h.refill_light(Game.LIGHT_MAX)
			Game.float_text(global_position, "lantern refilled", Color("ffcf5a"))
			_refresh()
			# The brazier burns for a while, then dies down.
			get_tree().create_timer(12.0).timeout.connect(func():
				lit = false
				_refresh())
			return
	# Unused braziers pulse softly so you can find them in the dark.
	glow.energy = 0.25 + 0.15 * sin(Time.get_ticks_msec() * 0.004)


func _refresh() -> void:
	sprite.texture = Art.tex("brazier_lit" if lit else "brazier_unlit")
	if lit:
		glow.enabled = true
		glow.energy = 1.0
		glow.texture_scale = LIGHT_RADIUS * 2.0 / 256.0
	elif not used:
		glow.enabled = true
		glow.texture_scale = 0.18
	else:
		glow.enabled = false
