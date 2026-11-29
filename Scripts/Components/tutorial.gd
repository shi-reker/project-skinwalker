extends Node2D
class_name Tutorial


@onready var W_key: AnimatedSprite2D = $"W Key"
@onready var E_key: AnimatedSprite2D = $"E Key"
@onready var Shift_key: AnimatedSprite2D = $"Shift Key"
@onready var npc_sprite: AnimatedSprite2D = $"NPC Sprite"

var world: World

func _ready() -> void:
	W_key.play("default")
	E_key.play("default")
	Shift_key.play("default")
	npc_sprite.play("default")

func setup(world_ref: World) -> void:
	world = world_ref
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()

func _on_close_button_pressed() -> void:
	print("Closing Tutorial")
	# Hide this Tutorial instance directly
	hide()

	# Tell World to resume gameplay
	if is_instance_valid(world):
		world.close_tutorial()
