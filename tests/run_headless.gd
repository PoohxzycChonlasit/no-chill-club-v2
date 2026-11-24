extends SceneTree

const SimulationScript := preload("res://game/simulation/club_simulation.gd")
const ActorScript := preload("res://game/simulation/actor_state.gd")
const CommandScript := preload("res://game/simulation/sim_command.gd")
const MockSourceScript := preload("res://integrations/mock/mock_event_source.gd")
const CharacterRigScene: PackedScene = preload("res://game/characters/character_rig.tscn")
const CharacterPreviewScene: PackedScene = preload("res://game/characters/preview/character_preview.tscn")
const MotionLibrary: AnimationLibrary = preload("res://game/characters/animations/club_motions.tres")

var _failures: Array[String] = []
var _checks := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await _test_reusable_animation_library()
	_test_gameplay_has_no_evidence_writes()
	_test_seeded_autonomous_social_sequence()
	_test_personality_and_need_scores()
	_test_unavailable_activity_fallback()
	_test_mock_identity_target_lifecycle_and_reset()
	_test_gift_preemption_reaction_and_recovery()
	_test_energy_interruption_recovery()
	_test_bounded_command_processing()
	_test_navigation_and_ownership_invariants()
	if _failures.is_empty():
		print("PASS: %d native assertions across 10 bounded test groups." % _checks)
		quit(0)
		return
	for failure: String in _failures:
		push_error("FAIL: " + failure)
	printerr("FAILED: %d of %d assertions failed." % [_failures.size(), _checks])
	quit(1)

