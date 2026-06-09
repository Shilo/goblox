@tool
extends EditorPlugin

const GOBLOX_ROOT_SCENE := preload("res://scenes/goblox_root.tscn")
const GOBLOX_NPC_SCENE := preload("res://scenes/npc/goblox_npc.tscn")
const GOBLOX_PART_SCENE := preload("res://scenes/parts/goblox_part_2d.tscn")
const GOBLOX_ROOT_SCRIPT := preload("res://scripts/goblox_root.gd")
const NETWORK_SERVICE_SCRIPT := preload("res://scripts/goblox_network_service.gd")
const PLAYER_SCRIPT := preload("res://scripts/goblox_player.gd")
const NPC_SCRIPT := preload("res://scripts/goblox_npc.gd")
const PART_SCRIPT := preload("res://scripts/goblox_part_2d.gd")
const WORKSPACE_SCRIPT := preload("res://scripts/goblox_workspace.gd")
const ICON := preload("res://icon.svg")


func _enter_tree() -> void:
	add_custom_type("GobloxRoot", "Node2D", GOBLOX_ROOT_SCRIPT, ICON)
	add_custom_type("GobloxNetworkService", "Node", NETWORK_SERVICE_SCRIPT, ICON)
	add_custom_type("GobloxPlayer", "CharacterBody2D", PLAYER_SCRIPT, ICON)
	add_custom_type("GobloxNPC", "CharacterBody2D", NPC_SCRIPT, ICON)
	add_custom_type("GobloxPart2D", "StaticBody2D", PART_SCRIPT, ICON)
	add_custom_type("GobloxWorkspace", "Node2D", WORKSPACE_SCRIPT, ICON)

	add_tool_menu_item("Goblox: Setup Goblox Scene", _setup_goblox_scene)
	add_tool_menu_item("Goblox: Insert Goblox Part", _insert_goblox_part)
	add_tool_menu_item("Goblox: Insert Goblox NPC", _insert_goblox_npc)
	add_tool_menu_item("Goblox: Insert Player Spawner", _insert_player_spawner)


func _exit_tree() -> void:
	remove_tool_menu_item("Goblox: Setup Goblox Scene")
	remove_tool_menu_item("Goblox: Insert Goblox Part")
	remove_tool_menu_item("Goblox: Insert Goblox NPC")
	remove_tool_menu_item("Goblox: Insert Player Spawner")

	remove_custom_type("GobloxWorkspace")
	remove_custom_type("GobloxPart2D")
	remove_custom_type("GobloxNPC")
	remove_custom_type("GobloxPlayer")
	remove_custom_type("GobloxNetworkService")
	remove_custom_type("GobloxRoot")


func _setup_goblox_scene() -> void:
	var scene_root := EditorInterface.get_edited_scene_root()
	if scene_root == null:
		push_warning("Open or create a scene before setting up Goblox.")
		return

	if _find_goblox_root(scene_root) != null:
		push_warning("This scene already has a GobloxRoot.")
		return

	var goblox_root := GOBLOX_ROOT_SCENE.instantiate()
	goblox_root.name = "GobloxRoot"
	scene_root.add_child(goblox_root)
	_set_owner_recursive(goblox_root, scene_root)
	EditorInterface.mark_scene_as_unsaved()


func _insert_goblox_part() -> void:
	var scene_root := EditorInterface.get_edited_scene_root()
	var parts := _find_workspace_container(scene_root, "Parts")
	if parts == null:
		push_warning("Run 'Goblox: Setup Goblox Scene' before inserting parts.")
		return

	var part := GOBLOX_PART_SCENE.instantiate()
	part.name = "GobloxPart2D"
	part.position = Vector2.ZERO
	parts.add_child(part)
	_set_owner_recursive(part, scene_root)
	EditorInterface.mark_scene_as_unsaved()


func _insert_goblox_npc() -> void:
	var scene_root := EditorInterface.get_edited_scene_root()
	var npcs := _find_workspace_container(scene_root, "NPCs")
	if npcs == null:
		push_warning("Run 'Goblox: Setup Goblox Scene' before inserting NPCs.")
		return

	var npc := GOBLOX_NPC_SCENE.instantiate()
	npc.name = "GobloxNPC"
	npc.position = Vector2.ZERO
	npcs.add_child(npc)
	_set_owner_recursive(npc, scene_root)
	EditorInterface.mark_scene_as_unsaved()


func _insert_player_spawner() -> void:
	var scene_root := EditorInterface.get_edited_scene_root()
	var goblox_root := _find_goblox_root(scene_root)
	if goblox_root == null:
		push_warning("Run 'Goblox: Setup Goblox Scene' before inserting spawners.")
		return

	var spawners := goblox_root.get_node_or_null("Spawners")
	if spawners == null:
		spawners = Node.new()
		spawners.name = "Spawners"
		goblox_root.add_child(spawners)
		_set_owner_recursive(spawners, scene_root)

	if spawners.get_node_or_null("PlayerSpawner") != null:
		push_warning("PlayerSpawner already exists.")
		return

	var player_spawner := MultiplayerSpawner.new()
	player_spawner.name = "PlayerSpawner"
	spawners.add_child(player_spawner)
	_set_owner_recursive(player_spawner, scene_root)
	EditorInterface.mark_scene_as_unsaved()


func _find_goblox_root(scene_root: Node) -> Node:
	if scene_root == null:
		return null

	if scene_root.get_script() == GOBLOX_ROOT_SCRIPT:
		return scene_root

	return scene_root.find_child("GobloxRoot", true, false)


func _find_workspace_container(scene_root: Node, container_name: String) -> Node:
	var goblox_root := _find_goblox_root(scene_root)
	if goblox_root == null:
		return null

	return goblox_root.get_node_or_null("Workspace/%s" % container_name)


func _set_owner_recursive(node: Node, owner: Node) -> void:
	node.owner = owner
	for child in node.get_children():
		_set_owner_recursive(child, owner)
