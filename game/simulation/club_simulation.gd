class_name ClubSimulation
extends RefCounted

signal state_changed(state: ClubWorldState)
signal command_processed(outcome: CommandOutcome)

const FIXED_STEP := 0.1
const MAX_STEPS_PER_ADVANCE := 4
const MAX_COMMANDS_PER_STEP := 3
const MAX_PENDING_COMMANDS := 48
const MAX_DECISIONS_PER_STEP := 2
const DEFAULT_SEED := 47472
const HOST_ID := "host_nia"
const DANCE_ACTIVITIES := ["dance", "join_dance", "viewer_dance", "gift_performance"]

var world: ClubWorldState = ClubWorldState.new()
var catalog: ActivityCatalog = ActivityCatalog.new()
var navigation: ClubNavigation = ClubNavigation.new()
var random := RandomNumberGenerator.new()
var random_seed: int = DEFAULT_SEED
var _accumulator: float = 0.0
var _decision_cursor: int = 0
var dropped_simulation_seconds: float = 0.0

func _init(seed_value: int = DEFAULT_SEED) -> void:
	catalog.load_content()
	reset(seed_value)

func reset(seed_value: int = DEFAULT_SEED) -> void:
	random_seed = seed_value
	random.seed = seed_value
	_accumulator = 0.0
	_decision_cursor = 0
	dropped_simulation_seconds = 0.0
	world = ClubWorldState.new()
	if not catalog.load_content():
		world.add_trace("ERROR content catalog did not load")
		state_changed.emit(world)
		return
	var roster_index := 0
	for definition: Dictionary in catalog.roster:
		var actor := ActorState.new()
		actor.actor_id = str(definition.get("id", "npc_%02d" % roster_index))
		actor.display_name = str(definition.get("name", actor.actor_id))
		actor.appearance_key = str(definition.get("appearance", "look_satin"))
		actor.personality_key = str(definition.get("personality", "socialite"))
		actor.personality = catalog.personality(actor.personality_key)
		var spawn: Array = definition.get("position", [180, 500])
		actor.position = Vector2(float(spawn[0]), float(spawn[1]))
		actor.energy = float(definition.get("energy", 75.0))
		actor.gift_target = bool(definition.get("gift_target", false))
		actor.next_decision_at = 0.22 + float(roster_index) * 0.32
		world.actors[actor.actor_id] = actor
		roster_index += 1
	world.add_trace("World reset with seed %d; %d stable NPC identities loaded." % [seed_value, world.actors.size()])
	state_changed.emit(world)

func enqueue_command(command: SimCommand) -> CommandOutcome:
	if command.command_id.is_empty():
		return CommandOutcome.new("", false, "rejected", "Command ID is required", command.viewer_id, command.target_actor_id, world.time_seconds)
	if world.outcomes.has(command.command_id):
		return CommandOutcome.new(command.command_id, false, "rejected", "Duplicate command ID", command.viewer_id, command.target_actor_id, world.time_seconds)
	if world.pending_commands.size() >= MAX_PENDING_COMMANDS:
		var full := CommandOutcome.new(command.command_id, false, "rejected", "Bounded mock command queue is full", command.viewer_id, command.target_actor_id, world.time_seconds)
		world.outcomes[command.command_id] = full
		command_processed.emit(full)
		return full
	world.pending_commands.append(command)
	var queued := CommandOutcome.new(command.command_id, false, "queued", "Waiting for the next bounded simulation step", command.viewer_id, command.target_actor_id, world.time_seconds)
	world.outcomes[command.command_id] = queued
	world.add_trace("[%06.2f] queued %s from %s targeting %s" % [
		world.time_seconds,
		_command_type_name(command.command_type),
		command.viewer_id,
		command.target_actor_id if not command.target_actor_id.is_empty() else "(none)"
	])
	return queued

