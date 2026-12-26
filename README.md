<!-- brand:top -->
![Doppler: Look like anyone. Become who you know.](.github/banner.png)

![Godot 4.8](https://img.shields.io/badge/Godot-4.8-009b4c?labelColor=2e2e2e&logo=godotengine&logoColor=white) ![language GDScript](https://img.shields.io/badge/language-GDScript-009b4c?labelColor=2e2e2e) ![license all rights reserved](https://img.shields.io/badge/license-all%20rights%20reserved-009b4c?labelColor=2e2e2e)

**[Portfolio](https://sen.duckenclaw.eu/portfolio)**
<!-- /brand:top -->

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

<!-- brand:end -->
---

<a href="https://sen.duckenclaw.eu"><img src=".github/duckclaw-icon.png" width="40" alt="DuckenClaw"></a>

Made by [DuckenClaw](https://sen.duckenclaw.eu), game developer and designer. More projects in my [portfolio](https://sen.duckenclaw.eu/portfolio).
<!-- /brand:end -->
