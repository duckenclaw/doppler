---
id: spitter
name: Spitter
type: enemy
tags: [gdd/enemy]
role: ranged
color: "#E69933"
size: [20, 26]
stats:
  max_health: 28
  poise: 1.0
  move_speed: 50
  chase_speed: 90
  aggro_range: 340
attack:
  kind: projectile
  damage: 8
  keep_distance: 170      # preferred distance to the player
  projectile_speed: 300
  windup: 0.5
  recovery: 0.5
  cooldown: 1.6
  super_armor: false
movement:
  can_jump: false
moves:                    # what Doppler gets by copying it
  primary: Spit
disguise:                 # see mechanics/disguise.md
  group: spitter
  duration: 0             # no limit; only bosses set one
  cooldown: 30
data: src/enemies/spitter.tres
status: prototype
updated: 2026-12-29
---

# Spitter

Ranged enemy that keeps its distance and spits projectiles at the player.

## Behaviour
- Backs off when the player gets closer than ~70 % of its keep distance, holds position inside it, and approaches when farther.
- Fires an aimed projectile after a 0.5 s telegraph.

## Counterplay
- Its projectiles can be **bashed** back by [Froggy](../characters/froggy.md) or [thrown](../characters/golem.md) by Golem, and **parried** by Golem's Stoneskin (reflected at ×1.5 damage).
- Fragile (28 HP): a good target for Birdie's Dash or Froggy's Grapple to pull out of position.

## As a disguise
- **Spit** (J): the same projectile after the same 0.5 s windup, aimed 4-way. Moves at chase speed, can't jump.

Shared enemy rules: see [Enemies overview](README.md).