func advance(real_delta: float) -> void:
	_accumulator += clampf(real_delta, 0.0, 0.5)
	var steps := 0
	while _accumulator >= FIXED_STEP and steps < MAX_STEPS_PER_ADVANCE:
		_step()
		_accumulator -= FIXED_STEP
		steps += 1
	if _accumulator >= FIXED_STEP:
		var retained := minf(_accumulator, FIXED_STEP * float(MAX_STEPS_PER_ADVANCE))
		dropped_simulation_seconds += _accumulator - retained
		_accumulator = retained
	state_changed.emit(world)

func _step() -> void:
	world.time_seconds = snappedf(world.time_seconds + FIXED_STEP, 0.0001)
	world.tick_count += 1
	_process_pending_commands()
	var ids := _sorted_actor_ids()
	for actor_id: String in ids:
		var actor := world.actor(actor_id)
		if actor != null:
			_advance_actor(actor, FIXED_STEP)
	_decide_for_ready_actors(ids)

func _process_pending_commands() -> void:
	var processed := 0
	while not world.pending_commands.is_empty() and processed < MAX_COMMANDS_PER_STEP:
		var command: SimCommand = world.pending_commands.pop_front()
		_process_command(command)
		processed += 1

func _process_command(command: SimCommand) -> void:
	match command.command_type:
		SimCommand.Type.JOIN:
			_process_join(command)
		SimCommand.Type.DANCE:
			_process_dance(command)
		SimCommand.Type.GIFT:
			_process_gift(command)
		_:
			_reject(command, "Unknown command type")

func _process_join(command: SimCommand) -> void:
	if command.viewer_id.strip_edges().is_empty():
		_reject(command, "Stable viewer identity is required")
		return
	if not command.target_actor_id.is_empty():
		_reject(command, "JOIN creates its own stable guest actor; it cannot target an existing actor")
		return
	if world.viewers.has(command.viewer_id):
		_reject(command, "Viewer identity already has an active guest actor")
		return
	var suffix := "%03d" % (world.viewers.size() + 1)
	var actor_id := "viewer_guest_" + suffix
	var actor := ActorState.new()
	actor.actor_id = actor_id
	actor.display_name = "Guest %s" % suffix
	actor.appearance_key = "look_cobalt"
	actor.personality_key = "observer"
	actor.personality = catalog.personality("observer")
	actor.position = Vector2(180.0, 536.0)
	actor.energy = 86.0
	actor.viewer_id = command.viewer_id
	actor.externally_controlled = true
	actor.is_viewer = true
	actor.decision_reason = "Joined through the local mock source"
	world.actors[actor_id] = actor
	world.viewers[command.viewer_id] = actor_id
	_admit(command, actor_id, "JOIN admitted; stable viewer mapped to %s" % actor_id)
	_record(command.command_id, actor_id, command.viewer_id, "join", "action_started", "Guest avatar entered at the boundary", command.viewer_id)
	_record(command.command_id, actor_id, command.viewer_id, "join", "completed", "Viewer actor is now in the world", command.viewer_id)

func _process_dance(command: SimCommand) -> void:
	var guest_id := str(world.viewers.get(command.viewer_id, ""))
	if guest_id.is_empty():
		_reject(command, "Viewer must JOIN before sending a dance command")
		return
	if command.target_actor_id != guest_id:
		_reject(command, "Dance target does not match this viewer's joined actor")
		return
	var actor := world.actor(guest_id)
	if actor == null or not actor.is_viewer:
		_reject(command, "Joined actor is unavailable")
		return
	if actor.is_busy():
		_reject(command, "Viewer actor is already performing an action")
		return
	var animation := str(command.payload.get("animation", "dance_arm_wave"))
	if animation not in ["dance_side_step", "dance_shoulder_pop", "dance_arm_wave", "dance_micro_turn"]:
		_reject(command, "Dance animation is not in the local command allowlist")
		return
	if not _begin_activity(actor, "viewer_dance", command.command_id, command.viewer_id, animation):
		_reject(command, "Viewer dance lane is unavailable or has no safe route")
		return
	_admit(command, actor.actor_id, "Dance admitted for the mapped viewer actor")

