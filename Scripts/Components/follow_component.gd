
extends Node
class_name FollowComponent

@export var actor: CharacterBody2D
@export var movement_component: MovementComponent
@export var target: Node2D

@export_group("Follow Settings")
@export var follow_distance: float = 60.0
@export var stop_distance: float = 40.0

var is_following: bool = false
var _is_moving: bool = false


func start_following(
	_actor: CharacterBody2D,
	_movement: MovementComponent,
	new_target: Node2D
) -> void:
	actor = _actor
	movement_component = _movement
	target = new_target

	is_following = true
	_is_moving = false

	print_debug(
		"START FOLLOWING: ",
		actor,
		movement_component,
		target
	)


func stop_following() -> void:
	print_debug("STOP FOLLOWING")

	is_following = false
	_is_moving = false
	target = null

	if is_instance_valid(movement_component):
		movement_component.stop_movement()


func _physics_process(delta: float) -> void:
	if not is_following:
		return

	if not is_instance_valid(actor):
		return

	if not is_instance_valid(target):
		stop_following()
		return

	if not is_instance_valid(movement_component):
		return

	var dist := actor.global_position.distance_to(
		target.global_position
	)

	# Start following when outside follow distance.
	if dist > follow_distance:
		_is_moving = true

	# Stop following when inside stop distance.
	elif dist < stop_distance:
		_is_moving = false

	# Continue movement only when already moving.
	if _is_moving:
		movement_component.move_to(
			target.global_position,
			delta
		)
	else:
		movement_component.stop_movement()
