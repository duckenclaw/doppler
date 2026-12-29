---
type: index
tags: [gdd/index]
category: characters
updated: 2026-12-29
---

# Characters (forms)

| Key | Form | Temperament | Primary | Secondary | Special | Evasion | File |
|---|---|---|---|---|---|---|---|
| — | Doppler | Nothing | Interact | Shout | Disguise | Dodge Roll | [doppler.md](doppler.md) |
| 1 | Golem | Phlegmatic | Slam | Throw | Rolling Boulder | Stoneskin | [golem.md](golem.md) |
| 2 | Birdie | Melancholic | Shot | Grenade | Flight | Dash | [birdie.md](birdie.md) |
| 3 | X | Choleric | Strike | Stomp | Rage | Mist Form | [x.md](x.md) |
| 4 | Froggy | Sanguine | Grapple | Slime Spit | Trap | Bash | [froggy.md](froggy.md) |

## Shared rules
- Switching between forms: see [Form switching](../mechanics/form-switching.md).
- Each form is a `FormData` resource (`src/forms/*.tres`) with its size, movement rules and one to four ability scripts (`src/forms/abilities/`). Enemies use the same format, so Doppler can become them too: see [Disguise](../mechanics/disguise.md).

## Gameplay states
Every form runs on the same player state machine; each character file maps these to its animations.

| State | When |
|---|---|
| Ground | Standing, walking, crouching |
| Air | Jumping, falling, floating, air jumps |
| WallGrab | Froggy clinging to a wall or ceiling |
| Ability | A move that takes control is running |
| Hurt | Knocked back after a hit (0.8 s i-frames) |
| Dead | Death pop, then respawn |

## Character files
Each file's frontmatter holds the form's key, colour, size, movement numbers and moves; numbers mirror the `.tres` / ability scripts (named in `data:`), which stay the source of truth if they disagree.

<!-- Live, sortable view in Obsidian (Bases); GitHub shows the table above. -->
![Characters (Obsidian Bases)](../_meta/characters.base)
