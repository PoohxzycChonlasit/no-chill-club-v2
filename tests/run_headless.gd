extends SceneTree

const SimulationScript := preload("res://game/simulation/club_simulation.gd")
const ActorScript := preload("res://game/simulation/actor_state.gd")
const CommandScript := preload("res://game/simulation/sim_command.gd")
const MockSourceScript := preload("res://integrations/mock/mock_event_source.gd")
const CharacterViewScript := preload("res://game/characters/character_view.gd")

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await _test_reusable_animation_library()
	_test_seeded_autonomous_social_sequence()
	_test_personality_and_need_scores()
	_test_unavailable_activity_fallback()
	_test_mock_identity_target_lifecycle_and_reset()
	_test_gift_preemption_reaction_and_recovery()
	_test_energy_interruption_recovery()
	_test_bounded_command_processing()
	_test_navigation_and_ownership_invariants()
	if _failures.is_empty():
		print("PASS: %d native assertions across 9 bounded test groups." % _checks)
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: " + failure)
	printerr("FAILED: %d of %d assertions failed." % [_failures.size(), _checks])
	quit(1)

func _test_reusable_animation_library() -> void:
	var satin: CharacterView = CharacterViewScript.new()
	root.add_child(satin)
	var cobalt: CharacterView = CharacterViewScript.new()
	root.add_child(cobalt)
	await process_frame
	satin.set_appearance("look_satin")
	cobalt.set_appearance("look_cobalt")
	var player := satin.get_node("AnimationPlayer") as AnimationPlayer
	var second_player := cobalt.get_node("AnimationPlayer") as AnimationPlayer
	_check(player != null and second_player != null, "Both character appearances have an AnimationPlayer.")
	for clip: String in ["idle", "walk", "dance_side_step", "dance_shoulder_pop", "dance_arm_wave", "dance_micro_turn", "cheer"]:
		_check(player.has_animation(clip) and second_player.has_animation(clip), "Both appearances share the reusable %s clip." % clip)
	for clip: String in ["dance_side_step", "dance_shoulder_pop", "dance_arm_wave", "dance_micro_turn"]:
		var animation := player.get_animation(clip)
		var moving_limb_tracks := 0
		var has_body_track := false
		for track_index: int in range(animation.get_track_count()):
			var path := str(animation.track_get_path(track_index))
			if path.contains("Arm") or path.contains("Leg"):
				moving_limb_tracks += 1
			if path.contains("Torso"):
				has_body_track = true
		_check(moving_limb_tracks >= 4 and has_body_track, "%s animates separate limbs and torso poses." % clip)
	player.play("dance_shoulder_pop")
	await create_timer(0.32).timeout
	var arm_l := satin.get_node("Visual/ArmL") as Node2D
	var arm_r := satin.get_node("Visual/ArmR") as Node2D
	_check(not is_zero_approx(arm_l.rotation) or not is_zero_approx(arm_r.rotation), "AnimationPlayer applies visible limb rotations at runtime.")
	satin.queue_free()
	cobalt.queue_free()

func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _step(simulation: ClubSimulation, seconds: float) -> void:
	var count := ceili(seconds / 0.1)
	for _index: int in range(count):
		simulation.advance(0.1)

