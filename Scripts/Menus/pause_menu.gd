
extends Control
class_name PauseMenu


# =========================================================
# Constants
# =========================================================

const SETTINGS_SCENE: PackedScene = preload(
	"res://Scenes/Menus/options.tscn"
	
)
const MAIN_MENU_SCENE: String = "res://Scenes/Menus/main_menu.tscn"

const POINTER_SCENE: PackedScene = preload(
	"res://Scenes/UI Elements/pointer.tscn"
	
)

const MAP_WORLD_TOP_LEFT := Vector2(296.0, 434.0)
const MAP_WORLD_SIZE := Vector2(4235.0, 4177.0)
const MAP_DISPLAY_SIZE := Vector2(778.0, 760.0)

const HOME_ICON_TEXTURE: Texture2D = preload(
	"res://Assets/Visuals/Icons/home by Flaticon.png"
)

const PLAYER_ICON: Texture2D = preload(
	"res://Assets/Visuals/Tilemaps/WeirdHorroAssets/Assets/Portraits/female-portrait.png"
)


# =========================================================
# Signals
# =========================================================

signal resumed


# =========================================================
# Node References
# =========================================================

@export var resume_button: Button
@export var map_control: Control

@onready var options_button: Button = $PauseContent/OptionsButton
@onready var main_menu_button: Button = $PauseContent/MainMenuButton


# =========================================================
# Runtime Data
# =========================================================

var will_queue_free: bool = true
var world: World

var _map_pointers: Array[Pointer] = []


# =========================================================
# Initialization
# =========================================================

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	if world == null or not is_instance_valid(world.pause_menu):
		return


func setup(_world: World) -> void:
	world = _world

	if not options_button.pressed.is_connected(_on_options_pressed):
		options_button.pressed.connect(_on_options_pressed)

	if not resume_button.pressed.is_connected(_on_resume_pressed):
		resume_button.pressed.connect(_on_resume_pressed)

	if not main_menu_button.pressed.is_connected(_on_main_menu_pressed):
		main_menu_button.pressed.connect(_on_main_menu_pressed)

# =========================================================
# Map Refresh
# =========================================================

func refresh_map() -> void:
	if map_control == null:
		push_error("PauseMenu: MapControl is not assigned.")
		return

	if not is_instance_valid(PauseManager.world):
		push_error("PauseMenu: PauseManager has no active world.")
		return

	_clear_map_pointers()
	_add_target_pointers()
	_add_recruitable_npc_pointers()
	_add_special_map_pointers()


func _clear_map_pointers() -> void:
	for pointer in _map_pointers:
		if not is_instance_valid(pointer):
			continue

		if pointer.get_parent() == map_control:
			map_control.remove_child(pointer)

		pointer.queue_free()

	_map_pointers.clear()


func _add_target_pointers() -> void:
	var marked_nodes: Array[Node2D] = []

	for target_node in QuestManager.target_nodes:
		if (
			not is_instance_valid(target_node)
			or not target_node.is_inside_tree()
			or not (
				target_node is Item
				or target_node is NPCActor
				or target_node is Pet
			)
		):
			continue

		_add_map_pointer(
			target_node,
			_get_pointer_texture(target_node),
			marked_nodes
		)


func _add_recruitable_npc_pointers() -> void:
	var marked_nodes: Array[Node2D] = []

	for npc in NpcManager.recruitable_npcs:
		if not is_instance_valid(npc) or not npc.is_inside_tree():
			continue

		_add_map_pointer(
			npc,
			_get_pointer_texture(npc),
			marked_nodes
		)


func _add_special_map_pointers() -> void:
	var map_world := PauseManager.world
	var marked_nodes: Array[Node2D] = []

	if is_instance_valid(map_world.player) and map_world.player.is_inside_tree():
		_add_map_pointer(
			map_world.player,
			PLAYER_ICON,
			marked_nodes,
			true
		)

	if is_instance_valid(map_world.home) and map_world.home.is_inside_tree():
		_add_map_pointer(
			map_world.home,
			HOME_ICON_TEXTURE,
			marked_nodes,
			true
		)


