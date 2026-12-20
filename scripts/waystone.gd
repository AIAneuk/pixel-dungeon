extends StaticBody2D
## The waystone at the end of a level. It wakes once every monster in the
## level is gone; touching it then carries the hero onward.

signal reached

var awake := false
var done := false
var sprite: Sprite2D
var glow: PointLight2D


func _ready() -> void:
	add_to_group("waystones")
	collision_layer = Game.LAYER_WALLS
	var shape := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(8, 4)
	shape.shape = r
	add_child(shape)
	sprite = Sprite2D.new()
	sprite.texture = Art.tex("waystone_dark")
	sprite.offset = Vector2(0, -6)
	add_child(sprite)
	glow = PointLight2D.new()
	glow.texture = Art.light_texture()
	glow.color = Color(1.0, 0.85, 0.45)
	glow.texture_scale = 0.5
	glow.enabled = false
	add_child(glow)


func wake() -> void:
	if awake:
		return
	awake = true
	sprite.texture = Art.tex("waystone_lit")
	glow.enabled = true


func _physics_process(_delta: float) -> void:
	if not awake or done:
		return
	glow.energy = 0.9 + 0.2 * sin(Time.get_ticks_msec() * 0.005)
	for h in Game.living_heroes():
		if h.global_position.distance_to(global_position) < 22.0:
			done = true
			reached.emit()
