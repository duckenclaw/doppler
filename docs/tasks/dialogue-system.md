---
type: task
status: done
priority: 2
area: art
updated: 2026-12-12
---

# Dialogue system

A text-based dialogue system using [Dialogic](https://github.com/dialogic-godot/dialogic) with a vertical text window, character portraits and "[[Trait Checks]]", along with multiple choices and player flag saving to change story consequences.

Implemented: see [[dialogue]] and [[traits]]. Demo in the test zone: Birdie (timeline), Froggy/Golem/X (bubbles), the X field zone. Follow-ups: [[dialogue-portraits-art]], [[save-known-forms]], [[npc-dialogue-writing]].

## Done when
- [x] interacting with a character that has dialogue enters the dialog UI
- [x] interacting with a character that has no dialogue shows his a prepared reply above his head in a text bubble
- [x] walking into a specific prepared zone starts dialogue
- [x] I am able to configure animations for 2d characters in a dialogue scene by making them move or play specific animations in a loop on certain dialogue lines
- [x] the player can correctly choose dialogue replies, ones that he doesn't have "[[Traits]]" for are locked
- [x] choosing some options adds a flag to the save which can then be checked by other dialogues
