
extends ActorState
class_name SearchingState


# =========================================================
# Constants
# =========================================================

const LOCAL_SEARCH_COUNT: int = 4


# =========================================================
# References
# =========================================================

@export var noise: AudioStreamPlayer2D

var stalker: StalkerActor


# =========================================================
# Search Data
# =========================================================

var target_positions: Array[Vector2] = []
var search_route_cycle: Array[Vector2] = []
var search_street_queue: Array[Street] = []
var searched_streets: Array[Street] = []

var target: Vector2 = Vector2.ZERO
var cur_route_index: int = 0

var has_search_target: bool = false
var investigating_spawn_position: bool = false
var investigating_last_known_position: bool = false
var following_search_route: bool = false
var searching_local_area: bool = false
var searching_extended_area: bool = false
var using_candidate_positions: bool = false

# Initial player spawn data.
var initial_spawn_position: Vector2 = Vector2.ZERO
var has_initial_spawn_position: bool = false


# =========================================================
# Initial Spawn Setup
# =========================================================

func set_initial_spawn_position(spawn_position: Vector2) -> void:
	initial_spawn_position = spawn_position
	has_initial_spawn_position = true

	print_debug(
		"[SearchingState] Initial spawn position registered: ",
		initial_spawn_position
	)


# =========================================================
# State Lifecycle
# =========================================================

func enter(previous_state: StringName) -> void:
	if stalker == null:
		print("[Search Debug] ABORT: stalker is NULL")
		return
	_reset_search_data()

	if has_initial_spawn_position:
		# Investigate the player's initial spawn position.
		target = initial_spawn_position
		has_search_target = true
		investigating_spawn_position = true

		# The initial spawn should only be investigated once.
		has_initial_spawn_position = false

		print_debug(
			"[SearchingState] Investigating player spawn position: ",
			target
		)
	else:
		NotifManager.mssgDisplay.Spawn(
			NotifManager.whiteBG,
			"It has lost you..."
		)

		# Investigate the player's last-known position first.
		if stalker.has_last_known_position:
			target = stalker.last_known_position
			has_search_target = true
			investigating_last_known_position = true

			print_debug(
				"[SearchingState] Investigating last-known position: ",
				target
			)
		else:
			_begin_patrol()

	if noise != null:
		noise.play()


func exit(next_state: StringName) -> void:
	if noise != null:
		noise.stop()

	if stalker != null and stalker.movement_component != null:
		stalker.movement_component.stop_movement()
		stalker.movement_component.clear_target()


func _reset_search_data() -> void:
	target_positions.clear()
	search_route_cycle.clear()
	search_street_queue.clear()
	searched_streets.clear()

	target = Vector2.ZERO
	cur_route_index = 0

	has_search_target = false
	investigating_spawn_position = false
	investigating_last_known_position = false
	following_search_route = false
	searching_local_area = false
	searching_extended_area = false
	using_candidate_positions = false


# =========================================================
# State Update
# =========================================================

func update_state(delta: float) -> void:
	if stalker == null or stalker.movement_component == null:
		return

	if stalker_manager.debug_label != null:
		stalker_manager.debug_label.text = str(self.name)

	# Player detected: transition to SurveilState.
	if (
		stalker.is_player_detected
		and is_instance_valid(stalker.target)
	):
		print_debug(
			"[SearchingState] Player detected. Switching to SurveilState."
		)

		stalker_manager.change_state(
			stalker_manager.surveilState
		)
		return

	if not has_search_target:
		_handle_missing_search_target()

	if not has_search_target:
		return

	var run_speed: float = stalker.movement_component.movement_definition.run_speed

	stalker.movement_component.move_to(
		target,
		delta,
		run_speed
	)

	if is_target_reached():
		_on_target_reached()


func _handle_missing_search_target() -> void:
	if searching_local_area:
		_select_next_local_target()
		return

	if searching_extended_area:
		_select_next_extended_target()
		return

	if following_search_route:
		_select_next_target()
		return

	if using_candidate_positions:
		_select_next_target()
		return

	_begin_patrol()


