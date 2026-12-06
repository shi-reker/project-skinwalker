extends Node2D
class_name Item

@export var item_def: ItemDefinition

@export var sprite: Sprite2D
@export var interact_c: InteractableComponent

func _enter_tree() -> void:
	QuestManager.register_target_node(self)

func _exit_tree() -> void:
	QuestManager.unregister_target_node(self)

func setup() -> void:
	if item_def == null:
		push_error("Item: ItemDefinition is missing.")
		return

	if sprite == null:
		push_error("Item: Sprite2D reference is missing.")
		return

	if item_def.texture == null:
		push_error("Item: Texture is missing in ItemDefinition.")
		return

	sprite.texture = item_def.texture
	sprite.scale = item_def.sprite_scale

	ItemManager.item_quantities[item_def.id] = 0

	interact_c.setup(
		self,
		"collect",
		item_def.weight,
		_collect
	)
func _collect() -> void:
	if ItemManager.offer_item(self):
		queue_free()
