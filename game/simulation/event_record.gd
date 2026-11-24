class_name SimEventRecord
extends RefCounted

var record_id: int = 0
var command_id: String = ""
var actor_id: String = ""
var viewer_id: String = ""
var activity_id: String = ""
var status: String = ""
var reason: String = ""
var timestamp: float = 0.0
var owner_id: String = ""

func to_dict() -> Dictionary:
	return {
		"record_id": record_id,
		"command_id": command_id,
		"actor_id": actor_id,
		"viewer_id": viewer_id,
		"activity_id": activity_id,
		"status": status,
		"reason": reason,
		"timestamp": snappedf(timestamp, 0.001),
		"owner_id": owner_id
	}
