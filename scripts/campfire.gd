extends StaticBody2D
## A campfire. Walk up to it to light it and refill your lantern.
## Each campfire can only be used once per level.

const LIGHT_RADIUS := 80.0

var lit := false
var used := false
var sprite: Sprite2D
var glow: PointLight2D


func _ready() -> void:
	add_to_group("campfires")
	collision_layer = Game.LAYER_WALLS
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 5.0
	shape.shape = c
	add_child(shape)
	sprite = Sprite2D.new()
	sprite.offset = Vector2(0, -4)
	add_child(sprite)
	glow = PointLight2D.new()
	glow.texture = Art.light_texture()
	glow.color = Color(1.0, 0.62, 0.32)
	add_child(glow)
	_refresh()


func _physics_process(_delta: float) -> void:
	if lit:
		glow.energy = 1.0 + sin(Time.get_ticks_msec() * 0.017) * 0.08 + randf_range(-0.04, 0.04)
	if used:
		return
	for h in Game.living_heroes():
		if h.global_position.distance_to(global_position) < 24.0:
			used = true
			lit = true
			h.refill_light(Game.LIGHT_MAX)
			Game.float_text(global_position, "lantern refilled", Color("ffcf5a"))
			_refresh()
			return
	# Unlit campfires smoulder so you can find them in the dark.
	glow.energy = 0.35 + 0.2 * sin(Time.get_ticks_msec() * 0.004)


func _refresh() -> void:
	sprite.texture = Art.tex("campfire_lit" if lit else "campfire_unlit")
	glow.texture_scale = (LIGHT_RADIUS if lit else 14.0) * 2.0 / 256.0
