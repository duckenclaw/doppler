---
id: wolf
name: Wolf
type: enemy
tags: [gdd/enemy, neutral]
role: lunging-melee
color: "#808CA6"
size: [30, 18]
neutral: true
stats:
  max_health: 45
  poise: 1.0
  move_speed: 70
  chase_speed: 240
  aggro_range: 320
attack:
  kind: melee
  damage: 9
  range: 36
  windup: 0.2
  recovery: 0.25
  cooldown: 0.9
  knockback: [260, -140]
  super_armor: false
  air_attack_mult: 1.5    # bite and tackle, damage and knockback
  lunge_range: 180
  tackle_damage: 8
  tackle_speed: 460       # Golem's Throw: 14 damage, 760
movement:
  can_jump: true
  jump_velocity: -330
  jump_horizontal: 150    # least push, from a standstill
  jump_momentum: 1.7      # x the run-up speed
  variable_jump: false
  air_speed: 400
  air_accel: 150         # little steering mid-lunge
  air_drag: 40
  ground_accel: 700
  ground_friction: 900
moves:                    # what Doppler gets by copying it
  primary: Bite
  secondary: Tackle
disguise:                 # see mechanics/disguise.md
  group: wolves
  duration: 0             # no limit; only bosses set one
  cooldown: 30
data: src/enemies/wolf.tres
status: prototype
updated: 2026-12-29
---

# Wolf

Neutral, fast and built around its lunge. Everything it does hits harder in the air.

## Behaviour
- **Lunge:** when provoked and the player is just out of reach, it leaps to land on them and attacks as soon as they are in range.
- **Attack:** alternates Bite and Tackle after a 0.2 s telegraph. Both do ×1.5 damage and knockback in the air.

## As a disguise
- **Bite** (J): a quick hit, aimed 4-way like X's Strike. In the air it keeps the lunge's speed.
- **Tackle** (I): Golem's Throw with less reach and power. Hold to slow time and aim 8-way, release to send the target flying.
- **Jump:** carries the run-up. A standing jump is a hop, a jump at full run is a long lunge with little steering. The height is fixed.

Shared enemy rules, including how neutral creatures behave: see [Enemies overview](README.md).