# =========================================================
# Target Checking
# =========================================================

func is_target_reached() -> bool:
	return (
		has_search_target
		and stalker.movement_component.is_target_reached()
	)


# =========================================================
# Search Setup
# =========================================================

func setup_candidates_pos() -> void:
	following_search_route = false
	searching_local_area = false
	searching_extended_area = false
	using_candidate_positions = true

	search_route_cycle.clear()
	search_street_queue.clear()
	cur_route_index = 0

	target_positions = EnvironmentManager.get_candidates_pos()

	_select_next_target()


func setup_search_route() -> bool:
	var route: Array[Street] = []

	for street in EnvironmentManager.search_route_locs:
		if is_instance_valid(street):
			route.append(street)

	if route.is_empty():
		if not EnvironmentManager.search_route_locs.is_empty():
			push_warning(
				"[SearchingState] Search route has no valid streets."
			)

		return false

	var closest_index: int = 0

	var closest_distance: float = stalker.global_position.distance_squared_to(
		route[0].global_position
	)

	for index in range(1, route.size()):
		var distance: float = stalker.global_position.distance_squared_to(
			route[index].global_position
		)

		if distance < closest_distance:
			closest_index = index
			closest_distance = distance

	search_route_cycle.clear()

	for street in route:
		search_route_cycle.append(street.global_position)

	cur_route_index = closest_index

	target_positions.clear()
	search_street_queue.clear()

	following_search_route = true
	using_candidate_positions = false

	_select_next_target()

	print(
		"[SearchingState] Initialized search route with ",
		search_route_cycle.size(),
		" stops; starting at index ",
		cur_route_index,
		" (",
		target,
		")."
	)

	return true


# =========================================================
# Local Search
# =========================================================

func _begin_local_search(origin: Vector2) -> void:
	searching_local_area = true
	searching_extended_area = false
	following_search_route = false
	using_candidate_positions = false

	search_route_cycle.clear()
	target_positions.clear()

	search_street_queue = EnvironmentManager.get_nearest_streets(
		origin,
		LOCAL_SEARCH_COUNT
	)

	print(
		"[SearchingState] Starting local search with ",
		search_street_queue.size(),
		" nearby streets."
	)

	_select_next_local_target()


func _select_next_local_target() -> void:
	if search_street_queue.is_empty():
		print_debug(
			"[SearchingState] Local search completed."
		)

		_begin_extended_search()
		return

	var next_street: Street = search_street_queue.pop_front() as Street

	if not is_instance_valid(next_street):
		_select_next_local_target()
		return

	searched_streets.append(next_street)

	target = next_street.global_position
	has_search_target = true

	print_debug(
		"[SearchingState] Local search destination: ",
		target
	)


# =========================================================
# Extended Search
# =========================================================

func _begin_extended_search() -> void:
	searching_local_area = false
	searching_extended_area = true
	following_search_route = false
	using_candidate_positions = false

	search_street_queue.clear()

	_build_extended_search_queue()

	print(
		"[SearchingState] Starting extended search with ",
		search_street_queue.size(),
		" remaining streets."
	)

	_select_next_extended_target()


func _build_extended_search_queue() -> void:
	var remaining_streets: Array[Street] = []

	# Collect streets that have not been investigated.
	for street in EnvironmentManager.search_route_locs:
		if not is_instance_valid(street):
			continue

		if street in searched_streets:
			continue

		if street in remaining_streets:
			continue

		remaining_streets.append(street)

	# Sort the remaining streets using nearest-neighbor selection.
	var search_origin: Vector2 = stalker.global_position

	while not remaining_streets.is_empty():
		var closest_index: int = 0

		var closest_distance: float = search_origin.distance_squared_to(
			remaining_streets[0].global_position
		)

		for index in range(1, remaining_streets.size()):
			var distance: float = search_origin.distance_squared_to(
				remaining_streets[index].global_position
			)

			if distance < closest_distance:
				closest_index = index
				closest_distance = distance

		var closest_street: Street = remaining_streets.pop_at(
			closest_index
		) as Street

		search_street_queue.append(closest_street)
		search_origin = closest_street.global_position


