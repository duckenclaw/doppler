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
| Stunned | No AI control; ends once on the floor |
| Launched | Ballistic flight with terrain impact and bowling (see [Knockback & terrain](../mechanics/knockback-and-terrain.md)) |
| Dead | Death pop, then removed |

### Feedback
Colour flash on hit, i-frame blink, orange telegraph before attacking, HP bar once damaged, and a death "pop" (freeze frame, burst, shrink). Enemies whose group Doppler is [disguised](../mechanics/disguise.md) as ignore it.

### Copying
Every enemy defines 1 to 4 moves, its jump rules, and a disguise group, duration and cooldown, so Doppler can become it. `EnemyData` extends `FormData` for this. See [Disguise](../mechanics/disguise.md).

### Spawning
`EnemySpawner` spawns Grunts, Spitters and Brutes at its markers, by hand (debug F4) or automatically (F5; every 3 s, max 6 alive).

<!-- Live, sortable view in Obsidian (Bases); GitHub shows the table above. -->
![Enemies (Obsidian Bases)](../_meta/enemies.base)
