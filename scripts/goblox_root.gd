class_name GobloxRoot
extends Node2D

const Constants := preload("res://scripts/goblox_constants.gd")

var _next_npc_id := 1
var _next_part_id := 1
var _status_message := "Ready"

@onready var _network_service = $NetworkService
@onready var _movement_relay = $NetworkService/MovementRelay
@onready var _spawn_service = $Spawners
@onready var _demo_ui = $DemoUI


func _ready() -> void:
	add_to_group("goblox_root")
	_ensure_input_actions()
	_wire_signals()
	await get_tree().process_frame
	_movement_relay.configure(_spawn_service.get_characters_container())
	_update_ui()
	_apply_cli_args.call_deferred()


func _process(_delta: float) -> void:
	if _demo_ui != null:
		_demo_ui.set_packet_count(_movement_relay.get_packet_count())


func request_spawn_npc() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_spawn_demo_npc()
	elif multiplayer.has_multiplayer_peer():
		_request_spawn_npc.rpc_id(Constants.SERVER_PEER_ID)


func request_spawn_part() -> void:
	if multiplayer.has_multiplayer_peer() and multiplayer.is_server():
		_spawn_demo_part()
	elif multiplayer.has_multiplayer_peer():
		_request_spawn_part.rpc_id(Constants.SERVER_PEER_ID)


@rpc("any_peer", "call_remote", "reliable")
func _request_spawn_npc() -> void:
	if not multiplayer.is_server():
		return

	_spawn_demo_npc()


@rpc("any_peer", "call_remote", "reliable")
func _request_spawn_part() -> void:
	if not multiplayer.is_server():
		return

	_spawn_demo_part()


@rpc("authority", "call_remote", "reliable")
func _receive_world_snapshot(snapshot: Dictionary) -> void:
	_apply_world_snapshot_with_retry(snapshot, 0)


func _wire_signals() -> void:
	_network_service.server_started.connect(_on_server_started)
	_network_service.client_started.connect(_on_client_started)
	_network_service.network_stopped.connect(_on_network_stopped)
	_network_service.peer_joined.connect(_on_peer_joined)
	_network_service.peer_left.connect(_on_peer_left)
	_network_service.connected_to_server.connect(_update_ui)
	_network_service.connection_failed.connect(_update_ui)
	_network_service.server_disconnected.connect(_update_ui)
	_network_service.status_changed.connect(_on_status_changed)

	_demo_ui.start_server_pressed.connect(_on_start_server_pressed)
	_demo_ui.join_localhost_pressed.connect(_on_join_localhost_pressed)
	_demo_ui.spawn_npc_pressed.connect(request_spawn_npc)
	_demo_ui.spawn_part_pressed.connect(request_spawn_part)


func _on_start_server_pressed() -> void:
	_network_service.start_server(Constants.DEFAULT_PORT, Constants.MAX_CLIENTS)


func _on_join_localhost_pressed() -> void:
	_network_service.join_localhost(
			Constants.DEFAULT_HOST,
			Constants.DEFAULT_PORT
	)


func _on_server_started(_port: int) -> void:
	_spawn_service.convert_baked_npcs_to_server_spawns()
	_status_message = "Server ready. Start client windows and join localhost."
	_update_ui()


func _on_client_started(_host: String, _port: int) -> void:
	_spawn_service.remove_baked_npc_templates()
	_update_ui()


func _on_network_stopped() -> void:
	_update_ui()


func _on_peer_joined(peer_id: int) -> void:
	if not multiplayer.is_server():
		_update_ui()
		return

	_spawn_service.spawn_player(
			peer_id,
			_get_spawn_position(peer_id),
			"Player_%s" % peer_id
	)
	_send_world_snapshot_later(peer_id)
	_update_ui()


func _on_peer_left(peer_id: int) -> void:
	if multiplayer.is_server():
		_spawn_service.despawn_player(peer_id)
		_movement_relay.clear_peer(peer_id)

	_update_ui()


func _on_status_changed(message: String) -> void:
	_status_message = message
	_update_ui()


func _spawn_demo_npc() -> void:
	var npc_id := "demo_%s" % _next_npc_id
	var spawn_position := Vector2(-220.0 + _next_npc_id * 60.0, -120.0)
	_next_npc_id += 1
	_spawn_service.spawn_npc(spawn_position, npc_id)


func _spawn_demo_part() -> void:
	var part_id := "server_%s" % _next_part_id
	var spawn_position := Vector2(-160.0 + _next_part_id * 70.0, 180.0)
	var color := Color.from_hsv(fmod(float(_next_part_id) * 0.17, 1.0), 0.72, 0.92)
	_next_part_id += 1
	_spawn_service.spawn_part(spawn_position, part_id, Constants.DEFAULT_PART_SIZE, color)


func _send_world_snapshot_later(peer_id: int) -> void:
	await get_tree().create_timer(0.5).timeout
	if not multiplayer.has_multiplayer_peer() or not multiplayer.is_server():
		return

	if not multiplayer.get_peers().has(peer_id):
		return

	_receive_world_snapshot.rpc_id(peer_id, _spawn_service.get_world_snapshot())


func _apply_world_snapshot_with_retry(snapshot: Dictionary, attempt: int) -> void:
	var applied: bool = _spawn_service.apply_world_snapshot(snapshot)
	if applied or attempt >= 10:
		return

	await get_tree().create_timer(0.1).timeout
	_apply_world_snapshot_with_retry(snapshot, attempt + 1)


func _get_spawn_position(peer_id: int) -> Vector2:
	var index: int = max(0, multiplayer.get_peers().find(peer_id))
	return Vector2(-180.0 + float(index) * 180.0, 0.0)


func _update_ui() -> void:
	if _demo_ui == null:
		return

	var peer_id := 0
	if multiplayer.has_multiplayer_peer():
		peer_id = multiplayer.get_unique_id()

	_demo_ui.set_mode(_network_service.get_mode_label(), peer_id)
	_demo_ui.set_status(_status_message)


func _apply_cli_args() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		args = OS.get_cmdline_args()

	var host := Constants.DEFAULT_HOST
	var port := Constants.DEFAULT_PORT
	var should_start_server := false
	var should_start_client := false

	for arg in args:
		if arg == "--goblox-server":
			should_start_server = true
		elif arg == "--goblox-client":
			should_start_client = true
		elif arg.begins_with("--host="):
			host = arg.trim_prefix("--host=")
		elif arg.begins_with("--port="):
			port = int(arg.trim_prefix("--port="))

	if should_start_server:
		_network_service.start_server(port, Constants.MAX_CLIENTS)
	elif should_start_client:
		_network_service.join_localhost(host, port)


func _ensure_input_actions() -> void:
	_add_key_action("move_up", [KEY_W, KEY_UP])
	_add_key_action("move_down", [KEY_S, KEY_DOWN])
	_add_key_action("move_left", [KEY_A, KEY_LEFT])
	_add_key_action("move_right", [KEY_D, KEY_RIGHT])


func _add_key_action(action_name: StringName, keycodes: Array[int]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)

	for keycode in keycodes:
		var event := InputEventKey.new()
		event.keycode = keycode as Key
		var already_exists := false
		for existing_event in InputMap.action_get_events(action_name):
			if existing_event is InputEventKey and existing_event.keycode == keycode:
				already_exists = true
				break

		if not already_exists:
			InputMap.action_add_event(action_name, event)
