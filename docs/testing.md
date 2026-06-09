# Goblox Testing

## Automated smoke performed

Validated with Godot `4.6.3.stable.official.7d41c59c4`:

- `res://main.tscn` launches in debug mode with no output errors.
- Headless editor startup with the Goblox plugin enabled exits `0` with empty
  stderr.
- Headless CLI server starts with `--goblox-server` and exits with empty stderr
  when stopped after a short run.
- Headless CLI server plus one client starts with empty stderr.
- Headless CLI server plus two clients starts with empty stderr.

These smoke tests verify startup and connection stability, but they do not
replace the visual multi-window checklist below.

## Manual multiplayer checklist

1. Open project in Godot 4.
2. Confirm the Goblox plugin is enabled.
3. Open `res://main.tscn`.
4. Run one server window.
5. Click `Start Server`.
6. Run client window A.
7. Click `Join Localhost` in client window A.
8. Run client window B.
9. Click `Join Localhost` in client window B.
10. Move client A with `WASD` or arrow keys.
11. Confirm client A movement is immediate.
12. Confirm client B sees client A moving smoothly.
13. Move client B.
14. Confirm client A sees client B moving smoothly.
15. Click `Spawn Server NPC` from the server window.
16. Confirm both clients see the NPC.
17. Confirm clients cannot control the NPC.
18. Click `Spawn Server Part` from the server window.
19. Confirm both clients see the spawned part.
20. Confirm the editor-placed part is visible in the demo scene.
21. Open late client C.
22. Click `Join Localhost` in client window C.
23. Confirm client C sees current players, NPCs, and parts.
24. Close client window B.
25. Confirm client B's player despawns everywhere.
26. Confirm Godot output has no normal-demo errors or warning spam.

## Debug labels to inspect

The demo UI shows:

- mode: `offline`, `server`, or `client`
- local peer id
- movement packet count on the server
- latest network status message

Each player label shows:

- display name
- peer id
- authority id

NPC and part labels show their ids and server-owned or anchored state.
