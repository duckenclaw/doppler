---
id: doppler
name: Doppler
type: character
tags: [gdd/character]
role: base-form
temperament: Nothing
form_key: null            # the base form; press the active form's key to return here
color: "#EBEBF2"
size: [20, 20]
movement:
  walk_speed: 280         # fastest walker
  air_speed: 260
  jump_velocity: -470
  variable_jump: false    # fixed jump height
  air_jumps: 0
moves:
  primary: Interact
  secondary: Shout
  special: Disguise
  evasion: Dodge Roll
data: src/forms/doppler.tres
rig: art/spine/doppler/
status: prototype
updated: 2026-12-29
---

# Doppler (base form)

A newborn being made of *true nothingness*. It can borrow the body of anyone it sees, but a form is only its own once it truly knows that person. Its own moves (Interact, Shout, Disguise) carry that theme. See the [GDD](../../GDD.md#2-theme--narrative-frame).

## Movement
- Fastest walk speed of all forms.
- Medium jump with **fixed height** (no variable jump).
- No air tricks.

## Moves

| Slot      | Move           | Cooldown | Description                                                                                                                                                                                       |
| --------- | -------------- | -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Primary   | **Interact**   | 0.25 s   | Talk to NPCs and use objects. This is how Doppler gets to know people (see [Knowing](../mechanics/knowing.md)).                                                                                   |
| Secondary | **Shout**      | 0.8 s    | A cone (4-way aim) that pushes and stuns for 1 s. No damage.                                                                                                                                      |
| Special   | **Disguise**   | 30 s     | Turns into the nearest creature with its body, movement and moves; press Q to turn back. Cooldown starts on leaving the copy, 30 s by default (0.4 s after a failed try). See [Disguise](../mechanics/disguise.md). |
| Evasion   | **Dodge Roll** | 0.35 s   | Long (0.5 s), slow roll with invulnerability frames.                                                                                                                                              |

## Animation states

| Gameplay state | Animation | Rig status |
|---|---|---|
| Ground, idle | `idle` (breathing, eye pulse, blink) | done |
| Ground, walking | `walk` | done |
| Air, rising | `jump` | done |
| Air, falling | `fall` | done |
| Landing | `land` | done |
| Interact | `interact` | to do |
| Shout | `shout` | to do |
| Disguise | `disguise` | to do |
| Dodge Roll | `roll` | to do |
| Hurt | `hurt` | to do |
| Dead | `death` | to do |

## Rig (`art/spine/doppler/`, Spine 4.3)

**Look:** pure shadow, an inky black/charcoal silhouette with scratchy dry-brush hatching. A thin, messy, hand-drawn white outline wobbles off the edge with gaps and a second sketchy re-trace. The **eyes glow**: a hot white core plus a soft additive halo, the only light on the body. Reference: `art/spine/doppler/source/reference_head.png`.

| Item | Detail |
|---|---|
| Parts | head (with curled hair tufts), neck, torso, pelvis, upper arm, forearm, hand, thigh, shin, foot; procedural eye core, eye glow, closed eye |
| Source art | one generated parts sheet (`source/parts_sheet.png`) cut and styled by `tools/spine/build_parts.py` |
| Skeleton | 21 bones, 20 slots; back-side limbs reuse the front art tinted darker; eye glows use additive blending |
| Constraints | two-bone IK on both legs (foot targets), knees bend forward |
| Runtime files | `export/doppler.json`, `doppler.atlas`, `doppler.png` |
| Previews | `preview/*.gif` |

**Known limits:** the hair tufts are baked into the head image, so they don't sway on their own.
