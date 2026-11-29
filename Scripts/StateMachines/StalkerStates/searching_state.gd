
extends ActorState
class_name SearchingState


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
var target: Vector2 = Vector2.ZERO
var cur_route_index: int = 0

var has_search_target: bool = false
var investigating_last_known_position: bool = false
var following_search_route: bool = false


# =========================================================
# State Lifecycle
# =========================================================

func enter(previous_state: StringName) -> void:
	if stalker == null:
		return
	
	NotifManager.mssgDisplay.Spawn(NotifManager.whiteBG, "It has lost you...")

	target_positions.clear()
	search_route_cycle.clear()
	cur_route_index = 0
	has_search_target = false
	investigating_last_known_position = false
	following_search_route = false

	if noise != null:
		noise.play()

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
		investigating_last_known_position = false
		if not setup_search_route():
			setup_candidates_pos()


func exit(next_state: StringName) -> void:
	if noise != null:
		noise.stop()

	if stalker != null and stalker.movement_component != null:
		stalker.movement_component.stop_movement()
		stalker.movement_component.clear_target()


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
		print_debug("[SearchingState] Player detected. Switching to SurveilState.")

		stalker_manager.change_state(
			stalker_manager.surveilState
		)
		return

	if not has_search_target:
		if following_search_route:
			_select_next_target()
		elif not setup_search_route():
			setup_candidates_pos()
		#stalker.movement_component.stop_movement()
		#return

	var run_speed := stalker.movement_component.movement_definition.run_speed

	stalker.movement_component.move_to(
		target,
		delta,
		run_speed
	)

	if is_target_reached():
		_on_target_reached()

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
	search_route_cycle.clear()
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

	var closest_index := 0
	var closest_distance := stalker.global_position.distance_squared_to(
		route[0].global_position
	)

	for index in range(1, route.size()):
		var distance := stalker.global_position.distance_squared_to(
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
	following_search_route = true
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
# Search Progression
# =========================================================

func _on_target_reached() -> void:
	print("[SearchingState] Target reached: ", target)
	stalker.movement_component.stop_movement()
	stalker.movement_component.clear_target()

	# The stalker has investigated the last-known position.
	if investigating_last_known_position:
		investigating_last_known_position = false
		stalker.has_last_known_position = false

		print_debug(
			"[SearchingState] Last-known position investigated."
		)

		if not setup_search_route():
			setup_candidates_pos()
		return

	if following_search_route and not search_route_cycle.is_empty():
		print(
			"[SearchingState] Reached route index ",
			cur_route_index,
			" at ",
			target
		)
		var previous_route_index := cur_route_index
		cur_route_index = (cur_route_index + 1) % search_route_cycle.size()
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

	# Continue to the next search destination.
	_select_next_target()

	if not has_search_target:
		stalker.movement_component.stop_movement()
		print_debug("[SearchingState] No more search positions.")


# =========================================================
# Candidate Selection
# =========================================================

func _select_next_target() -> void:
	DebugManager.add_debug(str(cur_route_index)+" of "+str(EnvironmentManager.search_route_locs.size()))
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

	print(
	"[SearchingState] Current position: ",
	stalker.global_position,
	" | New target: ",
	target,
	" | Distance: ",
	stalker.global_position.distance_to(target)
)
	if target_positions.is_empty():
		has_search_target = false
		return

	var closest_index := 0

	var closest_distance := stalker.global_position.distance_squared_to(
		target_positions[0]
	)

	for index in range(1, target_positions.size()):
		var distance := stalker.global_position.distance_squared_to(
			target_positions[index]
		)

		if distance < closest_distance:
			closest_index = index
			closest_distance = distance

	target = target_positions.pop_at(closest_index)
	has_search_target = true

	print_debug(
		"[SearchingState] New search destination: ",
		target
	)
