extends Node

var world: World
var ending:int
var is_camera_nearby: bool = false
var is_npc_nearby: bool = false

signal home_entered()
signal player_captured()
signal home_exposed()
signal tresspassed()
signal victory()

func setup(_world: World):
	world = _world
	player_captured.connect(world.game_over_captured)
	home_exposed.connect(world.game_over_exposed)
	tresspassed.connect(world.game_over_tresspassed)
	victory.connect(world.game_won)

func resolve_house_entry(is_home: bool, stalker_detected: bool = false):
	if not is_home and is_npc_nearby:
		tresspassed.emit()
		return
	if stalker_detected:
		home_exposed.emit()
	elif is_camera_nearby:
		home_exposed.emit()
	elif is_npc_nearby:
		tresspassed.emit()
	elif is_home:
		victory.emit()

func reset_nearby_checks():
	is_camera_nearby = false
	is_npc_nearby = false
