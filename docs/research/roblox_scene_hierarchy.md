# Roblox Scene Hierarchy Research Notes

Sources:

- https://create.roblox.com/docs/projects/data-model
- https://create.roblox.com/docs/workspace
- https://create.roblox.com/docs/reference/engine/classes/ReplicatedStorage
- https://create.roblox.com/docs/reference/engine/classes/ServerStorage
- https://create.roblox.com/docs/reference/engine/classes/ServerScriptService
- https://create.roblox.com/docs/reference/engine/classes/StarterPlayer
- https://create.roblox.com/docs/reference/engine/classes/BasePart
- https://create.roblox.com/docs/reference/engine/classes/Model
- https://create.roblox.com/docs/reference/engine/classes/Humanoid

## Data model

Roblox places are represented by a data model: a tree of objects that describes
the world, runtime services, shared assets, server-only assets, and client
initialization content. The Explorer hierarchy is a core part of the Studio
authoring experience.

## Important containers

`Workspace` holds objects rendered and simulated in the world, including
BaseParts, MeshParts, Attachments, Models, and world-local scripts.

`Players` holds connected Player objects. Runtime player containers receive
copies from starter containers, such as StarterGui to PlayerGui and
StarterPlayerScripts to PlayerScripts.

`ReplicatedStorage` contains content available to both server and clients.
Server changes replicate to clients. Client-side changes do not replicate back
to the server.

`ServerStorage` contains server-only templates and assets. Content must be
cloned or moved into a replicated/world container before clients can see it.

`ServerScriptService` contains server-only scripts and modules that are not
replicated to clients.

`StarterPlayer` defines defaults and starter content for player and character
creation, including StarterPlayerScripts and StarterCharacterScripts.

## Object types to echo in Goblox

`BasePart` is the abstract base for renderable, collidable, physically simulated
world parts. MVP concepts to mirror: position, size, rotation, color/material,
collision, anchored/server-owned state, and optional network ownership.

`Model` groups parts or character content. Goblox can use Node2D containers for
the same conceptual role.

`Humanoid` is Roblox's character controller/reference for avatar movement and
state. Goblox should not clone Humanoid, but it can borrow the idea that a
player character is a grouped object with movement state, a display name, and a
server-owned lifecycle.

## Goblox hierarchy mapping

Goblox should keep the tree legible and Roblox-inspired:

```text
GobloxRoot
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
└── DemoUI
```

The mapping is conceptual. It gives Godot users an understandable layout and
drag-and-drop workflow without implying compatibility with Roblox APIs.

