class_name CharacterView
extends Node2D

var actor_id: String = ""
var display_name: String = ""
var appearance_key: String = ""
var activity_key: String = ""
var lifecycle: String = "idle"
var current_animation: String = ""

var _visual := Node2D.new()
var _name_tag := Label.new()
var _animation_player := AnimationPlayer.new()
var _top_color := Color("#ee53c8")
var _hair_color := Color("#183243")
var _skin_color := Color("#d89a76")
var _leg_color := Color("#202642")
var _shoe_color := Color("#55f2db")

func _ready() -> void:
	_create_appearance()
	_animation_player.root_node = NodePath("..")
	_animation_player.name = "AnimationPlayer"
	_animation_player.add_animation_library("", _make_library())
	add_child(_animation_player)
	_animation_player.play("idle")
	current_animation = "idle"

func sync_from_actor(actor: ActorState) -> void:
	if actor == null:
		return
	actor_id = actor.actor_id
	display_name = actor.display_name
	activity_key = actor.current_activity
	lifecycle = actor.lifecycle
	position = actor.position
	z_index = clampi(roundi(actor.position.y), 0, 4090)
	set_appearance(actor.appearance_key)
	_name_tag.text = actor.display_name
	var requested := actor.animation_key
	if requested != current_animation:
		if _animation_player.has_animation(requested):
			_animation_player.play(requested)
		else:
			_animation_player.play("idle")
			requested = "idle"
		current_animation = requested
	queue_redraw()

func set_appearance(value: String) -> void:
	if appearance_key == value:
		return
	appearance_key = value
	_apply_appearance()

func _create_appearance() -> void:
	var shadow := Polygon2D.new()
	shadow.name = "Shadow"
	shadow.polygon = PackedVector2Array([
		Vector2(-13, -1), Vector2(-9, -5), Vector2(5, -5),
		Vector2(13, -1), Vector2(8, 3), Vector2(-8, 3)
	])
	shadow.color = Color(0.01, 0.02, 0.05, 0.55)
	add_child(shadow)
	_visual.name = "Visual"
	add_child(_visual)
	_create_leg("LegL", Vector2(-4.5, -22.0), -1)
	_create_leg("LegR", Vector2(4.5, -22.0), 1)
	var torso := Polygon2D.new()
	torso.name = "Torso"
	torso.position = Vector2(0, -37)
	torso.polygon = PackedVector2Array([
		Vector2(-8, -11), Vector2(-5, -14), Vector2(5, -14), Vector2(8, -11),
		Vector2(10, 4), Vector2(6, 13), Vector2(-6, 13), Vector2(-10, 4)
	])
	torso.color = _top_color
	_visual.add_child(torso)
	var jacket_line := Line2D.new()
	jacket_line.name = "JacketSeam"
	jacket_line.points = PackedVector2Array([Vector2(0, -10), Vector2(0, 8)])
	jacket_line.width = 1.2
	jacket_line.default_color = Color(1.0, 0.91, 0.98, 0.8)
	torso.add_child(jacket_line)
	_create_arm("ArmL", Vector2(-7.0, -46.0), -1)
	_create_arm("ArmR", Vector2(7.0, -46.0), 1)
	_create_head()
	_name_tag.position = Vector2(-29, -91)
	_name_tag.size = Vector2(58, 12)
	_name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_tag.add_theme_font_size_override("font_size", 8)
	_name_tag.add_theme_color_override("font_color", Color("#f5e8ff"))
	_name_tag.add_theme_color_override("font_shadow_color", Color("#111324"))
	_name_tag.add_theme_constant_override("shadow_offset_x", 1)
	_name_tag.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_name_tag)

func _create_leg(node_name: String, pivot: Vector2, side: int) -> void:
	var leg := Node2D.new()
	leg.name = node_name
	leg.position = pivot
	_visual.add_child(leg)
	var limb := Line2D.new()
	limb.name = "Limb"
	limb.points = PackedVector2Array([Vector2.ZERO, Vector2(0, 19)])
	limb.width = 5.5
	limb.default_color = _leg_color
	leg.add_child(limb)
	var shoe := Polygon2D.new()
	shoe.name = "Shoe"
	shoe.position = Vector2(float(side) * 1.5, 18.0)
	shoe.polygon = PackedVector2Array([
		Vector2(-2, -1), Vector2(4, -1), Vector2(6, 2), Vector2(1, 4), Vector2(-3, 2)
	])
	shoe.color = _shoe_color
	leg.add_child(shoe)

