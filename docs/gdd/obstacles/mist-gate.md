---
id: mist-gate
name: Mist Gate
type: obstacle
tags: [gdd/obstacle]
category: form-gate
color: "#8C73E6"          # translucent, pulsing
size: configurable
blocks: [player, enemies, projectiles]
passable_by: [X Mist Form]
physics_layer: mist       # layer 8
script: src/world/mist_gate.gd
status: prototype
updated: 2026-11-19
---

# Mist Gate

A translucent, pulsing purple barrier. Solid to everything except Doppler in [X's Mist Form](../characters/x.md).

## Rules
- In Mist Form the player's collision mask drops the mist layer, so it can drift through.
- Enemies and projectiles always collide with it.

## Level design use
Gates an area behind knowing X. Mist Form lasts up to 2 s, so a gate's thickness plus the approach must fit inside that window.
