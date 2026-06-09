class_name GobloxMovementRelay
extends Node

const Constants := preload("res://scripts/goblox_constants.gd")

signal accepted_movement(peer_id: int, sequence_number: int)
signal rejected_movement(peer_id: int, sequence_number: int, reason: String)

var _characters: Node2D
var _last_sequence_by_peer: Dictionary = {}
var _last_position_by_peer: Dictionary = {}
var _last_packet_time_by_peer: Dictionary = {}
var _packet_count := 0


func _ready() -> void:
	add_to_group("goblox_movement_relay")


func configure(characters: Node2D) -> void:
	_characters = characters


func clear_peer(peer_id: int) -> void:
	_last_sequence_by_peer.erase(peer_id)
	_last_position_by_peer.erase(peer_id)
	_last_packet_time_by_peer.erase(peer_id)


func get_packet_count() -> int:
	return _packet_count


func send_owner_movement(
		sequence_number: int,
		client_timestamp: float,
		position: Vector2,
		velocity: Vector2,
		facing_direction: Vector2,
		movement_state: String
) -> void:
	if not multiplayer.has_multiplayer_peer():
		return

	submit_player_movement.rpc_id(
			Constants.SERVER_PEER_ID,
			sequence_number,
			client_timestamp,
			position,
			velocity,
			facing_direction,
			movement_state
	)


func get_player_snapshot(peer_id: int) -> Dictionary:
	var player = _get_player(peer_id)
	if player == null:
		return {}

	return player.create_snapshot()


@rpc("any_peer", "call_remote", "unreliable")
func submit_player_movement(
		sequence_number: int,
		client_timestamp: float,
		position: Vector2,
		velocity: Vector2,
		facing_direction: Vector2,
		movement_state: String
) -> void:
	if not multiplayer.is_server():
		return

	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id == 0:
		return

	_packet_count += 1
	var validation := _validate_movement(sender_id, sequence_number, position, velocity)
	if not validation.is_empty():
		rejected_movement.emit(sender_id, sequence_number, validation)
		_send_correction(sender_id, sequence_number, validation)
		return

	var player = _get_player(sender_id)
	if player == null:
		return

	player.apply_server_state(
			sequence_number,
			position,
			velocity,
			facing_direction,
			movement_state
	)

	_last_sequence_by_peer[sender_id] = sequence_number
	_last_position_by_peer[sender_id] = position
	_last_packet_time_by_peer[sender_id] = _get_time_seconds()
	accepted_movement.emit(sender_id, sequence_number)

	receive_player_movement.rpc(
			sender_id,
			sequence_number,
			client_timestamp,
			position,
			velocity,
			facing_direction,
			movement_state
	)


@rpc("authority", "call_remote", "unreliable")
func receive_player_movement(
		peer_id: int,
		sequence_number: int,
		client_timestamp: float,
		position: Vector2,
		velocity: Vector2,
		facing_direction: Vector2,
		movement_state: String
) -> void:
	if peer_id == multiplayer.get_unique_id():
		return

	var player = _get_player(peer_id)
	if player == null:
		return

	player.push_remote_snapshot(
			sequence_number,
			client_timestamp,
			position,
			velocity,
			facing_direction,
			movement_state
	)


@rpc("authority", "call_remote", "reliable")
func receive_owner_correction(
		sequence_number: int,
		position: Vector2,
		reason: String
) -> void:
	var player = _get_player(multiplayer.get_unique_id())
	if player == null:
		return

	player.apply_server_correction(sequence_number, position, reason)


func _validate_movement(
		peer_id: int,
		sequence_number: int,
		position: Vector2,
		velocity: Vector2
) -> String:
	if _last_sequence_by_peer.has(peer_id):
		var last_sequence := int(_last_sequence_by_peer[peer_id])
		if sequence_number <= last_sequence:
			return "stale sequence"

	var now := _get_time_seconds()
	if _last_packet_time_by_peer.has(peer_id):
		var last_packet_time := float(_last_packet_time_by_peer[peer_id])
		if now - last_packet_time < Constants.MIN_MOVEMENT_PACKET_INTERVAL:
			return "packet rate"

	if velocity.length() > Constants.MAX_ACCEPTED_SPEED:
		return "speed"

	if _last_position_by_peer.has(peer_id):
		var last_position := _last_position_by_peer[peer_id] as Vector2
		var elapsed := 0.05
		if _last_packet_time_by_peer.has(peer_id):
			elapsed = max(0.001, now - float(_last_packet_time_by_peer[peer_id]))

		var allowed_distance := (
				Constants.MAX_ACCEPTED_SPEED * elapsed
				+ Constants.MOVEMENT_GRACE_DISTANCE
		)
		var actual_distance := last_position.distance_to(position)
		if actual_distance > max(allowed_distance, Constants.MAX_TELEPORT_DISTANCE):
			return "teleport"

	return ""


func _send_correction(peer_id: int, sequence_number: int, reason: String) -> void:
	var position := Vector2.ZERO
	if _last_position_by_peer.has(peer_id):
		position = _last_position_by_peer[peer_id] as Vector2
	else:
		var player = _get_player(peer_id)
		if player != null:
			position = player.global_position

	receive_owner_correction.rpc_id(peer_id, sequence_number, position, reason)


func _get_player(peer_id: int):
	if _characters == null:
		return null

	return _characters.get_node_or_null("Player_%s" % peer_id)


func _get_time_seconds() -> float:
	return float(Time.get_ticks_msec()) / 1000.0
