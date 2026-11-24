class_name ActivityCatalog
extends RefCounted

var activities: Dictionary = {}
var personalities: Dictionary = {}
var roster: Array = []

func load_content() -> bool:
	var activity_data: Variant = _read_json("res://content/activities.json")
	var personality_data: Variant = _read_json("res://content/personalities.json")
	var roster_data: Variant = _read_json("res://content/club_roster.json")
	if not activity_data is Dictionary or not personality_data is Dictionary or not roster_data is Dictionary:
		return false
	activities.clear()
	for entry: Variant in activity_data.get("activities", []):
		if entry is Dictionary and entry.has("id"):
			activities[str(entry.id)] = entry.duplicate(true)
	personalities = personality_data.get("personalities", {}).duplicate(true)
	roster = roster_data.get("actors", []).duplicate(true)
	return not activities.is_empty() and not personalities.is_empty() and roster.size() >= 6

func activity(activity_id: String) -> Dictionary:
	return activities.get(activity_id, {}) as Dictionary

func spots(activity_id: String) -> Array:
	var definition := activity(activity_id)
	var spot_source := str(definition.get("spot_source", activity_id))
	return activity(spot_source).get("spots", []) as Array

func personality(personality_id: String) -> Dictionary:
	return personalities.get(personality_id, {}).duplicate(true)

func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed
