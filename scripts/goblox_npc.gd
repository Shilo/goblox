class_name GobloxNPC
extends CharacterBody2D

const Constants := preload("res://scripts/goblox_constants.gd")

@export var npc_id := "npc_0"
@export var kind := "demo_orbit"
@export var npc_color := Color(0.9, 0.24, 0.24, 1.0)
@export var facing_direction := Vector2.RIGHT
@export var movement_state := "idle"
@export var patrol_radius := Constants.NPC_PATROL_RADIUS
@export var move_speed := Constants.NPC_MOVE_SPEED

var _origin := Vector2.ZERO
var _phase := 0.0
var _server_spawned := false

@onready var _visual := $Visual as Polygon2D
@onready var _name_label := $NameLabel as Label


func _ready() -> void:
	set_multiplayer_authority(Constants.SERVER_PEER_ID, true)
	_origin = global_position
	_phase = randf() * TAU
	_ensure_synchronizer()
	_apply_visuals()


func _physics_process(delta: float) -> void:
	if not multiplayer.has_multiplayer_peer() or multiplayer.is_server():
		_process_server_motion(delta)


func configure(data: Dictionary) -> void:
	npc_id = str(data.get("npc_id", npc_id))
	kind = str(data.get("kind", kind))
	global_position = data.get("position", global_position) as Vector2
	_origin = global_position
	npc_color = data.get("color", npc_color) as Color
	patrol_radius = float(data.get("patrol_radius", patrol_radius))
	move_speed = float(data.get("move_speed", move_speed))
	_server_spawned = bool(data.get("server_spawned", true))
	set_multiplayer_authority(Constants.SERVER_PEER_ID, true)
	_apply_visuals()


func is_baked_scene_authority_template() -> bool:
	return not _server_spawned


func create_server_spawn_payload(fallback_id: String) -> Dictionary:
	var resolved_id := npc_id
	if resolved_id.is_empty() or resolved_id == "npc_0":
		resolved_id = fallback_id

	return {
		"npc_id": resolved_id,
		"kind": kind,
		"position": _origin,
		"color": npc_color,
		"patrol_radius": patrol_radius,
		"move_speed": move_speed,
		"server_spawned": true,
	}


func create_snapshot() -> Dictionary:
	return {
		"npc_id": npc_id,
		"node_name": name,
		"kind": kind,
		"position": global_position,
		"velocity": velocity,
		"facing_direction": facing_direction,
		"movement_state": movement_state,
		"color": npc_color,
		"patrol_radius": patrol_radius,
		"move_speed": move_speed,
		"server_spawned": _server_spawned,
	}


func apply_snapshot(snapshot: Dictionary) -> void:
	global_position = snapshot.get("position", global_position) as Vector2
	velocity = snapshot.get("velocity", velocity) as Vector2
	facing_direction = snapshot.get("facing_direction", facing_direction) as Vector2
	movement_state = str(snapshot.get("movement_state", movement_state))
	npc_color = snapshot.get("color", npc_color) as Color
	patrol_radius = float(snapshot.get("patrol_radius", patrol_radius))
	move_speed = float(snapshot.get("move_speed", move_speed))
	_apply_visuals()


func _process_server_motion(delta: float) -> void:
	_phase += delta * 0.8
	var target := _origin + Vector2(cos(_phase), sin(_phase)) * patrol_radius
	var direction := global_position.direction_to(target)
	velocity = direction * move_speed
	move_and_slide()

	if velocity.length() > 0.1:
		facing_direction = velocity.normalized()
		movement_state = "patrol"
	else:
		movement_state = "idle"

	_apply_visuals()


func _ensure_synchronizer() -> void:
	var config := SceneReplicationConfig.new()
	_add_sync_property(config, ^".:global_position", SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	_add_sync_property(config, ^".:velocity", SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	_add_sync_property(config, ^".:facing_direction", SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
	_add_sync_property(config, ^".:movement_state", SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)

	var synchronizer := get_node_or_null("Synchronizer") as MultiplayerSynchronizer
	var should_add := false
	if synchronizer == null:
		synchronizer = MultiplayerSynchronizer.new()
		synchronizer.name = "Synchronizer"
		should_add = true

	synchronizer.root_path = NodePath("..")
	synchronizer.replication_config = config

	if should_add:
		add_child(synchronizer)


func _add_sync_property(
		config: SceneReplicationConfig,
		path: NodePath,
		mode: SceneReplicationConfig.ReplicationMode
) -> void:
	config.add_property(path)
	config.property_set_spawn(path, true)
	config.property_set_sync(path, true)
	config.property_set_replication_mode(path, mode)


func _apply_visuals() -> void:
	if _visual != null:
		_visual.color = npc_color
		_visual.rotation = facing_direction.angle() + PI / 2.0

	if _name_label != null:
		_name_label.text = "%s\nserver-owned" % npc_id
