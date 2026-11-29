extends Node

enum NpcId {NONE, NEIGHBOR, YAPPER, LOVER, IMPOSTOR, OJISAN}

var npc_resource: Dictionary[NpcId, NPCDefinition] = {}

var npc_statuses: Dictionary[NpcId, int] = {}

var all_npcs: Array[NPCActor] = []
var recruitable_npcs: Array[NPCActor] = []
var recruited_npcs: Array[NPCActor] = []
var _npc_by_id: Dictionary = {}

var world: World

func _ready() -> void:
	npc_statuses = randomize_npc()

func setup(_world: World):
	world = _world
	var default_npc := load("res://Resources/NPCs/guy1.tres") as NPCDefinition
	if default_npc == null:
		push_error("NPCManager: Failed to load default NPC definition.")
		return
	npc_resource[NpcId.NONE] = default_npc
	
	var npc_scene := load("res://Scenes/Actors/npc.tscn")
	for npc in npc_statuses.keys():
		var npc_def: NPCDefinition = npc_resource[npc]
	pass

func randomize_npc() -> Dictionary[NpcId, int]:
	return {NpcId.NONE: 0}
	
func add_npc(npc: NpcId):
	npc_statuses[npc] = 0
	
func register_npc(npc: NPCActor) -> void:
	if not is_instance_valid(npc):
		return

	var is_new := npc not in all_npcs
	if is_new:
		all_npcs.append(npc)

	if (
		npc.npc_definition != null
		and npc.npc_definition.ability != null
		and npc not in recruitable_npcs
		and npc not in recruited_npcs
	):
		recruitable_npcs.append(npc)

	_npc_by_id[npc.name] = npc

	if is_new:
		print("[NPCManager] Registered: ", npc.name)

func unregister_npc(npc: NPCActor) -> void:
	if not is_instance_valid(npc):
		return
	all_npcs.erase(npc)
	recruitable_npcs.erase(npc)
	recruited_npcs.erase(npc)
	_npc_by_id.erase(npc.name)

	print("[NPCManager] Unregistered: ", npc.name)

func _on_npc_recruited(npc: NPCActor) -> void:
	if not is_instance_valid(npc) or npc in recruited_npcs:
		return
	recruitable_npcs.erase(npc)
	recruited_npcs.append(npc)
	if npc.npc_definition == null or npc.npc_definition.ability == null:
		push_error("NPCManager: Recruited NPC has no ability to activate.")
		return
	var ability := npc.npc_definition.ability
	ability.activate(world)
	NotifManager.ShowWhiteMessage("New ability: " + ability.ability_name)
	print("[NPCManager] Recruited: ", npc.name, " (total: ", recruited_npcs.size(), ")")
