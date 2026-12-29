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
  aggro_range: 420
attack:
  kind: melee
  damage: 9
  range: 36
  windup: 0.2
  recovery: 0.25
  cooldown: 0.9
  attack_frequency: 1.0
  attack_randomness: 0.2
  knockback: [260, -140]
  super_armor: false
  air_attack_mult: 1.5    # bite and tackle, damage and knockback
  run_damage_mult: 1.5    # at full run, growing from trot_speed
  lunge_range: 180
  charge_range: 300
  charge_chance: 0.35     # after an attack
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
  ground_accel: 700       # up to a trot
  trot_speed: 110
  run_accel: 260          # from a trot to full speed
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
- **Run:** reaches a trot at once, then builds up to full speed. The faster it runs, the harder its bite and tackle hit, up to ×1.5.
- **Charge:** if the player is 300 px away or more, it sprints at them and ends in a lunging bite without stopping. Full run and lunge together do ×2.25, about 20 damage.
- **Run-off:** after an attack there is a 35% chance that it runs away to get the distance for a charge. If it is cornered, it charges from there or goes back to fighting.
- **Lunge:** when provoked and the player is just out of reach, it leaps to land on them and attacks as soon as they are in range.
- **Attack:** alternates Bite and Tackle after a 0.2 s telegraph. Both do ×1.5 damage and knockback in the air.

## Counterplay
- The run-off is the warning. Jump over the charge or hit the Wolf before it is up to speed.

## As a disguise
- **Run:** Doppler gets the same run-up and the same damage bonus on Bite.
- **Bite** (J): a quick hit, aimed 4-way like X's Strike. In the air it keeps the lunge's speed.
- **Tackle** (I): Golem's Throw with less reach and power. Hold to slow time and aim 8-way, release to send the target flying.
- **Jump:** carries the run-up. A standing jump is a hop, a jump at full run is a long lunge with little steering. The height is fixed.

Shared enemy rules, including how neutral creatures behave: see [Enemies overview](README.md).
