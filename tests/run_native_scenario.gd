extends SceneTree

const MainScene: PackedScene = preload("res://game/main/main.tscn")
const PreviewScene: PackedScene = preload("res://game/characters/preview/character_preview.tscn")
const SCENARIO_TIMEOUT_SECONDS := 26.0

var _errors: Array[String] = []
var _evidence_dir := ""
var _evidence_absolute := ""
var _screenshots: Array[String] = []
var _fps_total := 0.0
var _fps_min := 9999.0
var _fps_max := 0.0
var _fps_samples := 0
var _frames := 0
var _runtime_start_ms := 0
var _last_frame_usec := 0
var _frame_times_ms: Array[float] = []

func _initialize() -> void:
	process_frame.connect(_record_frame_timing)
	call_deferred("_run")

func _run() -> void:
	_runtime_start_ms = Time.get_ticks_msec()
	var baseline_hashes_before := _hash_existing_evidence()
	if not _create_unique_evidence_dir():
		push_error("NCC native scenario could not create a unique evidence directory.")
		quit(1)
		return
	var main: ClubMain = MainScene.instantiate() as ClubMain
	root.add_child(main)
	await process_frame
	var autonomous_timeout := 14.0
	var autonomous_observed := _has_active_autonomous_sequence(main.simulation)
	while not autonomous_observed and autonomous_timeout > 0.0:
		await create_timer(0.1).timeout
		autonomous_timeout -= 0.1
		autonomous_observed = _has_active_autonomous_sequence(main.simulation)
	if not autonomous_observed:
		_errors.append("Autonomous performer and NPC reaction were not both active before viewer input.")
	await process_frame
	_save_capture(main.get_viewport(), "autonomous-portrait.png")
	_write_json("autonomous-trace.json", _trace_snapshot(main))
	if not main.simulation.world.viewers.is_empty():
		_errors.append("Viewer identity was present before the autonomous phase ended.")
	main._set_debug_visible(true)
	main._reset_world()
	await create_timer(0.15).timeout
	if not main.simulation.world.viewers.is_empty() or not main.simulation.world.pending_commands.is_empty():
		_errors.append("Session reset did not clear viewer identity and queued commands.")
	main._send_join()
	var join_id := main._last_command_id
	await _wait_for_outcome(main, join_id, 2.0)
	var join_outcome: CommandOutcome = main.simulation.world.outcomes.get(join_id) as CommandOutcome
	if join_outcome == null or not join_outcome.accepted:
		_errors.append("Mock JOIN was not admitted.")
	await create_timer(0.15).timeout
	main._send_gift()
	var gift_id := main._last_command_id
	await _wait_for_outcome(main, gift_id, 2.0)
	var gift_outcome: CommandOutcome = main.simulation.world.outcomes.get(gift_id) as CommandOutcome
	if gift_outcome == null or not gift_outcome.accepted or gift_outcome.target_actor_id != MockEventSource.HOST_ID:
		_errors.append("Mock Gift was not admitted to its explicit host target.")
	var elapsed := 0.0
	var gift_complete := false
	var host_recovered := false
	var host_returned_to_normal := false
	var npc_reacted := false
	var gift_capture_saved := false
	while elapsed < SCENARIO_TIMEOUT_SECONDS:
		await create_timer(0.2).timeout
		elapsed += 0.2
		var records := main.simulation.records_as_array()
		gift_complete = _has_record(records, MockEventSource.HOST_ID, "gift_performance", "completed")
		host_recovered = _has_record(records, MockEventSource.HOST_ID, "recovery", "recovered")
		npc_reacted = _has_gift_reaction(records, gift_id)
		var recovered_host := main.simulation.world.actor(MockEventSource.HOST_ID)
		host_returned_to_normal = recovered_host != null and recovered_host.lifecycle == ActorState.LIFE_IDLE and recovered_host.current_activity.is_empty() and recovered_host.animation_key == "idle"
		if npc_reacted and not gift_capture_saved:
			main._set_debug_visible(false)
			await process_frame
			_save_capture(main.get_viewport(), "mock-gift-reaction.png")
			gift_capture_saved = true
		if gift_complete and host_recovered and host_returned_to_normal and npc_reacted:
			break
	if not gift_complete:
		_errors.append("Gift performance did not complete in the bounded wait.")
	if not host_recovered:
		_errors.append("Gift target did not return through recovery.")
	if not host_returned_to_normal:
		_errors.append("Gift target did not return to ordinary idle behavior after recovery.")
	if not npc_reacted:
		_errors.append("No nearby NPC reaction to the Gift was observed.")
	if not gift_capture_saved:
		_save_capture(main.get_viewport(), "mock-gift-reaction.png")
	if not main.simulation.validate_invariants().is_empty():
		_errors.append("Interaction ownership invariant failed after the mock sequence.")
	main._set_debug_visible(false)
	await process_frame
	_save_capture(main.get_viewport(), "room-after-interaction.png")
	var scenario_summary := {
		"scenario": "autonomous social sequence, then reset, mock JOIN, GIFT, reaction, recovery",
		"autonomous_before_viewer_input": autonomous_observed,
		"viewer_identity": MockEventSource.VIEWER_ID,
		"join_command": join_id,
		"join_accepted": join_outcome != null and join_outcome.accepted,
		"gift_command": gift_id,
		"gift_accepted": gift_outcome != null and gift_outcome.accepted,
		"gift_target": gift_outcome.target_actor_id if gift_outcome != null else "",
		"gift_completed": gift_complete,
		"npc_reacted": npc_reacted,
		"host_recovered": host_recovered,
		"host_returned_to_normal": host_returned_to_normal,
		"ownership_errors": Array(main.simulation.validate_invariants()),
		"errors": _errors.duplicate()
	}
	_write_json("native-scenario-check.json", scenario_summary)
	_write_json("mock-interaction-trace.json", _trace_snapshot(main))
	_write_text("decision-trace.txt", "\n".join(main.simulation.world.trace) + "\n")
	_write_json("runtime-summary.json", _runtime_summary(main))
	main.queue_free()
	await process_frame
	await _capture_character_preview()
	var baseline_hashes_after := _hash_existing_evidence()
	var preservation := _compare_evidence_baseline(baseline_hashes_before, baseline_hashes_after)
	if not preservation.unchanged:
		_errors.append("One or more pre-existing evidence files changed during this run.")
	_write_json("legacy-evidence-preservation.json", {
		"baseline_file_count": baseline_hashes_before.size(),
		"unchanged": preservation.unchanged,
		"changed_or_missing": preservation.changed_or_missing,
		"sha256_before": preservation.before,
		"sha256_after": preservation.after
	})
	_write_json("acceptance-result.json", {
		"mission": "NCC-V2-003-CHARACTER-ANIMATION-PIPELINE",
		"result": "PASS" if _errors.is_empty() else "FAIL",
		"errors": _errors.duplicate(),
		"evidence_directory": _evidence_dir,
		"screenshots": _screenshots.duplicate(),
		"motion_frame_count": 96
	})
	if not _errors.is_empty():
		for message: String in _errors:
			push_error("NCC native scenario: " + message)
		printerr("FAIL: native scenario completed with %d errors." % _errors.size())
		quit(1)
		return
	print("PASS: native autonomous -> JOIN -> GIFT -> NPC reaction -> recovery.")
	print("Evidence directory: %s" % _evidence_absolute)
	quit(0)

