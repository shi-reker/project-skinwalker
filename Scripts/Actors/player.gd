extends CharacterBody2D
class_name PlayerActor

@onready var movement: MovementComponent = $Components/MovementComponent
@onready var interact_pop_up: Control = $InteractPopUp
@onready var stamBar:TextureProgressBar = $StaminaBar
@export var animation: AnimationComponent
@export var on_screen_detect: Area2D = null
@onready var blood_animation: AnimatedSprite2D = $Blood

signal entered_home
signal interaction_requested

var can_interact: bool = true
var cur_interactables: Array[InteractableComponent] = []
var holding_interact: bool = false
var hold_target: InteractableComponent = null
var is_interacting_with_house: bool = false
var nearby_NPCs:Array[NPCActor] = []
var is_disguised: bool = false
var isRecharging: bool = false

var player_hints: Array[HintDefinition] = []

const SPRINTDURATION := 5.0
const SPRINTRECHARGE := 3.0

func _ready() -> void:
	stamBar.value_changed.connect(_on_progress_changed)
	_on_progress_changed(stamBar.value)

	add_to_group("player")
	interact_pop_up.hide()
	movement.setup(self)
	movement.direction_changed.connect(
	animation._on_movement_direction_changed.bind(true, true)
)

func _on_progress_changed(new_value: float) -> void:
	stamBar.visible = new_value < stamBar.max_value
	
func _physics_process(delta: float) -> void:
	var moveDir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var wants_sprint := Input.is_action_pressed("Sprint")
	var isSprinting = wants_sprint and !isRecharging

	if isSprinting:
		if moveDir:
			stamBar.value -= (stamBar.max_value / SPRINTDURATION) * delta
			isRecharging = stamBar.value <= 0
	else:
		if stamBar.value >= 30:
			isRecharging = false
		stamBar.value += (stamBar.max_value / SPRINTRECHARGE) * delta

	stamBar.value = clampf(stamBar.value, 0.0, stamBar.max_value)
	movement.move_with_input(
		moveDir,
		delta, isSprinting
	)
	var label: Label = $Label
	label.text = str(global_position)

func set_interaction_available(available: bool, position: Vector2 = global_position) -> void:
	can_interact = available
	interact_pop_up.visible = available
	#interact_pop_up.global_position = position


func _unhandled_input(event: InputEvent) -> void:
	if DialogueManager._is_any_dialogue_active:
			return
	
	if can_interact and cur_interactables:
		var target := cur_interactables[0]
	
		if event.is_action_pressed("interact"):
			if not target.is_interactable:
				return
			check_nearby()
			is_interacting_with_house = target.entity is House
			
			if target.weight == ItemManager.Weight.NONE:
				target.interact.call()
				is_interacting_with_house = false
				get_viewport().set_input_as_handled()
			else:
				holding_interact = true
				hold_target = target
				target.begin_hold()
				get_viewport().set_input_as_handled()
		
		elif event.is_action_released("interact"):
			if holding_interact and hold_target:
				hold_target.cancel_hold()
			holding_interact = false
			hold_target = null
			is_interacting_with_house = false

	# if event.is_action_pressed("ability"):
	# 	_trigger_nearest_ability()
	# 	get_viewport().set_input_as_handled()

# func _trigger_nearest_ability() -> void:
# 	var nearest: NPCActor = null
# 	var nearest_dist := INF

# 	for npc in NpcManager.recruited_npcs:
# 		if npc == null or not is_instance_valid(npc):
# 			continue
# 		print("[Debug] NPC ", npc.name, 
# 			" | has_ability: ", npc.has_ability(), 
# 			" | can_use: ", npc.can_use_ability(),
# 			" | ability_class: ", (npc.npc_definition.ability.get_script().get_global_name() if npc.has_ability() else "none"))
# 		if not npc.can_use_ability():
# 			continue
# 		var d := global_position.distance_to(npc.global_position)
# 		if d < nearest_dist:
# 			nearest_dist = d
# 			nearest = npc

# 	if nearest == null:
# 		print("[Player] Tidak ada ability siap pakai")
# 		return

# 	nearest.use_ability({"player": self})

func _on_detect_area_area_entered(area: Area2D) -> void:
	if area is InteractableComponent:
		if not area.interaction_ended.is_connected(_on_interaction_ended):
			area.interaction_ended.connect(_on_interaction_ended)
		set_interaction_available(true, area.global_position)
		cur_interactables.push_back(area)

func _on_detect_area_area_exited(area: Area2D) -> void:
	if area is InteractableComponent:
		if hold_target == area:
			hold_target.cancel_hold()
		cur_interactables.erase(area)
		if cur_interactables.is_empty():
			set_interaction_available(false)
		else:
			set_interaction_available(true, cur_interactables[0].global_position)

func _on_interaction_ended() -> void:
	holding_interact = false
	hold_target = null
	is_interacting_with_house = false

func cancel_house_interaction() -> void:
	if not is_interacting_with_house:
		return
	if hold_target != null and is_instance_valid(hold_target):
		hold_target.cancel_hold()
	holding_interact = false
	hold_target = null
	is_interacting_with_house = false

func add_hint(hint: HintDefinition) -> void:
	if hint != null and hint not in player_hints:
		player_hints.append(hint)

func _on_npc_detect_zone_entered(body: Node2D) -> void:
	if body is NPCActor and !nearby_NPCs.has(body):
		nearby_NPCs.append(body)

func _on_npc_detect_zone_exited(body: Node2D) -> void:
	if body is NPCActor and nearby_NPCs.has(body):
		nearby_NPCs.erase(body)

func check_nearby():
	Events.reset_nearby_checks()
	for body in on_screen_detect.get_overlapping_bodies():
		if body is Camera:
			print_debug("camera there")
			DebugManager.add_debug("CAMERA IS NEAR")
			Events.is_camera_nearby = true
		if body is NPCActor:
			print_debug("npc there")
			DebugManager.add_debug("NPC IS NEAR")
			Events.is_npc_nearby = true
