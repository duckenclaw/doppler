---
id: crate
name: Crate
type: obstacle
tags: [gdd/obstacle]
category: movable
color: "#A6804D"
size: [20, 20]            # configurable
stats:
  mass: 2.0
  damage_speed: 320       # thrown faster than this, it damages enemies
  damage: speed x 0.025   # and launches them
interactions: [Grapple, Bash, Throw, explosions, attacks, crush/stomp impulses]
physics_layer: movable    # layer 7
script: src/world/crate.gd
status: prototype
updated: 2026-11-19
---

# Crate

A physics box that can be **pushed, thrown and used as a weapon**.

## Rules
- Any attack pushes it (impulse from the hit's knockback).
- [Froggy's Grapple](../characters/froggy.md) pins and throws it; [Bash](../characters/froggy.md) and [Golem's Throw](../characters/golem.md) launch it; explosions blast it away.
- Moving faster than 320 px/s, it damages and launches enemies it hits (damage scales with speed) and slows down on each hit. The damage is credited to whoever threw it.
- The player collides with it (can stand on it and push it).

## Level design use
Stepping stones, weights, and ammunition: carry a fight into a wall, or knock enemies off ledges.
