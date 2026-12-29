---
id: x
name: X                   # placeholder name, still open
type: character
tags: [gdd/character]
aliases: [Choleric]
role: playable-form
temperament: Choleric
essence: Driven, fierce, forceful
teaches: Momentum, aggression, breaking through
form_key: 3
color: "#E64D59"
size: [20, 28]
movement:
  walk_speed: 230
  air_speed: 230
  jump_velocity: -480
  can_float: true
  float_fall_speed: 70
  headspike: true
moves:
  primary: Strike
  secondary: Stomp
  special: Rage
  evasion: Mist Form
disguise:                 # when copied; see mechanics/disguise.md
  duration: 0             # no limit
  cooldown: 30
data: src/forms/x.tres
rig: art/spine/x/
status: prototype
updated: 2026-12-29
---

# X (Choleric)

Driven, fierce, forceful. Doppler learns momentum, aggression and breaking through.

> **Open question:** the Choleric character's name. "X" is a placeholder.

## Movement
- Normal jump.
- **Float:** hold jump while falling to slow the descent (max 70 px/s fall).
- **Headspike:** hitting something overhead while rising damages enemies (10, launches them up) and breaks [breakable blocks](../obstacles/breakable-block.md).

## Moves

| Slot | Move | Cooldown | Damage | Description |
|---|---|---|---|---|
| Primary | **Strike** | 0.05 s | 9 | Quick 4-way strike that pushes X and the enemy apart; aimed down in the air it pogos X up. Juggle lift on airborne enemies. |
| Secondary | **Stomp** | 0.35 s | 6 dive / 14 impact | Hop, then dive down at 980 px/s; the impact damages and launches everyone below and around and breaks blocks underfoot. |
| Special | **Rage** | 9 s | — | For 4 s: ×1.6 damage, ×1.4 attack speed, ×1.3 move speed. |
| Evasion | **Mist Form** | 1.2 s | — | Up to 2 s of invincible mist. Can't attack; passes through [mist gates](../obstacles/mist-gate.md). |

## Animation states

| Gameplay state | Animation | Rig status |
|---|---|---|
| Ground, idle | `idle` (restless bounce, fists up) | done |
| Ground, walking | `walk` | done |
| Air, rising | `jump` | done |
| Air, falling | `fall` | done |
| Floating | `float` (cape flares like a glider) | done |
| Landing | `land` | done |
| Headspike | `headspike` (springs up horns-first) | done |
| Strike | `strike` (lunging punch) | done |
| Stomp | `stomp` (hop + drive down) | done |
| Rage | `rage` (fire ring flares, body flushes red, cape blazes up) | done |
| Mist Form | `to_mist` → `mist_loop` → `from_mist` | done |
| Hurt / Dead | `hurt`, `death` | to do |

## Rig (`art/spine/x/`)

| Item | Detail |
|---|---|
| Look | Storybook style: a lean, wiry brick-red imp brawler with a scowling sharp-toothed grin, glowing ember eyes, a crown of swept-back black horn spikes, bandaged fists, ragged charcoal trousers, clawed feet and a tattered maroon cape; messy white outline |
| Body plan | Head, torso, waist, arms, legs with forward-bending IK; the cape hangs from the back of the neck; about Doppler's height |
| Parts | head, torso, pelvis (trimmed to the waist so the trouser legs swing freely), cape, upper arm, forearm, fist, thigh, shin, foot, plus effect sprites `mist` (crimson cloud with glowing eyes) and `flame` (fire ring) |
| Skeleton | 21 bones, 18 slots; leg IK; `aura` slot (flame ring behind the body) and `mist` slot |
