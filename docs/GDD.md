# Doppler — Game Design Document

*Working draft · v0.4 · 2026-12-29*

This file is the hub. Details live in [`docs/gdd/`](gdd/): one file per [character](gdd/characters/README.md), [enemy](gdd/enemies/README.md), [obstacle](gdd/obstacles/README.md) and [mechanic](gdd/mechanics/README.md), each with YAML frontmatter holding its numbers, plus [technical](gdd/tech/README.md) pages. Best viewed in Obsidian (open the repo root as a vault); see [Working on this GDD](gdd/_meta/README.md).

---

## 1. Pitch

**Doppler** is a 2D action platformer about a newborn being made of *true nothingness*. Because it is nothing, it can turn into anyone it sees and borrow their strength, their movement, their way of fighting. But a borrowed body has to be given back. It only keeps someone's form once it truly knows them.

Over the course of the game Doppler meets four people, each embodying one of the classical temperaments. Getting to know each one unlocks that person as a form. Doppler can switch between forms instantly and mid-air, and chaining one person's abilities into another's gives the player stylish, open-ended combos. Through these borrowed selves Doppler slowly works out who *it* is.

**Genre:** 2D action platformer / character-switch brawler
**Engine:** Godot 4 (GL Compatibility), built on `sidescroller-godot-template` + shared game kits
**Platforms:** TBD (developed and tested on desktop) ([Q3](gdd/decisions.md))
**Audience:** TBD
**References:** TBD (games, books and art that shape the feel and look)
**Pillars**
1. **Identity through others.** Every power is a relationship. Mechanics *are* the characters.
2. **Unlimited combos.** Instant form switching that keeps momentum turns five movesets into one huge toolkit.
3. **Weight and impact.** Every hit is felt: hitstop, shake, flashes, knockback into terrain.

---

## 2. Theme & Narrative Frame

Doppler is born blank: no face, no voice, no history. Copying is easy (it can take any body it sees), but a copy is only borrowed. A form of its own comes from *understanding*: listening to someone, spending time with them, seeing the world the way they do.

The four people are the four temperaments:

| Person | Temperament | Essence | What Doppler learns |
|---|---|---|---|
| **Golem** | Phlegmatic | Calm, patient, immovable | Weight, endurance, letting force come to you |
| **Birdie** | Melancholic | Thoughtful, distant, precise | Perspective, distance, careful aim |
| **X** | Choleric | Driven, fierce, forceful | Momentum, aggression, breaking through |
| **Froggy** | Sanguine | Playful, social, impulsive | Connection, improvisation, using others' energy |

Each person gets a short relationship arc (meet → conversations/favours → a trial together → "knowing"). When it completes, Doppler unlocks that form (see [Knowing](gdd/mechanics/knowing.md)). The ending asks what Doppler is when it isn't being anyone else. Its own moves (Interact, Shout, Disguise) carry that theme.

> **Open question:** the Choleric character's name. "X" is a placeholder ([Q1](gdd/decisions.md)).

---

## 3. Core Loop

1. **Explore** a level as Doppler or a known form.
2. **Meet** a character; **get to know** them through interaction.
3. **Unlock** their form, then **use** it in combat and traversal.
4. **Combine** forms to defeat enemies with style and to solve traversal obstacles that need several forms.
5. New areas and new people show up, and the loop repeats with a bigger toolkit.

---

## 4. Controls

| Action | Key |
|---|---|
| Move left / right | A / D |
| Jump | W / Space |
| Crouch / aim down | S |
| Primary move | J |
| Secondary move | I |
| Special move | K |
| Evasion move | L |
| Turn into known character | 1 / 2 / 3 / 4 |
| Return to Doppler | Q, or press the **active** form's number again |

