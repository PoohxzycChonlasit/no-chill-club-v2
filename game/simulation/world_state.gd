class_name ClubWorldState
extends RefCounted

var actors: Dictionary = {}
var viewers: Dictionary = {}
var pending_commands: Array[SimCommand] = []
var outcomes: Dictionary = {}
var reservations: Dictionary = {}
var records: Array[SimEventRecord] = []
var trace: Array[String] = []
var time_seconds: float = 0.0
var tick_count: int = 0
var event_sequence: int = 0

func actor(actor_id: String) -> ActorState:
	return actors.get(actor_id) as ActorState

func add_trace(line: String) -> void:
	trace.append(line)
	if trace.size() > 240:
		trace.pop_front()

func add_record(record: SimEventRecord) -> void:
	event_sequence += 1
	record.record_id = event_sequence
	records.append(record)
	if records.size() > 500:
		records.pop_front()
