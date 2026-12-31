extends Control

var left := 0.0
var total := 1.0

func _process(delta: float) -> void:
	if left > 0:
		left -= delta
		queue_redraw()

func _draw() -> void:
	if left <= 0:
		return
	var points := PackedVector2Array([size / 2])
	var sweep := TAU * clampf(left / total, 0.0, 0.999)
	for i in 25:
		points.append(size / 2 + Vector2.from_angle(-PI / 2 - sweep + sweep * i / 24) * size.x * 0.48)
	draw_colored_polygon(points, Color(0, 0, 0, 0.6))
	draw_string(ThemeDB.fallback_font, Vector2(0, size.y / 2 + 5), "%.1f" % left, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13)