**Attack aim is 4-way.** Attacks go strictly right, left, up or down, never diagonally. A held left/right wins (the way you're moving), so Right + Up attacks straight right. Up (W) or Down (S) on its own aims up or down; no direction attacks the way you face. Every form can attack in all four directions. Exceptions: Flight, Dash, Bash and Golem's Throw use a free 8-direction aim; Golem's Slam always hits in front and only uses the held direction (8-way) for where it sends the target; Stomp keeps its fixed shape.

All bindings are rebindable and persisted through the Settings Kit.

---

## 5. Forms

Switching is instant, keeps velocity and cancels the current move; growing into a larger form needs room. Full rules: [Form switching](gdd/mechanics/form-switching.md).

Doppler's Disguise goes further: it turns into any nearby creature, enemy or person, with all its moves. Full rules: [Disguise](gdd/mechanics/disguise.md).

| Key | Form | Temperament | Movement in short | Moves (Primary / Secondary / Special / Evasion) |
|---|---|---|---|---|
| — | [Doppler](gdd/characters/doppler.md) | Nothing | Fastest walker, fixed-height jump | Interact / Shout / Disguise / Dodge Roll |
| 1 | [Golem](gdd/characters/golem.md) | Phlegmatic | Can't jump, heavy steps, crush landing | Slam / Throw / Rolling Boulder / Stoneskin |
| 2 | [Birdie](gdd/characters/birdie.md) | Melancholic | Air jump | Shot / Grenade / Flight / Dash |
| 3 | [X](gdd/characters/x.md) | Choleric | Float, Headspike | Strike / Stomp / Rage / Mist Form |
| 4 | [Froggy](gdd/characters/froggy.md) | Sanguine | Can't walk, huge jumps, wall & ceiling grab | Grapple / Slime Spit / Trap / Bash |

Each character file has movement, moves (with cooldowns and damage), animation states and the Spine rig.

---

## 6. Combat System

| Topic | Summary | File |
|---|---|---|
| Damage, knockback & terrain | Hits carry a `DamageInfo`; big knockback launches; launched bodies take terrain impact damage (with bonuses) and bowl into others | [knockback-and-terrain.md](gdd/mechanics/knockback-and-terrain.md) |
| Juggling | Lift hits keep airborne enemies up, higher each hit; air moves cancel the player's fall | [juggling.md](gdd/mechanics/juggling.md) |
| Status effects | Stunned, Launched, Juggled, Sticky, Disguise-ignored | [status-effects.md](gdd/mechanics/status-effects.md) |
| Combos | Momentum across forms, switch-cancels, hit-cancels, 1.5 s combo counter | [combo.md](gdd/mechanics/combo.md) |

---

## 7. Enemies (prototype)

| Enemy | Role | Notes |
|---|---|---|
| [Grunt](gdd/enemies/grunt.md) | Melee walker | Patrols, chases, telegraphed swing |
| [Spitter](gdd/enemies/spitter.md) | Ranged | Keeps distance, fires projectiles that can be bashed or parried |
| [Brute](gdd/enemies/brute.md) | Heavy | Large, high poise (resists light knockback), super-armoured slow swing |
| [Wolf](gdd/enemies/wolf.md) | Neutral, lunging melee | Momentum jump; Bite and Tackle hit harder in the air |
| [Giant Fly](gdd/enemies/giant_fly.md) | Neutral, harmless flier | Floats without gravity, dashes away |
| [Guard](gdd/enemies/guard.md) | Neutral, shielded melee | Shield stuns whoever hits it |
| [Archer](gdd/enemies/archer.md) | Neutral, ranged | Fast arrows |
| [Training Dummy](gdd/enemies/training-dummy.md) | Test target | Infinite HP, shows damage/DPS |

Each one can be copied with [Disguise](gdd/mechanics/disguise.md). Shared AI states and feedback: [Enemies overview](gdd/enemies/README.md).

---

## 8. Game Feel

| Effect | Usage |
|---|---|
| **Hitstop / freeze frames** | Scaled by damage; long on heavy hits (Slam, crush, parry) |
| **Screen shake** | Trauma-based, decays; Golem steps, impacts, explosions |
| **Hit flash** | Target flashes white for 1–2 frames |
| **Sprite blink** | During invulnerability frames |
| **Squash & stretch** | Jump, land, attack windups, hits |
| **Slow motion** | Froggy Bash aiming, parry |
| **Particles** | Square bursts: hit sparks, dust, explosions, death pops |
| **Damage numbers** | Floating, size scales with damage |
| **Telegraphs** | Enemies flash orange before attacking |

---

## 9. World Objects

| Object | Role | File |
|---|---|---|
| Terrain Block | Floors, walls, ceilings; terrain impact surface | [block.md](gdd/obstacles/block.md) |
| Breakable Block | Destroyable ceilings/walls/floors, broken by heavy hits | [breakable-block.md](gdd/obstacles/breakable-block.md) |
| Mist Gate | Solid unless Doppler is in Mist Form | [mist-gate.md](gdd/obstacles/mist-gate.md) |
| Crate | Pushable, grapple/bash/throw/explosion target; damages enemies when thrown | [crate.md](gdd/obstacles/crate.md) |
| NPCs | The four people; interacting builds "knowing" | [knowing.md](gdd/mechanics/knowing.md) |

---

## 10. Prototype Scope (this milestone)

- Greybox only: coloured squares for terrain, enemies, Doppler and its forms.
- All five forms with full movesets.
- Three enemy types, four neutral creatures + training dummy.
- A **test zone** with platforms, walls, breakables, mist gate, crates, the four NPCs (interact 3× to learn a form) and an enemy spawner.
- **Debug HUD:** form, state, velocity, cooldowns, combo, enemies, FPS, time scale. Hotkeys:

| Key | Debug action |
|---|---|
| F1 | Toggle HUD |
| F2 | Unlock all forms |
| F4 | Spawn enemy (cycles type) |
| F5 | Toggle auto-spawn |
| F6 | Kill all enemies |
| F7 | God mode |
| F8 | Slow-mo 0.25× |
| F9 | Draw attack hitboxes |
| F10 | Reset player |

**Out of scope:** art, audio, story content, real levels, menus, saving.

---

## 11. Future

- Relationship arcs and dialogue for each person.
- Levels built around multi-form traversal.
- Bosses that test specific form combinations.
- Doppler's own identity arc: does it gain moves of its own by the end?
- Style ranking for combos.

---

## 12. Art Direction & Character Rigs

**Look:** hand-drawn fairy-tale storybook style with a thin, messy, hand-drawn white outline on every character. Doppler is pure shadow with glowing eyes; the four people are painted, textured and colourful. Per-character look, parts, skeleton and animation list live in each [character file](gdd/characters/README.md).

| Character | Rig | Status |
|---|---|---|
| Doppler | `art/spine/doppler/` | Locomotion done; move animations to do |
| Golem | `art/spine/golem/` (v2) | Done except `throw` |
| Birdie | `art/spine/birdie/` | Done |
| X | `art/spine/x/` | Done |
| Froggy | — | Not started |

**Pipeline:** Spine 4.3. Rebuild a character with `tools/spine/build.sh <doppler|golem|...>` (or `all`). Open the `.spine` file in the Spine editor to tweak; edits made in the editor are overwritten by the next script build, so either change the scripts or stop using the script for that asset. Runtime files are in each rig's `export/`, previews in `preview/*.gif`.

**Known limits:** Godot integration (spine-godot runtime vs Godot 4.8 beta) is still to do.

---

## 13. Technical

How the design maps to the Godot project: [Technical overview](gdd/tech/README.md).

| Topic | File |
|---|---|
| Design → code map, folders, autoloads, groups | [architecture.md](gdd/tech/architecture.md) |
| Physics layers, collision matrix | [physics-layers.md](gdd/tech/physics-layers.md) |
| Input actions and bindings | [input-map.md](gdd/tech/input-map.md) |
| `project.godot` choices, editor tips | [project-settings.md](gdd/tech/project-settings.md) |

---

## 14. Reference

- [Glossary](gdd/glossary.md): Launch, Juggle, Poise, Sticky and the rest.
- [Decisions & open questions](gdd/decisions.md)
- [Working on this GDD](gdd/_meta/README.md): Obsidian setup, frontmatter schema, templates.
