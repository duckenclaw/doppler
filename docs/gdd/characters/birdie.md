---
id: birdie
name: Birdie
type: character
tags: [gdd/character]
aliases: [Melancholic]
role: playable-form
temperament: Melancholic
essence: Thoughtful, distant, precise
teaches: Perspective, distance, careful aim
form_key: 2
color: "#73B3FF"
size: [16, 16]
movement:
  walk_speed: 210
  air_speed: 230
  jump_velocity: -430
  air_jumps: 1
  gravity_scale: 0.85
  max_fall: 600
moves:
  primary: Shot
  secondary: Grenade
  special: Flight
  evasion: Dash
disguise:                 # when copied; see mechanics/disguise.md
  duration: 0             # no limit
  cooldown: 30
data: src/forms/birdie.tres
rig: art/spine/birdie/
status: prototype
updated: 2026-12-29
---

# Birdie (Melancholic)

Thoughtful, distant, precise. Doppler learns perspective, distance and careful aim.

## Movement
- Jump plus one **air jump**.

## Moves

| Slot | Move | Cooldown | Damage | Description |
|---|---|---|---|---|
| Primary | **Shot** | 0.16 s | 4 | Fast projectile (900 px/s), 4-way aim. Gives a small juggle lift. |
| Secondary | **Grenade** | 0.9 s | 22 (blast) | A ball that rolls and bounces, exploding after 3 s (radius 64). Sideways is a lob; Up tosses it straight up, Down drops it. |
| Special | **Flight** | 1.0 s | 6 (contact) | Fast free movement in any direction (560 px/s, up to 3 s) that damages and launches enemies on contact. Hitting terrain damages (8) and stuns Birdie. |
| Evasion | **Dash** | 1.0 s | 5 | Short 8-way dash with i-frames, available again only after landing. Enemies dashed through take light damage and are **popped into the air** (a juggle starter); enemies already airborne get the juggle lift. |

Projectiles fly purely along their aim: Shot and Grenade never inherit Birdie's momentum.

## Animation states

| Gameplay state | Animation | Rig status |
|---|---|---|
| Ground, idle | `idle` (melancholy droop) | done |
| Ground, walking | `walk` (quick steps, head bob) | done |
| Air, rising | `jump` | done |
| Air jump | `double_jump` (wing beat) | done |
| Air, falling | `fall` | done |
| Landing | `land` | done |
| Shot | `shot` (feather flick) | done |
| Grenade | `throw` (overhand seed-bomb lob) | done |
| Flight | `flight` (pitched forward, wing beats, scarf streaming) | done |
| Dash | `dash` | done |
| Hurt / Dead | `hurt`, `death` | to do |

## Rig (`art/spine/birdie/`)

| Item | Detail |
|---|---|
| Look | Same fairy-tale storybook style as the Golem: a small, slightly hunched bird-folk with dusty powder-blue feathers, cream chest, drooping crest, sad half-lidded eyes and a faded mustard knitted scarf; messy white outline |
| Body plan | Round body, head, tail fan, trailing scarf end, wings (upper wing + fingered wing tip) in place of arms, thin bird legs whose joint bends backwards; about 0.7× Doppler's height (root scale 0.85) |
| Parts | head, body, tail, scarf, upper wing, wing tip, thigh, shin, foot, plus projectile sprites `feather` (Shot) and `bomb` (Grenade seed pod) |
| Skeleton | 19 bones, 15 slots; leg IK (backward-bending); a `held` slot on the near wing tip shows the bomb / feather until release |
