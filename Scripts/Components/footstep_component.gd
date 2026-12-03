
extends Node
class_name FootstepComponent


# =========================================================
# References
# =========================================================

@export var actor: CharacterBody2D
@export var audio_player: AudioStreamPlayer2D


# =========================================================
# Step Timing
# =========================================================

@export_group("Step Timing")

@export var walk_interval: float = 0.55
@export var run_interval: float = 0.30


# =========================================================
# Movement Speed
# =========================================================

@export_group("Movement Speed")

@export var minimum_speed: float = 5.0
@export var maximum_speed: float = 150.0


# =========================================================
# Runtime Data
# =========================================================

var _step_timer: float = 0.0


# =========================================================
# Lifecycle
# =========================================================

func _physics_process(delta: float) -> void:
	if not is_instance_valid(actor):
		return

	if not is_instance_valid(audio_player):
		return

	_update_footsteps(delta)


# =========================================================
# Footstep Logic
# =========================================================

func _update_footsteps(delta: float) -> void:
	var current_speed := actor.velocity.length()

	if current_speed < minimum_speed:
		_step_timer = 0.0
		return

	var speed_ratio := _get_speed_ratio(current_speed)
	var interval := _get_step_interval(speed_ratio)

	_step_timer -= delta

	if _step_timer <= 0.0:
		_play_footstep()
		_step_timer = interval


func _get_speed_ratio(current_speed: float) -> float:
	return clampf(
		(current_speed - minimum_speed) /
		maxf(maximum_speed - minimum_speed, 0.001),
		0.0,
		1.0
	)


func _get_step_interval(speed_ratio: float) -> float:
	return lerpf(
		walk_interval,
		run_interval,
		speed_ratio
	)


func _play_footstep() -> void:
	audio_player.play()


# =========================================================
# Disabled / Unused Code
# =========================================================
