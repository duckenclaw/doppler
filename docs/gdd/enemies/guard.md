---
id: guard
name: Guard
type: enemy
tags: [gdd/enemy, neutral]
role: shielded-melee
color: "#4D66B3"
size: [24, 34]
neutral: true
stats:
  max_health: 80
  poise: 1.5
  move_speed: 45
  chase_speed: 95
  aggro_range: 260
attack:
  kind: melee
  damage: 14
  range: 44
  windup: 0.35
  recovery: 0.4
  cooldown: 1.1
  knockback: [320, -180]
  super_armor: false
  shield_time: 0.9        # seconds the shield stays up
  shield_stun: 1.0
  shield_iframes: 0.6
  shield_cooldown: 2.0
movement:
  can_jump: false
moves:                    # what Doppler gets by copying it
  primary: Slash
  secondary: Shield
disguise:                 # see mechanics/disguise.md
  group: guards
  duration: 0             # no limit; only bosses set one
  cooldown: 30
data: src/enemies/guard.tres
status: prototype
updated: 2026-12-29
---

# Guard

Neutral and sturdy. Punishes attacks at the wrong moment.

## Behaviour
- **Slash:** a heavy swing after a 0.35 s telegraph.
- **Shield:** goes up right after a slash. The first hit on it does no damage, stuns the attacker for 1 s, breaks the shield and gives the Guard 0.6 s of invulnerability.

## Counterplay
- Wait the shield out, or hit during the slash's windup.
- Projectiles are stopped too, and stun whoever fired them.

## As a disguise
- **Slash** (J): the same swing, aimed 4-way.
- **Shield** (I): the same shield, up to 0.9 s. Can't jump.

Shared enemy rules, including how neutral creatures behave: see [Enemies overview](README.md).
