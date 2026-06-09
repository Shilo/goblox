# Roblox Networking Research Notes

Sources:

- https://create.roblox.com/docs/projects/client-server
- https://create.roblox.com/docs/physics/network-ownership
- https://create.roblox.com/docs/scripting/security/network-ownership
- https://create.roblox.com/docs/scripting/security/client-server-boundary
- https://create.roblox.com/docs/scripting/events/remote
- https://create.roblox.com/docs/players
- https://create.roblox.com/docs/reference/engine/classes/Player

## Client/server model

Roblox experiences run in a client/server model. The server is the source of
truth for shared experience state and keeps connected clients synchronized.
Clients receive a runtime copy of relevant data, render the world, run client
scripts, and send requests or inputs to the server.

Clients do not directly author shared game state. Client requests must be
treated as untrusted and validated by the server. Roblox uses remotes for
explicit client/server communication, including reliable remote events,
unreliable remote events, and remote functions.

## Network ownership

Roblox distributes physics simulation for BasePart assemblies. The server owns
parts by default. Anchored BaseParts are always server-owned. Unanchored parts
near a player character may be automatically assigned to that client so physics
feels responsive.

The server can explicitly set ownership with `BasePart:SetNetworkOwner(player)`
or force server ownership with `nil`. `SetNetworkOwnershipAuto()` returns an
assembly to automatic ownership.

Client-owned physics is responsive but not authoritative for valuable game
state. Roblox warns that clients with ownership can send invalid physics state,
including teleporting, excessive velocity, or impossible movement. Gameplay
effects should be checked on the server.

## Player spawning and despawning

`Players` contains connected `Player` objects. Roblox exposes lifecycle signals
such as `Players.PlayerAdded`, `Players.PlayerRemoving`, `Player.CharacterAdded`,
and `Player.CharacterRemoving`.

`Player.Character` is a Model in Workspace, typically containing a Humanoid,
body parts, scripts, and related character objects. Characters are loaded
automatically when `Players.CharacterAutoLoads` is true, or by server code with
`Player:LoadCharacterAsync()` when automatic loading is disabled.

## Movement implications for Goblox

Goblox should copy the feel, not the full Roblox engine. For this MVP:

- The server creates and despawns players.
- The server assigns each player an owning peer id.
- The owning client moves its own player immediately.
- The owning client sends snapshots to the server.
- The server validates stale sequence numbers, packet rate, speed, and teleport
  distance.
- The server relays accepted movement to other clients.
- The server may correct the owner when movement is invalid.

This intentionally mirrors Roblox-like client-owned character physics while
keeping spawn/despawn and valuable state server-authoritative.

