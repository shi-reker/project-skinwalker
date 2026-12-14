
extends NPCAbility
class_name AbilityDisguise


# =========================================================
# Configuration
# =========================================================

@export_group("Disguise")

@export var disguise_duration: float = 8.0
@export_range(0.0, 1.0) var disguise_alpha: float = 0.4


# =========================================================
# Runtime Data
# =========================================================

var _timer: float = 0.0

var _player: PlayerActor = null

var _houses: Array[Vector2] = []
var _next_house: Vector2

var _has_search_target: bool = false
var _is_disguised: bool = false

var _original_modulate: Color


# =========================================================
# Initialization
# =========================================================

func _on_activate(world: World) -> void:
	_player = world.player

	_timer = 0.0
	_is_using = false
	_is_disguised = false

	_houses.clear()
	_has_search_target = false

	if _owner_npc.sprite != null:
		_original_modulate = _owner_npc.sprite.modulate

	_collect_house_positions()
	_select_next_target()


func _collect_house_positions() -> void:
	for house in EnvironmentManager.house_nodes:
		if not is_instance_valid(house):
			continue

		_houses.append(house.global_position)


# =========================================================
# Patrol Behavior
# =========================================================

func _on_update(delta: float) -> void:
	if _is_using:
		_update_disguise(delta)
	else:
		_update_patrol(delta)


func _update_patrol(delta: float) -> void:
	if not _has_search_target:
		_select_next_target()

		if not _has_search_target:
			_owner_npc.movement_component.stop_movement()
			return

	_owner_npc.movement_component.move_to(_next_house, delta)

	if _owner_npc.movement_component.is_target_reached():
		_on_target_reached()


func _select_next_target() -> void:
	if _houses.is_empty():
		# Restart the patrol after visiting every house.
		_collect_house_positions()

		if _houses.is_empty():
			_has_search_target = false
			return

	var closest_index: int = 0

	var closest_distance: float = (
		_owner_npc.global_position.distance_squared_to(_houses[0])
	)

	for index in range(1, _houses.size()):
		var distance: float = (
			_owner_npc.global_position.distance_squared_to(_houses[index])
		)

		if distance < closest_distance:
			closest_index = index
			closest_distance = distance

	_next_house = _houses.pop_at(closest_index)
	_has_search_target = true


func _on_target_reached() -> void:
	_has_search_target = false
	_select_next_target()

	if not _has_search_target:
		_owner_npc.movement_component.stop_movement()


# =========================================================
# Disguise Behavior
# =========================================================

func _on_use() -> void:
	if _is_using:
		return

	_timer = disguise_duration
	_is_using = true
	_is_disguised = true

	# Stop the impostor while using the ability.
	_owner_npc.movement_component.stop_movement()

	# Apply disguise visual.
	if _owner_npc.sprite != null:
		var disguise_color := _original_modulate
		disguise_color.a = disguise_alpha
		_owner_npc.sprite.modulate = disguise_color

	# Immobilize the stalker temporarily.
	if is_instance_valid(_target):
		_target._on_immobilized(true)


func _update_disguise(delta: float) -> void:
	_timer -= delta

	if _timer <= 0.0:
		_end_disguise()


func _end_disguise() -> void:
	# Release the stalker.
	if is_instance_valid(_target):
		_target._on_immobilized(false)

	_target = null

	# Restore original appearance.
	if _owner_npc.sprite != null:
		_owner_npc.sprite.modulate = _original_modulate

	_is_using = false
	_is_disguised = false
	_timer = 0.0

	# Continue patrolling.
	_has_search_target = false
	_select_next_target()


# =========================================================
# Deactivation
# =========================================================

func _on_deactivate() -> void:
	if _is_using:
		_end_disguise()

	_is_using = false
	_is_disguised = false

	_timer = 0.0
	_has_search_target = false
	_houses.clear()

	if _owner_npc != null and _owner_npc.movement_component != null:
		_owner_npc.movement_component.stop_movement()
