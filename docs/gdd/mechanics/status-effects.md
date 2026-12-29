---
id: status-effects
name: Status Effects
type: mechanic
tags: [gdd/mechanic]
category: combat
effects:
  - {id: stunned, source: "most hits, Shout (1 s)", effect: "no AI control"}
  - {id: launched, source: "big knockback, launch hits", effect: "ballistic flight, terrain impact damage"}
  - {id: juggled, source: "lift hits while airborne", effect: "half gravity, rising lift per hit"}
  - {id: sticky, source: "Froggy's Slime Spit (6 s)", effect: "spreads on contact, links enemies, x1.5 terrain damage"}
  - {id: disguise-ignored, source: "Doppler's Disguise", effect: "enemies of the copied group don't aggro"}
code: src/enemies/enemy.gd
status: prototype
updated: 2026-12-29
---

# Status Effects

| Status | Applied by | Effect |
|---|---|---|
| **Stunned** | Most hits (hit stun), Shout (1 s), Stoneskin parry, [Guard's Shield](../enemies/guard.md) (1 s, also stuns Doppler) | No AI control until it runs out and the enemy is on the floor |
| **Launched** | Knockback above the launch speed, launch-flagged hits | Ballistic flight; [terrain impact](knockback-and-terrain.md) damage and bowling |
| **Juggled** | Lift hits on an airborne enemy | Half gravity; each further airborne hit lifts higher; resets on landing (see [Juggling](juggling.md)) |
| **Sticky** | [Froggy's Slime Spit](../characters/froggy.md) | Lasts 6 s; spreads to enemies it touches and links them with a spring (flinging one drags the others); ×1.5 terrain damage; green overlay |
| **Disguise-ignored** | [Doppler's Disguise](disguise.md) | Enemies of the copied group don't aggro until Doppler attacks or is hit; Mist Form doesn't count |
