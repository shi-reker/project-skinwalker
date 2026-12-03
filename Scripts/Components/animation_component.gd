
extends AnimatedSprite2D
class_name AnimationComponent

#2D Top-Down Animation Component

@export var anim_has_idle: bool = false
# =========================================================
# Movement Animation
# =========================================================

func _on_movement_direction_changed(
	direction: Vector2,
	anim_has_dir: bool = true,
	anim_has_idle: bool = false
) -> void:

	# Character is idle.
	if direction == Vector2.ZERO:
		_handle_idle_animation(anim_has_idle)
		return

	# Character is moving.
	var animation_name := _get_movement_animation(direction, anim_has_dir)

	if animation != animation_name or not is_playing():
		play(animation_name)


# =========================================================
# Idle Animation
# =========================================================

func _handle_idle_animation(anim_has_idle: bool) -> void:
	if anim_has_idle:
		if animation != "idle" or not is_playing():
			play("idle")
	else:
		stop()


# =========================================================
# Movement Animation Selection
# =========================================================

func _get_movement_animation(
	direction: Vector2,
	anim_has_dir: bool
) -> StringName:
	if not anim_has_dir:
		return "move"

	if abs(direction.x) > abs(direction.y):
		return "right" if direction.x > 0.0 else "left"

	return "down" if direction.y > 0.0 else "up"
