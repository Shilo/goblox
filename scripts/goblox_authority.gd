class_name GobloxAuthority
extends RefCounted


static func is_network_server(api: MultiplayerAPI) -> bool:
	return api.has_multiplayer_peer() and api.is_server()


static func is_connected(api: MultiplayerAPI) -> bool:
	return api.has_multiplayer_peer() and api.multiplayer_peer != null


static func get_local_peer_id(api: MultiplayerAPI) -> int:
	if not api.has_multiplayer_peer():
		return 0

	return api.get_unique_id()

