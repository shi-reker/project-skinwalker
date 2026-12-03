
extends ActorState
class_name SurveilState


# =========================================================
# Stalking Settings
# =========================================================

@export_group("Stalking")

@export var preferred_distance: float = 250.0
@export var minimum_distance: float = 180.0
@export var maximum_distance: float = 320.0
@export var destination_update_threshold: float = 64.0


# =========================================================
# Aggression Settings
# =========================================================

@export_group("Aggression")

@export var aggression_distance: float = 300.0
@export var aggression_duration: float = 6.0


# =========================================================
# Lost Target Settings
# =========================================================

@export_group("Lost Target")

@export var lost_sight_grace_period: float = 0.75


# =========================================================
# Visibility Settings
# =========================================================

@export_group("Visibility")

@export_flags_2d_physics var vision_collision_mask: int = 1


# =========================================================
# Actor Reference
# =========================================================

var stalker: StalkerActor


# =========================================================
# Runtime Data
# =========================================================

var _aggression_timer: float = 0.0
var _lost_sight_timer: float = 0.0

var _last_stalk_destination: Vector2 = Vector2.ZERO
var _last_player_position: Vector2 = Vector2.ZERO

var _has_stalk_destination: bool = false
var _has_last_player_position: bool = false


# =========================================================
# State Lifecycle
# =========================================================

func enter(previous_state: StringName) -> void:
	_reset_state_data()

	if stalker == null:
		return

	if stalker.movement_component != null:
		stalker.movement_component.clear_target()

	print("[SurveilState] Entered")
	stalker.play_surveil_sound()


func exit(next_state: StringName) -> void:
	if stalker == null:
		return

	if stalker.movement_component != null:
		stalker.movement_component.stop_movement()
		stalker.movement_component.clear_target()

	_reset_stalking_data()


func _reset_state_data() -> void:
	_aggression_timer = 0.0
	_lost_sight_timer = 0.0

	_reset_stalking_data()


func _reset_stalking_data() -> void:
	_has_stalk_destination = false
	_has_last_player_position = false


# =========================================================
# State Update
# =========================================================

func update_state(delta: float) -> void:
	if stalker == null:
		return

	var movement := stalker.movement_component

	if movement == null or movement.movement_definition == null:
		return

	if not is_instance_valid(stalker.target):
		_handle_lost_player(delta)
		return

	if not stalker.is_player_detected:
		_handle_lost_player(delta)
		return

	var player := stalker.target

	_lost_sight_timer = 0.0

	var distance := stalker.global_position.distance_to(
		player.global_position
	)

	# Check whether the stalker is inside the player's camera.
	var is_inside_camera := _is_inside_player_camera(player)

	if is_inside_camera:
		# Immediately pursue if the stalker is visible and unobstructed.
		if _is_visible_to_player(player):
			_begin_pursuit()
			return

		# Stay still when inside the camera but hidden behind obstacles.
		_stop_stalking()
		return

	# Update aggression only while the stalker is outside the camera.
	_update_aggression_timer(distance, delta)

	if _aggression_timer >= aggression_duration:
		_begin_pursuit()
		return

	# Continue stalking while waiting for aggression.
	_update_stalking_movement(player, distance, delta)


# =========================================================
# Camera Visibility
# =========================================================

func _is_inside_player_camera(player: PlayerActor) -> bool:
	var camera := player.get_node_or_null("Camera2D") as Camera2D

	if camera == null:
		return false

	var screen_position: Vector2 = (
		camera.get_canvas_transform() * stalker.global_position
	)

	return camera.get_viewport_rect().has_point(screen_position)


# =========================================================
# Player Line of Sight
# =========================================================

func _is_visible_to_player(player: PlayerActor) -> bool:
	var space_state := stalker.get_world_2d().direct_space_state

	var query := PhysicsRayQueryParameters2D.create(
		player.global_position,
		stalker.global_position
	)

	query.exclude = [
		player.get_rid(),
		stalker.get_rid()
	]

	query.collision_mask = vision_collision_mask
	query.collide_with_areas = false
	query.collide_with_bodies = true

	var result := space_state.intersect_ray(query)

	# Visible only when the raycast finds no obstacle.
	return result.is_empty()


# =========================================================
# Stop Stalking
# =========================================================

func _stop_stalking() -> void:
	var movement := stalker.movement_component

	if movement == null:
		return

	movement.stop_movement()
	movement.clear_target()

	_has_stalk_destination = false


# =========================================================
# Stalking Movement
# =========================================================

func _update_stalking_movement(
	player: PlayerActor,
	distance: float,
	delta: float
) -> void:
	var movement := stalker.movement_component
	var speed := movement.movement_definition.walk_speed

	# Do not retreat when the player gets too close.
	if distance <= minimum_distance:
		_stop_stalking()
		return

	var player_moved := _has_player_moved(player)

	# Check whether the stalker is outside the ideal distance range.
	var outside_distance_range := distance > maximum_distance

	# Only update the destination when necessary.
	var should_update_destination := (
		not _has_stalk_destination
		or player_moved
		or (
			outside_distance_range
			and movement.navigator != null
			and movement.navigator.is_navigation_finished()
		)
	)

	if should_update_destination:
		_update_stalk_destination(player)

	movement.move_to(
		_last_stalk_destination,
		delta,
		speed
	)

func _has_player_moved(player: PlayerActor) -> bool:
	if not _has_last_player_position:
		return false

	return (
		_last_player_position.distance_to(player.global_position)
		>= destination_update_threshold
	)


func _update_stalk_destination(player: PlayerActor) -> void:
	var direction_to_player := (
		stalker.global_position.direction_to(
			player.global_position
		)
	)

	# Position the destination at the preferred distance from the player.
	_last_stalk_destination = (
		player.global_position
		- direction_to_player * preferred_distance
	)

	_last_player_position = player.global_position

	_has_stalk_destination = true
	_has_last_player_position = true

	print(
		"[SurveilState] New destination: ",
		_last_stalk_destination
	)


# =========================================================
# Aggression
# =========================================================

func _update_aggression_timer(
	distance: float,
	delta: float
) -> void:
	if distance <= aggression_distance:
		_aggression_timer += delta
	else:
		_aggression_timer = 0.0


func _begin_pursuit() -> void:
	if stalker == null:
		return

	print("[SurveilState] Player spotted! Starting pursuit.")

	stalker.state_machine.change_state(
		stalker.state_machine.pursuitState
	)


# =========================================================
# Lost Player
# =========================================================

func _handle_lost_player(delta: float) -> void:
	_lost_sight_timer += delta

	if _lost_sight_timer < lost_sight_grace_period:
		return

	print("[SurveilState] Player lost. Returning to search.")

	stalker.state_machine.change_state(
		stalker.state_machine.searchingState
	)
