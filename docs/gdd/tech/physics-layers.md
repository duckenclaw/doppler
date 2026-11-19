---
id: physics-layers
name: Physics Layers & Masks
type: tech
category: physics
tags: [gdd/tech]
aliases: [Collision layers, Layers and masks]
layers:
  1: terrain
  2: player
  3: enemy
  6: projectile
  7: movable
  8: mist_gate
  9: breakable
free_layers: [4, 5, 10]
constants: src/combat/combat.gd
status: prototype
updated: 2026-11-19
---

# Physics Layers & Masks

**Layer** = "what I am". **Mask** = "what I bump into / detect". A body only stops against another body if *its own mask* contains the other's layer.

Names live in **Project Settings → Layer Names → 2D Physics**, so the editor's layer grid shows them. In code use the constants in [`Combat`](../../../src/combat/combat.gd), never raw bits:

```gdscript
const L_TERRAIN := 1        # layer 1
const L_PLAYER := 1 << 1    # layer 2
const L_ENEMY := 1 << 2     # layer 3
const L_PROJECTILE := 1 << 5  # layer 6
const L_MOVABLE := 1 << 6   # layer 7
const L_MIST := 1 << 7      # layer 8
const L_BREAKABLE := 1 << 8 # layer 9
const SOLID := L_TERRAIN | L_MIST | L_BREAKABLE
```

Bit `n` is layer `n + 1`. In a `.tscn` the value is the sum: a crate's `collision_mask = 451` = 1 + 2 + 64 + 128 + 256.

## Layer table

| # | Name | Who is on it | Notes |
|---|---|---|---|
| 1 | `terrain` | [Block](../obstacles/block.md) | Terrain impact surface |
| 2 | `player` | DopplerPlayer (every form) | |
| 3 | `enemy` | Every [enemy](../enemies/README.md) | |
| 4 | — | *free* | Attacks are shape queries, not hitbox Areas |
| 5 | — | *free* | |
| 6 | `projectile` | Spitter shots, Birdie Shot (Area2D) | Team decides its mask |
| 7 | `movable` | [Crate](../obstacles/crate.md), Birdie Grenade | |
| 8 | `mist_gate` | [Mist Gate](../obstacles/mist-gate.md) | |
| 9 | `breakable` | [Breakable Block](../obstacles/breakable-block.md) | Counts as solid |
| 10 | — | *free* | NPCs are plain Node2Ds found by the `npcs` group |

## Collision matrix (body masks)

✔ = the row's mask includes the column's layer.

| Object ↓ / collides with → | terrain | player | enemy | projectile | movable | mist | breakable |
|---|---|---|---|---|---|---|---|
| Player | ✔ | | | | ✔ | ✔ ¹ | ✔ |
| Enemy | ✔ | | | | | ✔ | ✔ |
| Projectile (player team) | ✔ | | ✔ | | | ✔ | ✔ |
| Projectile (enemy team) | ✔ | ✔ | | | | ✔ | ✔ |
| Crate | ✔ | ✔ | | | ✔ | ✔ | ✔ |
| Grenade | ✔ | | | | ✔ | ✔ | ✔ |
| Block / Breakable / Mist Gate | | | | | | | |

¹ Removed while in [X's Mist Form](../characters/x.md) (`doppler_player.gd`), which is how the player drifts through gates. Static world pieces have mask 0: they never need to detect anything.

Player and enemies don't collide with each other: they overlap, and contact is handled by attacks and contact damage.

## Shape queries (attacks)

Attacks don't use hitbox nodes. `Combat.query_rect()` checks a rectangle against a mask for one frame:

| Query | Mask |
|---|---|
| Player attacks | `L_ENEMY \| L_MOVABLE \| L_BREAKABLE` |
| Thrown crate damage | `L_ENEMY` |
| "Am I inside a gate?" (Mist Form end) | `L_MIST` |

F9 in the [debug HUD](../../GDD.md#10-prototype-scope-this-milestone) draws these rectangles.

## Adding a layer
1. Pick a free number (4, 5, 10, or 11+), name it in `tools/sync_project_settings.gd` `LAYER_NAMES` and run it (or set the name in Project Settings).
2. Add an `L_*` constant to `Combat`.
3. Update the tables above.
