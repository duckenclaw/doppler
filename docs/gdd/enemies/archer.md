---
id: archer
name: Archer
type: enemy
tags: [gdd/enemy, neutral]
role: ranged
color: "#4D9973"
size: [16, 32]
neutral: true
stats:
  max_health: 30
  poise: 1.0
  move_speed: 50
  chase_speed: 85
  aggro_range: 420
attack:
  kind: projectile
  damage: 10
  keep_distance: 230
  projectile_speed: 700    # Spitter: 300
  windup: 0.6
  recovery: 0.4
  cooldown: 1.8
  attack_frequency: 1.0
  attack_randomness: 0.2
  super_armor: false
movement:
  can_jump: false
moves:                    # what Doppler gets by copying it
  primary: Shoot
disguise:                 # see mechanics/disguise.md
  group: archers
  duration: 0             # no limit; only bosses set one
  cooldown: 30
data: src/enemies/archer.tres
status: prototype
updated: 2026-12-29
---

# Archer

Neutral and fragile. Its arrows are more than twice as fast as a [Spitter's](spitter.md) spit.

## Behaviour
- Keeps its distance and fires an aimed arrow after a 0.6 s telegraph.
- Only shoots when it can see the player; otherwise it walks to where it can.

## As a disguise
- **Shoot** (J): the same arrow after the same windup, aimed 4-way. Can't jump.

Shared enemy rules, including how neutral creatures behave: see [Enemies overview](README.md).