func _capture_character_preview() -> void:
	var preview := PreviewScene.instantiate() as Node2D
	root.add_child(preview)
	await process_frame
	var preview_script := preview as CharacterPreview
	preview_script.set_appearance_mode(0)
	preview_script.apply_preview(&"idle", &"front", 1.0, false, false)
	await create_timer(0.25).timeout
	_save_capture(preview.get_viewport(), "character-contact-sheet-front.png")
	for facing: StringName in [&"front", &"right", &"back", &"left"]:
		preview_script.apply_preview(&"idle", facing, 1.0, false, false)
		await create_timer(0.18).timeout
		_save_capture(preview.get_viewport(), "direction-%s.png" % String(facing))
	preview_script.set_appearance_mode(1)
	preview_script.apply_preview(&"dance_side_step", &"front", 1.0, true, true)
	await create_timer(0.2).timeout
	_save_capture(preview.get_viewport(), "rig-guides-satin.png")
	preview_script.set_appearance_mode(2)
	preview_script.apply_preview(&"dance_shoulder_pop", &"right", 1.0, true, true)
	await create_timer(0.2).timeout
	_save_capture(preview.get_viewport(), "rig-guides-cobalt.png")
	preview_script.set_appearance_mode(0)
	var frames_dir := _evidence_absolute.path_join("motion_frames")
	DirAccess.make_dir_recursive_absolute(frames_dir)
	var frame_index := 0
	for clip: StringName in [&"dance_side_step", &"dance_shoulder_pop", &"dance_arm_wave", &"dance_micro_turn"]:
		preview_script.apply_preview(clip, &"front", 1.0, false, false)
		for _frame in range(24):
			await process_frame
			var image := preview.get_viewport().get_texture().get_image()
			var frame_path := frames_dir.path_join("frame_%04d.png" % frame_index)
			if FileAccess.file_exists(frame_path):
				_errors.append("Refusing to overwrite an existing preview motion frame.")
			else:
				var error := image.save_png(frame_path)
				if error != OK:
					_errors.append("Could not save a motion frame: %s" % error_string(error))
			frame_index += 1
			await create_timer(1.0 / 15.0).timeout
	preview.queue_free()
	await process_frame

