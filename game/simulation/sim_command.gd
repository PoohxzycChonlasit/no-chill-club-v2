class_name SimCommand
extends RefCounted

enum Type {
	JOIN,
	DANCE,
	GIFT
}

var command_id: String = ""
var command_type: Type = Type.JOIN
var viewer_id: String = ""
var target_actor_id: String = ""
var payload: Dictionary = {}

func _init(
	p_command_id: String = "",
	p_command_type: Type = Type.JOIN,
	p_viewer_id: String = "",
	p_target_actor_id: String = "",
	p_payload: Dictionary = {}
) -> void:
	command_id = p_command_id
	command_type = p_command_type
	viewer_id = p_viewer_id
	target_actor_id = p_target_actor_id
	payload = p_payload.duplicate(true)
