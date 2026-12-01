
extends Control
class_name PauseMenu

signal resumed

const SETTINGS_SCENE = preload("res://Scenes/Components/Pause Component/options.tscn")
const MAIN_MENU_SCENE = "res://Scenes/main_menu.tscn"
const POINTER_SCENE: PackedScene = preload("res://Scenes/pointer.tscn")
const MAP_WORLD_TOP_LEFT := Vector2(296.0, 434.0)
const MAP_WORLD_SIZE := Vector2(4235.0, 4177.0)
const MAP_DISPLAY_SIZE := Vector2(778.0, 760.0)
const HOME_ICON_TEXTURE: Texture2D = preload("res://Assets/Visuals/icons/home by Flaticon.png")
const PLAYER_ICON: Texture2D = preload("res://Assets/Visuals/Tilemaps/WeirdHorroAssets/Assets/Portraits/female-portrait.png")
# "Assets/Visuals/WeirdHorroAssets/Assets/Portraits/female-portrait.png")
@export var resume_button: Button
@onready var options_button: Button = $PauseContent/OptionsButton
@onready var main_menu_button: Button = $PauseContent/MainMenuButton
@export var map_control: Control


var will_queue_free: bool = true
var world: World
var _map_pointers: Array[Pointer] = []


func setup(_world: World) -> void:
	world = _world
	options_button.pressed.connect(_on_options_pressed)
	resume_button.pressed.connect(_on_resume_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if world == null or not is_instance_valid(world.pause_menu):
		return


func refresh_map() -> void:
	if map_control == null:
		push_error("PauseMenu: MapControl is not assigned.")
		return
	if not is_instance_valid(PauseManager.world):
		push_error("PauseMenu: PauseManager has no active world.")
		return

	for pointer in _map_pointers:
		if not is_instance_valid(pointer):
			continue
		if pointer.get_parent() == map_control:
			map_control.remove_child(pointer)
		pointer.queue_free()
	_map_pointers.clear()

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

	for npc in NpcManager.recruitable_npcs:
		if not is_instance_valid(npc) or not npc.is_inside_tree():
			continue
		_add_map_pointer(
			npc,
			_get_pointer_texture(npc),
			marked_nodes
		)

	var map_world := PauseManager.world
	if is_instance_valid(map_world.player) and map_world.player.is_inside_tree():
		_add_map_pointer(map_world.player, PLAYER_ICON, marked_nodes, true)

	if is_instance_valid(map_world.home) and map_world.home.is_inside_tree():
		_add_map_pointer(
			map_world.home,
			HOME_ICON_TEXTURE,
			marked_nodes,
			true
		)


func _add_map_pointer(
	node: Node2D,
	texture: Texture2D,
	marked_nodes: Array[Node2D],
	is_special: bool = false
) -> void:
	if node in marked_nodes:
		return
	marked_nodes.append(node)

	# if node is cat, make red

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
			var frame_index := clampi(animation.frame, 0, frame_count - 1)
			return frames.get_frame_texture(current_animation, frame_index)

	for animation_name in frames.get_animation_names():
		if frames.get_frame_count(animation_name) > 0:
			return frames.get_frame_texture(animation_name, 0)
	return null


# Resume gameplay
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


# Open existing Settings scene
func _on_options_pressed() -> void:
	var settings = SETTINGS_SCENE.instantiate()
	settings.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(settings)


# Return to main menu
func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
