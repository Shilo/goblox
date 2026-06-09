class_name GobloxSpawnService
extends Node

const Constants := preload("res://scripts/goblox_constants.gd")
const PLAYER_SCENE := preload("res://scenes/player/goblox_player.tscn")
const NPC_SCENE := preload("res://scenes/npc/goblox_npc.tscn")
const PART_SCENE := preload("res://scenes/parts/goblox_part_2d.tscn")

var _characters: Node2D
var _npcs: Node2D
var _parts: Node2D
var _player_spawner: MultiplayerSpawner
var _npc_spawner: MultiplayerSpawner
var _part_spawner: MultiplayerSpawner
var _converted_baked_npcs := false


func _ready() -> void:
	call_deferred("_configure_spawners")


func spawn_player(peer_id: int, position: Vector2, display_name: String):
	if not multiplayer.is_server() or _player_spawner == null:
		return null

	var color := _player_color(peer_id)
	var node := _player_spawner.spawn({
		"peer_id": peer_id,
		"position": position,
		"display_name": display_name,
		"color": color,
		"sequence_number": 0,
	})
	return node


func despawn_player(peer_id: int) -> void:
	if _characters == null:
		return

	var player := _characters.get_node_or_null("Player_%s" % peer_id)
	if player != null:
		player.queue_free()


func spawn_npc(position: Vector2, npc_id: String, kind: String = "demo_orbit"):
	if not multiplayer.is_server() or _npc_spawner == null:
		return null

	var node := _npc_spawner.spawn({
		"npc_id": npc_id,
		"kind": kind,
		"position": position,
		"color": Color(0.9, 0.24, 0.24, 1.0),
	})
	return node


func convert_baked_npcs_to_server_spawns() -> void:
	_ensure_configured()
	if _converted_baked_npcs or _npcs == null or _npc_spawner == null:
		return

	var payloads := _collect_baked_npc_payloads()
	_remove_baked_npc_templates()
	_converted_baked_npcs = true

	if not multiplayer.is_server():
		return

	for payload in payloads:
		_npc_spawner.spawn(payload)


func remove_baked_npc_templates() -> void:
	_ensure_configured()
	if _converted_baked_npcs:
		return

	_remove_baked_npc_templates()
	_converted_baked_npcs = true


func spawn_part(
		position: Vector2,
		part_id: String,
		size: Vector2 = Constants.DEFAULT_PART_SIZE,
		color: Color = Constants.DEFAULT_PART_COLOR
):
	if not multiplayer.is_server() or _part_spawner == null:
		return null

	var node := _part_spawner.spawn({
		"part_id": part_id,
		"position": position,
		"rotation": 0.0,
		"size": size,
		"color": color,
		"anchored": true,
	})
	return node


func get_world_snapshot() -> Dictionary:
	return {
		"players": _collect_snapshots(_characters),
		"npcs": _collect_snapshots(_npcs),
		"parts": _collect_snapshots(_parts),
	}


func apply_world_snapshot(snapshot: Dictionary) -> bool:
	var all_found := true
	all_found = _apply_player_snapshots(snapshot.get("players", [])) and all_found
	all_found = _apply_npc_snapshots(snapshot.get("npcs", [])) and all_found
	all_found = _apply_part_snapshots(snapshot.get("parts", [])) and all_found
	return all_found


func get_characters_container() -> Node2D:
	_ensure_configured()
	return _characters


func _ensure_configured() -> void:
	if _characters != null and _npcs != null and _parts != null:
		return

	_configure_spawners()


func _configure_spawners() -> void:
	var root := get_parent()
	if root == null:
		return

	_characters = root.get_node("Workspace/Characters") as Node2D
	_npcs = root.get_node("Workspace/NPCs") as Node2D
	_parts = root.get_node("Workspace/Parts") as Node2D
	_player_spawner = get_node("PlayerSpawner") as MultiplayerSpawner
	_npc_spawner = get_node("NPCSpawner") as MultiplayerSpawner
	_part_spawner = get_node("PartSpawner") as MultiplayerSpawner

	_player_spawner.spawn_path = _player_spawner.get_path_to(_characters)
	_player_spawner.spawn_function = Callable(self, "_spawn_player_from_data")

	_npc_spawner.spawn_path = _npc_spawner.get_path_to(_npcs)
	_npc_spawner.spawn_function = Callable(self, "_spawn_npc_from_data")

	_part_spawner.spawn_path = _part_spawner.get_path_to(_parts)
	_part_spawner.spawn_function = Callable(self, "_spawn_part_from_data")


