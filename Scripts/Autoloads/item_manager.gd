
extends Node


# =========================================================
# Enums
# =========================================================

enum ItemsId {NONE, KEY, HAIR_PRODUCT, PLAYER_HOUSE_KEY}
enum Weight {NONE, LIGHT, MEDIUM, HEAVY}


# =========================================================
# Data
# =========================================================

var item_resource: Dictionary[ItemsId, ItemDefinition] = {}
var item_quantities: Dictionary[ItemsId, int] = {}
var item_spawn_points: Dictionary[ItemsId, Array] = {}

var item_scene: PackedScene = preload("res://Scenes/Components/quest_item.tscn")

var world: World


# =========================================================
# Signals
# =========================================================

signal item_accepted(item: ItemDefinition, quantity: int)


# =========================================================
# Initialization
# =========================================================

func setup(_world: World) -> void:
	if _world == null:
		push_error("ItemManager: World reference is missing.")
		return

	world = _world

	_register_items()
	_register_item_spawn_points()
	_initialize_item_quantities()


func _register_items() -> void:
	# Hair product item
	_load_item(
		ItemsId.HAIR_PRODUCT,
		"res://Resources/Quests/hair_product.tres"
	)

	# Player house key item
	_load_item(
		ItemsId.PLAYER_HOUSE_KEY,
		"res://Resources/Items/player_house_key.tres"
	)


func _load_item(item_id: ItemsId, resource_path: String) -> void:
	var item_def := load(resource_path) as ItemDefinition

	if item_def == null:
		push_error("ItemManager: Failed to load item definition: " + resource_path)
		return

	if item_def.id != item_id:
		push_error(
			"ItemManager: Item ID mismatch in resource: " + resource_path
		)
		return

	item_resource[item_id] = item_def


func _register_item_spawn_points() -> void:
	# Player house key spawn points
	_register_spawn_points_from_path(
		ItemsId.PLAYER_HOUSE_KEY,
		"Items/HouseKeySpawnPoints"
	)

	# Hair product spawn points
	_register_spawn_points_from_path(
		ItemsId.HAIR_PRODUCT,
		"Items/HairProductSpawnPoints"
	)


func _register_spawn_points_from_path(
	item_id: ItemsId,
	node_path: NodePath
) -> void:
	var spawn_container := world.get_node_or_null(node_path)

	if spawn_container == null:
		push_error(
			"ItemManager: Spawn point container not found: " + str(node_path)
		)
		return

	register_spawn_points(item_id, spawn_container.get_children())


func _initialize_item_quantities() -> void:
	for item_id in item_resource:
		if not item_quantities.has(item_id):
			item_quantities[item_id] = 0


# =========================================================
# Item Spawning
# =========================================================

func spawn_item(item_id: ItemsId, quantity: int = 1) -> void:
	if world == null:
		push_error("ItemManager: World reference is missing.")
		return

	if not item_resource.has(item_id):
		push_error("ItemManager: Item ID not registered: " + str(item_id))
		return

	if not item_spawn_points.has(item_id):
		push_error(
			"ItemManager: No spawn points registered for item ID: " + str(item_id)
		)
		return

	if quantity <= 0:
		return

	var markers: Array = item_spawn_points[item_id]

	# Remove markers that are no longer valid.
	markers = markers.filter(
		func(marker: Marker2D) -> bool:
			return is_instance_valid(marker)
	)

	if markers.is_empty():
		push_error(
			"ItemManager: No valid spawn points for item ID: " + str(item_id)
		)
		return

	var item_def: ItemDefinition = item_resource[item_id]

	# Avoid selecting the same marker more than once.
	var available_markers: Array = markers.duplicate()

	for i in range(mini(quantity, available_markers.size())):
		var selected_marker := available_markers.pick_random() as Marker2D
		available_markers.erase(selected_marker)

		var item_node := item_scene.instantiate() as Item

		if item_node == null:
			push_error("ItemManager: Failed to instantiate item scene.")
			continue

		world.add_child(item_node)

		item_node.item_def = item_def
		item_node.setup()
		item_node.global_position = selected_marker.global_position


# =========================================================
# Item Collection
# =========================================================

func offer_item(item: Item, quantity: int = 1) -> bool:
	if item == null or item.item_def == null:
		return false

	var item_id: ItemsId = item.item_def.id
	var total: int = int(item_quantities.get(item_id, 0)) + quantity

	item_quantities[item_id] = total

	item_accepted.emit(item.item_def, total)

	print_debug("Got new item!")

	QuestManager._on_item_accepted(item.item_def, total)

	return true


func pickup_item(item: Item) -> void:
	if item == null:
		return

	item.pickup()


# =========================================================
# Spawn Point Registration
# =========================================================

func register_spawn_points(item_id: ItemsId, markers: Array) -> void:
	var valid_markers: Array = []

	for marker in markers:
		if marker is Marker2D and is_instance_valid(marker):
			valid_markers.append(marker)

	if valid_markers.is_empty():
		push_warning(
			"ItemManager: No valid Marker2D found for item ID: " + str(item_id)
		)

	item_spawn_points[item_id] = valid_markers
