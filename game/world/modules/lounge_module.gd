extends Node2D

func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(39, 271), Vector2(75, 252), Vector2(112, 270), Vector2(76, 291)
	]), Color("#38284d"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(39, 271), Vector2(76, 291), Vector2(76, 307), Vector2(39, 287)
	]), Color("#241b39"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(76, 291), Vector2(112, 270), Vector2(112, 286), Vector2(76, 307)
	]), Color("#302143"))
	draw_polyline(PackedVector2Array([
		Vector2(39, 271), Vector2(75, 252), Vector2(112, 270), Vector2(76, 291), Vector2(39, 271)
	]), Color("#fd74ce"), 1.6, true)
	draw_line(Vector2(50, 278), Vector2(76, 292), Color("#8458ac"), 1.0, true)
	draw_string(ThemeDB.fallback_font, Vector2(43, 316), "SOCIAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#efa3e3"))
