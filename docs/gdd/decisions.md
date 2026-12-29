---
id: decisions
name: Decisions & Open Questions
type: reference
tags: [gdd/reference]
aliases: [Decision log, Open questions]
updated: 2026-12-29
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
| Q6 | Which disguise groups are there, and who is in them? | Guards and wolves exist now. Should Archers count as guards? Until this is settled each enemy is its own group, and copying a person fools no one. |
| Q7 | Should simple enemies have the 30 s cooldown too? | Every creature uses the default for now; see [Disguise](mechanics/disguise.md). |
| Q8 | Which enemies can jump? | Only the Wolf. Grunt, Spitter and Brute don't, so their copies can't either. |
| Q9 | What keeps [Knowing](mechanics/knowing.md) worth it now that Disguise can copy an unknown person's moves? | Today: known forms work anywhere, with no cooldown. |
| Q10 | Do neutral creatures defend their group? | Today only the one that was hit fights back. |

## Decisions

| Date | Decision | Why |
|---|---|---|
| 2026-12-29 | Enemies use A* on Godot's built-in `AStar2D`, over floors sampled from the level | No add-on to keep up to date, and levels need no navigation setup; Godot's navigation meshes are made for top-down games and know no gravity or jumps |
| 2026-12-29 | Disguise copies a creature's full kit (moves, movement, jump), not just its look; forms and enemies share one data format and one `become()` function | Every creature in the game is a possible moveset, and a new enemy needs no player code; see [Disguise](mechanics/disguise.md) |
| 2026-12-12 | Dialogue uses Dialogic 2 as a submodule (`third_party/dialogic`, symlinked into `addons/`); traits are save flags in a `Story` autoload | Proven editor + timeline format; the repo root of Dialogic is a whole project so it can't be submoduled straight into `addons/`. Traits as plain flags keep quests, dialogue and saves decoupled; see [Traits](mechanics/traits.md) |
| 2026-11-19 | Attacks are shape queries, not hitbox Areas; physics layers 4/5 freed | Simpler timing, one frame per hit; see [Physics layers](tech/physics-layers.md) |
| 2026-11-19 | GDD split into one file per character/enemy/obstacle/mechanic with frontmatter numbers | Easier to edit, diff and query (Obsidian Bases) |
| — | Attacks aim 4-way; Flight, Dash, Bash, Throw use 8-way | Readable combat; see [Controls](../GDD.md#4-controls) |
| — | Form switching keeps velocity and cancels the current move | Core of the combo system; see [Form switching](mechanics/form-switching.md) |