func _create_unique_evidence_dir() -> bool:
	var parent := ProjectSettings.globalize_path("res://evidence/runs")
	if DirAccess.make_dir_recursive_absolute(parent) != OK and not DirAccess.dir_exists_absolute(parent):
		return false
	var stamp := Time.get_datetime_string_from_system(false, true).replace("-", "").replace(":", "").replace("T", "_")
	var base_name := "ncc-v2-003_%s_%d" % [stamp, OS.get_process_id()]
	var suffix := 0
	while true:
		var leaf := base_name if suffix == 0 else "%s_%d" % [base_name, suffix]
		var candidate := parent.path_join(leaf)
		if not DirAccess.dir_exists_absolute(candidate):
			if DirAccess.make_dir_absolute(candidate) == OK:
				_evidence_absolute = candidate
				_evidence_dir = ProjectSettings.localize_path(candidate)
				return true
		suffix += 1
	return false

func _wait_for_outcome(main: ClubMain, command_id: String, timeout_seconds: float) -> void:
	var elapsed := 0.0
	while elapsed < timeout_seconds:
		var outcome: CommandOutcome = main.simulation.world.outcomes.get(command_id) as CommandOutcome
		if outcome != null and outcome.status != "queued":
			return
		await create_timer(0.1).timeout
		elapsed += 0.1

func _has_active_autonomous_sequence(simulation: ClubSimulation) -> bool:
	var performer_active := false
	var reaction_active := false
	for actor_id: Variant in simulation.world.actors.keys():
		var actor := simulation.world.actor(str(actor_id))
		if actor == null or actor.is_viewer or actor.lifecycle != ActorState.LIFE_ACTIVE:
			continue
		if actor.current_activity in ["dance", "gift_performance"]:
			performer_active = true
		if actor.current_activity == "cheer" or (actor.current_activity == "join_dance" and actor.decision_reason.contains("nearby performer")):
			reaction_active = true
	return performer_active and reaction_active

func _has_record(records: Array[Dictionary], actor_id: String, activity_id: String, status: String) -> bool:
	for record: Dictionary in records:
		if str(record.actor_id) == actor_id and str(record.activity_id) == activity_id and str(record.status) == status:
			return true
	return false

func _has_gift_reaction(records: Array[Dictionary], gift_id: String) -> bool:
	var gift_start := -1.0
	for record: Dictionary in records:
		if str(record.command_id) == gift_id and str(record.activity_id) == "gift_performance" and str(record.status) == "action_started":
			gift_start = float(record.timestamp)
			break
	if gift_start < 0.0:
		return false
	for record: Dictionary in records:
		if str(record.actor_id) == MockEventSource.HOST_ID or str(record.status) != "action_started":
			continue
		if str(record.activity_id) not in ["cheer", "join_dance"] or float(record.timestamp) < gift_start:
			continue
		if str(record.reason).contains("Nia"):
			return true
	return false

func _trace_snapshot(main: ClubMain) -> Dictionary:
	return {
		"godot_version": Engine.get_version_info(),
		"seed": main.simulation.random_seed,
		"simulation_time_seconds": main.simulation.world.time_seconds,
		"trace": main.simulation.world.trace.duplicate(),
		"events": main.simulation.records_as_array()
	}

func _runtime_summary(main: ClubMain) -> Dictionary:
	var mean_fps := _fps_total / float(maxi(1, _fps_samples))
	return {
		"godot": Engine.get_version_info(),
		"renderer_setting": ProjectSettings.get_setting("rendering/renderer/rendering_method", "unknown"),
		"video_adapter": RenderingServer.get_video_adapter_name(),
		"video_adapter_vendor": RenderingServer.get_video_adapter_vendor(),
		"viewport": {"width": main.get_viewport_rect().size.x, "height": main.get_viewport_rect().size.y},
		"seed": main.simulation.random_seed,
		"simulation_seconds": main.simulation.world.time_seconds,
		"actors_at_close": main.simulation.world.actors.size(),
		"frames": _frames,
		"fps": {"mean": mean_fps, "min": 0.0 if _fps_min >= 9999.0 else _fps_min, "max": _fps_max},
		"frame_timing_ms": _frame_timing_summary(),
		"wall_seconds": float(Time.get_ticks_msec() - _runtime_start_ms) / 1000.0,
		"engine_static_memory_bytes": OS.get_static_memory_usage(),
		"dropped_simulation_seconds": main.simulation.dropped_simulation_seconds,
		"invariant_errors": Array(main.simulation.validate_invariants()),
		"events": main.simulation.records_as_array(),
		"trace": main.simulation.world.trace.duplicate(),
		"screenshots": _screenshots.duplicate(),
		"clean_audience_default": true,
		"provider": "local mock only"
	}

