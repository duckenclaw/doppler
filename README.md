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

## License

All rights reserved: the code, art, characters and story may not be copied, modified, redistributed or reused without permission. See [LICENSE](LICENSE). Third-party addons keep their own licenses.