func _process_gift(command: SimCommand) -> void:
	if not world.viewers.has(command.viewer_id):
		_reject(command, "Viewer must JOIN before sending a Gift")
		return
	if command.target_actor_id.is_empty():
		_reject(command, "Gift requires an explicit actor target")
		return
	var actor := world.actor(command.target_actor_id)
	if actor == null or not actor.gift_target:
		_reject(command, "Gift target is not an eligible performer")
		return
	if actor.active_event_id != "":
		_reject(command, "Target actor already owns an event action")
		return
	if actor.is_busy():
		_interrupt_activity(actor, "Pre-empted safely by admitted mock Gift %s" % command.command_id, false)
	if not _begin_activity(actor, "gift_performance", command.command_id, command.viewer_id, "dance_arm_wave"):
		_reject(command, "Gift stage is unavailable or has no safe route")
		return
	_admit(command, actor.actor_id, "Gift admitted for %s; performance will start after safe arrival" % actor.display_name)

func _begin_activity(actor: ActorState, activity_id: String, owner_id: String, viewer_id: String, animation_override: String = "") -> bool:
	var definition := catalog.activity(activity_id)
	if definition.is_empty():
		return false
	var slot := _find_slot(activity_id)
	if slot.is_empty():
		return false
	var destination: Vector2 = slot.position
	var route := navigation.build_route(actor.position, destination, str(definition.get("zone", "dance")))
	if route.is_empty() and actor.position.distance_to(destination) > 8.0:
		return false
	var choice_reason := actor.decision_reason
	actor.current_activity = activity_id
	actor.lifecycle = ActorState.LIFE_TRAVELLING
	actor.reservation_key = str(slot.key)
	actor.activity_owner = owner_id if not owner_id.is_empty() else "autonomous"
	actor.active_event_id = owner_id
	actor.action_viewer_id = viewer_id
	actor.route = route
	actor.route_index = 0
	if owner_id.is_empty():
		actor.decision_reason = "Travelling to %s after decision: %s" % [activity_id.replace("_", " "), choice_reason]
	else:
		actor.decision_reason = "Mock action from %s travelling to %s" % [viewer_id, activity_id.replace("_", " ")]
	actor.pending_animation_override = animation_override
	actor.animation_key = "walk"
	world.reservations[actor.reservation_key] = actor.actor_id
	if route.is_empty():
		_activate_activity(actor, actor.action_viewer_id, animation_override)
	return true

func _activate_activity(actor: ActorState, viewer_id: String, animation_override: String = "") -> void:
	var definition := catalog.activity(actor.current_activity)
	actor.lifecycle = ActorState.LIFE_ACTIVE
	actor.route.clear()
	actor.route_index = 0
	actor.activity_started_at = world.time_seconds
	var min_duration := float(definition.get("minimum_duration", 3.0))
	var duration_min := float(definition.get("duration_min", min_duration))
	var duration_max := maxf(duration_min, float(definition.get("duration_max", duration_min)))
	var duration := random.randf_range(duration_min, duration_max)
	actor.activity_min_end_at = world.time_seconds + min_duration
	actor.activity_end_at = world.time_seconds + maxf(duration, min_duration)
	actor.animation_key = animation_override if not animation_override.is_empty() else str(definition.get("animation", "idle"))
	if not actor.pending_animation_override.is_empty():
		actor.animation_key = actor.pending_animation_override
		actor.pending_animation_override = ""
	_record(actor.active_event_id, actor.actor_id, viewer_id, actor.current_activity, "action_started", actor.decision_reason, actor.activity_owner)
	_trace("%s started %s (%s)." % [actor.display_name, actor.current_activity.replace("_", " "), actor.decision_reason])