func _select_next_extended_target() -> void:
	if search_street_queue.is_empty():
		print_debug(
			"[SearchingState] Extended search completed."
		)

		_begin_patrol()
		return

	var next_street: Street = search_street_queue.pop_front() as Street

	if not is_instance_valid(next_street):
		_select_next_extended_target()
		return

	searched_streets.append(next_street)

	target = next_street.global_position
	has_search_target = true

	print_debug(
		"[SearchingState] Extended search destination: ",
		target
	)


# =========================================================
# Patrol Setup
# =========================================================

func _begin_patrol() -> void:
	searching_local_area = false
	searching_extended_area = false
	following_search_route = false
	using_candidate_positions = false

	search_street_queue.clear()

	print_debug(
		"[SearchingState] Returning to patrol route."
	)

	if not setup_search_route():
		setup_candidates_pos()


# =========================================================
# Search Progression
# =========================================================

func _on_target_reached() -> void:
	print(
		"[SearchingState] Target reached: ",
		target
	)

	stalker.movement_component.stop_movement()
	stalker.movement_component.clear_target()

	# The stalker has investigated the player's initial spawn position.
	if investigating_spawn_position:
		investigating_spawn_position = false

		var search_origin: Vector2 = target

		print_debug(
			"[SearchingState] Player spawn position investigated."
		)

		_begin_local_search(search_origin)
		return

	# The stalker has investigated the last-known position.
	if investigating_last_known_position:
		investigating_last_known_position = false

		var search_origin: Vector2 = target

		stalker.has_last_known_position = false

		print_debug(
			"[SearchingState] Last-known position investigated."
		)

		_begin_local_search(search_origin)
		return

	# Continue investigating nearby streets.
	if searching_local_area:
		_select_next_local_target()
		return

	# Continue investigating the remaining streets.
	if searching_extended_area:
		_select_next_extended_target()
		return

	# Continue following the patrol route.
	if following_search_route and not search_route_cycle.is_empty():
		print(
			"[SearchingState] Reached route index ",
			cur_route_index,
			" at ",
			target
		)

		var previous_route_index: int = cur_route_index

		cur_route_index = (
			cur_route_index + 1
		) % search_route_cycle.size()

		_select_next_target()

		print(
			"[SearchingState] Advancing route index ",
			previous_route_index,
			" -> ",
			cur_route_index,
			"; next target: ",
			target
		)

		return

	# Continue to the next candidate position.
	_select_next_target()

	if not has_search_target:
		stalker.movement_component.stop_movement()

		print_debug(
			"[SearchingState] No more search positions."
		)


# =========================================================
# Candidate Selection
# =========================================================

func _select_next_target() -> void:
	DebugManager.add_debug(
		str(cur_route_index)
		+ " of "
		+ str(EnvironmentManager.search_route_locs.size())
	)

	if following_search_route:
		if search_route_cycle.is_empty():
			following_search_route = false
			has_search_target = false
			return

		target = search_route_cycle[cur_route_index]
		has_search_target = true

		print_debug(
			"[SearchingState] Route destination ",
			cur_route_index,
			": ",
			target
		)

		return

	if target_positions.is_empty():
		has_search_target = false
		return

	print(
		"[SearchingState] Current position: ",
		stalker.global_position,
		" | New target: ",
		target,
		" | Distance: ",
		stalker.global_position.distance_to(target)
	)

	var closest_index: int = 0

	var closest_distance: float = stalker.global_position.distance_squared_to(
		target_positions[0]
	)

	for index in range(1, target_positions.size()):
		var distance: float = stalker.global_position.distance_squared_to(
			target_positions[index]
		)

		if distance < closest_distance:
			closest_index = index
			closest_distance = distance

	target = target_positions.pop_at(closest_index)
	has_search_target = true


# =========================================================
# Commented-Out Code
# =========================================================

# stalker.movement_component.stop_movement()
# return
