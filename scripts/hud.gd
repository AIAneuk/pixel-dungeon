extends Control
## HUD: health, lantern light, level, boss health, pause, death and victory.

signal restart_requested
signal relic_chosen(id: String)

const DEATH_LINES := [
	"The dark keeps what it takes. Including your boots.",
	"Your lantern has been added to the Lost and Found.",
	"The Acolytes will be telling this story for weeks.",
	"Somewhere, a Plague Hulk is doing a little victory dance.",
	"Good news: zombie wizards have a great apprenticeship scheme.",
	"The forest has added you to its compost plan.",
	"Good news: you are now very well ventilated.",
	"The woods thank you for your donation of one (1) Warden.",
]

const VICTORY_LINES := [
	"Archmage Mossrot has finally retired. Permanently.",
	"You won! The Grave Mages have filed a formal complaint.",
	"The woods are quiet. Suspiciously quiet. Probably fine.",
]

var hero: Node
var level_text := ""
var enemies_left := 0
var boss: Node
var _fade: ColorRect
var message := ""
var message_time := 0.0

var _pause_button: Button
var _pause_panel: PanelContainer
var _death_panel: PanelContainer
var _death_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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

	_victory_panel = _make_panel("The Gloomwood is cleared", [["Play again", func(): restart_requested.emit()]])
	_victory_label = Label.new()
	_victory_label.add_theme_font_size_override("font_size", 9)
	_victory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_victory_label.custom_minimum_size = Vector2(240, 0)
	_victory_panel.get_child(0).add_child(_victory_label)
	_victory_panel.get_child(0).move_child(_victory_label, 1)
	_victory_panel.visible = false

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	move_child(_fade, 0)


var _victory_panel: PanelContainer
var _victory_label: Label
var _shrine_panel: PanelContainer
var _shrine_choices: Array = []
var choosing := false


## The shrine between levels: pick one of three relics. The game waits.
func show_shrine(choices: Array) -> void:
	_shrine_choices = choices
	choosing = true
	get_tree().paused = true
	if is_instance_valid(_shrine_panel):
		_shrine_panel.get_parent().queue_free()
	_shrine_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.07, 0.94)
	style.border_color = Color("8cff5a")
	style.set_border_width_all(1)
	style.set_content_margin_all(10)
	_shrine_panel.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_shrine_panel.add_child(box)
	var title := Label.new()
	title.text = "A mossy shrine offers a relic. Choose one."
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color("b8f59a"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	for i in choices.size():
		var info: Dictionary = Relics.ALL[choices[i]]
		var btn := Button.new()
		btn.text = "%s\n%s" % [info.name, info.text]
		btn.add_theme_font_size_override("font_size", 9)
		btn.custom_minimum_size = Vector2(280, 34)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(pick.bind(i))
		box.add_child(btn)
	_centered(_shrine_panel)


func pick(index: int) -> void:
	if not choosing:
		return
	choosing = false
	get_tree().paused = false
	_shrine_panel.get_parent().queue_free()
	relic_chosen.emit(_shrine_choices[index])


## Fades the screen to black, runs `middle`, then fades back in.
func fade_through(middle: Callable) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.45)
	t.tween_callback(middle)
	t.tween_interval(0.25)
	t.tween_property(_fade, "color:a", 0.0, 0.5)


func show_victory(seed_value: int, minutes: float) -> void:
	var line: String = VICTORY_LINES[randi() % VICTORY_LINES.size()]
	_victory_label.text = "%s\n\nTime: %d min %02d s\nRun seed: %d" % [line, int(minutes), int(fmod(minutes, 1.0) * 60.0), seed_value]
	_victory_panel.visible = true
	_pause_button.visible = false


func _make_panel(title: String, buttons: Array) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.1, 0.92)
	style.border_color = Color("ffcf5a")
	style.set_border_width_all(1)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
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
	_centered(panel)
	return panel


## Puts a panel in the middle of the screen, whatever the screen's shape.
func _centered(panel: Control) -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(panel)
	add_child(center)
	# Hide the wrapper together with the panel.
	panel.visibility_changed.connect(func(): center.visible = panel.visible)


func toggle_pause() -> void:
	if _death_panel.visible or _victory_panel.visible or choosing:
		return
	get_tree().paused = not get_tree().paused
	_pause_panel.visible = get_tree().paused


func show_death(level_reached: String, seed_value: int) -> void:
	var line: String = DEATH_LINES[randi() % DEATH_LINES.size()]
	_death_label.text = "%s\n\nFell in: %s\nRun seed: %d\nAll run gear is lost." % [line, level_reached, seed_value]
	_death_panel.visible = true
	_pause_button.visible = false


func show_message(text: String, seconds := 2.5) -> void:
	message = text
	message_time = seconds


func _notification(what: int) -> void:
	# Pause straight away if the phone switches to another app or a call comes in.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_inside_tree() and not get_tree().paused and _death_panel and not _death_panel.visible:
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
	_bar(Vector2(8, 8), Vector2(90, 7), float(hero.hp) / hero.max_hp, Color("e0465a"), "HP")
	# Light bar
	_bar(Vector2(8, 20), Vector2(90, 7), hero.light / Game.LIGHT_MAX, Color("ffcf5a"), "LIGHT")
	draw_string(font, Vector2(8, 42), level_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1, 0.8))
	var left_text := "Monsters left: %d" % enemies_left if enemies_left > 0 else "Find the waystone >"
	if not is_instance_valid(boss):
		draw_string(font, Vector2(8, 54), left_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.55))
	if hero.relics.size() > 0:
		var names := []
		for r in hero.relics:
			names.append(Relics.ALL[r].name)
		draw_string(font, Vector2(8, 78), "Relics: " + ", ".join(names), HORIZONTAL_ALIGNMENT_LEFT, 300, 7, Color(0.7, 1.0, 0.55, 0.6))
	if hero.light <= 20.0 and int(Time.get_ticks_msec() / 400) % 2 == 0:
		draw_string(font, Vector2(8, 66), "find a campfire!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("ffcf5a"))
	# Boss health bar
	if is_instance_valid(boss) and boss.state != "sleep" and not boss.dead:
		var s := get_viewport_rect().size
		var w := 220.0
		var p := Vector2((s.x - w) / 2.0, 16)
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(w + 2, 8)), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(p, Vector2(w * float(boss.hp) / boss.max_hp, 6)), Color("c94c3a"))
		var name_w := font.get_string_size(boss.data.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		draw_string_outline(font, Vector2((s.x - name_w) / 2.0, 12), boss.data.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, 3, Color.BLACK)
		draw_string(font, Vector2((s.x - name_w) / 2.0, 12), boss.data.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("ffd8b0"))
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
