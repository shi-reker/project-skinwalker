
extends Node2D
class_name Tutorial


# =========================================================
# Node References
# =========================================================

@onready var W_key: AnimatedSprite2D = $"W Key"
@onready var E_key: AnimatedSprite2D = $"E Key"
@onready var Shift_key: AnimatedSprite2D = $"Shift Key"
@onready var npc_sprite: AnimatedSprite2D = $"NPC Sprite"


# =========================================================
# World Reference
# =========================================================

var world: World


# =========================================================
# Lifecycle
# =========================================================

func _ready() -> void:
	_play_tutorial_animations()


# =========================================================
# Initialization
# =========================================================

func _play_tutorial_animations() -> void:
	W_key.play("default")
	E_key.play("default")
	Shift_key.play("default")
	npc_sprite.play("default")


func setup(world_ref: World) -> void:
	world = world_ref
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()


# =========================================================
# Tutorial Interaction
# =========================================================

func _on_close_button_pressed() -> void:
	print("Closing Tutorial")

	# Hide this Tutorial instance directly.
	hide()

	# Tell World to resume gameplay.
	if is_instance_valid(world):
		world.close_tutorial()
