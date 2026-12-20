extends Label
## A number that pops up, floats and fades. Used for damage and short notes.


func setup(text_value: String, color: Color) -> void:
	text = text_value
	add_theme_color_override("font_color", color)
	add_theme_color_override("font_outline_color", Color(0, 0, 0))
	add_theme_constant_override("outline_size", 3)
	add_theme_font_size_override("font_size", 9)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	size = Vector2(60, 12)
	pivot_offset = Vector2(30, 6)


func _ready() -> void:
	position -= Vector2(30, 6)
	scale = Vector2(1.4, 1.4)
	var t := create_tween()
	t.tween_property(self, "scale", Vector2.ONE, 0.12)
	t.parallel().tween_property(self, "position:y", position.y - 16.0, 0.6)
	t.tween_property(self, "modulate:a", 0.0, 0.25)
	t.tween_callback(queue_free)
