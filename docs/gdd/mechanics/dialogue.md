---
id: dialogue
name: Dialogue
type: mechanic
tags: [gdd/mechanic]
category: narrative
params:
  panel_width: 420        # px, vertical window on the right edge
  max_choices: 6
code: [src/dialogue/dialogue_runner.gd, src/dialogue/layout/vertical_layer.gd, src/dialogue/layout/lockable_choice_button.gd, src/dialogue/dialogue_actor.gd, src/dialogue/extensions/actor/event_actor.gd, src/dialogue/block_portrait.gd, src/ui/speech_bubble.gd, src/world/npc.gd, src/world/dialogue_zone.gd]
status: prototype
updated: 2026-12-12
---

# Dialogue

Conversations are how Doppler gets to know people ([Knowing](knowing.md)), so they carry the story: what Doppler says is remembered as [Traits](traits.md) and changes later conversations.

Built on [Dialogic 2](https://github.com/dialogic-godot/dialogic) (submodule in `third_party/dialogic`, symlinked to `addons/dialogic`). Timelines (`.dtl`) live in `dialogue/timelines/`, characters (`.dch`) in `dialogue/characters/`.

## Rules
- **Interact with an NPC that has a `timeline`** → the dialogue window opens. The player is frozen until it closes; the world keeps running. A finished conversation counts as one talk toward Knowing and sets `talked:<form>` (so timelines can branch on it).
- **NPC without a timeline** → its next line from `lines` pops up in a speech bubble over its head.
- **Dialogue zones** (`DialogueZone`, an Area2D) start a timeline when the player walks in. Once-only by default (recorded as `zone:<id>`); can require or be blocked by a trait.
- **Window**: tall panel on the right edge — portrait (speaker), name, text, replies. Advance with Enter / Space / J or a click.
- **Replies**: a reply with a failed condition and `[else="disable"]` stays visible, dimmed and marked `[locked]`. Use `[else="hide"]` for replies the player shouldn't know about.
- **Actors**: a `DialogueActor` child on any world character lets a line move it or play an animation, once or looping, through the **Actor** event. Loops stop when the timeline ends.

## Writing timelines

```
birdie (happy): You're new. You don't have a shape yet, do you?
[actor id="birdie" action="play" animation="hop" loop="true"]
- I'm whatever I'm looking at.
	do Story.set_flag("birdie_mirror")
- Show her how heavy you can be. | [if Story.has_trait("form:golem")] [else="disable"]
	birdie (sad): ...Stone.
[actor id="birdie" action="stop"]
if Story.get_flag("talked:birdie", 0) >= 2:
	birdie: Back again.
```

| Actor action | Parameters |
|---|---|
| `play` | `animation` (AnimationPlayer / AnimatedSprite2D name, or built-in `hop`, `shake`, `nod`, `sway`), `loop`, `wait` |
| `move` | `to` (node name in the level, e.g. a Marker2D) and/or `by` (offset), `duration`, `wait` |
| `face` | `dir` = 1 or -1 |
| `stop` | — |

Portrait names: `neutral` (default), `happy`, `sad`, `angry`. Placeholder portraits draw the character's coloured block (`src/dialogue/block_portrait.tscn`).

## Tuning

| Parameter | Value | Effect |
|---|---|---|
| `panel_width` | 420 | Width of the dialogue window |
| `portrait_height` | 260 | Portrait frame height |
| `text_size` / `choice_size` | 22 / 20 | Font sizes |
| Bubble `MAX_WIDTH` | 140 | Longer lines wrap |

## Open questions
- Real portraits and bubble art.
- Should enemies pause during dialogue (currently only the player freezes)?
