class_name PlayerController
extends Node
## PlayerController: turns this phone's touches (or a keyboard) into a
## HeroCommand for one hero each frame.

var hero: Node
var touch: Node  # the on-screen controls, may be null


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(hero):
		return
	var cmd := HeroCommand.new()

	# Keyboard and gamepad (for playing on a PC).
	var key_move := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down"))
	if Input.is_physical_key_pressed(KEY_A): key_move.x -= 1
	if Input.is_physical_key_pressed(KEY_D): key_move.x += 1
	if Input.is_physical_key_pressed(KEY_W): key_move.y -= 1
	if Input.is_physical_key_pressed(KEY_S): key_move.y += 1
	var pad := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if pad.length() > 0.25:
		key_move += pad
	cmd.move = key_move.limit_length(1.0)
	cmd.attack_held = Input.is_physical_key_pressed(KEY_J) or Input.is_physical_key_pressed(KEY_SPACE) \
		or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	cmd.dodge = _pressed_once("dodge", Input.is_physical_key_pressed(KEY_K) or Input.is_physical_key_pressed(KEY_SHIFT) \
		or Input.is_joy_button_pressed(0, JOY_BUTTON_B))
	cmd.skill = _pressed_once("skill", Input.is_physical_key_pressed(KEY_L) or Input.is_joy_button_pressed(0, JOY_BUTTON_X))
	cmd.item = _pressed_once("item", Input.is_physical_key_pressed(KEY_Q) or Input.is_joy_button_pressed(0, JOY_BUTTON_Y))

	# Touch screen.
	if is_instance_valid(touch):
		if touch.move_vector.length() > 0.0:
			cmd.move = touch.move_vector
		cmd.attack_held = cmd.attack_held or touch.attack_held
		cmd.dodge = cmd.dodge or touch.consume("dodge")
		cmd.skill = cmd.skill or touch.consume("skill")
		cmd.item = cmd.item or touch.consume("item")

	hero.command = cmd


var _was_down := {}

func _pressed_once(action: String, down: bool) -> bool:
	var fired: bool = down and not _was_down.get(action, false)
	_was_down[action] = down
	return fired
