extends Node2D

@onready var label: Label = $Label


func setup(text_value: String, color: Color = Color.WHITE, font_size: int = 18, rise_distance: float = 42.0, duration: float = 0.65) -> void:
	if label == null:
		label = $Label
	label.text = text_value
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)

	scale = Vector2(0.7, 0.7)
	modulate.a = 1.0

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position:y", position.y - rise_distance, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2(1.15, 1.15), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.15).set_delay(0.12)
	tween.tween_property(self, "modulate:a", 0.0, duration * 0.45).set_delay(duration * 0.55)
	tween.chain().tween_callback(queue_free)
