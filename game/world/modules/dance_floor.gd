extends Node2D

func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(180, 260), Vector2(257, 299), Vector2(180, 339), Vector2(103, 299)
	]), Color("#261b48"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(180, 267), Vector2(244, 299), Vector2(180, 332), Vector2(116, 299)
	]), Color("#37205b"))
	draw_polyline(PackedVector2Array([
		Vector2(180, 260), Vector2(257, 299), Vector2(180, 339), Vector2(103, 299), Vector2(180, 260)
	]), Color("#fa3ac7"), 2.0, true)
	for row: int in range(0, 3):
		var y := 286.0 + float(row) * 10.0
		draw_line(Vector2(131.0 + float(row) * 7.0, y), Vector2(229.0 - float(row) * 7.0, y), Color(0.25, 0.95, 0.94, 0.32), 1.0, true)
	draw_circle(Vector2(180, 300), 3.0, Color("#f9d56e"))
	draw_circle(Vector2(131, 302), 2.2, Color("#67f5df"))
	draw_circle(Vector2(229, 302), 2.2, Color("#67f5df"))
	draw_string(ThemeDB.fallback_font, Vector2(157, 349), "DANCE", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff73dc"))
