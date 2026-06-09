# Godot Multiplayer Research Notes

Sources:

- https://docs.godotengine.org/en/4.6/tutorials/networking/high_level_multiplayer.html
- https://docs.godotengine.org/en/4.6/classes/class_multiplayerapi.html
- https://docs.godotengine.org/en/4.6/classes/class_scenemultiplayer.html
- https://docs.godotengine.org/en/4.6/classes/class_enetmultiplayerpeer.html
- https://docs.godotengine.org/en/4.6/classes/class_multiplayerspawner.html
- https://docs.godotengine.org/en/4.6/classes/class_multiplayersynchronizer.html
- https://docs.godotengine.org/en/4.6/classes/class_scenereplicationconfig.html
- https://docs.godotengine.org/en/4.6/classes/class_node.html

## High-level multiplayer

Godot high-level multiplayer is built around `MultiplayerAPI` on the SceneTree.
Networking starts by creating a `MultiplayerPeer`, such as
`ENetMultiplayerPeer`, then assigning it to `multiplayer.multiplayer_peer`.
`SceneMultiplayer` is the default scene-tree implementation for RPCs and scene
replication. Its protocol is Godot-specific.

Server setup:

```gdscript
var peer := ENetMultiplayerPeer.new()
peer.create_server(port, max_clients)
multiplayer.multiplayer_peer = peer
```

Client setup:

```gdscript
var peer := ENetMultiplayerPeer.new()
peer.create_client(host, port)
multiplayer.multiplayer_peer = peer
```

The server peer id is `1`. `multiplayer.get_unique_id()` returns the current
peer id. `multiplayer.is_server()` identifies the authority peer.
`peer_connected`, `peer_disconnected`, `connected_to_server`,
`connection_failed`, and `server_disconnected` cover connection lifecycle.

ENet is UDP-based, so any port-forwarding for non-local testing would use UDP.
This MVP is limited to localhost.

## RPCs

`@rpc` configures which peers may call a function and how packets are
transferred. Useful modes for this MVP:

- `authority`: only the node authority can call remotely.
- `any_peer`: clients may call remotely; useful for input or movement requests.
- `call_local`: also executes locally, useful for host-as-player cases.
- `unreliable`: good for frequent snapshots where newer packets replace older
  packets.
- `reliable`: good for setup, requests, and correction messages.

Inside an RPC, `multiplayer.get_remote_sender_id()` returns the sender peer id.
Godot warns this returns `0` outside RPC execution, so the sender id should be
captured immediately before any delayed work.

Reliable RPCs should not be spammed for per-frame movement. Unreliable movement
traffic should use a consistent payload shape and avoid blocking unrelated
reliable gameplay messages.

## MultiplayerSpawner

`MultiplayerSpawner` replicates object existence from the multiplayer authority
to other peers. `spawn_path` points at the parent where spawned nodes are added.
`spawn_function` receives custom data on all peers and must return a node that
is not already in the scene tree; Godot adds it automatically.

`spawn(data)` is used for custom spawns and returns the local spawned node after
Godot adds it under `spawn_path`. Spawnable scenes added directly under the
spawn path can also replicate.

This makes it a good fit for server-owned player, NPC, and runtime part
creation. Spawn data should include anything every peer needs immediately, such
as peer id, initial position, display name, color, and object id.

For late joiners, current objects should still exist under spawner-managed
paths. Spawn-time synchronized values should be marked in replication configs,
and any hand-managed state should be replayed from server dictionaries.

## MultiplayerSynchronizer and SceneReplicationConfig

`MultiplayerSynchronizer` synchronizes selected properties from a node authority.
Its `root_path` identifies the synchronized node. A `SceneReplicationConfig`
lists properties and their replication modes:

- `REPLICATION_MODE_ALWAYS`: frequent unreliable sync.
- `REPLICATION_MODE_ON_CHANGE`: reliable sync when values change.
- `REPLICATION_MODE_NEVER`: disabled.

Synchronization does not support Object/Resource properties, instance IDs, RIDs,
or other peer-local identifiers. Keep synchronized properties simple:
Vector2, float, bool, Color, int, and strings.

## Multiplayer authority

`Node.set_multiplayer_authority(peer_id, recursive)` sets the peer that has
network authority over a node. Godot does not automatically replicate authority
changes. Authority data should be included in spawn data, RPCs, or synchronized
simple properties.

For Goblox, player spawn data includes `peer_id`; every peer sets the spawned
player's authority to that peer. Server-owned NPCs and parts keep authority id
`1`.

## Client-authoritative player movement decision

`MultiplayerSynchronizer` is ideal for server-owned NPC and part state, but the
MVP needs server validation before relaying owner movement. A pure
owner-authority synchronizer path is not a good fit because it does not express
the server's validation/correction step.

Goblox therefore uses explicit unreliable RPC movement snapshots:

1. Owner moves locally immediately.
2. Owner sends position, velocity, facing, sequence number, and timestamp to the
   server with an unreliable `any_peer` RPC.
3. Server identifies the sender with `get_remote_sender_id()`, validates the
   packet, stores accepted state, and relays it to other peers.
4. Non-owners buffer and interpolate snapshots.
5. Server sends reliable corrections to the owner when movement is invalid.

`MultiplayerSpawner` and `MultiplayerSynchronizer` are still used for object
existence and server-authoritative objects.
