extends Node2D

var max_value := 100.0
var value := 100.0
var size := Vector2(64, 8)
var fill_color := Color(0.25, 0.95, 0.38)

func set_values(current: float, maximum: float) -> void:
	value = max(current, 0.0)
	max_value = max(maximum, 1.0)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-size.x * 0.5, -size.y * 0.5, size.x, size.y), Color(0.08, 0.08, 0.09))
	var ratio := clampf(value / max_value, 0.0, 1.0)
	draw_rect(Rect2(-size.x * 0.5 + 1, -size.y * 0.5 + 1, (size.x - 2) * ratio, size.y - 2), fill_color)
	draw_rect(Rect2(-size.x * 0.5, -size.y * 0.5, size.x, size.y), Color(0.0, 0.0, 0.0), false, 1.0)
