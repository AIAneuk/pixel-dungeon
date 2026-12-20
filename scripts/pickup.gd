extends Node2D
## Something on the floor the hero picks up by walking over it.

var kind := "potion"  # potion, oil
var bob := 0.0


func _ready() -> void:
	add_to_group("pickups")
	var s := Sprite2D.new()
	s.name = "Sprite"
	s.texture = Art.tex("potion" if kind == "potion" else "oil")
	add_child(s)


func _physics_process(delta: float) -> void:
	bob += delta * 4.0
	$Sprite.position.y = sin(bob) * 1.5
	for h in Game.living_heroes():
		if h.global_position.distance_to(global_position) < 12.0:
			_collect(h)
			return


func _collect(hero: Node) -> void:
	if kind == "potion":
		hero.potions += 1
		Game.float_text(global_position, "+1 potion", Color("ff8a9a"))
	else:
		hero.refill_light(30.0)
		Game.float_text(global_position, "+oil", Color("ffcf5a"))
	queue_free()