# =========================================================
# Map Pointer Management
# =========================================================

func _add_map_pointer(
	node: Node2D,
	texture: Texture2D,
	marked_nodes: Array[Node2D],
	is_special: bool = false
) -> void:
	if node in marked_nodes:
		return

	marked_nodes.append(node)

	# If the node is a cat, make its pointer red.
	if node is Pet:
		is_special = true

	var pointer := POINTER_SCENE.instantiate() as Pointer

	if pointer == null:
		push_error("PauseMenu: Pointer scene root must be a Pointer.")
		return

	map_control.add_child(pointer)

	if texture != null:
		pointer.set_texture(texture)

	pointer.position = _world_to_map_position(node.global_position)

	if is_special:
		pointer.pointerTex.texture = pointer.red_pointer

	_map_pointers.append(pointer)


func _world_to_map_position(world_position: Vector2) -> Vector2:
	var normalized_position := (
		(world_position - MAP_WORLD_TOP_LEFT) / MAP_WORLD_SIZE
	)

	normalized_position.x = clampf(normalized_position.x, 0.0, 1.0)
	normalized_position.y = clampf(normalized_position.y, 0.0, 1.0)

	var display_size := map_control.size

	if display_size.x <= 0.0 or display_size.y <= 0.0:
		display_size = MAP_DISPLAY_SIZE

	return normalized_position * (display_size - Vector2.ONE)


# =========================================================
# Pointer Texture Selection
# =========================================================

func _get_pointer_texture(node: Node2D) -> Texture2D:
	if node is Item:
		var item := node as Item

		if item.item_def != null and item.item_def.texture != null:
			return item.item_def.texture

	elif node is NPCActor:
		var npc := node as NPCActor

		if npc.npc_definition != null and npc.npc_definition.texture != null:
			return npc.npc_definition.texture

		if npc.animation != null:
			return _get_animation_texture(npc.animation)

	elif node is Pet:
		var pet := node as Pet

		if pet.animation != null:
			return _get_animation_texture(pet.animation)

	return _get_visual_texture(node)


func _get_visual_texture(node: Node) -> Texture2D:
	if node is Sprite2D and node.texture != null:
		return node.texture

	if node is AnimatedSprite2D:
		var animation_texture := _get_animation_texture(node)

		if animation_texture != null:
			return animation_texture

	for child in node.get_children():
		var child_texture := _get_visual_texture(child)

		if child_texture != null:
			return child_texture

	return null


func _get_animation_texture(animation: AnimatedSprite2D) -> Texture2D:
	if animation.sprite_frames == null:
		return null

	var frames := animation.sprite_frames
	var current_animation := animation.animation

	if frames.has_animation(current_animation):
		var frame_count := frames.get_frame_count(current_animation)

		if frame_count > 0:
			var frame_index := clampi(
				animation.frame,
				0,
				frame_count - 1
			)

			return frames.get_frame_texture(
				current_animation,
				frame_index
			)

	for animation_name in frames.get_animation_names():
		if frames.get_frame_count(animation_name) > 0:
			return frames.get_frame_texture(animation_name, 0)

	return null


# =========================================================
# Pause Menu Actions
# =========================================================

# Resume gameplay.
func _on_resume_pressed() -> void:
	print_debug("PAUSING")
	get_tree().paused = false

	# Show HUD again.
	if is_instance_valid(world):
		world.hud.show()

	resumed.emit()

	if not will_queue_free:
		hide()
		return

	queue_free()


# Open the existing Settings scene.
func _on_options_pressed() -> void:
	var settings := SETTINGS_SCENE.instantiate()
	settings.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(settings)


# Return to the main menu.
func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


# =========================================================
# Disabled / Unused Code
# =========================================================
