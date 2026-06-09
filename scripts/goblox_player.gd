class_name GobloxPlayer
extends CharacterBody2D

const Constants := preload("res://scripts/goblox_constants.gd")

@export var peer_id := 0
@export var display_name := "Player"
@export var player_color := Color(0.2, 0.55, 1.0, 1.0)
@export var move_speed := Constants.PLAYER_MOVE_SPEED

var network_position := Vector2.ZERO
var network_velocity := Vector2.ZERO
var facing_direction := Vector2.RIGHT
var movement_state := "idle"
var last_sequence_number := 0

var _movement_relay
var _send_accumulator := 0.0
var _snapshot_buffer: Array[Dictionary] = []
var _last_remote_sequence := 0

@onready var _visual := $Visual as Polygon2D
@onready var _name_label := $NameLabel as Label


func _ready() -> void:
	_movement_relay = get_tree().get_first_node_in_group(
			"goblox_movement_relay"
	)
	network_position = global_position
	_apply_visuals()


func _physics_process(delta: float) -> void:
	if _is_local_owner():
		_process_owner_movement(delta)
	else:
		_process_remote_movement(delta)


func configure(data: Dictionary) -> void:
	peer_id = int(data.get("peer_id", peer_id))
	display_name = str(data.get("display_name", display_name))
	player_color = data.get("color", player_color) as Color
	global_position = data.get("position", global_position) as Vector2
	network_position = global_position
	network_velocity = Vector2.ZERO
	last_sequence_number = int(data.get("sequence_number", 0))
	set_multiplayer_authority(peer_id, true)
	_apply_visuals()


func apply_server_state(
		sequence_number: int,
		snapshot_position: Vector2,
		in_velocity: Vector2,
		in_facing_direction: Vector2,
		in_movement_state: String
) -> void:
	last_sequence_number = max(last_sequence_number, sequence_number)
	global_position = snapshot_position
	network_position = snapshot_position
	network_velocity = in_velocity
	facing_direction = in_facing_direction
	movement_state = in_movement_state
	_apply_visuals()


func push_remote_snapshot(
		sequence_number: int,
		client_timestamp: float,
		snapshot_position: Vector2,
		in_velocity: Vector2,
		in_facing_direction: Vector2,
		in_movement_state: String
) -> void:
	if sequence_number <= _last_remote_sequence:
		return

	_last_remote_sequence = sequence_number
	network_position = snapshot_position
	network_velocity = in_velocity
	facing_direction = in_facing_direction
	movement_state = in_movement_state

	_snapshot_buffer.append({
		"sequence_number": sequence_number,
		"client_timestamp": client_timestamp,
		"received_time": _get_time_seconds(),
		"position": snapshot_position,
		"velocity": in_velocity,
	})

	while _snapshot_buffer.size() > 8:
		_snapshot_buffer.pop_front()

	_apply_visuals()


func apply_server_correction(
		sequence_number: int,
		correction_position: Vector2,
		reason: String
) -> void:
	if sequence_number < last_sequence_number:
		return

	global_position = correction_position
	network_position = correction_position
	velocity = Vector2.ZERO
	movement_state = "corrected:%s" % reason
	_snapshot_buffer.clear()
	_apply_visuals()


func create_snapshot() -> Dictionary:
	return {
		"peer_id": peer_id,
		"node_name": name,
		"display_name": display_name,
		"color": player_color,
		"position": global_position,
		"velocity": velocity if _is_local_owner() else network_velocity,
		"facing_direction": facing_direction,
		"movement_state": movement_state,
		"sequence_number": last_sequence_number,
	}


func _process_owner_movement(delta: float) -> void:
	var input_vector := Input.get_vector(
			"move_left",
			"move_right",
			"move_up",
			"move_down"
	)
	velocity = input_vector.normalized() * move_speed
	move_and_slide()

	if velocity.length() > 0.1:
		facing_direction = velocity.normalized()
		movement_state = "moving"
	else:
		movement_state = "idle"

	network_position = global_position
	network_velocity = velocity
	_send_accumulator += delta

	if _send_accumulator >= Constants.PLAYER_SEND_INTERVAL:
		_send_accumulator = 0.0
		_send_owner_snapshot()

	_apply_visuals()


func _process_remote_movement(delta: float) -> void:
	if _snapshot_buffer.is_empty():
		global_position = global_position.lerp(
				network_position,
				min(1.0, delta * Constants.REMOTE_INTERPOLATION_FALLBACK)
		)
		return

	var render_time: float = _get_time_seconds() - Constants.REMOTE_INTERPOLATION_DELAY
	while _snapshot_buffer.size() >= 2:
		var next_time := float(_snapshot_buffer[1]["received_time"])
		if next_time > render_time:
			break

		_snapshot_buffer.pop_front()

	if _snapshot_buffer.size() >= 2:
		var first := _snapshot_buffer[0]
		var second := _snapshot_buffer[1]
		var first_time := float(first["received_time"])
		var second_time := float(second["received_time"])
		var span: float = maxf(0.001, second_time - first_time)
		var weight: float = clampf((render_time - first_time) / span, 0.0, 1.0)
		global_position = (first["position"] as Vector2).lerp(
				second["position"] as Vector2,
				weight
		)
	else:
		global_position = global_position.lerp(
				_snapshot_buffer[0]["position"] as Vector2,
				min(1.0, delta * Constants.REMOTE_INTERPOLATION_FALLBACK)
		)


func _send_owner_snapshot() -> void:
	if _movement_relay == null:
		return

	last_sequence_number += 1
	_movement_relay.send_owner_movement(
			last_sequence_number,
			_get_time_seconds(),
			global_position,
			velocity,
			facing_direction,
			movement_state
	)


func _is_local_owner() -> bool:
	if peer_id == 0:
		return false

	if not multiplayer.has_multiplayer_peer():
		return false

	return peer_id == multiplayer.get_unique_id()


func _apply_visuals() -> void:
	if _visual != null:
		_visual.color = player_color
		_visual.rotation = facing_direction.angle() + PI / 2.0

	if _name_label != null:
		var authority := get_multiplayer_authority()
		_name_label.text = "%s\npeer %s / auth %s" % [
			display_name,
			peer_id,
			authority,
		]


func _get_time_seconds() -> float:
	return float(Time.get_ticks_msec()) / 1000.0
