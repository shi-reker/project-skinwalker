
extends CharacterBody2D
class_name StalkerActor


# =========================================================
# References
# =========================================================

@export_group("Components")

@export var movement_component: MovementComponent
@export var stalker_definition: StalkerDefinition
@export var animation: AnimationComponent
@export var sprite: Sprite2D
@export var detection_component: DetectionComponent
@export var capture_distance: float = 24.0

@onready var pursuit_scream: AudioStreamPlayer2D = $SoundFX/StalkerScream
@onready var surveil_sound: AudioStreamPlayer2D = $SoundFX/StalkerSurveil
@onready var state_machine: StalkerStateMachine = $StateMachine


# =========================================================
# AI Data
# =========================================================

var target: PlayerActor

var last_known_position: Vector2 = Vector2.ZERO
var has_last_known_position: bool = false

var is_player_detected: bool = false
#change this to true to disable stalker for debugging purpose
@export var debug_disable_stalker: bool = false

# =========================================================
# Environment Data
# =========================================================

@export_group("Environment")

@export var known_hints: Array[HintDefinition] = []

var hints: EnvironmentManager.HomeHints = EnvironmentManager.HomeHints.new()


# =========================================================
# Movement Status
# =========================================================

var is_immobilized: bool = false
var _cached_move_speed: float = 0.0


# =========================================================
# Lifecycle
# =========================================================

func _ready() -> void:
	_initialize_data()
	add_to_group("stalker")

	_initialize_visuals()
	_initialize_movement()
	call_deferred("_initialize_state_machine")
	_initialize_detection()
	_connect_signals()

func _physics_process(_delta: float) -> void:
	check_capture_distance()


# =========================================================
# Initialization
# =========================================================

func _initialize_data() -> void:
	target = null
	last_known_position = Vector2.ZERO
	has_last_known_position = false
	is_player_detected = false


func _initialize_visuals() -> void:
	if stalker_definition == null:
		push_error("StalkerActor: StalkerDefinition is missing.")
		return

	if stalker_definition.frames != null:
		if animation == null:
			push_error("StalkerActor: AnimationComponent is missing.")
			return

		animation.sprite_frames = stalker_definition.frames

	elif stalker_definition.texture != null:
		if sprite == null:
			push_error("StalkerActor: Sprite2D is missing.")
			return

		sprite.texture = stalker_definition.texture

	else:
		push_error(
			"StalkerActor: No visuals assigned to NPC definition: "
			+ stalker_definition.display_name
		)
		return

	if sprite != null:
		sprite.scale = Vector2(0.1, 0.1)


func _initialize_movement() -> void:
	if movement_component == null:
		push_error("StalkerActor: MovementComponent is missing.")
		return

	movement_component.setup(self)


func _initialize_state_machine() -> void:
	if state_machine == null:
		push_error("StalkerActor: StateMachine is missing.")
		return

	state_machine.setup(self)
	if debug_disable_stalker:
		_disable_stalker_for_debug()

func _initialize_detection() -> void:
	if detection_component == null:
		push_error("StalkerActor: DetectionComponent is missing.")
		return

	detection_component.setup(self)


# =========================================================
# Signal Connections
# =========================================================

func _connect_signals() -> void:
	if movement_component != null and animation != null:
		if not movement_component.direction_changed.is_connected(
			animation._on_movement_direction_changed
		):
			movement_component.direction_changed.connect(
				animation._on_movement_direction_changed
			)

	if detection_component != null and state_machine != null:
		if not detection_component.player_detected.is_connected(
			state_machine._on_detected
		):
			detection_component.player_detected.connect(
				state_machine._on_detected
			)


# =========================================================
# AI Behavior
# =========================================================

func check_capture_distance() -> void:
	if state_machine == null:
		return

	if state_machine.current_state == state_machine.captureState:
		return

	var player := target

	if not is_instance_valid(player):
		return

	var distance := global_position.distance_to(
		player.global_position
	)

	if distance <= capture_distance:
		state_machine.change_state(state_machine.captureState)


# =========================================================
# Immobilization
# =========================================================

func set_immobilized(value: bool) -> void:
	if is_immobilized == value:
		return

	if movement_component == null:
		return

	var movement_definition := movement_component.movement_definition

	if movement_definition == null:
		return

	if value:
		_cached_move_speed = movement_definition.walk_speed
		movement_definition.walk_speed = 0.0
	else:
		movement_definition.walk_speed = _cached_move_speed

	is_immobilized = value


func _on_immobilized(state: bool) -> void:
	set_immobilized(state)


# =========================================================
# Environment Hints
# =========================================================

func add_hint() -> void:
	hints = EnvironmentManager.HomeHints.new()
	hints.is_color_guessed = true

	if is_instance_valid(EnvironmentManager.home_node):
		hints = EnvironmentManager.reveal_hints(hints)


# =========================================================
# Audio
# =========================================================

func play_pursuit_scream() -> void:
	if pursuit_scream != null:
		pursuit_scream.play()


func play_surveil_sound() -> void:
	if surveil_sound != null:
		surveil_sound.play()


# =========================================================
# Debug
# =========================================================

func _disable_stalker_for_debug() -> void:
	set_physics_process(false)
	visible = false

	if state_machine != null:
		state_machine.set_physics_process(false)
		state_machine.set_process(false)

	if detection_component != null:
		detection_component.set_physics_process(false)
		detection_component.set_process(false)
		detection_component.monitoring = false

	if movement_component != null:
		movement_component.set_physics_process(false)
		movement_component.set_process(false)

	if pursuit_scream != null:
		pursuit_scream.stop()

	if surveil_sound != null:
		surveil_sound.stop()
