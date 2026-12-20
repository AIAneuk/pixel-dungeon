extends Node
## Art: loads the game's pixel art.
##
## Placeholder art lives in art/ as PNG files made by tools/make_art.py.
## When a bought art pack arrives, its PNGs replace these files and nothing
## else in the game needs to change.

## How many animation frames each sprite sheet has (side by side).
const FRAMES := {
	"hero": 6,  # 0-1 idle, 2-5 walk
	"acolyte": 2,
	"mage": 2,
	"hulk": 2,
	"archmage": 2,
}

var _cache := {}


func tex(sprite_name: String) -> Texture2D:
	if not _cache.has(sprite_name):
		_cache[sprite_name] = load("res://art/%s.png" % sprite_name)
	return _cache[sprite_name]


func frames(sprite_name: String) -> int:
	return FRAMES.get(sprite_name, 1)


## Makes a Sprite2D for a sprite sheet, with the hit-flash effect ready.
func sprite(sprite_name: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex(sprite_name)
	s.hframes = frames(sprite_name)
	s.material = flash_material()
	# Stand the picture on its feet: the node's position is at the feet.
	s.offset = Vector2(0, -s.texture.get_height() / 2.0 + 4.0)
	return s


## A soft round glow used for lantern and campfire light.
func light_texture(size: int = 256) -> Texture2D:
	if _cache.has("light"):
		return _cache["light"]
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.55, Color(1, 1, 1, 0.85))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = size
	gt.height = size
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	_cache["light"] = gt
	return gt


func flash_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flash.gdshader")
	return m
