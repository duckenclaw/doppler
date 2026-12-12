---
id: project-settings
name: Project Settings
type: tech
category: engine
tags: [gdd/tech]
aliases: [project.godot]
engine: Godot 4.8 (beta)
renderer: gl_compatibility
status: prototype
updated: 2026-11-19
---

# Project Settings

What's set in `project.godot` and why. Change settings in the editor (Project → Project Settings, toggle **Advanced Settings** to see everything), then update this page.

| Setting | Value | Why |
|---|---|---|
| `application/run/main_scene` | `test_zone.tscn` | F5 drops straight into the greybox test zone |
| `display/window/size/viewport_*` | 1280 × 720 | Base resolution |
| `display/window/stretch/mode` / `aspect` | `canvas_items` / `expand` | Crisp UI and text at any window size; wider screens see more level |
| `physics/common/physics_ticks_per_second` | 120 | Tighter input and collision for fast moves (Dash, Bash, Rolling Boulder) |
| `physics/2d/default_gravity` | 1500 | Snappy platformer arcs; forms scale it with `gravity_scale` |
| `rendering/textures/canvas_textures/default_texture_filter` | Nearest | Greybox squares stay sharp. **Revisit** for the painted Spine art, which wants Linear (set per node or per texture) |
| `rendering/renderer/rendering_method` | `gl_compatibility` | Runs everywhere, incl. web and older GPUs |
| `rendering/environment/defaults/default_clear_color` | `#12121A` | Dark background so Doppler's shadow body reads |
| `[layer_names] 2d_physics` | see [Physics layers](physics-layers.md) | Named layers in every layer grid |
| `[input]` | see [Input map](input-map.md) | Actions visible in the editor |
| `[global_group]` | see [Architecture](architecture.md#global-groups) | Group names autocomplete |
| `[editor_plugins]` | core, settings_kit, inventory_kit, components_kit | Shared kits (submodules) |