func _records_for(records: Array[Dictionary], actor_id: String, activity_id: String, status: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for record: Dictionary in records:
		if str(record.actor_id) == actor_id and str(record.activity_id) == activity_id and str(record.status) == status:
			found.append(record)
	return found

func _test_seeded_autonomous_social_sequence() -> void:
	var first: ClubSimulation = SimulationScript.new(47472)
	_step(first, 22.0)
	var records := first.records_as_array()
	var aya_starts := _records_for(records, "npc_aya", "dance", "action_started")
	var aya_finishes := _records_for(records, "npc_aya", "dance", "completed")
	var reactions: Array[Dictionary] = []
	for record: Dictionary in records:
		if str(record.status) == "action_started" and str(record.activity_id) in ["join_dance", "cheer"] and str(record.reason).contains("nearby performer"):
			reactions.append(record)
	_check(not aya_starts.is_empty(), "High-rhythm NPC Aya independently chooses dance.")
	_check(not aya_finishes.is_empty(), "Aya's dance reaches its natural completion.")
	_check(not reactions.is_empty(), "A nearby NPC reacts to a perceived performer with a logged reason.")
	var overlap := false
	if not reactions.is_empty():
		overlap = _another_actor_active_at(records, reactions[0])
	_check(overlap, "Other NPC activity continues while the reaction occurs.")
	_check(first.validate_invariants().is_empty(), "Autonomous sequence preserves exclusive activity ownership.")
	for record: Dictionary in aya_starts:
		var finish := _matching_lifecycle_record(records, record, "completed")
		if not finish.is_empty():
			var duration := float(finish.timestamp) - float(record.timestamp)
			_check(duration >= 7.0, "Dance respects its minimum active duration.")
			break
	var second: ClubSimulation = SimulationScript.new(47472)
	_step(second, 22.0)
	_check(_autonomous_digest(first) == _autonomous_digest(second), "Same seed reproduces activity and reaction ordering.")

func _test_personality_and_need_scores() -> void:
	var simulation: ClubSimulation = SimulationScript.new(101)
	var dancer: ActorState = ActorScript.new()
	dancer.actor_id = "test_dancer"
	dancer.personality = simulation.catalog.personality("showstopper")
	dancer.position = Vector2(175, 410)
	dancer.energy = 92.0
	var socialite: ActorState = ActorScript.new()
	socialite.actor_id = "test_social"
	socialite.personality = simulation.catalog.personality("socialite")
	socialite.position = Vector2(175, 410)
	socialite.energy = 92.0
	var dancer_score := float(simulation._score_activity(dancer, "dance").score)
	var social_score := float(simulation._score_activity(socialite, "social").score)
	var dancer_social_score := float(simulation._score_activity(dancer, "social").score)
	var socialite_dance_score := float(simulation._score_activity(socialite, "dance").score)
	_check(dancer_score > socialite_dance_score, "Dance affinity changes candidate ranking.")
	_check(social_score > dancer_social_score, "Social affinity changes candidate ranking.")
	var thirsty: ActorState = ActorScript.new()
	thirsty.actor_id = "test_thirst"
	thirsty.personality = simulation.catalog.personality("thirsty")
	thirsty.energy = 18.0
	thirsty.position = Vector2(175, 410)
	var low_energy_bar := float(simulation._score_activity(thirsty, "bar").score)
	var low_energy_dance := float(simulation._score_activity(thirsty, "dance").score)
	_check(low_energy_bar > low_energy_dance, "Low energy and refresh preference make the bar more attractive.")

func _test_unavailable_activity_fallback() -> void:
	var simulation: ClubSimulation = SimulationScript.new(77)
	var actor: ActorState = ActorScript.new()
	actor.actor_id = "npc_capacity_test"
	actor.display_name = "Capacity Test"
	actor.personality = simulation.catalog.personality("showstopper")
	actor.energy = 98.0
	actor.position = Vector2(180, 410)
	actor.next_decision_at = 0.0
	simulation.world.actors[actor.actor_id] = actor
	for slot_index: int in range(4):
		simulation.world.reservations["dance:%d" % slot_index] = "blocker_%d" % slot_index
	var candidates := simulation.score_candidates(actor)
	var dance_present := false
	for candidate: Dictionary in candidates:
		if str(candidate.id) in ["dance", "join_dance"]:
			dance_present = true
	simulation._decide_actor(actor)
	_check(not dance_present, "Unavailable dance and join slots are removed from the decision set.")
	_check(actor.current_activity not in ["dance", "join_dance"], "NPC selects an available fallback.")
	_check(actor.decision_reason.contains("fallback skipped dance"), "Decision trace states why the preferred activity was unavailable.")
	_check(simulation.world.reservations.get(actor.reservation_key, "") == actor.actor_id, "Fallback activity receives exactly one owner.")

func _test_mock_identity_target_lifecycle_and_reset() -> void:
	var simulation: ClubSimulation = SimulationScript.new(88)
	var source: MockEventSource = MockSourceScript.new()
	var join := source.join(simulation)
	_step(simulation, 0.1)
	var guest_id := str(simulation.world.viewers.get(source.VIEWER_ID, ""))
	_check(bool(simulation.world.outcomes[join.command_id].accepted), "JOIN is explicitly admitted.")
	_check(not guest_id.is_empty(), "JOIN creates a stable actor mapping.")
	_check(simulation.world.actor(guest_id).viewer_id == source.VIEWER_ID, "Viewer identity is attached to the spawned actor.")
	var duplicate_join := source.join(simulation)
	_step(simulation, 0.1)
	_check(not bool(simulation.world.outcomes[duplicate_join.command_id].accepted), "Duplicate JOIN fails closed.")
	var wrong_target := CommandScript.new("wrong-target", CommandScript.Type.DANCE, source.VIEWER_ID, "npc_aya", {"animation": "dance_arm_wave"})
	simulation.enqueue_command(wrong_target)
	_step(simulation, 0.1)
	_check(str(simulation.world.outcomes[wrong_target.command_id].reason).contains("does not match"), "Dance command rejects a mismatched actor target.")
	var dance := source.dance(simulation)
	_step(simulation, 9.0)
	var dance_outcome: CommandOutcome = simulation.world.outcomes[dance.command_id]
	_check(dance_outcome.accepted and dance_outcome.target_actor_id == guest_id, "Dance command targets the joined actor.")
	_check(not _records_for(simulation.records_as_array(), guest_id, "viewer_dance", "action_started").is_empty(), "Viewer dance actually starts.")
	_check(not _records_for(simulation.records_as_array(), guest_id, "viewer_dance", "completed").is_empty(), "Viewer dance actually completes.")
	_check(simulation.validate_invariants().is_empty(), "Mock dance lifecycle preserves actor and slot ownership.")
	simulation.reset(88)
	source.clear_identity_after_reset()
	_check(simulation.world.actors.size() == 6, "Reset restores the six-NPC roster.")
	_check(simulation.world.viewers.is_empty(), "Reset clears the old viewer identity mapping.")
	_check(simulation.world.pending_commands.is_empty() and simulation.world.outcomes.is_empty(), "Reset clears queued events and old outcomes.")
	_check(simulation.world.records.is_empty(), "Reset clears old event records.")
	var stale_dance := source.dance(simulation)
	_step(simulation, 0.1)
	_check(not bool(simulation.world.outcomes[stale_dance.command_id].accepted), "A post-reset dance cannot use the stale identity mapping.")

func _test_gift_preemption_reaction_and_recovery() -> void:
	var simulation: ClubSimulation = SimulationScript.new(47472)
	var source: MockEventSource = MockSourceScript.new()
	_step(simulation, 2.4)
	var host_before := simulation.world.actor(MockEventSource.HOST_ID)
	_check(host_before != null and host_before.is_busy(), "Host has independently started an autonomous activity before the Gift.")
	var join := source.join(simulation)
	_step(simulation, 0.2)
	_check(bool(simulation.world.outcomes[join.command_id].accepted), "Viewer JOIN is admitted before the Gift.")
	var gift := source.gift(simulation)
	_step(simulation, 14.0)
	var gift_outcome: CommandOutcome = simulation.world.outcomes[gift.command_id]
	var records := simulation.records_as_array()
	_check(gift_outcome.accepted and gift_outcome.target_actor_id == MockEventSource.HOST_ID, "Gift is admitted to the explicit eligible host.")
	_check(not _records_for(records, MockEventSource.HOST_ID, "gift_performance", "action_started").is_empty(), "Gift performance visibly enters its active lifecycle.")
	_check(not _records_for(records, MockEventSource.HOST_ID, "gift_performance", "completed").is_empty(), "Gift performance completes.")
	_check(not _records_for(records, MockEventSource.HOST_ID, "recovery", "recovered").is_empty(), "Host returns from the Gift to recovery.")
	var host_starts := _records_for(records, MockEventSource.HOST_ID, "gift_performance", "action_started")
	if not host_starts.is_empty():
		_check(str(host_starts[0].viewer_id) == source.VIEWER_ID, "Gift lifecycle retains the originating viewer identity.")
	var interrupted := false
	for record: Dictionary in records:
		if str(record.actor_id) == MockEventSource.HOST_ID and str(record.status) == "interrupted":
			interrupted = true
	_check(interrupted, "Gift safely interrupts and releases the host's earlier autonomous activity.")
	var reacted := false
	for record: Dictionary in records:
		if str(record.actor_id) != MockEventSource.HOST_ID and str(record.status) == "action_started" and str(record.activity_id) in ["cheer", "join_dance"] and str(record.reason).contains("Nia"):
			reacted = true
	_check(reacted, "Nearby NPC makes a contextual reaction to the mock Gift performance.")
	_check(simulation.validate_invariants().is_empty(), "Gift pre-emption and recovery retain exclusive interaction ownership.")

func _test_energy_interruption_recovery() -> void:
	var simulation: ClubSimulation = SimulationScript.new(47472)
	_step(simulation, 5.0)
	var aya := simulation.world.actor("npc_aya")
	_check(aya != null and aya.lifecycle == ActorState.LIFE_ACTIVE and aya.current_activity == "dance", "Fixture finds the autonomous dancer.")
	if aya == null or aya.lifecycle != ActorState.LIFE_ACTIVE:
		return
	aya.energy = 12.5
	_step(simulation, 8.0)
	var interrupted := false
	for record: Dictionary in simulation.records_as_array():
		if str(record.actor_id) == "npc_aya" and str(record.activity_id) == "dance" and str(record.status) == "interrupted" and str(record.reason).contains("Energy"):
			interrupted = true
	_check(interrupted, "Critical energy safely interrupts dance after its minimum duration.")
	_check(aya.lifecycle in [ActorState.LIFE_RECOVERING, ActorState.LIFE_IDLE, ActorState.LIFE_ACTIVE], "Actor leaves the unsafe action and resumes the lifecycle.")
	_check(simulation.validate_invariants().is_empty(), "Energy recovery releases the dance reservation.")

func _test_bounded_command_processing() -> void:
	var simulation: ClubSimulation = SimulationScript.new(9)
	for index: int in range(8):
		var command := CommandScript.new("budget-%02d" % index, CommandScript.Type.JOIN, "viewer:budget-%02d" % index, "", {})
		simulation.enqueue_command(command)
	simulation.advance(0.1)
	var resolved := 0
	for command_id: Variant in simulation.world.outcomes:
		var outcome: CommandOutcome = simulation.world.outcomes[command_id]
		if outcome.status != "queued":
			resolved += 1
	_check(resolved == simulation.MAX_COMMANDS_PER_STEP, "One fixed step processes no more than the configured event budget.")
	_check(simulation.world.pending_commands.size() == 5, "Remaining events stay queued for later bounded steps.")

func _test_navigation_and_ownership_invariants() -> void:
	var simulation: ClubSimulation = SimulationScript.new(55)
	for actor_id: Variant in simulation.world.actors:
		var actor: ActorState = simulation.world.actor(str(actor_id))
		_check(simulation.navigation.is_walkable(actor.position), "Spawn %s is inside the walkable room." % actor.actor_id)
	for activity_id: String in simulation.catalog.activities:
		for raw_point: Variant in simulation.catalog.spots(activity_id):
			var point_data: Array = raw_point
			var point := Vector2(float(point_data[0]), float(point_data[1]))
			_check(simulation.navigation.is_walkable(point), "Activity spot %s is walkable." % activity_id)
	_step(simulation, 16.0)
	_check(simulation.validate_invariants().is_empty(), "Longer autonomous run keeps reservations and actor state consistent.")

func _matching_lifecycle_record(records: Array[Dictionary], start: Dictionary, status: String) -> Dictionary:
	for record: Dictionary in records:
		if str(record.actor_id) == str(start.actor_id) and str(record.activity_id) == str(start.activity_id) and str(record.status) == status and float(record.timestamp) >= float(start.timestamp):
			return record
	return {}

func _another_actor_active_at(records: Array[Dictionary], reaction: Dictionary) -> bool:
	for start: Dictionary in records:
		if str(start.status) != "action_started" or str(start.actor_id) == str(reaction.actor_id):
			continue
		if float(start.timestamp) > float(reaction.timestamp):
			continue
		var ended := false
		for record: Dictionary in records:
			if str(record.actor_id) == str(start.actor_id) and str(record.activity_id) == str(start.activity_id) and str(record.status) in ["completed", "interrupted"] and float(record.timestamp) <= float(reaction.timestamp) and float(record.timestamp) >= float(start.timestamp):
				ended = true
				break
		if not ended:
			return true
	return false

func _autonomous_digest(simulation: ClubSimulation) -> String:
	var parts: Array[String] = []
	for record: Dictionary in simulation.records_as_array():
		parts.append("%s|%s|%s|%s|%.2f" % [
			str(record.actor_id),
			str(record.activity_id),
			str(record.status),
			str(record.reason),
			float(record.timestamp)
		])
	return "\n".join(parts)