func _advance_actor(actor: ActorState, delta: float) -> void:
	match actor.lifecycle:
		ActorState.LIFE_TRAVELLING:
			_advance_travel(actor, delta)
		ActorState.LIFE_ACTIVE:
			var definition := catalog.activity(actor.current_activity)
			actor.energy = clampf(actor.energy + float(definition.get("energy_rate", 0.0)) * delta, 0.0, 100.0)
			if actor.current_activity in ["dance", "join_dance", "viewer_dance"] and actor.energy <= 12.0 and world.time_seconds >= actor.activity_min_end_at:
				_interrupt_activity(actor, "Energy fell below the safe dance threshold; actor entered recovery", true)
			elif world.time_seconds >= actor.activity_end_at and world.time_seconds >= actor.activity_min_end_at:
				_finish_activity(actor, "Minimum duration elapsed; activity concluded naturally")
		ActorState.LIFE_RECOVERING:
			if world.time_seconds >= actor.recovery_end_at:
				actor.lifecycle = ActorState.LIFE_IDLE
				actor.next_decision_at = world.time_seconds + 0.4
				actor.decision_reason = "Recovered; autonomous choices resumed"
				_record(actor.active_event_id, actor.actor_id, actor.action_viewer_id, "recovery", "recovered", actor.decision_reason, actor.activity_owner)
				actor.active_event_id = ""
				actor.activity_owner = ""
				actor.action_viewer_id = ""

func _advance_travel(actor: ActorState, delta: float) -> void:
	if actor.route_index >= actor.route.size():
		_activate_activity(actor, actor.action_viewer_id, actor.pending_animation_override)
		return
	var target := actor.route[actor.route_index]
	if not navigation.is_walkable(target):
		_interrupt_activity(actor, "Navigation target failed the safe-walkable boundary", true)
		return
	actor.position = actor.position.move_toward(target, actor.speed * delta)
	if actor.position.distance_to(target) <= 0.8:
		actor.position = target
		actor.route_index += 1
		if actor.route_index >= actor.route.size():
			_activate_activity(actor, actor.action_viewer_id, actor.pending_animation_override)

func _finish_activity(actor: ActorState, reason: String) -> void:
	var old_activity := actor.current_activity
	var owner_id := actor.activity_owner
	var event_id := actor.active_event_id
	var viewer_id := actor.action_viewer_id
	_record(event_id, actor.actor_id, viewer_id, old_activity, "completed", reason, owner_id)
	_trace("%s completed %s naturally." % [actor.display_name, old_activity.replace("_", " ")])
	actor.cooldown_until[old_activity] = world.time_seconds + float(catalog.activity(old_activity).get("cooldown", 0.0))
	_release_reservation(actor)
	actor.current_activity = ""
	actor.lifecycle = ActorState.LIFE_RECOVERING
	actor.animation_key = "idle"
	actor.recovery_end_at = world.time_seconds + 0.9
	actor.decision_reason = "Natural recovery after %s" % old_activity.replace("_", " ")
	_record(event_id, actor.actor_id, viewer_id, "recovery", "recovery_started", actor.decision_reason, owner_id)

func _interrupt_activity(actor: ActorState, reason: String, recover: bool) -> void:
	if actor.current_activity.is_empty():
		return
	var old_activity := actor.current_activity
	var owner_id := actor.activity_owner
	var event_id := actor.active_event_id
	_record(event_id, actor.actor_id, actor.action_viewer_id, old_activity, "interrupted", reason, owner_id)
	_trace("%s interrupted %s: %s" % [actor.display_name, old_activity.replace("_", " "), reason])
	actor.cooldown_until[old_activity] = world.time_seconds + 1.2
	_release_reservation(actor)
	actor.current_activity = ""
	actor.route.clear()
	actor.route_index = 0
	actor.animation_key = "idle"
	actor.decision_reason = reason
	if recover:
		actor.lifecycle = ActorState.LIFE_RECOVERING
		actor.recovery_end_at = world.time_seconds + 0.75
		_record(event_id, actor.actor_id, actor.action_viewer_id, "recovery", "recovery_started", reason, owner_id)
	else:
		actor.lifecycle = ActorState.LIFE_IDLE
		actor.active_event_id = ""
		actor.activity_owner = ""
		actor.action_viewer_id = ""

