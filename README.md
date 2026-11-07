# Doppler

A 2D action platformer about a newborn being of true nothingness who can look like
anyone it sees, but can only *become* the people it truly knows. Built in **Godot 4**
on [sidescroller-godot-template](https://github.com/duckenclaw/sidescroller-godot-template)
and the shared godot-game-kit addons.

See **[docs/GDD.md](docs/GDD.md)** for the design.

## Run

```bash
git clone --recurse-submodules https://github.com/duckenclaw/doppler
```

Open in Godot 4.4+ and press F5. The game opens in the greybox **test zone**.

## Controls

| Action | Key |
|---|---|
| Move | A / D |
| Jump | W / Space |
| Crouch / aim down | S |
| Primary / Secondary / Special / Evasion | J / I / K / L |
| Become known character | 1 / 2 / 3 / 4 (press again to return to Doppler) |

Debug: F1 HUD · F2 unlock all forms · F4 spawn enemy · F5 auto-spawn · F6 kill all ·
F7 god mode · F8 slow-mo · F9 hitboxes · F10 reset player.

## Tests

```bash
godot --headless --path . --script tests/test_doppler.gd
```

## Art: Doppler head (Spine)

`assets/spine/doppler_head/` holds a Spine 4.3 rig of Doppler's head, built from a
Higgsfield-generated illustration (`source/master.png`, based on `source/concept.jpg`):

- `doppler_head.spine-json` + `doppler_head.atlas` + `doppler_head.png`: skeleton
  with bones for torso, neck, head, two hair curls, tufts and both eyes (additive
  glow slots). Animations: `idle` (breathing, head sway, hair follow-through, eye
  glow pulse) and `boil` (hand-drawn line jitter; play on track 1 over `idle`).
- `parts/`: per-bone images and their boil variants. `preview/`: GIF and strip.
- Rebuild everything from the master image:

  ```bash
  python3 tools/spine/build_doppler_head.py
  ```

Godot playback uses the official **spine-godot GDExtension** (Spine runtime 4.3,
built for Godot 4.7.2) in `bin/`. Open `src/ui/doppler_head_preview.tscn` to see it.
The Spine Runtimes license requires a Spine Editor license for shipped products.
