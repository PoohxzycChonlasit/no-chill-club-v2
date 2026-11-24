class_name ClubMain
extends Node2D

const ClubSimulationScript := preload("res://game/simulation/club_simulation.gd")
const MockEventSourceScript := preload("res://integrations/mock/mock_event_source.gd")
const WorldRendererScript := preload("res://game/presentation/world_renderer.gd")

const DEFAULT_SEED := 47472

var simulation: ClubSimulation
var mock_source: MockEventSource
var world_renderer: Node2D
var _canvas: CanvasLayer
var _audience_title: Label
var _audience_subtitle: Label
var _audience_footer: Label
var _owner_panel: PanelContainer
var _owner_status: Label
var _trace_view: Label
var _debug_visible := false
var _ui_refresh_accumulator := 0.0
var _last_command_id := ""

func _ready() -> void:
	get_window().title = "No Chill Club V2 Prototype"
	simulation = ClubSimulationScript.new(DEFAULT_SEED) as ClubSimulation
	mock_source = MockEventSourceScript.new() as MockEventSource
	world_renderer = WorldRendererScript.new() as Node2D
	world_renderer.name = "WorldRenderer"
	add_child(world_renderer)
	world_renderer.bind_simulation(simulation)
	_create_ui()
	_refresh_ui()
	print("NCC-V2 runtime: Godot %s | Compatibility renderer | seed %d" % [
		Engine.get_version_info().get("string", "unknown"),
		DEFAULT_SEED
	])

func _process(delta: float) -> void:
	simulation.advance(delta)
	world_renderer.sync_from_world()
	_ui_refresh_accumulator += delta
	if _ui_refresh_accumulator >= 0.2:
		_ui_refresh_accumulator = 0.0
		_refresh_ui()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	if key.keycode == KEY_F1:
		_set_debug_visible(not _debug_visible)
		get_viewport().set_input_as_handled()
		return
	if key.keycode == KEY_ESCAPE:
		get_tree().quit()
		get_viewport().set_input_as_handled()
		return
	if not _debug_visible:
		return
	match key.keycode:
		KEY_J:
			_send_join()
		KEY_D:
			_send_dance()
		KEY_G:
			_send_gift()
		KEY_R:
			_reset_world()
	get_viewport().set_input_as_handled()

func _create_ui() -> void:
	_canvas = CanvasLayer.new()
	_canvas.name = "PresentationUI"
	add_child(_canvas)
	var root := Control.new()
	root.name = "Overlay"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(root)

	var banner := PanelContainer.new()
	banner.position = Vector2(9, 9)
	banner.size = Vector2(342, 50)
	banner.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.055, 0.105, 0.90), Color(0.25, 0.88, 0.85, 0.8)))
	root.add_child(banner)
	var banner_box := VBoxContainer.new()
	banner_box.add_theme_constant_override("separation", 0)
	banner.add_child(banner_box)
	_audience_title = Label.new()
	_audience_title.text = "NO CHILL CLUB"
	_audience_title.add_theme_font_size_override("font_size", 15)
	_audience_title.add_theme_color_override("font_color", Color("#f8eaff"))
	banner_box.add_child(_audience_title)
	_audience_subtitle = Label.new()
	_audience_subtitle.text = "V2  /  NIGHT SHIFT"
	_audience_subtitle.add_theme_font_size_override("font_size", 8)
	_audience_subtitle.add_theme_color_override("font_color", Color("#69eee1"))
	banner_box.add_child(_audience_subtitle)

	_audience_footer = Label.new()
	_audience_footer.position = Vector2(15, 610)
	_audience_footer.size = Vector2(330, 17)
	_audience_footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_audience_footer.text = "A little room with its own rhythm."
	_audience_footer.add_theme_font_size_override("font_size", 9)
	_audience_footer.add_theme_color_override("font_color", Color("#dbd4f0"))
	root.add_child(_audience_footer)

	_owner_panel = PanelContainer.new()
	_owner_panel.name = "LocalOwnerControls"
	_owner_panel.position = Vector2(12, 74)
	_owner_panel.size = Vector2(336, 452)
	_owner_panel.visible = false
	_owner_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.035, 0.075, 0.96), Color(0.82, 0.31, 0.82, 0.92)))
	_owner_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_owner_panel)
	var owner_box := VBoxContainer.new()
	owner_box.add_theme_constant_override("separation", 6)
	_owner_panel.add_child(owner_box)
	var owner_title := Label.new()
	owner_title.text = "LOCAL MOCK CONTROLS  ·  F1 TO HIDE"
	owner_title.add_theme_font_size_override("font_size", 11)
	owner_title.add_theme_color_override("font_color", Color("#f5c2ff"))
	owner_box.add_child(owner_title)
	var identity := Label.new()
	identity.text = "Stable viewer: %s  →  Gift target: %s" % [MockEventSource.VIEWER_ID, MockEventSource.HOST_ID]
	identity.add_theme_font_size_override("font_size", 8)
	identity.add_theme_color_override("font_color", Color("#b7c9ec"))
	identity.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	owner_box.add_child(identity)
	var row := HBoxContainer.new()
	row.add_child(_make_button("JOIN", _send_join))
	row.add_child(_make_button("DANCE", _send_dance))
	row.add_child(_make_button("GIFT", _send_gift))
	owner_box.add_child(row)
	var reset_row := HBoxContainer.new()
	reset_row.add_child(_make_button("RESET SESSION", _reset_world))
	owner_box.add_child(reset_row)
	_owner_status = Label.new()
	_owner_status.text = "Autonomous world running before viewer input."
	_owner_status.add_theme_font_size_override("font_size", 9)
	_owner_status.add_theme_color_override("font_color", Color("#81f1d9"))
	_owner_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_owner_status.custom_minimum_size = Vector2(0, 28)
	owner_box.add_child(_owner_status)
	var trace_title := Label.new()
	trace_title.text = "DECISION + EVENT TRACE"
	trace_title.add_theme_font_size_override("font_size", 9)
	trace_title.add_theme_color_override("font_color", Color("#f4d679"))
	owner_box.add_child(trace_title)
	_trace_view = Label.new()
	_trace_view.text = ""
	_trace_view.add_theme_font_size_override("font_size", 8)
	_trace_view.add_theme_color_override("font_color", Color("#e0e6f6"))
	_trace_view.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trace_view.clip_text = true
	_trace_view.custom_minimum_size = Vector2(0, 200)
	owner_box.add_child(_trace_view)
	var help := Label.new()
	help.text = "Keys: J join · D dance · G gift · R reset"
	help.add_theme_font_size_override("font_size", 8)
	help.add_theme_color_override("font_color", Color("#9babc9"))
	owner_box.add_child(help)

