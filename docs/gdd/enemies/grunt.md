---
id: grunt
name: Grunt
type: enemy
tags: [gdd/enemy]
role: melee-walker
color: "#D94747"
size: [22, 22]
stats:
  max_health: 40
  poise: 1.0
  move_speed: 60
  chase_speed: 110
  aggro_range: 260
attack:
  kind: melee
  damage: 10
  range: 34
  windup: 0.45            # telegraph time
  recovery: 0.5
  cooldown: 1.0
  knockback: [240, -160]
  super_armor: false
movement:
  can_jump: false
moves:                    # what Doppler gets by copying it
  primary: Swing
disguise:                 # see mechanics/disguise.md
  group: grunt
  duration: 0             # no limit; only bosses set one
  cooldown: 30
data: src/enemies/grunt.tres
status: prototype
updated: 2026-12-29
---

# Grunt

The basic melee enemy. Patrols, chases, and swings after a clear telegraph.

## Behaviour
- **Patrol:** walks back and forth, turning at walls and ledges.
- **Chase:** once the player is within aggro range (and not [disguised](../mechanics/disguise.md) as one of its group), closes in to attack range.
- **Attack:** flashes orange for 0.45 s, then swings a box in front of it. Any hit during the windup interrupts it.

## Notes
- Light and easy to [juggle](../mechanics/juggling.md); the go-to target for combo practice against something that fights back.

## As a disguise
- **Swing** (J): the same telegraphed melee hit, aimed 4-way. Runs at chase speed, can't jump.

Shared enemy rules (AI states, feedback): see [Enemies overview](README.md).
