extends Node2D

func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(143, 506), Vector2(180, 486), Vector2(217, 506), Vector2(180, 527)
	]), Color("#202a44"))
	draw_line(Vector2(151, 506), Vector2(151, 480), Color("#4ce8df"), 2.2, true)
	draw_line(Vector2(209, 506), Vector2(209, 480), Color("#4ce8df"), 2.2, true)
	draw_polyline(PackedVector2Array([
		Vector2(151, 481), Vector2(180, 465), Vector2(209, 481)
	]), Color("#b554e8"), 2.2, true)
	draw_circle(Vector2(180, 467), 3.0, Color("#ff6fd3"))
	draw_string(ThemeDB.fallback_font, Vector2(162, 544), "ENTRANCE", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#64e9df"))