func _save_capture(viewport: Viewport, file_name: String) -> void:
	var target := _evidence_absolute.path_join(file_name)
	if FileAccess.file_exists(target):
		_errors.append("Refusing to overwrite an existing capture: %s" % file_name)
		return
	var image := viewport.get_texture().get_image()
	var error := image.save_png(target)
	if error != OK:
		_errors.append("Screenshot save failed for %s: %s" % [file_name, error_string(error)])
	else:
		_screenshots.append(file_name)

func _write_json(file_name: String, data: Dictionary) -> void:
	_write_text(file_name, JSON.stringify(data, "\t"))

func _write_text(file_name: String, content: String) -> void:
	var path := _evidence_absolute.path_join(file_name)
	if FileAccess.file_exists(path):
		_errors.append("Refusing to overwrite existing scenario evidence: %s" % file_name)
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_errors.append("Could not write scenario evidence: %s" % file_name)
		return
	file.store_string(content)
	file.close()

func _hash_existing_evidence() -> Dictionary:
	var hashes: Dictionary = {}
	var root_path := ProjectSettings.globalize_path("res://evidence")
	_hash_evidence_directory(root_path, "", hashes)
	return hashes

func _hash_evidence_directory(absolute_dir: String, relative_dir: String, hashes: Dictionary) -> void:
	var dir := DirAccess.open(absolute_dir)
	if dir == null:
		return
	for file_name: String in dir.get_files():
		var relative_path := relative_dir.path_join(file_name) if not relative_dir.is_empty() else file_name
		var absolute_path := absolute_dir.path_join(file_name)
		if FileAccess.file_exists(absolute_path):
			hashes[relative_path] = FileAccess.get_sha256(absolute_path)
	for directory_name: String in dir.get_directories():
		var next_relative := relative_dir.path_join(directory_name) if not relative_dir.is_empty() else directory_name
		_hash_evidence_directory(absolute_dir.path_join(directory_name), next_relative, hashes)

func _compare_evidence_baseline(before: Dictionary, after: Dictionary) -> Dictionary:
	var before_hashes: Dictionary = {}
	var after_hashes: Dictionary = {}
	var changed_or_missing: Array[String] = []
	for path: Variant in before.keys():
		var relative_path := str(path)
		before_hashes[relative_path] = before[path]
		if not after.has(path):
			changed_or_missing.append(relative_path)
			continue
		after_hashes[relative_path] = after[path]
		if before[path] != after[path]:
			changed_or_missing.append(relative_path)
	return {
		"unchanged": changed_or_missing.is_empty(),
		"changed_or_missing": changed_or_missing,
		"before": before_hashes,
		"after": after_hashes
	}

func _record_frame_timing() -> void:
	var now_usec := Time.get_ticks_usec()
	if _last_frame_usec > 0:
		var elapsed_ms := float(now_usec - _last_frame_usec) / 1000.0
		if elapsed_ms > 0.0:
			_frame_times_ms.append(elapsed_ms)
			var fps := 1000.0 / elapsed_ms
			_fps_total += fps
			_fps_min = minf(_fps_min, fps)
			_fps_max = maxf(_fps_max, fps)
			_fps_samples += 1
	_frames += 1
	_last_frame_usec = now_usec

func _frame_timing_summary() -> Dictionary:
	if _frame_times_ms.is_empty():
		return {"count": 0, "mean": 0.0, "p50": 0.0, "p95": 0.0, "min": 0.0, "max": 0.0}
	var sorted := _frame_times_ms.duplicate()
	sorted.sort()
	var total := 0.0
	for elapsed_ms: float in _frame_times_ms:
		total += elapsed_ms
	return {
		"count": sorted.size(),
		"mean": total / float(sorted.size()),
		"p50": sorted[sorted.size() / 2],
		"p95": sorted[mini(sorted.size() - 1, maxi(0, ceili(float(sorted.size()) * 0.95) - 1))],
		"min": sorted[0],
		"max": sorted[sorted.size() - 1]
	}
