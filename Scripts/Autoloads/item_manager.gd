
extends Node

enum ItemsId {NONE, KEY, HAIR_PRODUCT, PLAYER_HOUSE_KEY}
enum Weight {NONE, LIGHT, MEDIUM, HEAVY}

var item_resource: Dictionary[ItemsId, ItemDefinition] = {}
var item_quantities: Dictionary[ItemsId, int] = {}

var item_scene: PackedScene = preload("res://Scenes/Components/quest_item.tscn")

signal item_accepted(item: ItemDefinition, quantity: int)

var world: World


func setup(_world: World) -> void:
	world = _world

	# Hair product item
	var hair_product := load(
        "res://Resources/Quests/hair_product.tres"
	) as ItemDefinition

	if hair_product == null:
		push_error("ItemManager: Failed to load hair product item definition.")
		return

	item_resource[ItemsId.HAIR_PRODUCT] = hair_product

	# Player house key item
	var player_house_key := load(
        "res://Resources/Items/player_house_key.tres"
	) as ItemDefinition

	if player_house_key == null:
		push_error("ItemManager: Failed to load house key.")
		return

	item_resource[ItemsId.PLAYER_HOUSE_KEY] = player_house_key

	# Initialize item quantities
	for item_id in item_resource:
		if not item_quantities.has(item_id):
			item_quantities[item_id] = 0


func spawn_item(item_id: ItemsId, quantity: int = 1) -> void:
	print("Requested ID: ", item_id)
	print("Registered IDs: ", item_resource.keys())

	if not item_resource.has(item_id):
		push_error("ItemManager: Item ID not registered: " + str(item_id))
		return

	if world == null:
		push_error("ItemManager: World reference is missing.")
		return

	var item_def: ItemDefinition = item_resource[item_id]

	var item_node: Item = item_scene.instantiate()

	world.add_child(item_node)

	item_node.item_def = item_def
	item_node.setup()
	item_node.global_position = item_def.position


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
	item.pickup()
