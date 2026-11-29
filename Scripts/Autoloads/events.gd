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

const HOUSE_OUTCOME_NOTIFICATION_DELAY := 1.2

func setup(_world: World):
	world = _world
	player_captured.connect(world.game_over_captured)
	home_exposed.connect(world.game_over_exposed)
	tresspassed.connect(world.game_over_tresspassed)
	victory.connect(world.game_won)

func resolve_house_entry(is_home: bool, stalker_detected: bool = false):
	if not is_home and is_npc_nearby:
		await _notify_house_outcome("An NPC saw you trespass.")
		tresspassed.emit()
		return
	if stalker_detected:
		await _notify_house_outcome("The stalker saw you enter the house.")
		home_exposed.emit()
	elif is_camera_nearby:
		await _notify_house_outcome("A camera saw you enter the house.")
		home_exposed.emit()
	elif is_npc_nearby:
		await _notify_house_outcome("An NPC saw you enter the house.")
		tresspassed.emit()
	elif is_home:
		victory.emit()

func _notify_house_outcome(message: String) -> void:
	NotifManager.ShowWhiteMessage(message)
	await get_tree().create_timer(HOUSE_OUTCOME_NOTIFICATION_DELAY).timeout

func reset_nearby_checks():
	is_camera_nearby = false
	is_npc_nearby = false
