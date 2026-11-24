class_name CharacterPreview
extends Node2D

const CHARACTER_RIG: PackedScene = preload("res://game/characters/character_rig.tscn")
const LOOK_SATIN := &"look_satin"
const LOOK_COBALT := &"look_cobalt"
const ANIMATION_KEYS: Array[StringName] = [
	&"idle", &"walk", &"dance_side_step", &"dance_shoulder_pop",
	&"dance_arm_wave", &"dance_micro_turn", &"cheer"
]
const FACING_KEYS: Array[StringName] = [&"front", &"right", &"back", &"left"]

var satin_character: CharacterView
var cobalt_character: CharacterView
var _appearance_choice: OptionButton
var _animation_choice: OptionButton
var _facing_choice: OptionButton
var _speed_slider: HSlider
var _anchor_toggle: CheckBox
var _layers_toggle: CheckBox

func _ready() -> void:
	var first := CHARACTER_RIG.instantiate() as CharacterView
	var second := CHARACTER_RIG.instantiate() as CharacterView
	first.name = "PreviewSatin"
	second.name = "PreviewCobalt"
	first.position = Vector2(110, 424)
	second.position = Vector2(250, 424)
	first.scale = Vector2(1.2, 1.2)
	second.scale = Vector2(1.2, 1.2)
	add_child(first)
	add_child(second)
	satin_character = first
	cobalt_character = second
	satin_character.set_appearance(LOOK_SATIN)
	cobalt_character.set_appearance(LOOK_COBALT)
	satin_character.set_facing_direction(&"front")
	cobalt_character.set_facing_direction(&"front")
	_create_controls()
	apply_preview(&"idle", &"front", 1.0, false, false)

func apply_preview(animation_key: StringName, facing: StringName, speed: float, show_anchors: bool, show_layers: bool) -> void:
	if _animation_choice != null:
		_animation_choice.select(maxi(0, ANIMATION_KEYS.find(animation_key)))
		_facing_choice.select(maxi(0, FACING_KEYS.find(facing)))
		_speed_slider.value = speed
		_anchor_toggle.button_pressed = show_anchors
		_layers_toggle.button_pressed = show_layers
	for character: CharacterView in [satin_character, cobalt_character]:
		if character == null:
			continue
		character.set_appearance(LOOK_SATIN if character == satin_character else LOOK_COBALT)
		character.set_facing_direction(facing)
		character.set_playback_speed(speed)
		character.show_anchor_guide(show_anchors)
		character.show_layer_debug(show_layers)
		character.play_animation(animation_key, true)

func set_appearance_mode(mode: int) -> void:
	if _appearance_choice != null:
		_appearance_choice.select(clampi(mode, 0, 2))
	satin_character.visible = mode != 2
	cobalt_character.visible = mode != 1

func _create_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PreviewControls"
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var panel := PanelContainer.new()
	panel.position = Vector2(9, 9)
	panel.size = Vector2(342, 232)
	panel.add_theme_stylebox_override("panel", _panel_style())
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var title := Label.new()
	title.text = "CHARACTER MOTION PREVIEW"
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color("#78f4e0"))
	box.add_child(title)
	_appearance_choice = _make_option(box, "Appearance", ["Both", "Satin", "Cobalt"])
	_animation_choice = _make_option(box, "Animation", [
		"idle", "walk", "dance_side_step", "dance_shoulder_pop",
		"dance_arm_wave", "dance_micro_turn", "cheer"
	])
	_facing_choice = _make_option(box, "Facing", ["front", "right", "back", "left"])
	_speed_slider = HSlider.new()
	_speed_slider.min_value = 0.5
	_speed_slider.max_value = 1.6
	_speed_slider.step = 0.1
	_speed_slider.value = 1.0
	_speed_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_speed_slider.value_changed.connect(_on_controls_changed)
	var speed_row := HBoxContainer.new()
	var speed_label := Label.new()
	speed_label.text = "Speed"
	speed_label.custom_minimum_size.x = 72
	speed_row.add_child(speed_label)
	speed_row.add_child(_speed_slider)
	box.add_child(speed_row)
	var toggle_row := HBoxContainer.new()
	_anchor_toggle = CheckBox.new()
	_anchor_toggle.text = "Foot anchor"
	_layers_toggle = CheckBox.new()
	_layers_toggle.text = "Layer order"
	toggle_row.add_child(_anchor_toggle)
	toggle_row.add_child(_layers_toggle)
	box.add_child(toggle_row)
	_appearance_choice.item_selected.connect(_on_appearance_changed)
	_animation_choice.item_selected.connect(_on_controls_changed)
	_facing_choice.item_selected.connect(_on_controls_changed)
	_anchor_toggle.toggled.connect(_on_controls_changed)
	_layers_toggle.toggled.connect(_on_controls_changed)
	var prompt := Label.new()
	prompt.text = "Two distinct adult looks · shared editable rig + clips"
	prompt.add_theme_font_size_override("font_size", 7)
	prompt.add_theme_color_override("font_color", Color("#c8c6dd"))
	box.add_child(prompt)

func _make_option(parent: VBoxContainer, label_text: String, options: Array[String]) -> OptionButton:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size.x = 72
	row.add_child(label)
	var choice := OptionButton.new()
	choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for option: String in options:
		choice.add_item(option)
	row.add_child(choice)
	parent.add_child(row)
	return choice

func _on_appearance_changed(index: int) -> void:
	set_appearance_mode(index)

func _on_controls_changed(_value: Variant = null) -> void:
	var clip := ANIMATION_KEYS[_animation_choice.selected]
	var facing := FACING_KEYS[_facing_choice.selected]
	apply_preview(clip, facing, _speed_slider.value, _anchor_toggle.button_pressed, _layers_toggle.button_pressed)

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.035, 0.075, 0.94)
	style.border_color = Color(0.25, 0.88, 0.85, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(360, 640)), Color("#090d1c"))
	draw_rect(Rect2(Vector2(28, 350), Vector2(304, 108)), Color(0.07, 0.09, 0.16, 0.65))
	draw_line(Vector2(28, 459), Vector2(332, 459), Color(0.19, 0.88, 0.81, 0.68), 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(80, 492), "FRONT  ·  SIDE  ·  BACK", HORIZONTAL_ALIGNMENT_CENTER, 200, 8, Color("#a8b5d2"))
