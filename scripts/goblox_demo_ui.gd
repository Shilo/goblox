class_name GobloxDemoUI
extends CanvasLayer

signal start_server_pressed
signal join_localhost_pressed
signal spawn_npc_pressed
signal spawn_part_pressed

var _mode_label: Label
var _peer_label: Label
var _status_label: Label
var _packet_label: Label


func _ready() -> void:
	_build_ui()


func set_mode(mode: String, peer_id: int) -> void:
	if _mode_label != null:
		_mode_label.text = "mode: %s" % mode

	if _peer_label != null:
		_peer_label.text = "peer: %s" % peer_id


func set_status(message: String) -> void:
	if _status_label != null:
		_status_label.text = message


func set_packet_count(packet_count: int) -> void:
	if _packet_label != null:
		_packet_label.text = "movement packets: %s" % packet_count


func _build_ui() -> void:
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.position = Vector2(16.0, 16.0)
	panel.size = Vector2(280.0, 210.0)
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)

	_mode_label = Label.new()
	_mode_label.text = "mode: offline"
	layout.add_child(_mode_label)

	_peer_label = Label.new()
	_peer_label.text = "peer: 0"
	layout.add_child(_peer_label)

	_packet_label = Label.new()
	_packet_label.text = "movement packets: 0"
	layout.add_child(_packet_label)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.text = "Ready"
	layout.add_child(_status_label)

	var server_button := Button.new()
	server_button.text = "Start Server"
	server_button.pressed.connect(func() -> void: start_server_pressed.emit())
	layout.add_child(server_button)

	var join_button := Button.new()
	join_button.text = "Join Localhost"
	join_button.pressed.connect(func() -> void: join_localhost_pressed.emit())
	layout.add_child(join_button)

	var npc_button := Button.new()
	npc_button.text = "Spawn Server NPC"
	npc_button.pressed.connect(func() -> void: spawn_npc_pressed.emit())
	layout.add_child(npc_button)

	var part_button := Button.new()
	part_button.text = "Spawn Server Part"
	part_button.pressed.connect(func() -> void: spawn_part_pressed.emit())
	layout.add_child(part_button)