func _test_reusable_animation_library() -> void:
	var satin: CharacterView = CharacterRigScene.instantiate() as CharacterView
	root.add_child(satin)
	var cobalt: CharacterView = CharacterRigScene.instantiate() as CharacterView
	root.add_child(cobalt)
	await process_frame
	satin.set_appearance(&"look_satin")
	cobalt.set_appearance(&"look_cobalt")
	var player := satin.get_node("AnimationPlayer") as AnimationPlayer
	var second_player := cobalt.get_node("AnimationPlayer") as AnimationPlayer
	_check(player != null and second_player != null, "Both character appearances have an AnimationPlayer.")
	_check(satin.get_appearance_resource().art_scene.resource_path.ends_with("look_satin_art.tscn"), "Satin uses its editable authored scene.")
	_check(cobalt.get_appearance_resource().art_scene.resource_path.ends_with("look_cobalt_art.tscn"), "Cobalt uses its distinct editable authored scene.")
	_check(satin.get_appearance_resource().age_label.begins_with("Adult") and cobalt.get_appearance_resource().age_label.begins_with("Adult"), "Both reusable appearance resources explicitly identify adult characters.")
	_check(satin.get_art_root() != cobalt.get_art_root(), "Appearance instances create separate editable art nodes.")
	_check((satin.get_art_root().get_node("Torso") as Node2D).scale != (cobalt.get_art_root().get_node("Torso") as Node2D).scale, "Appearance resources preserve distinct body proportions.")
	for character: CharacterView in [satin, cobalt]:
		for part_name: String in ["LegL", "LegR", "Torso", "ArmL", "ArmR", "Head"]:
			var part := character.get_art_root().get_node_or_null(part_name) as Node2D
			_check(part != null, "%s rig provides the %s pivot." % [character.appearance_key, part_name])
			if part == null:
				continue
			for facing_name: String in ["Front", "Side", "Back"]:
				_check(part.get_node_or_null(facing_name) != null, "%s %s pivot provides %s art." % [character.appearance_key, part_name, facing_name])
		_check((character.get_node("FootOrigin") as Marker2D).position == Vector2.ZERO, "%s rig keeps its foot origin at the shared local anchor." % character.appearance_key)
		_check(character.get_art_root().position == Vector2.ZERO, "%s artwork remains a local visual transform under the actor root." % character.appearance_key)
	_check(player.get_animation_library(&"") == second_player.get_animation_library(&""), "Each character references the same external motion library resource.")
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
	_check(_maximum_absolute_track_value(player.get_animation(&"dance_arm_wave"), "ArmL") > 2.0, "Arm wave has an overhead reach pose distinct from smaller shoulder accents.")
	_check(_maximum_absolute_track_value(player.get_animation(&"cheer"), "ArmL") > 1.8 and _maximum_absolute_track_value(player.get_animation(&"cheer"), "ArmR") > 1.8, "Cheer raises both arms into its own celebratory silhouette.")
	_check(_maximum_absolute_track_value(player.get_animation(&"dance_micro_turn"), "Torso") > 0.45, "Micro-turn has a distinct torso turn key pose.")
	satin.play_animation(&"dance_shoulder_pop", true)
	await create_timer(0.35).timeout
	var arm_l := satin.get_art_root().get_node("ArmL") as Node2D
	var arm_r := satin.get_art_root().get_node("ArmR") as Node2D
	_check(not is_zero_approx(arm_l.rotation) or not is_zero_approx(arm_r.rotation), "AnimationPlayer applies visible limb rotations at runtime.")
	cobalt.play_animation(&"dance_arm_wave", true)
	_check(player.current_animation != second_player.current_animation, "Character instances have independent animation playback state.")
	satin.play_animation(&"idle", true)
	await create_timer(0.12).timeout
	_check(absf(arm_l.rotation) < 0.1 and absf(arm_r.rotation) < 0.1, "Changing clips resets the previous pose before idle playback.")
	_check(CharacterView.direction_from_delta(Vector2(10, 0)) == &"right", "Positive horizontal movement selects the right-facing art.")
	_check(CharacterView.direction_from_delta(Vector2(-10, 0)) == &"left", "Negative horizontal movement selects the mirrored left-facing art.")
	_check(CharacterView.direction_from_delta(Vector2(0, -10)) == &"back", "Upstage movement selects back-facing art.")
	_check(CharacterView.direction_from_delta(Vector2(0, 10)) == &"front", "Downstage movement selects front-facing art.")
	for facing: StringName in [&"front", &"right", &"back", &"left"]:
		satin.set_facing_direction(facing)
		var expected_group := "Back" if facing == &"back" else "Side" if facing in [&"left", &"right"] else "Front"
		for part_name: String in ["LegL", "LegR", "Torso", "ArmL", "ArmR", "Head"]:
			var part := satin.get_art_root().get_node(part_name) as Node2D
			var visible_groups := 0
			for group_name: String in ["Front", "Side", "Back"]:
				var group := part.get_node(group_name) as Node2D
				if group.visible:
					visible_groups += 1
			_check((part.get_node(expected_group) as Node2D).visible and visible_groups == 1, "%s view selects exactly one group on %s." % [facing, part_name])
		_check((satin.get_art_root().scale.x == -1.0) == (facing == &"left"), "%s view uses the intended profile orientation." % facing)
	_check(not satin.set_facing_direction(&"diagonal") and satin.current_facing == &"left", "Unsupported facings fail closed without changing the selected view.")
	var retained_art := satin.get_art_root()
	_check(not satin.set_appearance(&"unknown") and satin.get_art_root() == retained_art, "A missing appearance reports an error without destroying the working resource.")
	satin.play_animation(&"dance_arm_wave", true)
	await create_timer(0.32).timeout
	_check(arm_l.rotation < -1.5, "Arm-wave playback reaches its overhead key pose at runtime.")
	_check(satin.play_animation(&"missing_clip") and satin.current_animation == &"idle", "A missing clip fails back to the shared idle resource.")
	await create_timer(0.12).timeout
	_check(absf(arm_l.rotation) < 0.1 and absf(arm_r.rotation) < 0.1, "Missing-clip fallback clears the previous dance pose.")
	cobalt.play_animation(&"cheer", true)
	await create_timer(0.32).timeout
	var cobalt_arm_l := cobalt.get_art_root().get_node("ArmL") as Node2D
	var cobalt_arm_r := cobalt.get_art_root().get_node("ArmR") as Node2D
	_check(absf(cobalt_arm_l.rotation) > 1.6 and absf(cobalt_arm_r.rotation) > 1.6, "Cheer playback raises both arms at runtime.")
	_check(MotionLibrary.has_animation(&"RESET"), "Shared animation library includes a pose reset clip.")
	var preview := CharacterPreviewScene.instantiate() as CharacterPreview
	root.add_child(preview)
	await process_frame
	preview.set_appearance_mode(1)
	preview.apply_preview(&"cheer", &"back", 1.3, true, true)
	_check(preview.satin_character.visible and not preview.cobalt_character.visible, "The preview can isolate either production appearance.")
	_check(preview.satin_character.current_animation == &"cheer" and preview.satin_character.current_facing == &"back", "The preview selects production animation and direction on the real rig.")
	_check(is_equal_approx(preview.satin_character.get_animation_player().speed_scale, 1.3), "Preview speed control reaches the production AnimationPlayer.")
	_check(preview.satin_character.get_node("AnchorGuide").visible and preview.satin_character.get_node("LayerOrderDebug").visible, "Preview controls expose foot and layering guides.")
	preview.queue_free()
	satin.queue_free()
	cobalt.queue_free()

func _test_gameplay_has_no_evidence_writes() -> void:
	var source := FileAccess.get_file_as_string("res://game/main/main.gd")
	_check(not source.contains("res://evidence") and not source.contains("save_png"), "Ordinary gameplay cannot write fixed-path evidence captures.")
	_check(not source.contains("FileAccess.WRITE") and not source.contains("DirAccess.make_dir"), "Ordinary gameplay does not create or overwrite QA output files.")

func _maximum_absolute_track_value(animation: Animation, path_fragment: String) -> float:
	var maximum := 0.0
	for track_index: int in range(animation.get_track_count()):
		if not str(animation.track_get_path(track_index)).contains(path_fragment):
			continue
		for key_index: int in range(animation.track_get_key_count(track_index)):
			maximum = maxf(maximum, absf(float(animation.track_get_key_value(track_index, key_index))))
	return maximum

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
