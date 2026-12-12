---
id: traits
name: Traits (story flags)
type: mechanic
tags: [gdd/mechanic]
category: narrative
params:
  prefixes: [form, zone, talked]
code: [src/autoload/story.gd]
status: prototype
updated: 2026-12-12
---

# Traits

Traits are rewards for how Doppler finished something, not stats: spare the grunt, back off from X, show Birdie the Golem form. Each one is a flag in the save. Dialogue replies check them, so the story remembers the shape Doppler took.

## Rules
- The `Story` autoload holds every flag (`id -> value`, usually `true`) and is saved and loaded with the game (`SaveManager`, group `saveable`).
- Set from dialogue: `do Story.set_flag("spared_grunt")`. From code: `Story.set_flag(&"spared_grunt")`.
- Check: `Story.has_trait(id)`; in a reply: `- Text | [if Story.has_trait("spared_grunt")] [else="disable"]`.
- Built-in kinds:

| Id | True when |
|---|---|
| `form:<id>` | Doppler knows that form (golem, birdie, x, froggy) |
| `zone:<id>` | That once-only dialogue zone has played |
| `talked:<form>` | Number of finished talks with that person (use `Story.get_flag`) |

- Naming: `snake_case`, past tense for decisions (`spared_grunt`), noun for milestones (`birdie_trial_done`).

## Open questions
- Learned forms aren't saved yet, so `form:<id>` traits reset on load until the player saves known forms.
- Should some traits be visible to the player (a journal)?
