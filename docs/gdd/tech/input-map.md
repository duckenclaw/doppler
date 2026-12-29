---
id: input-map
name: Input Map
type: tech
category: input
tags: [gdd/tech]
aliases: [Controls (technical), Key bindings]
source: src/globals/game_settings.gd
status: prototype
updated: 2026-12-29
---

# Input Map

The design view of the controls is in the [hub](../../GDD.md#4-controls). This page is the engine view.

## Actions

| Action | Default keys | Used by |
|---|---|---|
| `left` / `right` | A, ← / D, → | Movement, 4-way aim |
| `up` | W, ↑ | Aim up |
| `jump` | Space, W | Jump, air jump, Float, wall/ceiling kick-off |
| `crouch` | S, ↓ | Aim down, drop from walls/ceilings |
| `primary` | J | Slot 1 move |
| `secondary` | I | Slot 2 move |
| `special` | K | Slot 3 move |
| `evasion` | L | Slot 4 move |
| `form_1` … `form_4` | 1 – 4 | [Form switching](../mechanics/form-switching.md) |
| `revert` | Q | Back to Doppler's own body |
| `pause` | Esc | Not rebindable |

Keys are **physical** keycodes, so the layout stays in the same place on AZERTY/QWERTZ.

## Where the bindings come from
1. `GameSettings.DEFAULT_BINDINGS` ([game_settings.gd](../../../src/globals/game_settings.gd)) is the source of truth.
2. `tools/sync_project_settings.gd` copies it into `project.godot` `[input]`, so the actions show up in **Project Settings → Input Map** and in autocomplete. Re-run it after changing the defaults:
   ```bash
   godot --headless --path . --script tools/sync_project_settings.gd
   ```
3. At startup `provision_default_actions()` adds any action that's still missing (headless tests rely on this).
4. The Settings Kit loads the player's saved rebinds for the `REBINDABLE` actions on top.

Jump and the four move buttons are **buffered** in `DopplerPlayer._input()`, so a press slightly before a move is ready still counts.

## Debug keys

Hardcoded in [debug_hud.gd](../../../src/ui/debug_hud.gd) (F1, F2, F4–F10) and the core addon overlay (F3, or a `debug_toggle` action if one exists). They're not input actions on purpose: they can't clash with rebinds and are stripped with the HUD.

## Gamepad

`TBD`. No joypad events yet. When added, put them in `DEFAULT_BINDINGS` (as `InputEventJoypadButton`/`Motion`) so both the sync script and the rebind UI see them.