func _decide_for_ready_actors(ids: Array[String]) -> void:
	if ids.is_empty():
		return
	var visited := 0
	var decisions := 0
	while visited < ids.size() and decisions < MAX_DECISIONS_PER_STEP:
		var index := (_decision_cursor + visited) % ids.size()
		visited += 1
		var actor := world.actor(ids[index])
		if actor == null or actor.lifecycle != ActorState.LIFE_IDLE or actor.externally_controlled:
			continue
		if world.time_seconds < actor.next_decision_at:
			continue
		_decide_actor(actor)
		decisions += 1
	_decision_cursor = (_decision_cursor + maxi(1, visited)) % ids.size()

func _decide_actor(actor: ActorState) -> void:
	var candidates := score_candidates(actor)
	var skipped: Array[String] = []
	for activity_id: String in ["dance", "join_dance", "social", "bar", "cheer"]:
		var unavailable := _unavailable_reason(actor, activity_id)
		if not unavailable.is_empty():
			skipped.append("%s: %s" % [activity_id.replace("_", " "), unavailable])
	if candidates.is_empty():
		actor.next_decision_at = world.time_seconds + 0.8
		actor.decision_reason = "No safe activity slot available; retrying shortly"
		_trace("%s waits: no safe activity slot is available." % actor.display_name)
		return
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if not is_equal_approx(float(a.score), float(b.score)):
			return float(a.score) > float(b.score)
		return str(a.id) < str(b.id)
	)
	var selected: Dictionary = candidates[0]
	actor.decision_reason = str(selected.reason)
	if not skipped.is_empty():
		actor.decision_reason += "; fallback skipped " + ", ".join(skipped.slice(0, 2))
	actor.next_decision_at = world.time_seconds + 0.75
	_trace("%s chose %s [%.1f]: %s" % [actor.display_name, str(selected.id).replace("_", " "), float(selected.score), str(selected.reason)])
	if not _begin_activity(actor, str(selected.id), "", ""):
		actor.next_decision_at = world.time_seconds + 0.4
		actor.decision_reason = "Chosen activity lost its safe slot before admission"
		_trace("%s deferred after a slot race; no interaction owner was assigned." % actor.display_name)

func score_candidates(actor: ActorState) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	for activity_id: String in ["dance", "join_dance", "social", "bar", "cheer"]:
		var definition := catalog.activity(activity_id)
		if definition.is_empty() or not _unavailable_reason(actor, activity_id).is_empty():
			continue
		var score_data := _score_activity(actor, activity_id)
		candidates.append({
			"id": activity_id,
			"score": float(score_data.score),
			"reason": str(score_data.reason)
		})
	return candidates

func _unavailable_reason(actor: ActorState, activity_id: String) -> String:
	var definition := catalog.activity(activity_id)
	if actor.energy < float(definition.get("minimum_energy", 0.0)):
		return "energy below activity minimum"
	if world.time_seconds < float(actor.cooldown_until.get(activity_id, 0.0)):
		return "activity cooling down"
	if _find_slot(activity_id).is_empty():
		return "all %s spots reserved" % str(definition.get("slot_group", activity_id))
	if bool(definition.get("requires_performance", false)) and _nearby_performer(actor).is_empty():
		return "no nearby performance to react to"
	return ""

