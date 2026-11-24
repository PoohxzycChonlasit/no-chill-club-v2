extends Node2D

func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(46, 172), Vector2(91, 149), Vector2(139, 173), Vector2(94, 197)
	]), Color("#302846"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(46, 172), Vector2(94, 197), Vector2(94, 215), Vector2(46, 190)
	]), Color("#1b2035"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(94, 197), Vector2(139, 173), Vector2(139, 192), Vector2(94, 215)
	]), Color("#24233c"))
	draw_polyline(PackedVector2Array([
		Vector2(46, 172), Vector2(91, 149), Vector2(139, 173), Vector2(94, 197), Vector2(46, 172)
	]), Color("#ad63f4"), 1.7, true)
	draw_circle(Vector2(76, 175), 6.0, Color("#35dae3"))
	draw_circle(Vector2(112, 176), 6.0, Color("#fa56c9"))
	draw_line(Vector2(94, 197), Vector2(94, 212), Color("#f7ce65"), 2.0, true)
	draw_string(ThemeDB.fallback_font, Vector2(74, 230), "DJ", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#b88cff"))
