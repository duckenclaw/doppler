---
id: juggling
name: Juggling
type: mechanic
tags: [gdd/mechanic]
category: combat
inspiration: Devil May Cry air combos
params:
  lift_step: 40           # extra lift per airborne hit
  max_steps: 8
  airborne_h_damp: 0.35   # sideways knockback kept on an airborne lift hit
  juggle_gravity: 0.5     # gravity scale while juggled
  poise_scaling: "lift / sqrt(poise)"
  player_air_moves: 6     # fall-cancelling moves per airtime
  player_up_boost: 300    # 160 for Shot, Grenade and Slime Spit
lift_by_move:
  strike: 260
  slam: 240
  dash: 320
  flight: 200
  shot: 130
code: [src/enemies/enemy.gd, src/forms/ability.gd, src/player/doppler_player.gd]
status: prototype
updated: 2026-11-19
---

# Juggling

Air combos in the spirit of Devil May Cry: enemies can be kept in the air for long strings of hits.

## Enemies
- **Directional attacks lift airborne enemies.** Damaging directional hits (Strike, Slam, Shot, Flight contact, Birdie's Dash) carry a *lift*. It only applies to an enemy that is **already in the air**: its fall is cancelled and it is sent upward. An enemy standing on the ground just takes the hit's normal knockback.
- **Getting them up** is the job of launchers: [Golem's Slam and Throw](../characters/golem.md), explosions, [Birdie's Dash](../characters/birdie.md) and up-aimed attacks.
- **Each airborne hit lifts higher** (up to 8 steps), so the downward momentum keeps getting reset. A "juggle N" counter pops over the enemy from the 2nd airborne hit.
- **Juggled enemies stay in reach:** sideways knockback is damped on an airborne lift hit (launchers and throws are exempt), and juggled enemies fall at half gravity until they land.
- Landing resets the juggle count. Heavier enemies (high poise, e.g. [Brute](../enemies/brute.md)) get less lift.

## The player
- Starting a damaging move in the air cancels the player's fall, and melee swings fall slowly until the hit comes out.
- Moves **aimed up** also push the player upward so they can follow a launched enemy.
- Works for up to 6 moves per airtime (reset on touching ground or clinging to a wall/ceiling), so it can't be used to hover forever.
- Movement moves that set their own velocity (Flight, Stomp, Rolling Boulder, Dash, Bash) are not affected.