func _score_activity(actor: ActorState, activity_id: String) -> Dictionary:
	var dance := float(actor.personality.get("dance", 0.5))
	var social := float(actor.personality.get("social", 0.5))
	var drink := float(actor.personality.get("drink", 0.5))
	var reaction := float(actor.personality.get("reactivity", 0.5))
	var energy_need := 100.0 - actor.energy
	var performer := _nearby_performer(actor)
	var crowd := _nearby_actor_count(actor, 122.0)
	var score := 0.0
	var reason := ""
	match activity_id:
		"dance":
			score = 4.0 + dance * 15.0 + actor.energy * 0.06 - _slot_load("dance") * 1.2
			reason = "dance affinity %.2f with energy %.0f; stage spot is open" % [dance, actor.energy]
		"join_dance":
			if performer.is_empty():
				return {"score": -INF, "reason": "no dancer in awareness range"}
			var host: ActorState = performer.actor
			var distance: float = performer.distance
			var intensity := 10.0 if host.current_activity == "gift_performance" else 0.0
			score = 8.0 + dance * 16.0 + reaction * 12.0 + intensity - distance * 0.04
			reason = "nearby performer %s at %d px; rhythm affinity %.2f" % [host.display_name, roundi(distance), dance]
		"social":
			score = 5.0 + social * 14.0 + float(crowd) * 1.1 + actor.energy * 0.018
			reason = "social preference %.2f with %d nearby people" % [social, crowd]
		"bar":
			score = 3.0 + drink * 15.0 + energy_need * 0.10
			reason = "refresh preference %.2f and energy need %.0f" % [drink, energy_need]
		"cheer":
			if performer.is_empty():
				return {"score": -INF, "reason": "no dancer in awareness range"}
			var host: ActorState = performer.actor
			var distance: float = performer.distance
			var intensity := 13.0 if host.current_activity == "gift_performance" else 0.0
			score = 7.0 + reaction * 24.0 + intensity - distance * 0.07
			reason = "reactivity %.2f noticed %s at %d px" % [reaction, host.display_name, roundi(distance)]
	return {"score": score, "reason": reason}

func _nearby_performer(actor: ActorState) -> Dictionary:
	var best: ActorState
	var best_actual_distance := 156.0
	var best_salience_distance := INF
	for actor_id: String in _sorted_actor_ids():
		var other := world.actor(actor_id)
		if other == null or other.actor_id == actor.actor_id or other.lifecycle != ActorState.LIFE_ACTIVE:
			continue
		if other.current_activity not in DANCE_ACTIVITIES:
			continue
		var distance := actor.position.distance_to(other.position)
		if distance > 156.0:
			continue
		var salience_adjustment := 68.0 if other.current_activity == "gift_performance" else 0.0
		var salience_distance := distance - salience_adjustment
		if salience_distance < best_salience_distance:
			best = other
			best_actual_distance = distance
			best_salience_distance = salience_distance
	if best == null:
		return {}
	return {"actor": best, "distance": best_actual_distance}

func _nearby_actor_count(actor: ActorState, radius: float) -> int:
	var count := 0
	for actor_id: String in _sorted_actor_ids():
		var other := world.actor(actor_id)
		if other != null and other.actor_id != actor.actor_id and actor.position.distance_to(other.position) <= radius:
			count += 1
	return count

func _slot_load(slot_group: String) -> int:
	var count := 0
	for key: Variant in world.reservations.keys():
		if str(key).begins_with(slot_group + ":"):
			count += 1
	return count

func _find_slot(activity_id: String) -> Dictionary:
	var definition := catalog.activity(activity_id)
	if definition.is_empty():
		return {}
	var group := str(definition.get("slot_group", activity_id))
	var slots := catalog.spots(activity_id)
	for index: int in range(slots.size()):
		var key := "%s:%d" % [group, index]
		if world.reservations.has(key):
			continue
		var point_data: Array = slots[index]
		var point := Vector2(float(point_data[0]), float(point_data[1]))
		if navigation.is_walkable(point):
			return {"key": key, "position": point}
	return {}

