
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

	if not QuestManager.quest_status_changed.is_connected(
		_on_quest_status_changed
	):
		QuestManager.quest_status_changed.connect(
			_on_quest_status_changed
		)

	if not QuestManager.quest_progress_changed.is_connected(
		_on_quest_progress_changed
	):
		QuestManager.quest_progress_changed.connect(
			_on_quest_progress_changed
		)


func _on_quest_progress_changed(
	quest_id: QuestManager.QuestId,
	progress: int
) -> void:
	var quest_def: QuestDefinition = QuestManager.quest_resource.get(
		quest_id
	)

	if quest_def == null:
		return

	update_quest(quest_def, progress)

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

func _on_quest_status_changed(
	quest_id: QuestManager.QuestId,
	status: QuestManager.QuestStatus
) -> void:

	if status == QuestManager.QuestStatus.ACTIVE:
		var quest_def: QuestDefinition = QuestManager.quest_resource.get(
			quest_id
		)

		if quest_def == null:
			return

		add_quest(quest_def)

	elif status == QuestManager.QuestStatus.COMPLETED:
		remove_quest(quest_id)

func remove_quest(quest_id: QuestManager.QuestId) -> void:
	if not quest_node.has(quest_id):
		return

	quest_node[quest_id].queue_free()
	quest_node.erase(quest_id)
# =========================================================
# Reset
# =========================================================

func reset() -> void:
	for child in quests_container.get_children():
		child.queue_free()

	quest_node.clear()
