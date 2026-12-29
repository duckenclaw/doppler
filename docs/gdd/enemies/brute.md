---
id: brute
name: Brute
type: enemy
tags: [gdd/enemy]
role: heavy
color: "#8C3373"
size: [38, 40]
stats:
  max_health: 120
  poise: 2.5              # knockback divisor; juggle lift is divided by sqrt(poise)
  move_speed: 40
  chase_speed: 70
  aggro_range: 260
attack:
  kind: melee
  damage: 20
  range: 50
  windup: 0.8
  recovery: 0.8
  cooldown: 1.6
  knockback: [420, -240]
  super_armor: true       # light hits don't interrupt the windup
movement:
  can_jump: false
moves:                    # what Doppler gets by copying it
  primary: Swing
disguise:                 # see mechanics/disguise.md
  group: brute
  duration: 0             # no limit; only bosses set one
  cooldown: 30
data: src/enemies/brute.tres
status: prototype
updated: 2026-12-29
---

# Brute

Large, slow, and hard to move. Resists light knockback and gets less [juggle](../mechanics/juggling.md) lift.

## Behaviour
- Same patrol/chase loop as the [Grunt](grunt.md), but slower.
- **Super-armoured windup:** only launching hits (Slam, Throw, explosions, crush landings…) interrupt its 0.8 s telegraph.
- Big swing with heavy knockback.

## Counterplay
- Use launchers and terrain: [Golem's Slam](../characters/golem.md) into a wall, explosions, or Sticky to multiply terrain damage.

## As a disguise
- **Swing** (J): the same heavy hit, with the super-armoured windup. Keeps the Brute's poise, so knockback barely moves Doppler. Can't jump.

Shared enemy rules: see [Enemies overview](README.md).
