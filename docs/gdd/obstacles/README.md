---
type: index
tags: [gdd/index]
category: obstacles
updated: 2026-11-19
---

# Obstacles & world objects

| Object | Category | Gated by | File |
|---|---|---|---|
| Terrain Block | Terrain | — | [block.md](block.md) |
| Breakable Block | Destructible (ceilings, walls, floors) | Heavy hits: Golem, X, explosions | [breakable-block.md](breakable-block.md) |
| Mist Gate | Form gate | X's Mist Form | [mist-gate.md](mist-gate.md) |
| Crate | Movable / throwable | — | [crate.md](crate.md) |

NPCs (the four people) are interactables rather than obstacles; see [Knowing](../mechanics/knowing.md).

## Physics layers

| Layer | Bit | Used by |
|---|---|---|
| terrain | 1 | Terrain Block |
| player | 2 | Doppler |
| enemy | 3 | Enemies |
| projectile | 6 | Shots, spit, enemy projectiles |
| movable | 7 | Crates, grenades |
| mist | 8 | Mist Gate |
| breakable | 9 | Breakable Block |
| npc | 10 | NPCs |

<!-- Live, sortable view in Obsidian (Bases); GitHub shows the table above. -->
![Obstacles (Obsidian Bases)](../_meta/obstacles.base)
