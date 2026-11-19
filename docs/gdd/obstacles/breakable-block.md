---
id: breakable-block
name: Breakable Block
type: obstacle
tags: [gdd/obstacle]
category: destructible
color: "#99734D"
size: configurable        # default 64 x 16, set per instance
stats:
  hp: 20
blocks: [player, enemies, projectiles]
broken_by:
  instantly: [Slam, Headspike, Stomp, Rolling Boulder (fast), explosions, launched enemies (impact > 500 px/s)]
  chipped_by: any other damaging hit (amount subtracted from hp)
physics_layer: breakable  # layer 9
script: src/world/breakable_block.gd
status: prototype
updated: 2026-11-19
---

# Breakable Block

A cracked block of terrain. Solid until destroyed. Used as **destroyable ceilings**, walls and floors that gate a path behind a specific form.

## Rules
- **Heavy hits** (any hit flagged `breaks_blocks`) smash it instantly: [Golem's Slam](../characters/golem.md) and fast Rolling Boulder, [X's Headspike and Stomp](../characters/x.md), explosions ([Grenade](../characters/birdie.md), [Trap](../characters/froggy.md#trap)), and enemies launched into it hard.
- **Light hits** chip away at its 20 HP (e.g. Shot, Strike).
- Breaking it doesn't feed the combo counter.

## Level design use
- **Destroyable ceiling:** an X-only path upward (Headspike while jumping), or a Golem crush from above through a floor.
- **Shortcut walls:** Rolling Boulder at speed.
- **Combo glue:** slam an enemy through it.

## Look (greybox)
Brown block with a dark diagonal crack. Smashes into a burst of debris with a small shake.
