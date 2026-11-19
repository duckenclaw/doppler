---
id: block
name: Terrain Block
type: obstacle
tags: [gdd/obstacle]
category: terrain
color: "#575766"
size: configurable        # default 64 x 16
blocks: [player, enemies, projectiles]
physics_layer: terrain    # layer 1
script: src/world/block.gd
status: prototype
updated: 2026-11-19
---

# Terrain Block

The basic greybox building block for floors, walls, platforms and ceilings. A coloured rectangle with matching collision, sized in the Inspector (origin at its centre).

## Interactions
- **Terrain impact:** launched enemies hitting it take impact damage and bounce (see [Knockback & terrain](../mechanics/knockback-and-terrain.md)).
- **Wall & ceiling grab:** [Froggy](../characters/froggy.md) clings to its sides and underside; Grapple anchors to it.
- **Crash:** [Birdie's Flight](../characters/birdie.md) into it hurts Birdie.
- Thrown [Traps](../characters/froggy.md#trap) explode on contact.
