extends Node
## Art: placeholder pixel art, drawn from text grids.
##
## Each letter is one pixel with a colour from PALETTE. A dot is see-through.
## When a bought art pack arrives, these get swapped for real PNG files,
## and nothing else in the game needs to change.

const PALETTE := {
	"k": Color("120f1a"), # outline
	"d": Color("2b2533"), # dark grey
	"g": Color("5a5468"), # grey
	"l": Color("9c98a8"), # light grey / steel
	"w": Color("e8e4dc"), # white / bone
	"b": Color("3a4f8c"), # blue
	"B": Color("6f8fd8"), # light blue
	"n": Color("5c3d2e"), # brown
	"N": Color("8a6244"), # light brown
	"y": Color("ffcf5a"), # flame yellow
	"Y": Color("fff4c2"), # flame core
	"o": Color("e0782f"), # orange
	"r": Color("a3283a"), # red
	"R": Color("e0465a"), # bright red
	"m": Color("4a6b3a"), # moss
	"p": Color("6b3a6b"), # purple
	"s": Color("1e1a26"), # floor shadow
	"f": Color("2e2838"), # floor
	"F": Color("383145"), # floor light
	"c": Color("4b4359"), # wall top
	"C": Color("665c78"), # wall light
}

const GRIDS := {
	"warden": [
		"......kkkk......",
		".....kllllk.....",
		"....klllllllk...",
		"....klkkkklk....",
		"....kkYkkYkk....",
		".....kllllk.....",
		"..kkkbbbbbbk.l..",
		".kBBkbbbbbbbkl..",
		".kBbkbBBbbbkkl..",
		".kBbkbbbbbbkkl..",
		".kBBkbbbbbbknk..",
		"..kkknnnnnnk....",
		"....kbbkkbbk....",
		"....kbbk.kbbk...",
		"....knnk.knnk...",
		"....kkkk.kkkk...",
	],
	"skeleton": [
		"................",
		".....kkkkk......",
		"....kwwwwwk.....",
		"....kwkwkwk.....",
		"....kwwwwwk.....",
		".....kwkwk......",
		"...kk.kwk.kk....",
		"..kwkkwwwkkwk...",
		"..kw.kwkwk.wk...",
		"..kk.kwwwk.kk...",
		"......kwk.......",
		".....kwkwk......",
		"....kwk.kwk.....",
		"....kwk.kwk.....",
		"...kwwk.kwwk....",
		"...kkk...kkk....",
	],
	"archer": [
		"..........kk....",
		".....kkkk.knk...",
		"....kppppk.knk..",
		"...kppwwppk.kNk.",
		"...kpwkwkwk..kNk",
		"....kwwwwk...kNk",
		"...kkpwkwpkkkkNk",
		"..kwkppppkwwwkNk",
		"..kw.kpppk...kNk",
		"..kk.kwwwk..kNk.",
		"......kwk...knk.",
		".....kwkwk.kk...",
		"....kwk.kwk.....",
		"....kwk.kwk.....",
		"...kwwk.kwwk....",
		"...kkk...kkk....",
	],
	"brute": [
		"....kkkkkkkk....",
		"...kggggggggk...",
		"..kgRgggggRggk..",
		"..kggggggggggk..",
		"..kgwkwkwkwggk..",
		"...kggggggggk...",
		".kkkgggggggggkk.",
		"kggkgggggggggkgk",
		"kgggknnnnnnkgggk",
		"kgggkgggggggkggk",
		"kggkggggggggkggk",
		".kk.kgggggggk.kk",
		"....kgggkgggk...",
		"....kgggkgggk...",
		"...kgggk.kgggk..",
		"...kkkk...kkkk..",
	],
	"brazier_unlit": [
		"................",
		"................",
		"................",
		"................",
		"................",
		"................",
		"................",
		"...kkkkkkkkkk...",
		"...kddgddgddk...",
		"...kkgggggggk...",
		"....kkgggggk....",
		".....kkgggk.....",
		"......kggk......",
		"......kggk......",
		".....kggggk.....",
		"....kkkkkkkk....",
	],
	"brazier_lit": [
		"................",
		"......y.........",
		".....yyy...y....",
		"....yyYyy.yy....",
		"...yoyYYyyyoy...",
		"...yoYYYYYyoy...",
		"...ooyYYYyyoo...",
		"...kkkkkkkkkk...",
		"...koogooyook...",
		"...kkgggggggk...",
		"....kkgggggk....",
		".....kkgggk.....",
		"......kggk......",
		"......kggk......",
		".....kggggk.....",
		"....kkkkkkkk....",
	],
	"bolt": [
		"..kk..",
		".kRRk.",
		"kRwwRk",
		"kRwwRk",
		".kRRk.",
		"..kk..",
	],
	"floor_a": [
		"ffffffffffffffff",
		"fFffffffffffffff",
		"ffffffffffffffff",
		"fffffffffffsffff",
		"ffffffffffffffff",
		"ffffffFfffffffff",
		"ffffffffffffffff",
		"ffffffffffffffff",
		"ffffffffffffffff",
		"ffsfffffffffffFf",
		"ffffffffffffffff",
		"ffffffffffffffff",
		"ffffffffsfffffff",
		"ffffffffffffffff",
		"fffFffffffffffff",
		"ssssssssssssssss",
	],
	"floor_b": [
		"ffffffffffffffff",
		"ffffffffffffffff",
		"fffffffFffffffff",
		"ffffffffffffffff",
		"ffffffffffffffff",
		"ffffsfffffffffff",
		"ffffffffffffffff",
		"fffffffffffffFff",
		"ffffffffffffffff",
		"ffffffffffffffff",
		"fFffffffffffffff",
		"ffffffffffsfffff",
		"ffffffffffffffff",
		"ffffffffffffffff",
		"fffffffffFffffff",
		"ssssssssssssssss",
	],
	"wall": [
		"CCCCCCCCCCCCCCCC",
		"CccccccCCcccccCc",
		"ccccccckcccccckc",
		"kkkkkkkkkkkkkkkk",
		"gggdggggggggdggg",
		"gggdggggggggdggg",
		"kkkkkkkkkkkkkkkk",
		"ggggggdgggggggdg",
		"ggggggdgggggggdg",
		"kkkkkkkkkkkkkkkk",
		"gggdggggggggdggg",
		"gggdggggggggdggg",
		"kkkkkkkkkkkkkkkk",
		"ggggggdgggggggdg",
		"ddddddkdddddddkd",
		"kkkkkkkkkkkkkkkk",
	],
	"potion": [
		"....kkkk....",
		"....kNNk....",
		"....kkkk....",
		".....kk.....",
		"...kkRRkk...",
		"..kRRRRwRk..",
		"..kRRRRRRk..",
		"..krRRRRrk..",
		"...kkkkkk...",
	],
}

var _cache := {}


func tex(sprite_name: String) -> Texture2D:
	if _cache.has(sprite_name):
		return _cache[sprite_name]
	var rows: Array = GRIDS[sprite_name]
	var h := rows.size()
	var w: int = rows[0].length()
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var row: String = rows[y]
		for x in mini(w, row.length()):
			var ch := row[x]
			if PALETTE.has(ch):
				img.set_pixel(x, y, PALETTE[ch])
	var t := ImageTexture.create_from_image(img)
	_cache[sprite_name] = t
	return t


## A soft round glow used for lantern and brazier light.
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
