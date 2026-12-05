
extends Node2D
class_name World


# =========================================================
# References
# =========================================================

@export_group("Actors")
@export var player: PlayerActor
@export var stalker: StalkerActor
@export var home: House
@export var search_route_locs: Array[Street]

@export_group("UI & Rendering")
@export var foreground: TileMapLayer
@export var quests_display: QuestsDisplay
@export var debug_label: Label
@export var active_debug_label: bool = false
@export var pause_menu: PauseMenu
@export var tutorial: Tutorial
@export var notif: TextDisplay

@onready var overlays: Node = $Overlays
@onready var hud: Control = $Overlays/HUD
@onready var environment: Node2D = $Environment
@onready var trees: TileMapLayer = $Environment/Trees

@onready var fire_ambiance: AudioStreamPlayer = $FireAmbiance
@onready var vhs_ambiance: AudioStreamPlayer = $VhsAmbiance

# =========================================================
# Scenes
# =========================================================
const GAMEOVER_SCENE: String = "res://Scenes/Menus/game_over.tscn"
const CAPTURED_SCENE: String = "res://Scenes/Menus/game_over_captured.tscn"
const EXPOSED_SCENE: String = "res://Scenes/Menus/game_over_exposed.tscn"
const TRESSPASSING_SCENE: String = "res://Scenes/Menus/game_over_tresspassing.tscn"
const VICTORY_SCENE: String = "res://Scenes/Menus/victory.tscn"
# =========================================================
# Spawn Configuration
# =========================================================

@export_group("Spawn Layout")
@export var player_spawn: Vector2 = Vector2(400, 300)
@export var stalker_spawn: Vector2 = Vector2(800, 500)
@export var npc_spawn_offset: Vector2 = Vector2(48, 16)


# =========================================================
# State
# =========================================================

var last_track: int = -1


# =========================================================
# Lifecycle
# =========================================================

func _enter_tree() -> void:
	EnvironmentManager.begin_world(self)


func _ready() -> void:
	_setup_environment()
	_setup_pause_menu()
	_setup_audio()
	_setup_tutorial()
	_setup_debug()
	_setup_world()
	_initialize_stalker_search()
	_connect_events()
	_setup_managers()

	show_tutorial()

	if notif != null:
		NotifManager.mssgDisplay.Spawn(
			NotifManager.whiteBG,
			"press escape to pause and open map..."
		)


# =========================================================
# Initialization
# =========================================================

func _setup_environment() -> void:
	var material := trees.material as ShaderMaterial

	if material != null:
		material.set_shader_parameter("sway_speed", 2.0)
		material.set_shader_parameter("sway_strength", 3.0)
		material.set_shader_parameter("random_strength", 2.0)

	if environment.material != null:
		environment.material.set_shader_parameter("darkness", 0.0)


func _setup_pause_menu() -> void:
	if pause_menu == null:
		push_error("World: PauseMenu is missing from the Inspector.")
		return

	pause_menu.setup(self)
	PauseManager.setup(self, pause_menu)


func _setup_audio() -> void:
	play_next_gameplay_music()

	SoundManager.play_ambience("vhs", -7)
	SoundManager.play_ambience("fire", -15)
	SoundManager.play_ambience("night", 1)


func _setup_tutorial() -> void:
	if tutorial == null:
		push_error("World: Tutorial is missing.")
		return

	tutorial.setup(self)


func _setup_debug() -> void:
	if not active_debug_label:
		return

	if debug_label == null:
		push_error("World: Debug label is missing.")
		return

	DebugManager.setup(debug_label)
	DebugManager.add_debug("Debug enabled")


func _setup_world() -> void:
	_setup_home()
	_setup_stalker()
	_validate_player()
	_validate_quests_display()


func _setup_home() -> void:
	if not is_instance_valid(home):
		EnvironmentManager.assign_home()
		home = EnvironmentManager.home_node

	if not is_instance_valid(home):
		push_error("World: No home house is available.")
		return

	EnvironmentManager.setup(home, search_route_locs)

	if EnvironmentManager.search_route_locs.is_empty():
		push_warning("World: No valid search route streets are available.")


func _setup_stalker() -> void:
	if stalker == null:
		push_error("World: Stalker is missing from the Inspector.")
		return

	stalker.add_hint()

func _initialize_stalker_search() -> void:
	if player == null or stalker == null:
		return

	stalker.state_machine.searchingState.set_initial_spawn_position(
		player.global_position
	)

func _validate_player() -> void:
	if player == null:
		push_error("World: Player is missing from the Inspector.")


func _validate_quests_display() -> void:
	if quests_display == null:
		push_error("World: QuestsDisplay is missing from the Inspector.")


func _connect_events() -> void:
	Events.home_entered.connect(_on_player_entered_home)
	Events.player_captured.connect(_on_player_captured)

	Events.setup(self)


func _setup_managers() -> void:
	NpcManager.setup(self)
	ItemManager.setup(self)
	QuestManager.setup(quests_display)


# =========================================================
# Spawn Layout
# =========================================================

func _apply_spawn_layout() -> void:
	if player:
		player.global_position = player_spawn

	if stalker:
		stalker.global_position = stalker_spawn

	var npcs := get_tree().get_nodes_in_group("npc")

	if not npcs.is_empty() and player:
		(npcs[0] as Node2D).global_position = (
			player_spawn + npc_spawn_offset
		)


# =========================================================
# Player Events
# =========================================================

func on_player_captured() -> void:
	if player:
		player.global_position = player_spawn

	if stalker:
		stalker.global_position = stalker_spawn


func _on_player_captured() -> void:
	pass

func _on_player_entered_home() -> void:
	Events.resolve_house_entry(
		true,
		is_instance_valid(stalker) and stalker.is_player_detected
	)

# =========================================================
# Background Music
# =========================================================

func play_next_gameplay_music() -> void:
	var tracks = SoundManager.gameplay_bgm

	if tracks.is_empty():
		return

	var random_index := randi_range(0, tracks.size() - 1)

	while tracks.size() > 1 and random_index == last_track:
		random_index = randi_range(0, tracks.size() - 1)

	last_track = random_index

	SoundManager.play_gameplay_track(random_index)

	await SoundManager.BGMPlayer.finished
	await get_tree().create_timer(90.0).timeout

	if not is_inside_tree():
		return

	play_next_gameplay_music()


# =========================================================
# Game Over & Endings
# =========================================================

func game_over_captured() -> void:
	Events.ending = 1
	hud.hide()

	get_tree().paused = true

	SoundManager._play_sfx(SoundManager.girl_scream, -5)
	SoundManager._play_sfx(SoundManager.stalker_eating, -5)

	environment.material.set_shader_parameter("darkness", 1.0)
	player.blood_animation.play("default")

	await get_tree().create_timer(3.0).timeout

	get_tree().paused = false
	get_tree().change_scene_to_file(GAMEOVER_SCENE)


func game_over_exposed() -> void:
	Events.ending = 2
	get_tree().change_scene_to_file(GAMEOVER_SCENE)


func game_over_tresspassed() -> void:
	Events.ending = 2
	get_tree().change_scene_to_file(GAMEOVER_SCENE)


func game_won() -> void:
	get_tree().change_scene_to_file(VICTORY_SCENE)


# =========================================================
# Tutorial
# =========================================================

func show_tutorial() -> void:
	if tutorial == null:
		return

	tutorial.show()
	hud.hide()
	get_tree().paused = true


func close_tutorial() -> void:
	hud.show()
	get_tree().paused = false
