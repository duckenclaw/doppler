---
type: task
status: todo
priority: 2
area: code
updated: 2026-12-12
---

# Save known forms

The player's `known_forms` and NPC talk counts aren't saved, so `form:<id>` [[traits]] and Knowing progress reset on load while Story flags persist.

## Done when
- [ ] the player (or Story) saves and restores `known_forms`
- [ ] NPC `talks` restore from the `talked:<form>` Story flags on load
- [ ] a test covers a save/load round trip
