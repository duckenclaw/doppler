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
updated: 2026-11-19
---

# Knowing

Every power is a relationship. Doppler unlocks a form by getting to know that person.

## Prototype
- Each of the four people is an **NPC** in the world. Doppler's [Interact](../characters/doppler.md) talks to the nearest one.
- An NPC with a `timeline` opens a [Dialogue](dialogue.md); one without says its next line in a speech bubble. Either way it counts as a talk.
- After `talks_needed` conversations (3), Doppler **learns** the form: big flash, "Learned *Name* [key]" popup, and the form's number key starts working.
- NPCs can be copied by Disguise (visual only).

## Full game (planned)
Each person gets a short relationship arc: meet → conversations/favours → a trial together → "knowing". When it completes, the form unlocks. The ending asks what Doppler is when it isn't being anyone else.
