extends Node2D

const RoomScene := preload("res://game/world/club_room.tscn")
const CharacterRigScene: PackedScene = preload("res://game/characters/character_rig.tscn")

var simulation: ClubSimulation
var _room: Node2D
var _views: Dictionary = {}

func _ready() -> void:
	_room = RoomScene.instantiate() as Node2D
	_room.z_index = -1000
	add_child(_room)

func bind_simulation(value: ClubSimulation) -> void:
	simulation = value
	sync_from_world()

func sync_from_world() -> void:
	if simulation == null:
		return
	var world := simulation.world
	var live_ids: Dictionary = {}
	for key: Variant in world.actors.keys():
		var actor := world.actor(str(key))
		if actor == null:
			continue
		live_ids[actor.actor_id] = true
		var view: CharacterView = _views.get(actor.actor_id) as CharacterView
		if view == null:
			view = CharacterRigScene.instantiate() as CharacterView
			view.name = "Actor_" + actor.actor_id
			add_child(view)
			_views[actor.actor_id] = view
		view.sync_from_actor(actor)
	for actor_id: Variant in _views.keys():
		if live_ids.has(str(actor_id)):
			continue
		var stale: CharacterView = _views[actor_id] as CharacterView
		_views.erase(actor_id)
		stale.queue_free()

func visible_actor_count() -> int:
	return _views.size()
