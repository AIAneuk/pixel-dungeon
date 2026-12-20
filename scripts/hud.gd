extends Control
## HUD: health, lantern light, wave counter, pause and the death screen.

signal restart_requested

const DEATH_LINES := [
	"The dark keeps what it takes. Including your boots.",
	"Your lantern has been added to the Lost and Found.",
	"The skeletons will be telling this story for weeks.",
	"Somewhere, a Grave Brute is doing a little victory dance.",
	"Good news: you are now very well ventilated.",
	"The crypt thanks you for your donation of one (1) Warden.",
]

var hero: Node
var wave := 0
var message := ""
var message_time := 0.0

var _pause_button: Button
var _pause_panel: PanelContainer
var _death_panel: PanelContainer
var _death_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS

	_pause_button = Button.new()
	_pause_button.text = "II"
	_pause_button.add_theme_font_size_override("font_size", 10)
	_pause_button.size = Vector2(24, 20)
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.pressed.connect(toggle_pause)
	add_child(_pause_button)

	_pause_panel = _make_panel("Paused", [["Resume", toggle_pause], ["Restart", func(): restart_requested.emit()]])
	_pause_panel.visible = false

	_death_panel = _make_panel("You died", [["Try again", func(): restart_requested.emit()]])
	_death_label = Label.new()
	_death_label.add_theme_font_size_override("font_size", 9)
	_death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_death_label.custom_minimum_size = Vector2(240, 0)
	_death_panel.get_child(0).add_child(_death_label)
	_death_panel.get_child(0).move_child(_death_label, 1)
	_death_panel.visible = false


func _make_panel(title: String, buttons: Array) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.1, 0.92)
	style.border_color = Color("ffcf5a")
	style.set_border_width_all(1)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 16)
	t.add_theme_color_override("font_color", Color("ffcf5a"))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	for b in buttons:
		var btn := Button.new()
		btn.text = b[0]
		btn.add_theme_font_size_override("font_size", 11)
		btn.custom_minimum_size = Vector2(120, 26)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(b[1])
		box.add_child(btn)
	add_child(panel)
	return panel


func toggle_pause() -> void:
	if _death_panel.visible:
		return
	get_tree().paused = not get_tree().paused
	_pause_panel.visible = get_tree().paused


func show_death(waves_cleared: int, seed_value: int) -> void:
	var line: String = DEATH_LINES[randi() % DEATH_LINES.size()]
	_death_label.text = "%s\n\nWaves survived: %d\nRun seed: %d\nAll run gear is lost." % [line, waves_cleared, seed_value]
	_death_panel.visible = true
	_pause_button.visible = false


func show_message(text: String, seconds := 2.5) -> void:
	message = text
	message_time = seconds


func _notification(what: int) -> void:
	# Pause straight away if the phone switches to another app or a call comes in.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_inside_tree() and not get_tree().paused and not _death_panel.visible:
			toggle_pause()


func _process(delta: float) -> void:
	message_time = maxf(0.0, message_time - delta)
	_pause_button.position = Vector2(get_viewport_rect().size.x - 30, 6)
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(hero):
		return
	var font := ThemeDB.fallback_font
	# Health bar
	_bar(Vector2(8, 8), Vector2(90, 7), float(hero.hp) / hero.MAX_HP, Color("e0465a"), "HP")
	# Light bar
	_bar(Vector2(8, 20), Vector2(90, 7), hero.light / Game.LIGHT_MAX, Color("ffcf5a"), "LIGHT")
	draw_string(font, Vector2(8, 42), "Wave %d" % wave, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.8))
	if hero.light <= 20.0 and int(Time.get_ticks_msec() / 400) % 2 == 0:
		draw_string(font, Vector2(60, 42), "find a brazier!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("ffcf5a"))
	if message_time > 0.0:
		var s := get_viewport_rect().size
		var fs := 14
		var w := font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var a := clampf(message_time / 0.5, 0.0, 1.0)
		draw_string_outline(font, Vector2((s.x - w) / 2.0, 70), message, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, a))
		draw_string(font, Vector2((s.x - w) / 2.0, 70), message, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 0.9, 0.6, a))


func _bar(pos: Vector2, size_v: Vector2, frac: float, color: Color, label: String) -> void:
	draw_rect(Rect2(pos - Vector2(1, 1), size_v + Vector2(2, 2)), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(pos, Vector2(size_v.x * clampf(frac, 0.0, 1.0), size_v.y)), color)
	draw_string(ThemeDB.fallback_font, pos + Vector2(size_v.x + 4, 7), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 1, 1, 0.6))
