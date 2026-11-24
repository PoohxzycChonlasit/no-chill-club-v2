extends Node2D

func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(240, 176), Vector2(290, 151), Vector2(328, 170), Vector2(278, 197)
	]), Color("#28324a"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(240, 176), Vector2(278, 197), Vector2(278, 220), Vector2(240, 199)
	]), Color("#171d31"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(278, 197), Vector2(328, 170), Vector2(328, 193), Vector2(278, 220)
	]), Color("#202940"))
	draw_polyline(PackedVector2Array([
		Vector2(240, 176), Vector2(290, 151), Vector2(328, 170), Vector2(278, 197), Vector2(240, 176)
	]), Color("#55f4dc"), 1.6, true)
	draw_line(Vector2(248, 187), Vector2(277, 203), Color("#ff6bce"), 2.0, true)
	draw_circle(Vector2(298, 171), 4.0, Color("#f8cf70"))
	draw_circle(Vector2(308, 176), 3.0, Color("#6be9ff"))
	draw_string(ThemeDB.fallback_font, Vector2(278, 225), "BAR", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#72f4de"))
