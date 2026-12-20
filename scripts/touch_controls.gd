extends Node2D
## TouchControls: the on-screen joystick and buttons.
##
## Left half of the screen: a floating joystick appears where your thumb lands.
## Right side: a big Attack button with Dodge, Skill and Item around it.

const STICK_RADIUS := 34.0

var move_vector := Vector2.ZERO
var attack_held := false
var hero: Node

var _stick_index := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _attack_index := -1
var _pending := {"dodge": false, "skill": false, "item": false}
var _pressed_flash := {}


func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


func _buttons() -> Dictionary:
	var s := _screen()
	return {
		"attack": {"pos": Vector2(s.x - 62, s.y - 62), "r": 30.0, "label": "ATK"},
		"dodge": {"pos": Vector2(s.x - 128, s.y - 38), "r": 20.0, "label": "ROLL"},
		"skill": {"pos": Vector2(s.x - 118, s.y - 104), "r": 20.0, "label": "BASH"},
		"item": {"pos": Vector2(s.x - 56, s.y - 128), "r": 17.0, "label": "POT"},
	}


func consume(action: String) -> bool:
	var v: bool = _pending.get(action, false)
	_pending[action] = false
	return v


func _button_at(p: Vector2) -> String:
	var buttons := _buttons()
	for key in buttons:
		var b: Dictionary = buttons[key]
		if p.distance_to(b.pos) <= b.r + 8.0:  # a little extra room for thumbs
			return key
	return ""


func _input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event is InputEventScreenTouch:
		var p: Vector2 = event.position
		if event.pressed:
			var b := _button_at(p)
			if b == "attack":
				_attack_index = event.index
				attack_held = true
				_pressed_flash["attack"] = 0.15
			elif b != "":
				_pending[b] = true
				_pressed_flash[b] = 0.15
			elif p.x < _screen().x * 0.5 and _stick_index == -1:
				_stick_index = event.index
				_stick_origin = p
				_stick_pos = p
				move_vector = Vector2.ZERO
			else:
				return
			get_viewport().set_input_as_handled()
		else:
			if event.index == _stick_index:
				_stick_index = -1
				move_vector = Vector2.ZERO
			if event.index == _attack_index:
				_attack_index = -1
				attack_held = false
	elif event is InputEventScreenDrag:
		if event.index == _stick_index:
			_stick_pos = event.position
			var d: Vector2 = _stick_pos - _stick_origin
			if d.length() > STICK_RADIUS:
				# Let the joystick follow the thumb if it drifts too far.
				_stick_origin = _stick_pos - d.normalized() * STICK_RADIUS
				d = _stick_pos - _stick_origin
			move_vector = d / STICK_RADIUS if d.length() > 3.0 else Vector2.ZERO
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	for k in _pressed_flash.keys():
		_pressed_flash[k] = maxf(0.0, _pressed_flash[k] - delta)
	queue_redraw()


func _draw() -> void:
	# Joystick
	if _stick_index != -1:
		draw_circle(_stick_origin, STICK_RADIUS, Color(1, 1, 1, 0.08))
		draw_arc(_stick_origin, STICK_RADIUS, 0, TAU, 32, Color(1, 1, 1, 0.25), 1.5)
		draw_circle(_stick_origin + move_vector * STICK_RADIUS, 12.0, Color(1, 1, 1, 0.3))
	else:
		var hint := Vector2(70, _screen().y - 70)
		draw_arc(hint, STICK_RADIUS, 0, TAU, 32, Color(1, 1, 1, 0.08), 1.0)

	var font := ThemeDB.fallback_font
	var buttons := _buttons()
	for key in buttons:
		var b: Dictionary = buttons[key]
		var active: bool = (key == "attack" and attack_held) or _pressed_flash.get(key, 0.0) > 0.0
		var fill := Color(1, 1, 1, 0.22 if active else 0.1)
		draw_circle(b.pos, b.r, fill)
		draw_arc(b.pos, b.r, 0, TAU, 32, Color(1, 1, 1, 0.35), 1.5)
		# Cooldown sweep
		var cd := _cooldown_fraction(key)
		if cd > 0.0:
			draw_arc(b.pos, b.r - 3.0, -PI / 2, -PI / 2 + TAU * cd, 24, Color(0, 0, 0, 0.55), 5.0)
		var label: String = b.label
		if key == "item" and is_instance_valid(hero):
			label = "POT %d" % hero.potions
		var fs := 8
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, b.pos + Vector2(-w / 2.0, 3), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.75))


func _cooldown_fraction(key: String) -> float:
	if not is_instance_valid(hero):
		return 0.0
	match key:
		"dodge":
			return hero.dodge_cd / (hero.DODGE_COOLDOWN * hero.dodge_cd_mult)
		"skill":
			return hero.bash_cd / (hero.BASH_COOLDOWN * hero.bash_cd_mult)
	return 0.0