func _create_arm(node_name: String, pivot: Vector2, side: int) -> void:
	var arm := Node2D.new()
	arm.name = node_name
	arm.position = pivot
	_visual.add_child(arm)
	var limb := Line2D.new()
	limb.name = "Limb"
	limb.points = PackedVector2Array([Vector2.ZERO, Vector2(float(side) * 14.0, 13.0)])
	limb.width = 4.8
	limb.default_color = _top_color.lightened(0.08)
	arm.add_child(limb)
	var hand := Polygon2D.new()
	hand.name = "Hand"
	hand.position = Vector2(float(side) * 14.0, 13.0)
	hand.polygon = _circle_points(2.6, 8)
	hand.color = _skin_color
	arm.add_child(hand)

func _create_head() -> void:
	var head := Node2D.new()
	head.name = "Head"
	head.position = Vector2(0, -59)
	_visual.add_child(head)
	var face := Polygon2D.new()
	face.name = "Face"
	face.polygon = _circle_points(9.1, 14)
	face.color = _skin_color
	head.add_child(face)
	var hair := Polygon2D.new()
	hair.name = "Hair"
	hair.polygon = PackedVector2Array([
		Vector2(-9, -1), Vector2(-8, -8), Vector2(-3, -11), Vector2(4, -10),
		Vector2(9, -5), Vector2(7, -1), Vector2(3, -4), Vector2(-1, -3), Vector2(-6, 1)
	])
	hair.color = _hair_color
	head.add_child(hair)
	var eye_left := Polygon2D.new()
	eye_left.name = "EyeL"
	eye_left.position = Vector2(-3.3, -0.5)
	eye_left.polygon = _circle_points(0.8, 6)
	eye_left.color = Color("#252337")
	head.add_child(eye_left)
	var eye_right := Polygon2D.new()
	eye_right.name = "EyeR"
	eye_right.position = Vector2(3.0, -0.5)
	eye_right.polygon = _circle_points(0.8, 6)
	eye_right.color = Color("#252337")
	head.add_child(eye_right)

func _apply_appearance() -> void:
	match appearance_key:
		"look_cobalt":
			_top_color = Color("#46d6e9")
			_hair_color = Color("#46349a")
			_skin_color = Color("#a96556")
			_leg_color = Color("#26264b")
			_shoe_color = Color("#f5d577")
		_:
			_top_color = Color("#ed4cb8")
			_hair_color = Color("#183243")
			_skin_color = Color("#d89a76")
			_leg_color = Color("#202642")
			_shoe_color = Color("#55f2db")
	var torso := _visual.get_node("Torso") as Polygon2D
	torso.color = _top_color
	var jacket_line := torso.get_node("JacketSeam") as Line2D
	jacket_line.default_color = Color(1.0, 0.91, 0.98, 0.8)
	for limb_name: String in ["ArmL", "ArmR"]:
		var limb := _visual.get_node(limb_name + "/Limb") as Line2D
		limb.default_color = _top_color.lightened(0.08)
		var hand := _visual.get_node(limb_name + "/Hand") as Polygon2D
		hand.color = _skin_color
	for leg_name: String in ["LegL", "LegR"]:
		var limb := _visual.get_node(leg_name + "/Limb") as Line2D
		limb.default_color = _leg_color
		var shoe := _visual.get_node(leg_name + "/Shoe") as Polygon2D
		shoe.color = _shoe_color
	var face := _visual.get_node("Head/Face") as Polygon2D
	face.color = _skin_color
	var hair := _visual.get_node("Head/Hair") as Polygon2D
	hair.color = _hair_color
	if appearance_key == "look_cobalt":
		hair.polygon = PackedVector2Array([
			Vector2(-10, 1), Vector2(-9, -7), Vector2(-5, -12), Vector2(2, -11),
			Vector2(8, -7), Vector2(10, 0), Vector2(7, 5), Vector2(4, 2),
			Vector2(1, 5), Vector2(-2, 2), Vector2(-6, 5)
		])
	else:
		hair.polygon = PackedVector2Array([
			Vector2(-9, -1), Vector2(-8, -8), Vector2(-3, -11), Vector2(4, -10),
			Vector2(9, -5), Vector2(7, -1), Vector2(3, -4), Vector2(-1, -3), Vector2(-6, 1)
		])

