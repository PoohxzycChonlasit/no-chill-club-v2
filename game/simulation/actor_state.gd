class_name ActorState
extends RefCounted

const LIFE_IDLE := "idle"
const LIFE_TRAVELLING := "travelling"
const LIFE_ACTIVE := "active"
const LIFE_RECOVERING := "recovering"

var actor_id: String = ""
var display_name: String = ""
var appearance_key: String = "look_satin"
var personality_key: String = "socialite"
var personality: Dictionary = {}
var position: Vector2 = Vector2.ZERO
var energy: float = 75.0
var current_activity: String = ""
var lifecycle: String = LIFE_IDLE
var animation_key: String = "idle"
var reservation_key: String = ""
var activity_owner: String = ""
var active_event_id: String = ""
var action_viewer_id: String = ""
var pending_animation_override: String = ""
var decision_reason: String = "Waiting for a cue"
var cooldown_until: Dictionary = {}
var route: Array[Vector2] = []
var route_index: int = 0
var activity_started_at: float = 0.0
var activity_min_end_at: float = 0.0
var activity_end_at: float = 0.0
var recovery_end_at: float = 0.0
var next_decision_at: float = 0.0
var speed: float = 96.0
var viewer_id: String = ""
var externally_controlled: bool = false
var gift_target: bool = false
var is_viewer: bool = false

func is_busy() -> bool:
	return lifecycle == LIFE_TRAVELLING or lifecycle == LIFE_ACTIVE or lifecycle == LIFE_RECOVERING
