---
id: giant_fly
name: Giant Fly
type: enemy
tags: [gdd/enemy, neutral]
role: harmless-flier
color: "#59734D"
size: [24, 14]
neutral: true
stats:
  max_health: 20
  poise: 1.0
  move_speed: 30
  chase_speed: 200        # when fleeing
  aggro_range: 260
attack:
  kind: none
  damage: 0
  cooldown: 1.5           # between dashes
movement:
  can_jump: false
  can_fly: true
  gravity_scale: 0
  air_speed: 240
  air_accel: 220         # slow to pick up speed
  air_drag: 160
moves:                    # what Doppler gets by copying it
  primary: Dash
disguise:                 # see mechanics/disguise.md
  group: flies
  duration: 0             # no limit; only bosses set one
  cooldown: 30
data: src/enemies/giant_fly.tres
status: prototype
updated: 2026-12-29
---

# Giant Fly

A neutral flier that can't hurt anyone. Worth copying for the way it moves.

## Behaviour
- Hovers around its home spot.
- When hit, it flees and dashes away from anyone who gets close.

## As a disguise
- **Dash** (J): Birdie's dash, 8-way, without damage. Never needs to land, only its 1 s cooldown.
- **Flight:** no jump and no gravity. Steer with the direction keys; it picks up and loses speed slowly.

Shared enemy rules, including how neutral creatures behave: see [Enemies overview](README.md).
