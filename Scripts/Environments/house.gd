extends Node2D
class_name House

var number: int
@export var color: EnvironmentManager.HouseColor
@export var street: Street
@export var order_no: int = -1
@export var interactable: InteractableComponent
@export var is_home: bool = false

func _ready() -> void:
	EnvironmentManager.add_house(self)
	setup_house_interaction()

func setup_house_interaction() -> void:
	if interactable == null:
		push_error("House is missing its InteractableComponent.")
		return

	interactable.entity = self
	interactable.interact_name = "GO HOME" if is_home else "ENTER HOUSE"
	interactable.interact = enter_house
	interactable.is_interactable = not is_home or is_home_unlocked()

	if is_home:
		if not is_in_group("home"):
			add_to_group("home")
		if not QuestManager.quest_status_changed.is_connected(_on_quest_status_changed):
			QuestManager.quest_status_changed.connect(_on_quest_status_changed)

func setup_home() -> void:
	is_home = true
	setup_house_interaction()

func enter_house() -> void:
	if is_home and not is_home_unlocked():
		return
	if is_home:
		Events.home_entered.emit()
	else:
		Events.resolve_house_entry(false)

func is_home_unlocked() -> bool:
	return not QuestManager.is_pet_quest_active()

func _on_quest_status_changed(_quest_id: QuestManager.QuestId, _status: QuestManager.QuestStatus) -> void:
	if is_home and interactable != null:
		interactable.is_interactable = is_home_unlocked()
