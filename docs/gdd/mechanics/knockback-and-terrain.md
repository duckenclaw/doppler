---
id: knockback-and-terrain
name: Knockback, Launch & Terrain Impact
type: mechanic
tags: [gdd/mechanic]
category: combat
params:
  launch_speed: 260       # knockback above this puts an enemy in Launched
  impact_min_speed: 320   # impact speed needed for terrain damage
  impact_damage: "4 + (speed - 320) x 0.045, x terrain bonus"
  bounce: 0.45
  bowling_min_speed: 280
terrain_bonus:
  golem_slam: 2.0
  golem_throw: 2.0
  crush_landing: 1.5
  grapple_throw: 1.5
  bash: 1.5
  sticky: 1.5
code: [src/enemies/enemy.gd, src/combat/combat.gd, src/combat/damage_info.gd]
status: prototype
updated: 2026-11-19
---

# Knockback, Launch & Terrain Impact

## Damage & hits
Every damageable entity uses the shared `Health` component. Hits carry a `DamageInfo`: amount, knockback vector, stun, hitstop, shake, launch flag, terrain bonus, juggle lift and source.

## Launch
- Knockback above 260 px/s (after dividing by the enemy's **poise**), or any hit flagged *launch*, puts the target in the **Launched** state: ballistic flight with no AI control.
- A launched enemy settles into a short stun once it's on the floor and slow.

## Terrain impact
- A launched body hitting terrain faster than 320 px/s takes **impact damage** that scales with impact speed, then bounces (×0.45).
- **Terrain bonus** multiplies impact damage (see frontmatter). Sticky adds ×1.5 on top. A "×N" popup shows a bonus.
- Very hard impacts (> 500 px/s) also smash [breakable blocks](../obstacles/breakable-block.md).

## Bowling
Launched enemies (> 280 px/s) that fly into other enemies damage both, pass momentum on (launching the other) and lose half their speed.

## Explosions
Radial: damage and knockback fall off with distance, always with an upward bias, always launch, push crates and break blocks.
