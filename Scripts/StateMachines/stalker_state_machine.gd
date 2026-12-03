
extends StateMachine
class_name StalkerStateMachine


# =========================================================
# Constants
# =========================================================

const CAMERA_SCENE: PackedScene = preload(
	"res://Scenes/Environments/camera.tscn"
)


# =========================================================
# State Definitions
# =========================================================

enum State {
	SEARCHING,
	PURSUING,
	SURVEILLING,
	CAPTURING,
}


# =========================================================
# Detection Settings
# =========================================================

@export_group("Detection")

@export var detection_loss_grace_period: float = 1.5


# =========================================================
# State References
# =========================================================

@export_group("States")

@export var searchingState: SearchingState
@export var pursuitState: PursuitState
@export var surveilState: SurveilState
@export var captureState: CaptureState


# =========================================================
# Debug Settings
# =========================================================

@export_group("Debug")

@export var debug_label: Label


# =========================================================
# Actor Reference
# =========================================================

var stalker: StalkerActor


# =========================================================
# Detection Data
# =========================================================

var _detection_loss_timer: float = 0.0
var _pending_detection_loss: bool = false

var _marked_house_position: Vector2 = Vector2.ZERO
var _has_marked_house_position: bool = false


# =========================================================
# Initialization
# =========================================================

func setup(actor_node: CharacterBody2D) -> void:
	stalker = actor_node as StalkerActor

	if stalker == null:
		push_error("StalkerStateMachine: Actor must be a StalkerActor.")
		return

	# SurveilState is currently unused.
	if initial_state == null:
		initial_state = searchingState

	_initialize_state_table()

	# Initialize state references BEFORE entering the initial state.
	_initialize_states()

	# Base setup initializes and enters the initial state.
	super.setup(actor_node)

	_update_debug_label()

	print_debug(
		"[StalkerStateMachine] Initialized: ",
		stalker.name,
		" | Initial state: ",
		current_state.state_name
	)

func _initialize_state_table() -> void:
	stateTable = {
		State.SEARCHING: searchingState,
		State.PURSUING: pursuitState,
		State.SURVEILLING: surveilState,
		State.CAPTURING: captureState,
	}


func _initialize_states() -> void:
	for state: ActorState in stateTable.values():
		if state == null:
			continue

		state.stalker_manager = self
		state.stalker = stalker


# =========================================================
# State Updates
# =========================================================

func _process(delta: float) -> void:
	_update_detection_tracking(delta)
	update_current_state(delta)


func update_current_state(delta: float) -> void:
	super.update_current_state(delta)


# =========================================================
# State Transitions
# =========================================================

func change_state(next_state: ActorState) -> void:
	if next_state == null:
		push_warning("StalkerStateMachine: Cannot change to a null state.")
		return

	if next_state == current_state:
		return

	var previous_state := current_state

	super.change_state(next_state)

	if current_state == null:
		return

	current_state_id = current_state.state_code

	_log_state_change(previous_state, current_state)


func _log_state_change(
	previous_state: ActorState,
	next_state: ActorState
) -> void:
	if previous_state == pursuitState and next_state == searchingState:
		print_debug(
			"[StalkerStateMachine] Last-known position reached. Starting search."
		)

	elif next_state == captureState:
		print_debug(
			"[StalkerStateMachine] Capture range reached."
		)

	print_debug(
		"[StalkerStateMachine] State changed: ",
		previous_state.state_name if previous_state != null else "None",
		" -> ",
		next_state.state_name,
		" | Code: ",
		current_state_id
	)


func _update_debug_label() -> void:
	if debug_label == null:
		return

	if current_state == null:
		debug_label.text = "State: None"
		return

	debug_label.text = "State: " + str(current_state.state_name)


# =========================================================
# Detection Handling
# =========================================================

func _on_detected(player: PlayerActor) -> void:
	if is_instance_valid(player):
		_pending_detection_loss = false
		_detection_loss_timer = 0.0

		_player_found(player)
	else:
		# Jangan langsung kehilangan target.
		if not _pending_detection_loss:
			_pending_detection_loss = true
			_detection_loss_timer = detection_loss_grace_period


func _player_found(player: PlayerActor) -> void:
	stalker.target = player
	stalker.last_known_position = player.global_position
	stalker.has_last_known_position = true
	stalker.is_player_detected = true

	_mark_house_interaction(player)
	pursuitState.set_target(player)

	print_debug(
		"[StalkerStateMachine] Player detected: ",
		player.name
	)

	if current_state == captureState:
		return

	if current_state == pursuitState:
		return

	if current_state != surveilState:
		change_state(surveilState)


func _player_not_found() -> void:
	if stalker == null:
		return

	# Preserve the last-known position before clearing the target.
	if is_instance_valid(stalker.target):
		stalker.last_known_position = stalker.target.global_position
		stalker.has_last_known_position = true

	# Keep PursuitState synchronized.
	if pursuitState.has_target:
		pursuitState.lose_target()

	stalker.target = null
	stalker.is_player_detected = false

	_spawn_marked_camera()

	if stalker.has_last_known_position:
		pass
	else:
		pass


func _update_detection_tracking(delta: float) -> void:
	if (
		not _pending_detection_loss
		and stalker != null
		and stalker.is_player_detected
		and is_instance_valid(stalker.target)
	):
		_mark_house_interaction(stalker.target)

	if not _pending_detection_loss:
		return

	_detection_loss_timer -= delta

	if _detection_loss_timer <= 0.0:
		_pending_detection_loss = false
		_detection_loss_timer = 0.0
		_player_not_found()


# =========================================================
# House Interaction Tracking
# =========================================================

func _mark_house_interaction(player: PlayerActor) -> void:
	if not player.is_interacting_with_house:
		return

	_marked_house_position = player.global_position
	_has_marked_house_position = true


# =========================================================
# Camera Spawning
# =========================================================

func _spawn_marked_camera() -> void:
	if not _has_marked_house_position:
		return

	var camera_parent := stalker.get_parent()

	if camera_parent == null:
		push_error("StalkerStateMachine: Cannot spawn a camera without a parent.")
		return

	var camera := CAMERA_SCENE.instantiate() as Camera

	if camera == null:
		push_error("StalkerStateMachine: Camera scene root must be a Camera.")
		return

	camera_parent.add_child(camera)
	camera.global_position = _marked_house_position

	_has_marked_house_position = false

	NotifManager.mssgDisplay.Spawn(
		NotifManager.whiteBG,
		"A camera was setup!"
	)


# =========================================================
# Disabled / Unused Code
# =========================================================

# print_debug(
# 	"[StalkerStateMachine] Player lost. Last known position: ",
# 	stalker.last_known_position
# )

# print_debug(
# 	"[StalkerStateMachine] Player lost. No last-known position available."
# )