func _spawn_player_from_data(data: Variant) -> Node:
	var player := PLAYER_SCENE.instantiate()
	var payload := data as Dictionary
	player.name = "Player_%s" % int(payload.get("peer_id", 0))
	player.configure(payload)
	return player


func _spawn_npc_from_data(data: Variant) -> Node:
	var npc := NPC_SCENE.instantiate()
	var payload := data as Dictionary
	npc.name = "NPC_%s" % str(payload.get("npc_id", "0"))
	npc.configure(payload)
	return npc


func _spawn_part_from_data(data: Variant) -> Node:
	var part := PART_SCENE.instantiate()
	var payload := data as Dictionary
	part.name = "Part_%s" % str(payload.get("part_id", "0"))
	part.configure(payload)
	return part


func _collect_snapshots(container: Node) -> Array[Dictionary]:
	var snapshots: Array[Dictionary] = []
	if container == null:
		return snapshots

	for child in container.get_children():
		if child.has_method("create_snapshot"):
			snapshots.append(child.create_snapshot())

	return snapshots


func _collect_baked_npc_payloads() -> Array[Dictionary]:
	var payloads: Array[Dictionary] = []
	var used_ids: Dictionary = {}
	var index := 1

	for child in _npcs.get_children():
		if not child.has_method("is_baked_scene_authority_template"):
			continue

		if not child.is_baked_scene_authority_template():
			continue

		var fallback_id := _make_baked_npc_id(child.name, index)
		var payload: Dictionary = child.create_server_spawn_payload(fallback_id)
		var npc_id := str(payload.get("npc_id", fallback_id))
		if used_ids.has(npc_id):
			npc_id = "%s_%s" % [npc_id, index]
			payload["npc_id"] = npc_id

		used_ids[npc_id] = true
		payloads.append(payload)
		index += 1

	return payloads


func _remove_baked_npc_templates() -> void:
	if _npcs == null:
		return

	for child in _npcs.get_children():
		if not child.has_method("is_baked_scene_authority_template"):
			continue

		if child.is_baked_scene_authority_template():
			child.queue_free()


func _apply_player_snapshots(snapshots: Array) -> bool:
	var all_found := true
	for snapshot in snapshots:
		var data := snapshot as Dictionary
		var peer_id := int(data.get("peer_id", 0))
		var player := _characters.get_node_or_null("Player_%s" % peer_id)
		if player == null:
			all_found = false
			continue

		player.apply_server_state(
				int(data.get("sequence_number", 0)),
				data.get("position", Vector2.ZERO) as Vector2,
				data.get("velocity", Vector2.ZERO) as Vector2,
				data.get("facing_direction", Vector2.RIGHT) as Vector2,
				str(data.get("movement_state", "idle"))
		)

	return all_found


func _apply_npc_snapshots(snapshots: Array) -> bool:
	var all_found := true
	for snapshot in snapshots:
		var data := snapshot as Dictionary
		var node_name := str(data.get("node_name", ""))
		var npc := _npcs.get_node_or_null(node_name)
		if npc == null:
			all_found = false
			continue

		npc.apply_snapshot(data)

	return all_found


func _apply_part_snapshots(snapshots: Array) -> bool:
	var all_found := true
	for snapshot in snapshots:
		var data := snapshot as Dictionary
		var node_name := str(data.get("node_name", ""))
		var part := _parts.get_node_or_null(node_name)
		if part == null:
			all_found = false
			continue

		part.apply_snapshot(data)

	return all_found


func _player_color(peer_id: int) -> Color:
	var palette := [
		Color(0.2, 0.55, 1.0, 1.0),
		Color(0.2, 0.78, 0.52, 1.0),
		Color(0.95, 0.48, 0.26, 1.0),
		Color(0.86, 0.32, 0.76, 1.0),
		Color(0.96, 0.78, 0.24, 1.0),
	]
	return palette[abs(peer_id) % palette.size()]


func _make_baked_npc_id(node_name: String, index: int) -> String:
	var id_source := node_name.strip_edges().to_snake_case()
	if id_source.is_empty():
		id_source = "npc"

	return "baked_%s_%s" % [id_source, index]
