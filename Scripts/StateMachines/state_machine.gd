
extends Node
class_name StateMachine

@export var initial_state: ActorState
@export var current_state: ActorState
@export var available_states: Array[ActorState] = []
@export var actor: CharacterBody2D

var current_state_id: int
var stateTable: Dictionary[int, ActorState]

signal on_state_change(code: int)



func setup(actor_node: CharacterBody2D) -> void:
	actor = actor_node

	for child: Node in get_children():
		var state := child as ActorState
		if state == null:
			continue

		setup_state(state)

	# Clear the current state before activating the initial state.
	# This ensures enter() is called even if current_state
	# was already assigned through the Inspector.
	current_state = null

	if initial_state != null:
		change_state(initial_state)
	else:
		push_warning("StateMachine: No initial state configured.")

	actor = actor_node

	for child: Node in get_children():
		var state := child as ActorState
		if state == null:
			continue

		setup_state(state)

	if initial_state != null:
		change_state(initial_state)
	else:
		push_warning("StateMachine: No initial state configured.")

func setup_state(state: ActorState) -> void:
	if not state.switch_state.is_connected(change_state):
		state.switch_state.connect(change_state)

	state.setup(actor, stateTable)
	state.manager = self


func change_state(next_state: ActorState) -> void:
	if next_state == null:
		return

	if next_state == current_state:
		return

	var previous_state: ActorState = current_state

	if current_state != null:
		current_state.exit(next_state.state_name)

	current_state = next_state
	current_state_id = current_state.state_code

	current_state.enter(
		previous_state.state_name if previous_state != null else &""
	)

	on_state_change.emit(current_state_id)


func update_current_state(delta: float) -> void:
	if current_state == null:
		return

	current_state.update_state(delta)
