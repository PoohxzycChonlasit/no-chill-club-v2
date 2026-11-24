class_name MockEventSource
extends RefCounted

const VIEWER_ID := "viewer:local-001"
const HOST_ID := "host_nia"

var _sequence: int = 0

func join(simulation: ClubSimulation) -> CommandOutcome:
	return _submit(simulation, SimCommand.Type.JOIN, "", {})

func dance(simulation: ClubSimulation) -> CommandOutcome:
	var actor_id := str(simulation.world.viewers.get(VIEWER_ID, ""))
	return _submit(simulation, SimCommand.Type.DANCE, actor_id, {"animation": "dance_arm_wave"})

func gift(simulation: ClubSimulation) -> CommandOutcome:
	return _submit(simulation, SimCommand.Type.GIFT, HOST_ID, {"gift": "neon_confetti"})

func clear_identity_after_reset() -> void:
	_sequence = 0

func _submit(simulation: ClubSimulation, type: SimCommand.Type, target_actor_id: String, payload: Dictionary) -> CommandOutcome:
	_sequence += 1
	var command_id := "mock-local-%04d" % _sequence
	var command := SimCommand.new(command_id, type, VIEWER_ID, target_actor_id, payload)
	return simulation.enqueue_command(command)
