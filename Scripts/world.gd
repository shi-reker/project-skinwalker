extends Node2D
class_name World

#Music/Sfx related variable
var last_track := -1
@onready var fire_ambiance: AudioStreamPlayer = $FireAmbiance
@onready var vhs_ambiance: AudioStreamPlayer = $VhsAmbiance

#Actor related variable
@export var player: PlayerActor = null
@export var stalker: StalkerActor = null
@export var home: House = null
@export var search_route_locs: Array[Street]

#Rendering related variable
@export var foreground: TileMapLayer
@export var quests_display: QuestsDisplay= null
@export var debug_label: Label = null
@export var active_debug_label: bool = false
@export var pause_menu: PauseMenu = null
@onready var overlays: Node = $Overlays
@onready var hud: Control = $Overlays/HUD
@export var tutorial: Tutorial = null
@export var notif: TextDisplay = null
#Gameplay related variable
@export_group("Spawn Layout")
@export var player_spawn: Vector2 = Vector2(400, 300)
@export var stalker_spawn: Vector2 = Vector2(800, 500)
@export var npc_spawn_offset: Vector2 = Vector2(48, 16)

func _enter_tree() -> void:
	EnvironmentManager.begin_world(self)

func _ready() -> void:
	if pause_menu == null:
		push_error("ADD PAUSE MENU SCENE AND SETUP INSIDE INSPECTOR")
	else:
		pause_menu.setup(self)
		PauseManager.setup(self, pause_menu)
	#Music related
	# Tutorial setup
	if tutorial:
		tutorial.setup(self)
	else:
		push_error("TUTORIAL NOT FOUND")
		
	play_next_gameplay_music()
	SoundManager.play_ambience("vhs", -7)
	SoundManager.play_ambience("fire", -15)
	SoundManager.play_ambience("night", 1)
	#Debugging
	if active_debug_label == true:
		print_debug("connecting ",debug_label)
		DebugManager.setup(debug_label)
		DebugManager.add_debug("debug turned on")
		
	if not is_instance_valid(home):
		EnvironmentManager.assign_home()
		home = EnvironmentManager.home_node
	if is_instance_valid(home):
		EnvironmentManager.setup(home, search_route_locs)
	else:
		push_error("World: No home house is available.")
	if EnvironmentManager.search_route_locs.is_empty():
		push_warning("World: No valid search route streets are available.")
	if stalker == null:
		push_error("ADD STALKER AND SETUP STALKER VAR")
	else:
		stalker.add_hint()
	if player == null:
		push_error("ADD PLAYER SCENE AND SETUP PLAYER VAR")
	if quests_display == null:
		push_error("ADD QUESTS DISPLAY SCENE AND SETUP INSIDE INSPECTOR")
	if pause_menu == null:
		push_error("ADD PAUSE MENU SCENE AND SETUP INSIDE INSPECTOR")
	else:
		PauseManager.setup(self, pause_menu)
	# NpcManager.setup(self)
	
	Events.home_entered.connect(_on_player_entered_home)
	Events.player_captured.connect(_on_player_captured)
	Events.setup(self)

	# _apply_spawn_layout()
	
	NpcManager.setup(self)
	ItemManager.setup(self)
	QuestManager.setup(quests_display)
	show_tutorial()
	
	if notif!= null:
		NotifManager.mssgDisplay.Spawn(NotifManager.whiteBG, "press escape to pause and open map...")

func _process(_delta: float) -> void:
	pass 
	#building shader code it works but it does not look good
		#if player == null or foreground == null:
			#return
	#
		#var screen_position = (
			#get_viewport().get_canvas_transform()
			#* player.global_position
			#)
	#
		#var material = foreground.material as ShaderMaterial
	#
		#if material:
			#material.set_shader_parameter(
			#"player_screen_position",
			#screen_position
		#)
		
func _apply_spawn_layout() -> void:
	if player:
		player.global_position = player_spawn
	if stalker:
		stalker.global_position = stalker_spawn

	var npcs := get_tree().get_nodes_in_group("npc")
	if npcs.size() > 0 and player:
		(npcs[0] as Node2D).global_position = player_spawn + npc_spawn_offset



func on_player_captured() -> void:
	print("[World] Player tertangkap — reset posisi")
	if player:
		player.global_position = player_spawn
	if stalker:
		stalker.global_position = stalker_spawn

func _on_player_entered_home():
	print("gone home!")
	Events.resolve_house_entry(
		true,
		is_instance_valid(stalker) and stalker.is_player_detected
	)

func _on_player_captured():
	print_debug("YOU LOSEEEEE")


#Background Music
func play_next_gameplay_music() -> void:
	var tracks = SoundManager.gameplay_bgm

	if tracks.is_empty():
		return

	var random_index := randi_range(0, tracks.size() - 1)

	while tracks.size() > 1 and random_index == last_track:
		random_index = randi_range(0, tracks.size() - 1)

	last_track = random_index

	SoundManager.play_gameplay_track(random_index)

	# Tunggu sampai lagu selesai.
	await SoundManager.BGMPlayer.finished

	# Tunggu 30 detik sebelum lagu berikutnya.
	await get_tree().create_timer(90.0).timeout

	# Pastikan scene masih aktif.
	if not is_inside_tree():
		return

	play_next_gameplay_music()

func game_over_captured():
	Events.ending = 1
	get_tree().change_scene_to_file("res://Scenes/game_over.tscn")
func game_over_exposed():
	Events.ending = 2
	get_tree().change_scene_to_file("res://Scenes/game_over.tscn")
func game_over_tresspassed():
	Events.ending = 2
	get_tree().change_scene_to_file("res://Scenes/game_over.tscn")
func game_won():
	get_tree().change_scene_to_file("res://Scenes/victory.tscn")
	
func show_tutorial() -> void:
	if tutorial == null:
		return

	tutorial.show()
	hud.hide()
	get_tree().paused = true

func close_tutorial() -> void:
	print("World: Closing Tutorial")

	hud.show()
	get_tree().paused = false
