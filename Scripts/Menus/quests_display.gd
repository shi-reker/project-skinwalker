
extends Control
class_name QuestsDisplay


# =========================================================
# Node References
# =========================================================

@export var quests_container: VBoxContainer
@export var quest_scene: PackedScene


# =========================================================
# Quest Data
# =========================================================

var quest_node: Dictionary[QuestManager.QuestId, ProgressDisplay] = {}


# =========================================================
# Initialization
# =========================================================

func setup() -> void:
	reset()


# =========================================================
# Quest Management
# =========================================================

func add_quest(quest_def: QuestDefinition) -> void:
	if quest_node.has(quest_def.id):
		return

	var display := quest_scene.instantiate() as ProgressDisplay

	quests_container.add_child(display)
	display.quest_text = quest_def.title

	quest_node[quest_def.id] = display


func update_quest(quest: QuestDefinition, progress: int) -> void:
	if not quest_node.has(quest.id):
		add_quest(quest)

	quest_node[quest.id].progress_text = "%d/%d" % [
		progress,
		quest.required_count
	]


# =========================================================
# Reset
# =========================================================

func reset() -> void:
	for child in quests_container.get_children():
		child.queue_free()

	quest_node.clear()
