---
id: knowing
name: Knowing (learning forms)
type: mechanic
tags: [gdd/mechanic]
category: progression
params:
  talks_needed: 3         # per NPC in the prototype
npcs: [golem, birdie, x, froggy]
code: [src/world/npc.gd, src/forms/abilities/interact.gd]
status: prototype
updated: 2026-12-29
---

# Knowing

Every power is a relationship. Doppler unlocks a form by getting to know that person. [Disguise](disguise.md) can borrow the same body earlier, but only near that person and with a cooldown; a known form is there at any time.

## Prototype
- Each of the four people is an **NPC** in the world. Doppler's [Interact](../characters/doppler.md) talks to the nearest one.
- An NPC with a `timeline` opens a [Dialogue](dialogue.md); one without says its next line in a speech bubble. Either way it counts as a talk.
- After `talks_needed` conversations (3), Doppler **learns** the form: big flash, "Learned *Name* [key]" popup, and the form's number key starts working.
- NPCs can be copied by Disguise with all their moves, before or after learning. Copying doesn't count as a talk.

## Full game (planned)
Each person gets a short relationship arc: meet → conversations/favours → a trial together → "knowing". When it completes, the form unlocks. The ending asks what Doppler is when it isn't being anyone else.
