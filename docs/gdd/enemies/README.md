---
type: index
tags: [gdd/index]
category: enemies
updated: 2026-12-29
---

# Enemies

| Enemy | Role | HP | File |
|---|---|---|---|
| Grunt | Melee walker | 40 | [grunt.md](grunt.md) |
| Spitter | Ranged | 28 | [spitter.md](spitter.md) |
| Brute | Heavy, super-armoured windup | 120 | [brute.md](brute.md) |
| Wolf | Neutral, lunging melee | 45 | [wolf.md](wolf.md) |
| Giant Fly | Neutral, harmless flier | 20 | [giant_fly.md](giant_fly.md) |
| Guard | Neutral, shielded melee | 80 | [guard.md](guard.md) |
| Archer | Neutral, ranged | 30 | [archer.md](archer.md) |
| Training Dummy | Test target | ∞ | [training-dummy.md](training-dummy.md) |

## Shared rules
All enemies are built in code from an `EnemyData` resource (`src/enemies/enemy_data.gd`) and share one AI and damage model (`src/enemies/enemy.gd`).

### AI states

| State | What happens |
|---|---|
| Patrol | Walk back and forth, turning at walls and ledges |
| Chase | Move toward the player once in aggro range (ranged enemies keep their distance) |
| Windup | Telegraph: orange tint + anticipation squash |
| Recover | Short pause after attacking |
| Lunge | Wolf: a leap that attacks on contact |
| Shield | Guard: the next hit is blocked and stuns the attacker |
| Stunned | No AI control; ends once on the floor |
| Launched | Ballistic flight with terrain impact and bowling (see [Knockback & terrain](../mechanics/knockback-and-terrain.md)) |
| Dead | Death pop, then removed |

### Neutral creatures
The Wolf, Giant Fly, Guard and Archer (`neutral: true`) patrol and ignore Doppler until it hits them. Only the one that was hit fights back. It calms down after 6 s without seeing Doppler.

### Feedback
Colour flash on hit, i-frame blink, orange telegraph before attacking, HP bar once damaged, and a death "pop" (freeze frame, burst, shrink). Enemies whose group Doppler is [disguised](../mechanics/disguise.md) as ignore it.

### Copying
Every enemy defines 1 to 4 moves, its jump rules, and a disguise group, duration and cooldown, so Doppler can become it. `EnemyData` extends `FormData` for this. See [Disguise](../mechanics/disguise.md).

### Spawning
`EnemySpawner` spawns every type in turn at its markers by hand (debug F4). Automatic spawning (F5; every 3 s, max 6 alive) only uses Grunts, Spitters and Brutes. The test zone also starts with one of each neutral creature.

<!-- Live, sortable view in Obsidian (Bases); GitHub shows the table above. -->
![Enemies (Obsidian Bases)](../_meta/enemies.base)
