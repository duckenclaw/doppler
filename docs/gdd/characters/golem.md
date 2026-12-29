---
id: golem
name: Golem
type: character
tags: [gdd/character]
aliases: [Phlegmatic]
role: playable-form
temperament: Phlegmatic
essence: Calm, patient, immovable
teaches: Weight, endurance, letting force come to you
form_key: 1
color: "#8C806B"
size: [40, 44]
movement:
  walk_speed: 70
  can_jump: false
  heavy: true             # screen-shaking steps, crush landing
  step_interval: 0.55
  crush_min_speed: 380    # fall speed needed for a crush landing
  crush_damage: 16
  gravity_scale: 1.4
  max_fall: 1100
moves:
  primary: Slam
  secondary: Throw
  special: Rolling Boulder
  evasion: Stoneskin
disguise:                 # when copied; see mechanics/disguise.md
  duration: 0             # no limit
  cooldown: 30
data: src/forms/golem.tres
rig: art/spine/golem/
status: prototype
updated: 2026-12-29
---

# Golem (Phlegmatic)

Calm, patient, immovable. Doppler learns weight, endurance and letting force come to it.

## Movement
- Can't jump; very slow, heavy steps that shake the screen.
- **Crush landing:** falling onto anyone deals damage (scales with fall speed, up to ×2.5) and throws them away with ×1.5 terrain bonus.

## Moves

| Slot | Move | Cooldown | Damage | Description |
|---|---|---|---|---|
| Primary | **Slam** | 0.25 s | 18 | Slow slam (0.3 s windup) that throws opponents away; ×2 terrain bonus. The hit **always lands in front of Golem**; the held direction (8-way) only sets the force: none or Left/Right sends the target away with a little lift, Up launches it straight up, Down spikes it into the ground, diagonals send it at an angle. Breaks blocks. |
| Secondary | **Throw** | 0.35 s | 14 | Near an enemy, movable object, trap or projectile: hold to slow time and aim on the same 8-direction wheel as [Froggy's Bash](froggy.md); release to hurl the target that way (760 px/s, ×2 terrain bonus). Only the target moves; Golem stays put. Replaced the old Uppercut. |
| Special | **Rolling Boulder** | 0.5 s | 10+ (speed-scaled) | Turns into a ball. Left/Right add force; max speed 980. Damages everyone it rolls over; above 460 px/s it damages anyone it touches and breaks blocks. Bounces off walls when fast. |
| Evasion | **Stoneskin** | 0.6 s | 1.5× reflected +6 | Parry window (0.32 s). A strike landing in it is reflected back at the attacker; projectiles are reflected too. |

## Animation states

| Gameplay state | Animation | Rig status |
|---|---|---|
| Ground, idle | `idle` (breathing, jaw grumble) | done |
| Ground, walking | `walk` (heavy waddle, fists swing) | done |
| Falling | `fall` | to do |
| Crush landing | `land` / `slam` reuse | to do |
| Slam | `slam` (fists overhead, smash) | done |
| Throw | `throw` | to do (`uppercut` is left over from the old secondary) |
| Rolling Boulder | `to_ball` → `ball_roll` (loop) → `from_ball` | done |
| Stoneskin | `roar` (jaw gape) | done (placeholder fit) |
| Hurt / Dead | `hurt`, `death` | to do |

## Rig (`art/spine/golem/`, v2)

| Item | Detail |
|---|---|
| Look | Hand-drawn fairy-tale storybook style: chunky painted grey-brown boulders, lush moss, grass tufts and tiny wildflowers growing on the top surfaces; yellow glowing eyes; same messy white outline as Doppler |
| Body plan | Blocky head sunk low into the chest (no neck) with a hinged jaw, two huge mossy boulder shoulder pads, chest + belly + small pelvis, long segmented arms that bow outward with giant fists planted on the ground, short thin splayed legs; about 1.4× Doppler's height and 5× his width (root scale 1.5) |
| Parts | head, jaw, chest, belly, pelvis, shoulder, upper arm, forearm, fist, thigh, shin, foot, ball, dust (no outline, with flying leaves) |
| Skeleton | 27 bones, 24 slots; leg IK; arms hang from the shoulder pads; hidden `ball` slot and four `dust` puffs for the transform |
| History | v1 (plain dark stone, boulder torso) takes are kept in `source/takes/v1/` |
