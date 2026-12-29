---
id: disguise
name: Disguise (copying creatures)
type: mechanic
tags: [gdd/mechanic]
aliases: [Copying, Transformation]
category: core
params:
  range: 320              # px, nearest creature
  default_cooldown: 30    # seconds, after leaving the copy
  retry_cooldown: 0.4     # seconds, after a failed try
code: [src/forms/abilities/disguise.gd, src/player/doppler_player.gd]
status: prototype
updated: 2026-12-29
---

# Disguise

Doppler's Special turns it into the nearest creature, person or enemy, with everything that creature can do. Copying Golem gives Golem's body, movement and all four moves, even before Doppler [knows](knowing.md) them.

## What every creature defines

| Property | Meaning | In the `.tres` |
|---|---|---|
| **Moves** | 1 to 4, in the usual slots (J / I / K / L). A creature without moves can't be copied | `primary` … `evasion` |
| **Jump** | Its own jump physics, or no jump | `can_jump`, `jump_velocity`, `jump_momentum`, `can_fly`, … |
| **Group** | Who the copy fools: guards, wolves, rabbits… | `disguise_group` |
| **Duration** | How long the copy lasts. Only bosses have one; for everyone else it is 0, no limit | `disguise_duration` |
| **Cooldown** | Wait before the next Disguise, counted from leaving the copy. 30 s unless the creature sets its own | `disguise_cooldown` |

Body size, speed and [poise](../glossary.md) come with the body too. Health stays Doppler's own.

## Current values

| Creature | Moves | Jump | Group | Duration | Cooldown |
|---|---|---|---|---|---|
| [Grunt](../enemies/grunt.md) | Swing | no | `grunt` | none | 30 s |
| [Spitter](../enemies/spitter.md) | Spit | no | `spitter` | none | 30 s |
| [Brute](../enemies/brute.md) | Swing | no | `brute` | none | 30 s |
| [Wolf](../enemies/wolf.md) | Bite, Tackle | yes, a momentum lunge | `wolves` | none | 30 s |
| [Giant Fly](../enemies/giant_fly.md) | Dash | no, it flies | `flies` | none | 30 s |
| [Guard](../enemies/guard.md) | Slash, Shield | no | `guards` | none | 30 s |
| [Archer](../enemies/archer.md) | Shoot | no | `archers` | none | 30 s |
| [Golem](../characters/golem.md) | Slam, Throw, Rolling Boulder, Stoneskin | no | none | none | 30 s |
| [Birdie](../characters/birdie.md) | Shot, Grenade, Flight, Dash | yes, plus an air jump | none | none | 30 s |
| [X](../characters/x.md) | Strike, Stomp, Rage, Mist Form | yes | none | none | 30 s |
| [Froggy](../characters/froggy.md) | Grapple, Slime Spit, Trap, Bash | yes | none | none | 30 s |

The [Training Dummy](../enemies/training-dummy.md) has no moves, so Disguise skips it. There are no bosses yet.

## Rules
- **Leaving a copy:** press Q, press the number key of the active form, switch to a known form, or run out of duration. Any of them starts the cooldown.
- **Cover:** creatures in the copied group ignore Doppler until it attacks or is hit. That blows its cover but doesn't end the copy. Mist Form doesn't count as cover.
- **Enemy moves** use the enemy's own damage, windup and cadence, aimed 4-way. The Brute keeps its super-armoured windup.
- **Room:** copying something larger needs space, as in [Form switching](form-switching.md). A timed copy that ends in a tight spot holds until Doppler fits.
- **Known forms** on the number keys are free of Disguise's duration and cooldown.

## Adding a creature
Fill in the properties above in its `.tres`. No player code is needed: `DopplerPlayer.become()` takes any `FormData`, and `EnemyData` is one.
