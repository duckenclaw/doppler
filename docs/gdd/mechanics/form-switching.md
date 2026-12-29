---
id: form-switching
name: Form Switching
type: mechanic
tags: [gdd/mechanic]
category: core
params:
  switch_cooldown: 0.15   # seconds
  keeps_velocity: true
  cancels_current_move: true
keys: {golem: 1, birdie: 2, x: 3, froggy: 4, doppler: "active form's key again"}
code: src/player/doppler_player.gd
status: prototype
updated: 2026-12-29
---

# Form Switching

Doppler can become any form it [knows](knowing.md), instantly and mid-air. This is the heart of the combo system.

## Rules
- **Instant**, with a 0.15 s cooldown.
- **Keeps velocity:** fly fast as Birdie, switch to Golem mid-air, and crush-land at speed.
- **Cancels the current move**, so every move can link into any other form's move.
- Press 1–4 to become Golem, Birdie, X or Froggy; press the **active** form's number again to return to Doppler.
- Each form has its own collision size, gravity, speed and jump rules (see [characters](../characters/README.md)).
- **Growing needs room:** switching into a larger form is blocked if there isn't space above, with a red flash and a "no room" popup.
- **Q** returns to Doppler from any body.
- Unknown forms can't be chosen ("I don't know them yet"), but [Disguise](disguise.md) can copy their person. Both go through the same `become()` function.
