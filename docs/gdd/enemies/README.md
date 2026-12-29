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
| Patrol | Follow the waypoints, or walk back and forth, turning at walls and ledges |
| Chase | Find a path to the player and move toward them the player once in aggro range (ranged enemies keep their distance) |
| Windup | Telegraph: orange tint + anticipation squash |
| Recover | Short pause after attacking |
| Lunge | Wolf: a leap that attacks on contact |
| Retreat | Wolf: runs off to get room for a charge |
| Charge | Wolf: sprints at the player and lunges |
| Shield | Guard: the next hit is blocked and stuns the attacker; a gold shield takes two |
| Stunned | No AI control; ends once on the floor |
| Launched | Ballistic flight with terrain impact and bowling (see [Knockback & terrain](../mechanics/knockback-and-terrain.md)) |
| Dead | Death pop, then removed |

### Pathfinding
Enemies find their way with A* over the level's platforms (`NavGraph`). They walk, drop off ledges up to `max_drop` (260 px) and, if they can jump, jump gaps and climb platforms. With no way to the player they get as close as they can. Paths update when a block breaks. The Giant Fly doesn't need it and flies straight.

### Placing enemies
1. Add a `PlacedEnemy` node to the level and pick its `data`, for example `guard.tres`.
2. Add `Waypoint` nodes as its children, in walking order. They don't have to touch the floor. The editor draws the route.
3. Set `wait` on a waypoint to make the enemy stay there for that many seconds.
4. `route` on the `PlacedEnemy`: loop back to the first waypoint, or walk back and forth (ping-pong).

Without waypoints the enemy wanders as before. After a fight it returns to its route. It skips a waypoint it can't reach.

### Attack frequency

| Setting | Where | Effect |
|---|---|---|
| `attack_cooldown` | `.tres` | Seconds between attacks |
| `attack_frequency` | `.tres` | 2 waits half as long, for every enemy of that type |
| `attack_frequency` | `PlacedEnemy` | The same for this one enemy; the two multiply |
| `attack_randomness` | `.tres` | 0.2 makes each wait up to 20% shorter or longer |

Windup and recovery aren't affected, so the telegraph stays readable.

### Neutral creatures
The Wolf, Giant Fly, Guard and Archer (`neutral: true`) patrol and ignore Doppler until it hits them. Only the one that was hit fights back. It calms down after 6 s without seeing Doppler.

### Feedback
Colour flash on hit, i-frame blink, orange telegraph before attacking, HP bar once damaged, and a death "pop" (freeze frame, burst, shrink). Enemies whose group Doppler is [disguised](../mechanics/disguise.md) as ignore it.

### Copying
Every enemy defines 1 to 4 moves, its jump rules, and a disguise group, duration and cooldown, so Doppler can become it. `EnemyData` extends `FormData` for this. See [Disguise](../mechanics/disguise.md).

### Spawning
`EnemySpawner` spawns every type in turn at its markers by hand (debug F4). Automatic spawning (F5; every 3 s, max 6 alive) only uses Grunts, Spitters and Brutes. The test zone also starts with one of each neutral creature, placed with a route.

<!-- Live, sortable view in Obsidian (Bases); GitHub shows the table above. -->
![Enemies (Obsidian Bases)](../_meta/enemies.base)
