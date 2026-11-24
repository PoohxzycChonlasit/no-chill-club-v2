extends Node2D

const MODULES := [
	{"path": "res://game/world/modules/room_floor.gd", "z": -100},
	{"path": "res://game/world/modules/dance_floor.gd", "z": 0},
	{"path": "res://game/world/modules/bar_module.gd", "z": 12},
	{"path": "res://game/world/modules/lounge_module.gd", "z": 15},
	{"path": "res://game/world/modules/dj_booth.gd", "z": 18},
	{"path": "res://game/world/modules/entrance_module.gd", "z": 20}
]

func _ready() -> void:
	for module_definition: Dictionary in MODULES:
		var module := Node2D.new()
		module.set_script(load(str(module_definition.path)))
		module.z_index = int(module_definition.z)
		add_child(module)
