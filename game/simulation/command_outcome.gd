class_name CommandOutcome
extends RefCounted

var command_id: String = ""
var accepted: bool = false
var status: String = "rejected"
var reason: String = ""
var viewer_id: String = ""
var target_actor_id: String = ""
var timestamp: float = 0.0

func _init(
	p_command_id: String = "",
	p_accepted: bool = false,
	p_status: String = "rejected",
	p_reason: String = "",
	p_viewer_id: String = "",
	p_target_actor_id: String = "",
	p_timestamp: float = 0.0
) -> void:
	command_id = p_command_id
	accepted = p_accepted
	status = p_status
	reason = p_reason
	viewer_id = p_viewer_id
	target_actor_id = p_target_actor_id
	timestamp = p_timestamp
