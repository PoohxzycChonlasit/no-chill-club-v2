extends Node2D

func _draw() -> void:
	var back_wall := PackedVector2Array([
		Vector2(34, 185), Vector2(180, 112), Vector2(326, 185),
		Vector2(326, 213), Vector2(180, 141), Vector2(34, 213)
	])
	draw_colored_polygon(back_wall, Color("#17233f"))
	draw_polyline(PackedVector2Array([Vector2(34, 185), Vector2(180, 112), Vector2(326, 185)]), Color("#37e6db"), 2.0, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(34, 185), Vector2(180, 253), Vector2(180, 578), Vector2(34, 492)
	]), Color("#10172b"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(326, 185), Vector2(180, 253), Vector2(180, 578), Vector2(326, 492)
	]), Color("#171c34"))
	var floor_points := PackedVector2Array([
		Vector2(180, 135), Vector2(326, 206), Vector2(326, 492),
		Vector2(180, 578), Vector2(34, 492), Vector2(34, 206)
	])
	draw_colored_polygon(floor_points, Color("#141b32"))
	draw_polyline(floor_points, Color("#4e7191"), 2.0, true)
	for row: int in range(0, 8):
		var y := 218.0 + float(row) * 40.0
		var spread := 143.0 - absf(y - 360.0) * 0.22
		draw_line(Vector2(180.0 - spread, y), Vector2(180.0 + spread, y), Color(0.20, 0.36, 0.48, 0.30), 1.0, true)
	for column: int in range(-3, 4):
		var x := 180.0 + float(column) * 38.0
		draw_line(Vector2(x - 25.0, 204.0), Vector2(x + 33.0, 492.0), Color(0.20, 0.36, 0.48, 0.22), 1.0, true)
	for side: int in range(0, 5):
		var y := 229.0 + float(side) * 54.0
		draw_line(Vector2(37, y), Vector2(62, y + 13), Color("#264663"), 1.0, true)
		draw_line(Vector2(323, y), Vector2(298, y + 13), Color("#264663"), 1.0, true)
	draw_line(Vector2(54, 211), Vector2(54, 488), Color(0.16, 0.87, 0.82, 0.25), 1.0, true)
	draw_line(Vector2(306, 211), Vector2(306, 488), Color(0.94, 0.24, 0.76, 0.25), 1.0, true)
	draw_circle(Vector2(180, 146), 3.0, Color("#ff4ecb"))
	draw_circle(Vector2(52, 211), 3.0, Color("#47f6dd"))
	draw_circle(Vector2(308, 211), 3.0, Color("#47f6dd"))
