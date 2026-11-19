---
id: combo
name: Combos
type: mechanic
tags: [gdd/mechanic]
category: combat
params:
  combo_window: 1.5       # seconds without a hit before the counter resets
  hit_cancel: true        # a move that has hit can be cancelled into another
code: [src/autoload/juice.gd, src/player/states/ability_state.gd]
status: prototype
updated: 2026-11-19
---

# Combos

## Philosophy
- **Momentum carries across forms** (see [Form switching](form-switching.md)). For example, fly fast as Birdie, switch to Golem mid-air, and crush-land at speed.
- **Form switching cancels moves**, so every move can link into any other form's move.
- **Hit-confirm cancels:** once a move has hit, its recovery can be cancelled into another move.
- **Terrain and statuses are combo glue.** Slam an enemy into a wall, grapple it back, bash it into a sticky group, then rolling-boulder through all of them.
- **Air combos:** keep enemies up with [Juggling](juggling.md).

## Combo counter
Counts player hits landed without a 1.5 s gap. Hitting blocks doesn't count. Resets when Doppler dies.

## Future
Style ranking for combos.