func _make_button(text_value: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(93, 32)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 9)
	button.pressed.connect(callback)
	return button

func _panel_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

func _set_debug_visible(value: bool) -> void:
	_debug_visible = value
	if _owner_panel != null:
		_owner_panel.visible = value

func _send_join() -> void:
	var outcome := mock_source.join(simulation)
	_track_command(outcome)

func _send_dance() -> void:
	var outcome := mock_source.dance(simulation)
	_track_command(outcome)

func _send_gift() -> void:
	var outcome := mock_source.gift(simulation)
	_track_command(outcome)

func _track_command(outcome: CommandOutcome) -> void:
	_last_command_id = outcome.command_id
	if _owner_status != null:
		_owner_status.text = "%s · %s · %s" % [outcome.status.to_upper(), outcome.command_id, outcome.reason]
		_owner_status.add_theme_color_override("font_color", Color("#81f1d9") if outcome.status != "rejected" else Color("#ff718e"))

func _reset_world() -> void:
	simulation.reset(DEFAULT_SEED)
	mock_source.clear_identity_after_reset()
	_last_command_id = ""
	if _owner_status != null:
		_owner_status.text = "Reset complete. Viewer map, queue, and old event history cleared."
		_owner_status.add_theme_color_override("font_color", Color("#81f1d9"))
	world_renderer.sync_from_world()

func _refresh_ui() -> void:
	if simulation == null:
		return
	var state := simulation.world
	var active_count := 0
	var dance_count := 0
	var reaction_count := 0
	for key: Variant in state.actors.keys():
		var actor := state.actor(str(key))
		if actor != null and actor.lifecycle == ActorState.LIFE_ACTIVE:
			active_count += 1
			if actor.current_activity in ["dance", "join_dance", "gift_performance", "viewer_dance"]:
				dance_count += 1
			if actor.current_activity in ["cheer"] or (actor.current_activity == "join_dance" and actor.decision_reason.contains("nearby performer")):
				reaction_count += 1
	_audience_subtitle.text = "V2  /  %02d IN THE ROOM  /  %02d ACTIVE" % [state.actors.size(), active_count]
	if dance_count > 0 and reaction_count > 0:
		_audience_footer.text = "%d dancing · %d reacting · the room keeps moving." % [dance_count, reaction_count]
	elif dance_count > 0:
		_audience_footer.text = "%d dancer%s on the floor · everyone finds their own pace." % [dance_count, "" if dance_count == 1 else "s"]
	else:
		_audience_footer.text = "A little room with its own rhythm."
	if _owner_status != null and not _last_command_id.is_empty():
		var latest: CommandOutcome = state.outcomes.get(_last_command_id) as CommandOutcome
		if latest != null:
			_owner_status.text = "%s · %s · %s" % [latest.status.to_upper(), latest.command_id, latest.reason]
			_owner_status.add_theme_color_override("font_color", Color("#ff718e") if latest.status == "rejected" else Color("#81f1d9"))
	if _trace_view != null:
		var first := maxi(0, state.trace.size() - 10)
		_trace_view.text = "\n".join(state.trace.slice(first))
