
extends ActorState
class_name CaptureState


# =========================================================
# Capture Settings
# =========================================================

@export var capture_duration: float = 2.0


# =========================================================
# Runtime Data
# =========================================================

var _timer: float = 0.0
var stalker: StalkerActor


# =========================================================
# State Lifecycle
# =========================================================

func enter(previous_state: StringName) -> void:
	print("[CaptureState] Player captured!")

	_timer = capture_duration
	stalker = actor as StalkerActor

	if stalker == null:
		push_error("[CaptureState] StalkerActor is missing.")
		return

	# Stop the stalker immediately.
	if stalker.movement_component != null:
		stalker.movement_component.stop_movement()
		stalker.movement_component.clear_target()

	# Update debug label safely.
	if stalker_manager != null and stalker_manager.debug_label != null:
		stalker_manager.debug_label.text = str(self.name)

	# Notify the game that the player has been captured.
	Events.player_captured.emit()


func exit(next_state: StringName) -> void:
	_timer = 0.0


func update_state(delta: float) -> void:
	_timer -= delta

	if _timer <= 0.0:
		_return_to_searching()


# =========================================================
# State Transition
# =========================================================

func _return_to_searching() -> void:
	if stalker_manager == null or stalker == null:
		return

	# Player is still detected.
	if (
		is_instance_valid(stalker.target)
		and stalker.is_player_detected
	):
		stalker_manager.change_state(
			stalker_manager.surveilState
		)
		return

	# Player is no longer detected.
	stalker_manager.change_state(
		stalker_manager.searchingState
	)
