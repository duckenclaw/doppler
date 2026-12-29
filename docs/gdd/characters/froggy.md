---
id: froggy
name: Froggy
type: character
tags: [gdd/character]
aliases: [Sanguine]
role: playable-form
temperament: Sanguine
essence: Playful, social, impulsive
teaches: Connection, improvisation, using others' energy
form_key: 4
color: "#66D966"
size: [18, 14]
movement:
  can_walk: false         # moves only by jumping
  jump_velocity: -640
  jump_horizontal: 200
  air_speed: 270
  apex_gravity_scale: 0.5 # gravity halves near the top of the jump
  max_fall: 650
  wall_grab: true
  ceiling_grab: true
moves:
  primary: Grapple
  secondary: Slime Spit
  special: Trap
  evasion: Bash
disguise:                 # when copied; see mechanics/disguise.md
  duration: 0             # no limit
  cooldown: 30
data: src/forms/froggy.tres
rig: null                 # no Spine rig yet
status: prototype
updated: 2026-12-29
---

# Froggy (Sanguine)

Playful, social, impulsive. Doppler learns connection, improvisation and using others' energy.

## Movement
- **Can't walk.** Moves only by jumping, but jumps very high, has strong air control, and gravity halves near the top of the jump.
- **Wall & Ceiling Grab:** sticks to walls and to ceilings she jumps or grapples into.
  - Wall: jump leaps off, pushing away or Down drops.
  - Ceiling: hangs upside down; jump kicks off downward (toward a held Left/Right), Down drops.

## Moves

| Slot | Move | Cooldown | Damage | Description |
|---|---|---|---|---|
| Primary | **Grapple** | 0.3 s | 6 (throw) | Fires a line (4-way aim, range 300) with a 14 px catch radius around the hook. An enemy, movable object or one of Froggy's own [Traps](#trap) it catches is pinned in place, not pulled in. Press a direction (A/D/W/S) to throw it that way (760 px/s); after 2.5 s, or if Froggy drifts too far, it's let go unthrown. If the line hits a wall or ceiling, it pulls Froggy there and she clings to it. |
| Secondary | **Slime Spit** | 0.45 s | 2 | Makes enemies **Sticky** for 6 s (see [Status effects](../mechanics/status-effects.md)). |
| Special | **Trap** | 0.5 s | 12 (blast) | See [Trap](#trap) below. |
| Evasion | **Bash** | 0.25 s | 5 | Near an enemy, projectile or object (72 px): hold to slow time (×0.06, up to 1.5 s) and aim on an 8-way wheel; release to launch Froggy one way and the target the other. Refreshes her air jump. I-frames while aiming. |

### Trap
- Leaves a ball **at Froggy's position** that floats in place (gently bobbing), arms after 0.4 s and explodes near enemies (trigger radius 52, blast radius 72), throwing them away.
- Max 3; placing a 4th detonates the oldest. Lasts 12 s.
- Grapple, Bash and [Golem's Throw](golem.md) can **throw** a trap: it flies straight, explodes on the first enemy or wall it reaches, and if it reaches neither within 0.9 s it stops and floats there again.
- A trap held by the Grapple doesn't go off. A trap sitting on Froggy is caught instantly, so *Trap → Grapple → direction* throws a bomb.

## Animation states

| Gameplay state | Animation | Rig status |
|---|---|---|
| Ground, crouched | `idle` | to do |
| Jump | `jump` | to do |
| Fall / apex hang | `fall` | to do |
| Wall cling | `wall_grab` | to do |
| Ceiling cling | `ceiling_grab` (upside down) | to do |
| Grapple | `grapple_shoot`, `grapple_hold`, `grapple_throw` | to do |
| Slime Spit | `spit` | to do |
| Trap | `place_trap` | to do |
| Bash | `bash_aim` → `bash_launch` | to do |
| Hurt / Dead | `hurt`, `death` | to do |

## Rig

No Spine rig yet. In-game she is a greybox green rectangle; the animation names above are the planned set.
