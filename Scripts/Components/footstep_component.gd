extends Node
class_name FootstepComponent

@export var actor: CharacterBody2D
@export var audio_player: AudioStreamPlayer2D

@export_group("Step Timing")
@export var walk_interval: float = 0.55
@export var run_interval: float = 0.30

@export_group("Movement Speed")
@export var minimum_speed: float = 5.0
@export var maximum_speed: float = 150.0

var _step_timer: float = 0.0


func _physics_process(delta: float) -> void:
	if not is_instance_valid(actor):
		return

	if not is_instance_valid(audio_player):
		return

	var current_speed := actor.velocity.length()

	# Character is not moving.
	if current_speed < minimum_speed:
		_step_timer = 0.0
		return

	var speed_ratio := clampf(
		(current_speed - minimum_speed) /
		maxf(maximum_speed - minimum_speed, 0.001),
		0.0,
		1.0
	)

	var interval := lerpf(
		walk_interval,
		run_interval,
		speed_ratio
	)

	_step_timer -= delta

	if _step_timer <= 0.0:
		audio_player.play()
		_step_timer = interval
