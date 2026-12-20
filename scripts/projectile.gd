extends Area2D
## A slow green skull bolt thrown by Grave Mages. Easy to see, easy to dodge.

var direction := Vector2.RIGHT
var speed := 110.0
var damage := 8
var life := 3.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = Game.LAYER_WALLS | Game.LAYER_HEROES
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 3.0
	shape.shape = c
	add_child(shape)
	var s := Sprite2D.new()
	s.texture = Art.tex("hexbolt")
	s.rotation = direction.angle()
	add_child(s)
	# A small red glow so bolts can be seen in the dark.
	var glow := PointLight2D.new()
	glow.texture = Art.light_texture()
	glow.texture_scale = 0.12
	glow.color = Color(0.5, 1.0, 0.35)
	glow.energy = 0.9
	add_child(glow)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	life -= delta
	if life <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("heroes"):
		Game.deal_damage_to_hero(body, damage, global_position - direction * 10.0)
	queue_free()
