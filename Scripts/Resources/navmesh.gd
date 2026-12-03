
extends NavigationRegion2D
class_name NavigationGenerator


# =========================================================
# Constants
# =========================================================

const OBSTACLE_GROUP: StringName = &"navigation_obstacles"


# =========================================================
# Obstacle Settings
# =========================================================

@export_group("Obstacle Settings")

# Assign multiple parent nodes containing obstacle objects.
@export var obstacle_roots: Array[Node] = []

@export_flags_2d_physics var obstacle_collision_mask: int = 2


# =========================================================
# Navigation Settings
# =========================================================

@export_group("Navigation Settings")

@export_range(0.0, 32.0, 0.5)
var agent_radius: float = 0.0


# =========================================================
# Lifecycle
# =========================================================

func _ready() -> void:
	call_deferred("generate_navigation")


# =========================================================
# Navigation Generation
# =========================================================

func generate_navigation() -> void:
	if navigation_polygon == null:
		push_error(
            "[NavigationGenerator] NavigationPolygon resource is missing."
		)
		return

	if obstacle_roots.is_empty():
		push_error(
            "[NavigationGenerator] No obstacle roots assigned."
		)
		return

	# Duplicate the resource to avoid modifying the original resource.
	navigation_polygon = navigation_polygon.duplicate(true)

	_register_obstacles()
	_configure_navigation_polygon()

	print("[NavigationGenerator] Starting navigation bake...")

	bake_navigation_polygon(false)

	print("[NavigationGenerator] Navigation bake finished.")


# =========================================================
# Obstacle Registration
# =========================================================

func _register_obstacles() -> void:
	var registered_obstacles: Dictionary = {}

	print("[NavigationGenerator] Scanning obstacle roots...")
	print("[NavigationGenerator] Total roots: ", obstacle_roots.size())

	for root in obstacle_roots:
		if not is_instance_valid(root):
			push_warning(
                "[NavigationGenerator] Skipping an invalid obstacle root."
			)
			continue

		print(
			"[NavigationGenerator] Scanning root: ",
			root.get_path()
		)

		_scan_obstacle_node(root, registered_obstacles)

	print(
		"[NavigationGenerator] Total registered obstacles: ",
		registered_obstacles.size()
	)

	for obstacle in registered_obstacles.keys():
		print(
			"[NavigationGenerator] Registered: ",
			obstacle.get_path(),
			" | Type: ",
			obstacle.get_class()
		)


func _scan_obstacle_node(
	node: Node,
	registered_obstacles: Dictionary
) -> void:
	if not is_instance_valid(node):
		return

	# Register TileMapLayer collision geometry.
	if node is TileMapLayer:
		_add_to_obstacle_group(node, registered_obstacles)

	# Register StaticBody2D containing collision geometry.
	elif node is StaticBody2D:
		if _has_collision_geometry(node):
			_add_to_obstacle_group(node, registered_obstacles)

	# Recursively scan children.
	for child in node.get_children():
		_scan_obstacle_node(child, registered_obstacles)


func _has_collision_geometry(body: StaticBody2D) -> bool:
	for child in body.get_children():
		if child is CollisionShape2D or child is CollisionPolygon2D:
			return true

	return false


func _add_to_obstacle_group(
	node: Node,
	registered_obstacles: Dictionary
) -> void:
	if registered_obstacles.has(node):
		return

	registered_obstacles[node] = true

	if not node.is_in_group(OBSTACLE_GROUP):
		node.add_to_group(OBSTACLE_GROUP)


# =========================================================
# Navigation Configuration
# =========================================================

func _configure_navigation_polygon() -> void:
	# Read geometry from static collision objects.
	navigation_polygon.parsed_geometry_type = \
		NavigationPolygon.PARSED_GEOMETRY_STATIC_COLLIDERS

	# Search obstacle geometry through the configured group
	# and its children.
	navigation_polygon.source_geometry_mode = \
		NavigationPolygon.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN

	navigation_polygon.source_geometry_group_name = OBSTACLE_GROUP

	# Configure the physics layers to parse.
	navigation_polygon.parsed_collision_mask = obstacle_collision_mask

	# Configure the navigation agent radius.
	navigation_polygon.agent_radius = agent_radius
