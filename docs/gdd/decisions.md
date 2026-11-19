---
id: decisions
name: Decisions & Open Questions
type: reference
tags: [gdd/reference]
aliases: [Decision log, Open questions]
updated: 2026-11-19
---

# Decisions & Open Questions

Newest first. When a question is settled, move it to *Decisions* with the date and the reason.

## Open questions

| # | Question | Notes |
|---|---|---|
| Q1 | What is the Choleric character's real name? | "X" is a placeholder. |
| Q2 | Does Doppler gain moves of its own by the end? | See [Future](../GDD.md#11-future). |
| Q3 | Target platforms beyond desktop? | GL Compatibility keeps web/mobile open. |
| Q4 | Gamepad layout | No joypad bindings yet; see [Input map](tech/input-map.md#gamepad). |
| Q5 | Spine runtime on Godot 4.8 | spine-godot vs the 4.8 beta is untested. |

## Decisions

| Date | Decision | Why |
|---|---|---|
| 2026-11-19 | Attacks are shape queries, not hitbox Areas; physics layers 4/5 freed | Simpler timing, one frame per hit; see [Physics layers](tech/physics-layers.md) |
| 2026-11-19 | GDD split into one file per character/enemy/obstacle/mechanic with frontmatter numbers | Easier to edit, diff and query (Obsidian Bases) |
| — | Attacks aim 4-way; Flight, Dash, Bash, Throw use 8-way | Readable combat; see [Controls](../GDD.md#4-controls) |
| — | Form switching keeps velocity and cancels the current move | Core of the combo system; see [Form switching](mechanics/form-switching.md) |
