extends SceneTree

const MainScene := preload("res://game/main/main.tscn")
const SCENARIO_TIMEOUT_SECONDS := 26.0

var _errors: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var main: ClubMain = MainScene.instantiate() as ClubMain
	root.add_child(main)
	await process_frame
	var autonomy_timeout := 14.0
	while not main._autonomy_capture_saved and autonomy_timeout > 0.0:
		await create_timer(0.1).timeout
		autonomy_timeout -= 0.1
	if not main._autonomy_capture_saved:
		_errors.append("Autonomous reaction was not observed before viewer input.")
		main._capture_screenshot("01-autonomous-fallback-540x960.png")
		await process_frame
	else:
		await create_timer(0.2).timeout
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
	var npc_reacted := false
	while elapsed < SCENARIO_TIMEOUT_SECONDS:
		await create_timer(0.2).timeout
		elapsed += 0.2
		var records := main.simulation.records_as_array()
		gift_complete = _has_record(records, MockEventSource.HOST_ID, "gift_performance", "completed")
		host_recovered = _has_record(records, MockEventSource.HOST_ID, "recovery", "recovered")
		npc_reacted = _has_gift_reaction(records, gift_id)
		if gift_complete and host_recovered and npc_reacted:
			break
	if not gift_complete:
		_errors.append("Gift performance did not complete in the bounded wait.")
	if not host_recovered:
		_errors.append("Gift target did not return through recovery.")
	if not npc_reacted:
		_errors.append("No nearby NPC reaction to the Gift was observed.")
	if not main.simulation.validate_invariants().is_empty():
		_errors.append("Interaction ownership invariant failed after the mock sequence.")
	var summary := {
		"scenario": "autonomous social sequence, then reset, JOIN, GIFT, reaction, recovery",
		"autonomous_before_viewer_input": main._autonomy_capture_saved,
		"viewer_identity": MockEventSource.VIEWER_ID,
		"join_command": join_id,
		"join_accepted": join_outcome != null and join_outcome.accepted,
		"gift_command": gift_id,
		"gift_accepted": gift_outcome != null and gift_outcome.accepted,
		"gift_target": gift_outcome.target_actor_id if gift_outcome != null else "",
		"gift_completed": gift_complete,
		"npc_reacted": npc_reacted,
		"host_recovered": host_recovered,
		"ownership_errors": Array(main.simulation.validate_invariants()),
		"errors": _errors.duplicate()
	}
	_write_scenario_summary(summary)
	if not _errors.is_empty():
		for message: String in _errors:
			push_error("NCC native scenario: " + message)
		main._save_runtime_report()
		quit(1)
		return
	print("PASS: native autonomous -> JOIN -> GIFT -> NPC reaction -> recovery.")
	main._set_debug_visible(false)
	main._finalize_and_quit()

func _wait_for_outcome(main: ClubMain, command_id: String, timeout_seconds: float) -> void:
	var elapsed := 0.0
	while elapsed < timeout_seconds:
		var outcome: CommandOutcome = main.simulation.world.outcomes.get(command_id) as CommandOutcome
		if outcome != null and outcome.status != "queued":
			return
		await create_timer(0.1).timeout
		elapsed += 0.1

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
		if str(record.activity_id) not in ["cheer", "join_dance"]:
			continue
		if float(record.timestamp) < gift_start:
			continue
		if str(record.reason).contains("Nia"):
			return true
	return false

func _write_scenario_summary(data: Dictionary) -> void:
	var path := ProjectSettings.globalize_path("res://evidence/native-scenario-check.json")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://evidence"))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()
