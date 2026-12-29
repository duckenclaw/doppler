---
id: dummy
name: Training Dummy
type: enemy
tags: [gdd/enemy]
role: test-target
color: "#BFB38C"
size: [24, 36]
stats:
  max_health: 500         # revives instantly: effectively infinite
  poise: 1.0
  move_speed: 0
  aggro_range: 0
attack: null              # never attacks
flags:
  dummy: true
  knockback_scale: 0.25   # stays roughly in place
  launchable: false
data: src/enemies/dummy.tres
status: prototype
updated: 2026-12-29
---

# Training Dummy

Test target for the prototype. Never moves on its own or attacks, and revives the moment it would die.

- Shows **DPS** (3 s window) and the **last hit** above its head.
- Takes only 25 % knockback and is never Launched, but it can still be lifted and [juggled](../mechanics/juggling.md), which makes it a practice target for air combos.
- Has no moves, so [Disguise](../mechanics/disguise.md) skips it.
- Placed by the test zone's `DummySpawns` markers.

Shared enemy rules: see [Enemies overview](README.md).
