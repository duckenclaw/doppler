---
id: architecture
name: Architecture
type: tech
category: code
tags: [gdd/tech]
aliases: [Code structure, Folder layout]
status: prototype
updated: 2026-12-29
---

# Architecture

How the design maps onto the Godot project. Read this before adding a form, move, enemy or obstacle.

## Design → code map

```mermaid
flowchart LR
  GDD["docs/gdd/*.md<br/>frontmatter numbers"] -. "checked by tools/gdd_check.gd" .-> TRES
  TRES["src/forms/*.tres<br/>src/enemies/*.tres"] --> FD["FormData<br/>(EnemyData extends it)"]
  FD --> P["DopplerPlayer<br/>(CharacterBody2D)"]
  FD --> E["Enemy"]
  P --> SM["StateMachine<br/>Ground · Air · WallGrab · Ability · Hurt · Dead"]
  P --> AB["1–4 × Ability<br/>src/forms/abilities/*.gd"]
  AB --> C["Combat<br/>query_rect · deal · explode"]
  E --> C
  C --> J["Juice autoload<br/>hitstop · shake · numbers · combo"]
```

| GDD page | Data | Code |
|---|---|---|
| [Characters](../characters/README.md) (movement block) | `src/forms/<id>.tres` (`FormData`) | `src/player/doppler_player.gd`, `src/player/states/` |
| Character moves | `ability_names` + script refs in the `.tres` | `src/forms/abilities/<move>.gd` (extends `Ability` or `MeleeAbility`) |
| [Enemies](../enemies/README.md) | `src/enemies/<id>.tres` (`EnemyData`) | `src/enemies/enemy.gd` |
| [Pathfinding and placed enemies](../enemies/README.md#pathfinding) | `max_drop`, `PlacedEnemy` and `Waypoint` nodes | `src/world/nav_graph.gd`, `src/enemies/placed_enemy.gd` |
| [Disguise](../mechanics/disguise.md) | `disguise_*` in any creature's `.tres` | `DopplerPlayer.become()`, `src/forms/abilities/disguise.gd` |
| [Obstacles](../obstacles/README.md) | exported vars on the node | `src/world/<obstacle>.gd` |
| [Knockback & terrain](../mechanics/knockback-and-terrain.md), [Juggling](../mechanics/juggling.md) | `DamageInfo` | `src/combat/` |
| [Game feel](../../GDD.md#8-game-feel) | — | `src/autoload/juice.gd` |

**Rule of thumb:** numbers go in the `.tres` (editable in the Inspector) and are mirrored in the GDD frontmatter; behaviour goes in scripts. `tools/gdd_check.gd` flags any frontmatter number that no longer matches its `.tres`.

## Folders

| Path | Contents |
|---|---|
| `src/autoload/`, `src/globals/` | Project autoloads (`Juice`, `GameSettings`) |
| `src/combat/` | `Combat` helpers, `DamageInfo` |
| `src/forms/` | `FormData`, `Ability`, the 5 form resources, `abilities/` |
| `src/player/` | Player scene, camera, states |
| `src/enemies/` | `Enemy`, `EnemyData`, `PlacedEnemy`, enemy resources |
| `src/projectiles/` | Projectile, grenade, trap |
| `src/world/` | Blocks, crate, mist gate, NPC, spawner, waypoint, A* graph |
| `src/levels/` | `test_zone.tscn` (main scene) |
| `src/ui/` | Debug HUD and hitbox drawing |
| `addons/` | Git submodules: `core`, `settings_kit`, `inventory_kit`, `components_kit` |
| `art/spine/<rig>/` | Spine sources; only `export/` is imported by Godot |
| `tools/` | Spine pipeline, screenshot, project-settings sync, GDD check |
| `tests/` | Headless test suite |
| `docs/` | This GDD (ignored by Godot via `.gdignore`) |

## Autoloads

| Name | Script | Job |
|---|---|---|
| `EventBus` | `addons/core/event_bus.gd` | Global signals between systems |
| `GameSettings` | `src/globals/game_settings.gd` | Preferences + default key bindings (extends Settings Kit) |
| `SceneManager` | `addons/core/scene_manager.gd` | Async scene changes |
| `AudioManager` | `addons/core/audio_manager.gd` | Music crossfade, pooled SFX |
| `SaveManager` | `addons/core/save_manager.gd` | Game progress (not preferences) |
| `Localization` | `addons/core/localization.gd` | Locale via TranslationServer |
| `Debug` | `addons/core/debug_overlay.gd` | F3 overlay with watched values |
| `Juice` | `src/autoload/juice.gd` | Hitstop, shake, flashes, particles, damage numbers, combo |

## Global groups

Declared in **Project Settings → Global Groups** (with descriptions) so they autocomplete in the editor: `player`, `enemies`, `npcs`, `interactable`, `bashable`, `traps`, `projectiles`, `nav`, `spawner`.

## Recipes

**New move:** create `src/forms/abilities/<move>.gd` extending `Ability` (or `MeleeAbility`), override `_start`/`_update`, set `cooldown` and `takes_control`. Put it in a form's slot in the `.tres` and its name in `ability_names`. Document it in the character page's *Moves* table.

**New enemy:** duplicate `src/enemies/grunt.tres`, change numbers, give it 1 to 4 moves (`swing.gd` and `spit.gd` reuse its attack numbers), set its jump rules and `disguise_*` properties, and add a page from the enemy template (`docs/gdd/_templates/enemy.md`) with the same numbers in frontmatter.

**Enemy in a level:** see [Placing enemies](../enemies/README.md#placing-enemies). F9 draws hitboxes and the path each enemy follows.

**New layer / group / action:** see [Physics layers](physics-layers.md) and [Input map](input-map.md); update `tools/sync_project_settings.gd`.

## Commands

```bash
godot --headless --path . --script tests/test_doppler.gd      # test suite
godot --headless --path . --script tools/gdd_check.gd         # GDD vs .tres drift
godot --headless --path . --script tools/sync_project_settings.gd  # input map, groups, layer names
tools/spine/build.sh golem                                    # rebuild a Spine rig
```
