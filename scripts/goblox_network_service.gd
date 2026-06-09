class_name GobloxNetworkService
extends Node

const Constants := preload("res://scripts/goblox_constants.gd")

signal server_started(port: int)
signal client_started(host: String, port: int)
signal network_stopped
signal peer_joined(peer_id: int)
signal peer_left(peer_id: int)
signal connected_to_server
signal connection_failed
signal server_disconnected
signal status_changed(message: String)

var current_host := Constants.DEFAULT_HOST
var current_port := Constants.DEFAULT_PORT


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func start_server(
		port: int = Constants.DEFAULT_PORT,
		max_clients: int = Constants.MAX_CLIENTS
) -> Error:
	stop()

	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(port, max_clients)
	if error != OK:
		status_changed.emit("Server failed on UDP %s" % port)
		return error

	current_port = port
	multiplayer.multiplayer_peer = peer
	status_changed.emit("Server listening on UDP %s" % port)
	server_started.emit(port)
	return OK


func join_localhost(
		host: String = Constants.DEFAULT_HOST,
		port: int = Constants.DEFAULT_PORT
) -> Error:
	stop()

	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(host, port)
	if error != OK:
		status_changed.emit("Client failed to connect to %s:%s" % [host, port])
		return error

	current_host = host
	current_port = port
	multiplayer.multiplayer_peer = peer
	status_changed.emit("Connecting to %s:%s" % [host, port])
	client_started.emit(host, port)
	return OK


func stop() -> void:
	if not multiplayer.has_multiplayer_peer():
		return

	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	status_changed.emit("Offline")
	network_stopped.emit()


func get_mode_label() -> String:
	if not multiplayer.has_multiplayer_peer():
		return "offline"

	if multiplayer.is_server():
		return "server"

	return "client"


func _on_peer_connected(peer_id: int) -> void:
	status_changed.emit("Peer %s connected" % peer_id)
	peer_joined.emit(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	status_changed.emit("Peer %s disconnected" % peer_id)
	peer_left.emit(peer_id)


func _on_connected_to_server() -> void:
	status_changed.emit("Connected as peer %s" % multiplayer.get_unique_id())
	connected_to_server.emit()


func _on_connection_failed() -> void:
	status_changed.emit("Connection failed")
	connection_failed.emit()


func _on_server_disconnected() -> void:
	status_changed.emit("Server disconnected")
	server_disconnected.emit()