func _release_reservation(actor: ActorState) -> void:
	if actor.reservation_key.is_empty():
		return
	if world.reservations.get(actor.reservation_key, "") == actor.actor_id:
		world.reservations.erase(actor.reservation_key)
	actor.reservation_key = ""

func _admit(command: SimCommand, actor_id: String, reason: String) -> void:
	var result := CommandOutcome.new(command.command_id, true, "admitted", reason, command.viewer_id, actor_id, world.time_seconds)
	world.outcomes[command.command_id] = result
	_record(command.command_id, actor_id, command.viewer_id, _command_type_name(command.command_type), "admitted", reason, command.viewer_id)
	_trace("%s admitted: %s" % [_command_type_name(command.command_type), reason])
	command_processed.emit(result)

func _reject(command: SimCommand, reason: String) -> void:
	var result := CommandOutcome.new(command.command_id, false, "rejected", reason, command.viewer_id, command.target_actor_id, world.time_seconds)
	world.outcomes[command.command_id] = result
	_record(command.command_id, command.target_actor_id, command.viewer_id, _command_type_name(command.command_type), "rejected", reason, command.viewer_id)
	_trace("%s rejected for %s: %s" % [_command_type_name(command.command_type), command.viewer_id, reason])
	command_processed.emit(result)

func _record(command_id: String, actor_id: String, viewer_id: String, activity_id: String, status: String, reason: String, owner_id: String) -> void:
	var record := SimEventRecord.new()
	record.command_id = command_id
	record.actor_id = actor_id
	record.viewer_id = viewer_id
	record.activity_id = activity_id
	record.status = status
	record.reason = reason
	record.timestamp = world.time_seconds
	record.owner_id = owner_id
	world.add_record(record)

func _trace(message: String) -> void:
	world.add_trace("[%06.2f] %s" % [world.time_seconds, message])

func _command_type_name(command_type: SimCommand.Type) -> String:
	match command_type:
		SimCommand.Type.JOIN:
			return "JOIN"
		SimCommand.Type.DANCE:
			return "DANCE"
		SimCommand.Type.GIFT:
			return "GIFT"
	return "UNKNOWN"

func _sorted_actor_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in world.actors.keys():
		ids.append(str(key))
	ids.sort()
	return ids

func validate_invariants() -> PackedStringArray:
	var errors := PackedStringArray()
	for key: Variant in world.reservations.keys():
		var owner_id := str(world.reservations[key])
		var owner := world.actor(owner_id)
		if owner == null:
			errors.append("Reservation %s refers to missing actor %s" % [str(key), owner_id])
		elif owner.reservation_key != str(key):
			errors.append("Reservation %s is not reflected by owner %s" % [str(key), owner_id])
	for actor_id: String in _sorted_actor_ids():
		var actor := world.actor(actor_id)
		if actor == null:
			continue
		if not actor.reservation_key.is_empty() and world.reservations.get(actor.reservation_key, "") != actor.actor_id:
			errors.append("Actor %s has an unowned slot reference" % actor_id)
		if actor.lifecycle in [ActorState.LIFE_TRAVELLING, ActorState.LIFE_ACTIVE] and actor.reservation_key.is_empty():
			errors.append("Busy actor %s has no activity reservation" % actor_id)
		if actor.lifecycle == ActorState.LIFE_IDLE and not actor.reservation_key.is_empty():
			errors.append("Idle actor %s still owns a slot" % actor_id)
	for viewer_id: String in world.viewers:
		var actor_id := str(world.viewers[viewer_id])
		var actor := world.actor(actor_id)
		if actor == null or actor.viewer_id != viewer_id or not actor.is_viewer:
			errors.append("Viewer mapping %s does not resolve to its guest actor" % viewer_id)
	return errors

func records_as_array() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for record: SimEventRecord in world.records:
		result.append(record.to_dict())
	return result
