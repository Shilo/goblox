class_name GobloxPart2D
extends StaticBody2D

const Constants := preload("res://scripts/goblox_constants.gd")

@export var part_id := "part_0"
@export var part_size := Constants.DEFAULT_PART_SIZE:
	set(value):
		part_size = value
		_update_shape()

@export var part_color := Constants.DEFAULT_PART_COLOR:
	set(value):
		part_color = value
		_update_shape()

@export var anchored := true

@onready var _collision_shape := $CollisionShape2D as CollisionShape2D
@onready var _visual := $Visual as Polygon2D
@onready var _label := $Label as Label


func _ready() -> void:
	set_multiplayer_authority(Constants.SERVER_PEER_ID, true)
	_ensure_synchronizer()
	_update_shape()


func configure(data: Dictionary) -> void:
	part_id = str(data.get("part_id", part_id))
	global_position = data.get("position", global_position) as Vector2
	rotation = float(data.get("rotation", rotation))
	part_size = data.get("size", part_size) as Vector2
	part_color = data.get("color", part_color) as Color
	anchored = bool(data.get("anchored", anchored))
	set_multiplayer_authority(Constants.SERVER_PEER_ID, true)
	_update_shape()


func create_snapshot() -> Dictionary:
	return {
		"part_id": part_id,
		"node_name": name,
		"position": global_position,
		"rotation": rotation,
		"size": part_size,
		"color": part_color,
		"anchored": anchored,
	}


func apply_snapshot(snapshot: Dictionary) -> void:
	global_position = snapshot.get("position", global_position) as Vector2
	rotation = float(snapshot.get("rotation", rotation))
	part_size = snapshot.get("size", part_size) as Vector2
	part_color = snapshot.get("color", part_color) as Color
	anchored = bool(snapshot.get("anchored", anchored))
	_update_shape()


func _ensure_synchronizer() -> void:
	var config := SceneReplicationConfig.new()
	_add_sync_property(config, ^".:global_position", SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	_add_sync_property(config, ^".:rotation", SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	_add_sync_property(config, ^".:part_size", SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	_add_sync_property(config, ^".:part_color", SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)
	_add_sync_property(config, ^".:anchored", SceneReplicationConfig.REPLICATION_MODE_ON_CHANGE)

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


func _update_shape() -> void:
	if not is_inside_tree():
		return

	var half_size := part_size * 0.5
	if _visual != null:
		_visual.color = part_color
		_visual.polygon = PackedVector2Array([
			Vector2(-half_size.x, -half_size.y),
			Vector2(half_size.x, -half_size.y),
			Vector2(half_size.x, half_size.y),
			Vector2(-half_size.x, half_size.y),
		])

	if _collision_shape != null:
		var rectangle := _collision_shape.shape as RectangleShape2D
		if rectangle == null:
			rectangle = RectangleShape2D.new()
			_collision_shape.shape = rectangle
		rectangle.size = part_size

	if _label != null:
		_label.text = "%s\nanchored:%s" % [part_id, anchored]
		_label.position = Vector2(-half_size.x, -half_size.y - 34.0)
		_label.size = Vector2(part_size.x, 32.0)
