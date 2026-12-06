
extends Node2D
class_name House


# =========================================================
# House Data
# =========================================================

var number: int

@export var color: EnvironmentManager.HouseColor
@export var street: Street
@export var order_no: int = -1

@export var interactable: InteractableComponent
@export var is_home: bool = false

var original_weight: ItemManager.Weight


# =========================================================
# Initialization
# =========================================================

func _ready() -> void:
	EnvironmentManager.add_house(self)

	if is_home and interactable != null:
		original_weight = interactable.weight

	setup_house_interaction()


func setup_home() -> void:
	is_home = true
	setup_house_interaction()


# =========================================================
# House Interaction
# =========================================================

func setup_house_interaction() -> void:
	if interactable == null:
		push_error("House is missing its InteractableComponent.")
		return

	interactable.entity = self
	interactable.interact_name = "GO HOME" if is_home else "ENTER HOUSE"
	interactable.interact = enter_house
	interactable.is_interactable = true

	if not is_home:
		return

	if not is_in_group("home"):
		add_to_group("home")

	_update_interaction_weight()

	if not QuestManager.quest_status_changed.is_connected(_on_quest_status_changed):
		QuestManager.quest_status_changed.connect(_on_quest_status_changed)


func enter_house() -> void:
	if is_home:
		# Pet quest must be completed first.
		if not QuestManager.is_pet_quest_completed():
			DialogueManager.show_simple_dialogue(
				"You",
				"I need to find Mr.Biscuit first"
			)
			return

		# After finding the pet, the player must find the house key.
		if not QuestManager.is_house_key_quest_completed():
			var key_quest_id = QuestManager.QuestId.FIND_YOUR_HOUSE_KEY

			if QuestManager.get_quest_status(key_quest_id) == QuestManager.QuestStatus.NOT_STARTED:
				QuestManager.offer_quest(
					QuestManager.quest_resource[key_quest_id]
				)

				DialogueManager.show_simple_dialogue(
					"You",
					"Oh no! I lost my key! I must've dropped it at the gas station."
				)

			return

		Events.home_entered.emit()

	# If player trying to enter the wrong house, give a trespassing warning, max 3 tries.
	else:
		EnvironmentManager.trespassing_warning += 1

		if EnvironmentManager.trespassing_warning <= 2:
			DialogueManager.show_simple_dialogue(
				"You",
				"Wait.. This is not my house!"
			)

			NotifManager.mssgDisplay.Spawn(
				NotifManager.whiteBG,
				"Trespassing Warning %d/2" % EnvironmentManager.trespassing_warning
			)
		else:
			Events.resolve_house_entry(false)


# =========================================================
# House State
# =========================================================

func is_home_unlocked() -> bool:
	return (
		QuestManager.is_pet_quest_completed()
		and QuestManager.is_house_key_quest_completed()
	)


func _update_interaction_weight() -> void:
	if not is_home or interactable == null:
		return

	interactable.bypass_weight = not is_home_unlocked()


# =========================================================
# Quest Events
# =========================================================

func _on_quest_status_changed(
	_quest_id: QuestManager.QuestId,
	_status: QuestManager.QuestStatus
) -> void:
	_update_interaction_weight()
