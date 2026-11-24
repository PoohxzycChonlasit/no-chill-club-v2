class_name CharacterView
extends Node2D

const APPEARANCES: Dictionary = {
	&"look_satin": preload("res://game/characters/appearances/look_satin.tres"),
	&"look_cobalt": preload("res://game/characters/appearances/look_cobalt.tres")
}
const FACING_KEYS: Array[StringName] = [&"front", &"right", &"back", &"left"]
const RIG_PARTS: Array[StringName] = [&"Torso", &"Head", &"ArmL", &"ArmR", &"LegL", &"LegR"]

@onready var _parts: Node2D = $CharacterParts
@onready var _animation_player: AnimationPlayer = $AnimationPlayer
@onready var _name_tag: Label = $NameTag
@onready var _anchor_guide: Node2D = $AnchorGuide
@onready var _layer_debug: Label = $LayerOrderDebug

var actor_id: String = ""
var display_name: String = ""
var appearance_key: StringName = &""
var activity_key: String = ""
var lifecycle: String = "idle"
var current_animation: StringName = &""
var current_facing: StringName = &"front"
var last_resource_error: String = ""

var _appearance: CharacterAppearance
var _art: Node2D
var _has_last_actor_position := false
var _last_actor_position := Vector2.ZERO
var _motion_speed := 1.0

func _ready() -> void:
	_animation_player.root_node = NodePath("..")
	set_appearance(&"look_satin")
	play_animation(&"idle", true)

func sync_from_actor(actor: ActorState) -> void:
	if actor == null:
		return
	actor_id = actor.actor_id
	display_name = actor.display_name
	activity_key = actor.current_activity
	lifecycle = actor.lifecycle
	set_appearance(StringName(actor.appearance_key))
	if _has_last_actor_position:
		var movement := actor.position - _last_actor_position
		var direction := direction_from_delta(movement)
		if not direction.is_empty():
			set_facing_direction(direction)
	_last_actor_position = actor.position
	_has_last_actor_position = true
	position = actor.position
	z_index = clampi(roundi(actor.position.y), 0, 4090)
	_name_tag.text = actor.display_name
	play_animation(StringName(actor.animation_key))
	queue_redraw()

func set_appearance(value: StringName) -> bool:
	var definition := APPEARANCES.get(value) as CharacterAppearance
	if definition == null or definition.art_scene == null:
		last_resource_error = "Missing character appearance resource: %s" % String(value)
		return false
	if _appearance == definition and _art != null:
		last_resource_error = ""
		return true
	var replacement := definition.art_scene.instantiate() as Node2D
	if replacement == null:
		last_resource_error = "Appearance scene did not instantiate: %s" % String(value)
		return false
	if _art != null:
		_parts.remove_child(_art)
		_art.queue_free()
	_appearance = definition
	appearance_key = definition.appearance_key
	display_name = definition.display_name
	last_resource_error = ""
	_art = replacement
	_art.name = "Art"
	_parts.add_child(_art)
	_set_facing_art()
	_set_layer_order()
	_name_tag.text = display_name
	if not current_animation.is_empty():
		play_animation(current_animation, true)
	return true

func play_animation(value: StringName, restart: bool = false) -> bool:
	if _animation_player == null:
		return false
	var target := value
	if not _animation_player.has_animation(target):
		last_resource_error = "Missing character animation resource: %s" % String(value)
		target = &"idle"
		if not _animation_player.has_animation(target):
			return false
	else:
		last_resource_error = ""
	if target == current_animation and not restart:
		return true
	_animation_player.stop()
	if _animation_player.has_animation(&"RESET"):
		_animation_player.play(&"RESET")
		_animation_player.seek(0.0, true)
	_animation_player.play(target, 0.08, _motion_speed)
	current_animation = target
	return true

func set_facing_direction(value: StringName) -> bool:
	if value not in FACING_KEYS:
		last_resource_error = "Unsupported facing direction: %s" % String(value)
		return false
	last_resource_error = ""
	if current_facing == value:
		return true
	current_facing = value
	_set_facing_art()
	_set_layer_order()
	return true

func set_playback_speed(value: float) -> void:
	_motion_speed = clampf(value, 0.5, 1.6)
	_animation_player.speed_scale = _motion_speed

func show_anchor_guide(value: bool) -> void:
	_anchor_guide.visible = value

func show_layer_debug(value: bool) -> void:
	_layer_debug.visible = value

func get_animation_player() -> AnimationPlayer:
	return _animation_player

func get_art_root() -> Node2D:
	return _art

func get_appearance_resource() -> CharacterAppearance:
	return _appearance

static func direction_from_delta(delta: Vector2) -> StringName:
	if delta.length_squared() <= 0.01:
		return &""
	if absf(delta.x) >= absf(delta.y):
		return &"right" if delta.x > 0.0 else &"left"
	return &"front" if delta.y > 0.0 else &"back"

func _set_facing_art() -> void:
	if _art == null:
		return
	var group_name := "Front"
	match current_facing:
		&"left", &"right":
			group_name = "Side"
		&"back":
			group_name = "Back"
	_art.scale.x = -1.0 if current_facing == &"left" else 1.0
	for part_name: StringName in RIG_PARTS:
		var part := _art.get_node_or_null(NodePath(String(part_name))) as Node2D
		if part == null:
			continue
		for direction_name: String in ["Front", "Side", "Back"]:
			var direction_art := part.get_node_or_null(direction_name) as Node2D
			if direction_art != null:
				direction_art.visible = direction_name == group_name

func _set_layer_order() -> void:
	if _art == null:
		return
	var layer_map: Dictionary
	match current_facing:
		&"front":
			layer_map = {"LegL": 0, "LegR": 1, "ArmL": 2, "Torso": 3, "ArmR": 4, "Head": 5}
		&"back":
			layer_map = {"ArmR": 0, "LegR": 1, "Torso": 2, "LegL": 3, "ArmL": 4, "Head": 5}
		&"left":
			layer_map = {"ArmR": 0, "LegR": 1, "Torso": 2, "ArmL": 3, "LegL": 4, "Head": 5}
		_:
			layer_map = {"ArmL": 0, "LegL": 1, "Torso": 2, "ArmR": 3, "LegR": 4, "Head": 5}
	for part_name: String in layer_map:
		var part := _art.get_node_or_null(part_name) as Node2D
		if part != null:
			part.z_index = int(layer_map[part_name])

func _draw() -> void:
	if activity_key != "gift_performance":
		return
	for index: int in range(6):
		var angle := float(index) * TAU / 6.0 + float(Time.get_ticks_msec() % 800) / 800.0
		var center := Vector2(cos(angle) * 19.0, -55.0 + sin(angle) * 18.0)
		var star := PackedVector2Array([
			center + Vector2(0, -3), center + Vector2(1, -1), center + Vector2(3, 0),
			center + Vector2(1, 1), center + Vector2(0, 3), center + Vector2(-1, 1),
			center + Vector2(-3, 0), center + Vector2(-1, -1)
		])
		draw_colored_polygon(star, Color("#ffe06b") if index % 2 == 0 else Color("#ff66dc"))