func _make_library() -> AnimationLibrary:
	var library := AnimationLibrary.new()
	library.add_animation("idle", _make_animation(1.5, true, {
		"Visual/Torso:position": [[0.0, Vector2(0, -37)], [0.75, Vector2(0, -38)], [1.5, Vector2(0, -37)]],
		"Visual/ArmL:rotation": [[0.0, -0.08], [0.75, 0.05], [1.5, -0.08]],
		"Visual/ArmR:rotation": [[0.0, 0.08], [0.75, -0.05], [1.5, 0.08]]
	}))
	library.add_animation("walk", _make_animation(0.48, true, {
		"Visual/LegL:rotation": [[0.0, -0.38], [0.24, 0.38], [0.48, -0.38]],
		"Visual/LegR:rotation": [[0.0, 0.38], [0.24, -0.38], [0.48, 0.38]],
		"Visual/ArmL:rotation": [[0.0, 0.28], [0.24, -0.28], [0.48, 0.28]],
		"Visual/ArmR:rotation": [[0.0, -0.28], [0.24, 0.28], [0.48, -0.28]],
		"Visual/Torso:position": [[0.0, Vector2(0, -37)], [0.24, Vector2(0, -39)], [0.48, Vector2(0, -37)]]
	}))
	library.add_animation("dance_side_step", _make_animation(1.2, true, {
		"Visual/LegL:rotation": [[0.0, -0.55], [0.3, 0.32], [0.6, 0.1], [0.9, 0.42], [1.2, -0.55]],
		"Visual/LegR:rotation": [[0.0, 0.35], [0.3, -0.48], [0.6, -0.25], [0.9, -0.38], [1.2, 0.35]],
		"Visual/ArmL:rotation": [[0.0, -0.9], [0.3, 0.45], [0.6, 0.7], [0.9, -0.7], [1.2, -0.9]],
		"Visual/ArmR:rotation": [[0.0, 0.75], [0.3, -0.8], [0.6, -0.45], [0.9, 0.55], [1.2, 0.75]],
		"Visual/Torso:rotation": [[0.0, -0.1], [0.3, 0.12], [0.6, 0.04], [0.9, -0.12], [1.2, -0.1]],
		"Visual/Torso:position": [[0.0, Vector2(-2, -38)], [0.3, Vector2(2, -40)], [0.6, Vector2(1, -37)], [0.9, Vector2(-2, -39)], [1.2, Vector2(-2, -38)]]
	}))
	library.add_animation("dance_shoulder_pop", _make_animation(1.0, true, {
		"Visual/ArmL:rotation": [[0.0, -1.45], [0.22, -0.05], [0.5, -1.65], [0.74, -0.1], [1.0, -1.45]],
		"Visual/ArmR:rotation": [[0.0, 0.1], [0.22, 1.35], [0.5, 0.05], [0.74, 1.5], [1.0, 0.1]],
		"Visual/LegL:rotation": [[0.0, -0.28], [0.5, 0.24], [1.0, -0.28]],
		"Visual/LegR:rotation": [[0.0, 0.25], [0.5, -0.32], [1.0, 0.25]],
		"Visual/Torso:rotation": [[0.0, -0.17], [0.22, 0.18], [0.5, -0.16], [0.74, 0.2], [1.0, -0.17]],
		"Visual/Torso:position": [[0.0, Vector2(0, -39)], [0.22, Vector2(0, -35)], [0.5, Vector2(0, -39)], [0.74, Vector2(0, -35)], [1.0, Vector2(0, -39)]]
	}))
	library.add_animation("dance_arm_wave", _make_animation(1.35, true, {
		"Visual/ArmL:rotation": [[0.0, -2.2], [0.32, -1.1], [0.68, -2.65], [1.0, -1.2], [1.35, -2.2]],
		"Visual/ArmR:rotation": [[0.0, 0.8], [0.32, 1.4], [0.68, 0.4], [1.0, 1.3], [1.35, 0.8]],
		"Visual/LegL:rotation": [[0.0, -0.18], [0.68, 0.32], [1.35, -0.18]],
		"Visual/LegR:rotation": [[0.0, 0.22], [0.68, -0.3], [1.35, 0.22]],
		"Visual/Torso:rotation": [[0.0, -0.12], [0.32, 0.1], [0.68, 0.15], [1.0, -0.08], [1.35, -0.12]]
	}))
	library.add_animation("dance_micro_turn", _make_animation(1.4, true, {
		"Visual/ArmL:rotation": [[0.0, -0.9], [0.35, -1.4], [0.7, -0.55], [1.05, -1.3], [1.4, -0.9]],
		"Visual/ArmR:rotation": [[0.0, 0.95], [0.35, 0.5], [0.7, 1.45], [1.05, 0.45], [1.4, 0.95]],
		"Visual/LegL:rotation": [[0.0, -0.42], [0.35, 0.12], [0.7, 0.38], [1.05, -0.2], [1.4, -0.42]],
		"Visual/LegR:rotation": [[0.0, 0.32], [0.35, -0.38], [0.7, -0.1], [1.05, 0.4], [1.4, 0.32]],
		"Visual/Torso:rotation": [[0.0, -0.34], [0.35, 0.36], [0.7, -0.42], [1.05, 0.4], [1.4, -0.34]],
		"Visual/Torso:position": [[0.0, Vector2(0, -38)], [0.35, Vector2(1, -39)], [0.7, Vector2(-1, -38)], [1.05, Vector2(0, -40)], [1.4, Vector2(0, -38)]]
	}))
	library.add_animation("cheer", _make_animation(0.85, true, {
		"Visual/ArmL:rotation": [[0.0, -2.0], [0.2, -2.7], [0.45, -1.9], [0.65, -2.6], [0.85, -2.0]],
		"Visual/ArmR:rotation": [[0.0, 2.0], [0.2, 2.7], [0.45, 1.9], [0.65, 2.6], [0.85, 2.0]],
		"Visual/LegL:rotation": [[0.0, 0.05], [0.42, -0.2], [0.85, 0.05]],
		"Visual/LegR:rotation": [[0.0, -0.05], [0.42, 0.2], [0.85, -0.05]],
		"Visual/Torso:position": [[0.0, Vector2(0, -37)], [0.2, Vector2(0, -43)], [0.45, Vector2(0, -37)], [0.65, Vector2(0, -42)], [0.85, Vector2(0, -37)]]
	}))
	return library

func _make_animation(length: float, loop: bool, tracks: Dictionary) -> Animation:
	var animation := Animation.new()
	animation.length = length
	animation.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for path: String in tracks:
		var track := animation.add_track(Animation.TYPE_VALUE)
		animation.track_set_path(track, NodePath(path))
		for key: Array in tracks[path]:
			animation.track_insert_key(track, float(key[0]), key[1])
	return animation

func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index: int in range(segments):
		var angle := TAU * float(index) / float(segments)
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points

func _draw() -> void:
	if activity_key != "gift_performance":
		return
	var flash := Color("#ffe06b")
	for index: int in range(6):
		var angle := float(index) * TAU / 6.0 + float(Time.get_ticks_msec() % 800) / 800.0
		var center := Vector2(cos(angle) * 19.0, -56.0 + sin(angle) * 23.0)
		var star := PackedVector2Array([
			center + Vector2(0, -3), center + Vector2(1, -1), center + Vector2(3, 0),
			center + Vector2(1, 1), center + Vector2(0, 3), center + Vector2(-1, 1),
			center + Vector2(-3, 0), center + Vector2(-1, -1)
		])
		draw_colored_polygon(star, flash if index % 2 == 0 else Color("#ff66dc"))
