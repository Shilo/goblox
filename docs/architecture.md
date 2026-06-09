# Goblox Architecture

Goblox is a local Godot 4.6 MVP that prototypes a Roblox-Studio-like
multiplayer authoring flow. It is intentionally not a Roblox API clone.

## Tooling notes

- Godot MCP is available and reports Godot `4.6.3.stable.official.7d41c59c4`.
- Context7 MCP was searched for but not available in this session.
- Web research used official Roblox Creator Hub and Godot documentation.
- Subagents were used for Roblox, Godot networking, and Godot plugin research.

## Scene tree

The demo scene uses a Roblox-inspired hierarchy:

```text
Main
└── GobloxRoot
    ├── NetworkService
    ├── Players
    ├── Workspace
    │   ├── Characters
    │   ├── NPCs
    │   └── Parts
    ├── ReplicatedStorage
    ├── ServerStorage
    ├── ServerScriptService
    ├── StarterPlayer
    ├── Spawners
    │   ├── PlayerSpawner
    │   ├── NPCSpawner
    │   └── PartSpawner
    └── DemoUI
```

The hierarchy is a product affordance: it gives Godot users a familiar,
inspectable place to put networked world objects.

## Authority model

Server authoritative:

- Peer connection and disconnection.
- Player spawn and despawn.
- Initial spawn position.
- NPC spawn/despawn and movement.
- Runtime part spawn/despawn.
- World object existence.
- Movement validation and owner correction.

Client authoritative:

- Only the owning client's local player movement.
- Local facing/velocity/movement hint state for that player.

Clients never own NPCs, runtime parts, spawn/despawn, rewards, inventory,
combat, or other valuable game state.

## Spawning

`MultiplayerSpawner` is used for player, NPC, and runtime GobloxPart creation.
Each spawner uses an explicit spawn path:

- `PlayerSpawner` -> `Workspace/Characters`
- `NPCSpawner` -> `Workspace/NPCs`
- `PartSpawner` -> `Workspace/Parts`

Spawn payloads include current state, not stale template state. Player payloads
include peer id and initial position. NPC and part payloads include object ids
and current position/properties, so late joiners can receive the current world.

## Synchronization

`MultiplayerSynchronizer` is used for server-authoritative objects:

- NPC position, velocity, facing, and state.
- GobloxPart position, rotation, size, color, and anchored flag.

Properties are simple Variant-compatible values. Object, Resource, RID, and
instance-id values are not synchronized.

## Player movement

The MVP intentionally implements client-authoritative movement without rollback:

```text
owner client input
-> immediate local movement
-> unreliable snapshot RPC to server
-> server validates sequence, rate, distance, and speed
-> server relays accepted snapshots to non-owners
-> remote clients interpolate
-> owner receives reliable correction only when invalid
```

This uses explicit RPC relay rather than relying on
`MultiplayerSynchronizer` for player movement. The explicit relay keeps the
server validation step visible and makes client spoofing harder because the
server derives identity with `multiplayer.get_remote_sender_id()`.

## Late join behavior

Server-spawned nodes created through `MultiplayerSpawner` are the primary late
join mechanism. The server also stores current player, NPC, and part dictionaries
so spawn payloads can be recreated from current state if an object is respawned
or manually requested.

## MVP boundaries

Goblox is scoped to 2D localhost testing. It does not include matchmaking, NAT
traversal, persistence, combat, inventories, production anti-cheat, rollback,
or full Roblox API parity.
