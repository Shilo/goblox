# Goblox Usage

Goblox is a local Godot 4.6 multiplayer MVP. It is meant for localhost testing
with one server window and one or more client windows.

## Open the project

1. Open this folder in Godot `4.6.3` or newer Godot 4.6.
2. The Goblox addon is recorded in `project.godot` as enabled.
3. If Godot shows it disabled, enable `Goblox` from Project Settings > Plugins.
4. Open `res://main.tscn`.

## Editor workflow

The addon registers these custom node helpers in the Add Node dialog:

- `GobloxRoot`
- `GobloxNetworkService`
- `GobloxPlayer`
- `GobloxNPC`
- `GobloxPart2D`
- `GobloxWorkspace`

It also adds Project > Tools commands:

- `Goblox: Setup Goblox Scene`
- `Goblox: Insert Goblox Part`
- `Goblox: Insert Goblox NPC`
- `Goblox: Insert Player Spawner`

To create a Goblox scene from an empty scene, run
`Project > Tools > Goblox: Setup Goblox Scene`, then save the scene.

## UI demo flow

Run `res://main.tscn`.

Window 1:

1. Click `Start Server`.
2. Click `Spawn Server NPC` to spawn a server-owned moving NPC.
3. Click `Spawn Server Part` to spawn a replicated anchored part.

Window 2 and later:

1. Run another instance of the project.
2. Click `Join Localhost`.
3. Move with `WASD` or arrow keys.

Expected behavior:

- Each connected client gets a player under `Workspace/Characters`.
- Each client controls only its own player.
- Local movement is immediate.
- Remote players are interpolated from server-relayed snapshots.
- NPCs and runtime parts are server-owned.
- Late joiners receive the current spawned world.
- Disconnecting a client despawns that player's character.

## CLI demo flow

The project also accepts user args:

```text
--goblox-server
--goblox-client
--host=127.0.0.1
--port=27015
```

Example:

```powershell
Godot_v4.6.3-stable_win64.exe --path C:\Programming_Files\Shilocity\Godot\goblox res://main.tscn -- --goblox-server
Godot_v4.6.3-stable_win64.exe --path C:\Programming_Files\Shilocity\Godot\goblox res://main.tscn -- --goblox-client
Godot_v4.6.3-stable_win64.exe --path C:\Programming_Files\Shilocity\Godot\goblox res://main.tscn -- --goblox-client
```

The default port is UDP `27015`.

## MVP limitations

Goblox is intentionally small:

- Localhost only.
- 2D top-down prototype.
- No matchmaking or NAT traversal.
- No rollback/reconciliation.
- No inventories, combat, persistence, or production anti-cheat.
- Client-authoritative player movement is sanity-checked but not secure enough
  for production.

