# Godot Editor Plugin Research Notes

Sources:

- https://docs.godotengine.org/en/stable/tutorials/plugins/editor/making_plugins.html
- https://docs.godotengine.org/en/stable/tutorials/plugins/running_code_in_the_editor.html
- https://docs.godotengine.org/en/stable/classes/class_editorplugin.html
- https://docs.godotengine.org/en/stable/classes/class_editorinterface.html
- https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html

## Addon layout

Godot editor plugins live under `res://addons/<plugin_name>/` and need:

```text
addons/goblox/
├── plugin.cfg
└── goblox_plugin.gd
```

`plugin.cfg` is INI-style metadata:

```ini
[plugin]
name="Goblox"
description="Roblox-inspired multiplayer helpers for Godot."
author="Goblox MVP"
version="0.1.0"
script="goblox_plugin.gd"
```

The plugin can be enabled from Project Settings > Plugins.

## EditorPlugin

The main script should be a tool script:

```gdscript
@tool
extends EditorPlugin
```

Use `_enter_tree()` to register editor features and `_exit_tree()` to clean them
up. If the plugin adds custom node types, call `add_custom_type()` on enter and
`remove_custom_type()` on exit.

`add_custom_type(type, base, script, icon)` adds a creation helper to the Add
Node dialog. `base` should be a built-in base type such as `Node`, `Node2D`, or
`StaticBody2D`.

## Dock/menu workflow

The MVP plugin can expose simple commands through `Project > Tools` with
`add_tool_menu_item(name, callable)`, or through a dock/control added to the
editor. Menu commands are enough for this MVP:

- Setup Goblox Scene
- Insert Goblox Part
- Insert Goblox NPC
- Insert Player Spawner

When a tool script creates nodes in the edited scene, it must set each node's
`owner` to the edited scene root. Otherwise Godot may show the node during the
session but not save it into the scene file.

After modifying the edited scene, call `EditorInterface.mark_scene_as_unsaved()`
so the user can save it.

## Style notes

Godot's GDScript style guide recommends:

- `snake_case` for files, functions, and variables.
- `PascalCase` for classes and nodes.
- `CONSTANT_CASE` for constants.
- Signals near the top of the file.
- Constants before exported variables.
- Public methods before private helpers.
- Tabs for indentation.
- Static typing where practical.

