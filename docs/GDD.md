# Doppler — Game Design Document

*Working draft · v0.2 · 2026-11-19*

---

## 1. Pitch

**Doppler** is a 2D action platformer about a newborn being made of *true nothingness*. Because it is nothing, it can look like anyone it sees. But it can only *become* someone (use their strength, their movement, their way of fighting) once it truly knows them.

Over the course of the game Doppler meets four people, each embodying one of the classical temperaments. Getting to know each one unlocks that person as a form. Doppler can switch between forms instantly and mid-air, and chaining one person's abilities into another's gives the player stylish, open-ended combos. Through these borrowed selves Doppler slowly works out who *it* is.

**Genre:** 2D action platformer / character-switch brawler
**Engine:** Godot 4 (GL Compatibility), built on `sidescroller-godot-template` + shared game kits
**Pillars**
1. **Identity through others.** Every power is a relationship. Mechanics *are* the characters.
2. **Unlimited combos.** Instant form switching that keeps momentum turns five movesets into one huge toolkit.
3. **Weight and impact.** Every hit is felt: hitstop, shake, flashes, knockback into terrain.

---

## 2. Theme & Narrative Frame

Doppler is born blank: no face, no voice, no history. Looking is free (it can wear any outward appearance immediately), but appearance is hollow. Real ability comes from *understanding*: listening to someone, spending time with them, seeing the world the way they do.

The four people are the four temperaments:

| Person | Temperament | Essence | What Doppler learns |
|---|---|---|---|
| **Golem** | Phlegmatic | Calm, patient, immovable | Weight, endurance, letting force come to you |
| **Birdie** | Melancholic | Thoughtful, distant, precise | Perspective, distance, careful aim |
| **X** | Choleric | Driven, fierce, forceful | Momentum, aggression, breaking through |
| **Froggy** | Sanguine | Playful, social, impulsive | Connection, improvisation, using others' energy |

Each person gets a short relationship arc (meet → conversations/favours → a trial together → "knowing"). When it completes, Doppler unlocks that form. The ending asks what Doppler is when it isn't being anyone else. Its own moves (Interact, Shout, Disguise) carry that theme.

> **Open question:** the Choleric character's name. "X" is a placeholder.

---

## 3. Core Loop

1. **Explore** a level as Doppler or a known form.
2. **Meet** a character; **get to know** them through interaction.
3. **Unlock** their form, then **use** it in combat and traversal.
4. **Combine** forms to defeat enemies with style and to solve traversal obstacles that need several forms.
5. New areas and new people show up, and the loop repeats with a bigger toolkit.

---

## 4. Controls

| Action | Key |
|---|---|
| Move left / right | A / D |
| Jump | W / Space |
| Crouch / aim down | S |
| Primary move | J |
| Secondary move | I |
| Special move | K |
| Evasion move | L |
| Turn into known character | 1 / 2 / 3 / 4 |

**Attack aim is 4-way.** Attacks go strictly right, left, up or down, never diagonally. A held left/right wins (the way you're moving), so Right + Up attacks straight right. Up (W) or Down (S) on its own aims up or down; no direction attacks the way you face. Every form can attack in all four directions. Exceptions: Flight, Dash, Bash and Golem's Throw use a free 8-direction aim; Golem's Slam always hits in front and only uses the held direction (8-way) for where it sends the target; Stomp keeps its fixed shape.
| Return to Doppler | press the **active** form's number again |

All bindings are rebindable and persisted through the Settings Kit.

---

## 5. Forms

Shared rules for all forms:
- **Switching is instant**, has a 0.15 s cooldown, and **keeps velocity**. Switching cancels the current move, which is the main combo tool.
- Growing into a larger form is blocked if there isn't room (red flash feedback).
- Each form has its own collision size, gravity, speed and jump rules.

### 5.1 Doppler (base form)
The most basic movement in the game, and the fastest walker.
- **Movement:** fastest walk speed of all forms; medium jump with **fixed height** (no variable jump); no air tricks.
- **Primary: Interact.** Talk to NPCs and use objects. This is how Doppler gets to know people.
- **Secondary: Shout.** A cone that pushes and briefly stuns. No damage.
- **Special: Turn into nearest NPC.** Copies the look (colour and size) of the nearest person or enemy. Only the *visual* changes. Used as a disguise: enemies of the copied type ignore Doppler until it attacks.
- **Evasion: Slow dodge roll.** Long, slow roll with invulnerability frames.

### 5.2 Golem (Phlegmatic)
- **Movement:** can't jump; very slow, heavy steps that shake the screen. Falling onto anyone deals damage and throws them away (crush landing).
- **Primary: Slam.** Slow slam that throws opponents away. Extra damage if the opponent then hits terrain. The hit **always lands in front of Golem**; the held direction (8-way) only sets the **force direction** applied to whatever it hits: none or Left/Right sends it away (with a little lift), Up launches it straight up, Down spikes it into the ground, diagonals send it at an angle.
- **Secondary: Throw.** Near an enemy, movable object, trap or projectile: hold to slow time and aim on the **same 8-direction wheel as Froggy's Bash**; release to hurl the target that way. Unlike Bash, only the target moves; Golem stays put. Thrown enemies get ×2 terrain damage. (Replaces the old Uppercut.)
- **Special: Rolling Boulder.** Turns into a ball. Left/right add force; very high max speed. Damages everyone below; above speed **X** it damages anyone it touches.
- **Evasion: Stoneskin.** Parry window. A strike landing in it is reflected back at the attacker.

### 5.3 Birdie (Melancholic)
- **Movement:** jump + **air jump**.
- **Primary: Shot.** Fast projectile.
- **Secondary: Grenade.** A ball that rolls and bounces, exploding after 3 s.
- **Special: Flight.** Fast free movement in any direction that damages enemies on contact. Hitting terrain damages and stuns Birdie.
- **Evasion: Dash.** 1 s recharge, and only available again after landing. Enemies Birdie dashes through take light damage and are **popped into the air** (a juggle starter, see 6.5); enemies already airborne get the juggle lift.
- Projectiles fly purely along their aim: Shot and Grenade never inherit Birdie's momentum, so a shot or toss while moving still goes straight right/left/up/down.

### 5.4 X (Choleric)
- **Movement:** normal jump. **Float:** hold jump while falling to slow the descent. **Headspike:** hitting something overhead while rising damages enemies and breaks blocks.
- **Primary: Strike.** Quick strike that pushes both X and the enemy apart.
- **Secondary: Stomp.** Downward force that damages everyone below and around the impact.
- **Special: Rage.** For a short time: more damage, faster attacks, faster movement.
- **Evasion: Mist Form.** Invincible mist. Can't attack; passes through mist gates.

### 5.5 Froggy (Sanguine)
- **Movement:** **can't walk.** Moves only by jumping, but jumps very high, has strong air control, and gravity halves near the top of the jump. **Wall & Ceiling Grab:** sticks to walls and to ceilings she jumps or grapples into. On a ceiling she hangs upside down; jump kicks off downward (toward a held Left/Right), Down drops.
- **Primary: Grapple.** Fires a line (4-way aim) with a generous catch radius around the hook, so it doesn't need a pixel-perfect line. An enemy, movable object or **one of Froggy's own Traps** it catches is pinned in place where it was caught, not pulled in. Press a direction (A/D/W/S) to throw it that way; after 2.5 s, or if Froggy drifts too far, it's let go unthrown. A Trap sitting at Froggy's position is caught instantly, so *Trap → Grapple → direction* throws a bomb. If the line hits a wall or ceiling, it pulls Froggy there and she clings to it.
- **Secondary: Slime Spit.** Makes enemies **Sticky**. Sticky spreads to enemies they touch and locks them together. Sticky enemies take extra terrain damage.
- **Special: Trap.** Leaves a ball **at Froggy's position** that floats in place (gently bobbing) and explodes near enemies, throwing them away. Max 3; placing a 4th detonates the oldest. It has a wide trigger radius. Grapple, Bash and Golem's Throw can **throw** a trap: it flies straight, explodes on the first enemy or wall it reaches, and if it reaches neither it stops and floats there again. A trap held by the Grapple doesn't go off.
- **Evasion: Bash.** Near an enemy, projectile or special object: hold to slow time and aim; release to launch Froggy one way and the target the other.

---

## 6. Combat System

### 6.1 Damage & health
Every damageable entity uses the shared `Health` component. Hits carry a `DamageInfo`: amount, knockback vector, stun, hitstop, shake, launch flag, terrain bonus and source.

### 6.2 Knockback, launch & terrain impact
- Knockback above a threshold puts the target in a **Launched** state.
- A launched body that hits terrain takes **impact damage** that scales with impact speed, then bounces.
- **Terrain bonus** multiplies impact damage (Golem's Slam ×2, Sticky ×1.5).
- Launched enemies that hit other enemies damage both ("bowling").

### 6.3 Status effects
| Status | Effect |
|---|---|
| Stunned | No AI control |
| Juggled | Lifted by a directional hit while airborne; half gravity; each further airborne hit lifts higher; resets on landing |
| Launched | Ballistic flight; terrain impact damage |
| Sticky | Spreads on contact; links enemies with a spring; ×1.5 terrain damage |
| Disguise-ignored | Enemies of the copied type don't aggro |

### 6.4 Combo philosophy
- **Momentum carries across forms.** For example, fly fast as Birdie, switch to Golem mid-air, and crush-land at speed.
- **Form switching cancels moves**, so every move can link into any other form's move.
- **Terrain and statuses are combo glue.** Slam an enemy into a wall, grapple it back, bash it into a sticky group, then rolling-boulder through all of them.
- A **combo counter** rewards hits landed without a 1.5 s gap.

### 6.5 Juggling
Air combos in the spirit of Devil May Cry: enemies can be kept in the air for long strings of hits.
- **Directional attacks lift airborne enemies.** Damaging directional hits (Strike, Slam, Shot, Flight contact, Birdie's Dash) carry a *lift*. It only applies to an enemy that is **already in the air**: its fall is cancelled and it is sent upward. An enemy standing on the ground just takes the hit's normal knockback. Getting it airborne is the job of launchers: Slam, Throw, explosions, Birdie's Dash and up-aimed attacks.
- **Each airborne hit lifts higher.** Every hit that lands before the enemy touches the ground adds a bit more lift (up to 8 steps), so the downward momentum keeps getting reset and the combo can continue. A "juggle N" counter pops over the enemy from the 2nd airborne hit.
- **Juggled enemies stay in reach.** Sideways knockback is damped on an airborne lift hit (launchers like Slam and throws are exempt), and juggled enemies fall at half gravity until they land.
- Landing resets the enemy's juggle count. Heavier enemies (high poise, e.g. Brute) get less lift.
- **The player hangs too.** Starting a damaging move in the air cancels the player's fall, and melee swings fall slowly until the hit comes out. Moves **aimed up** also push the player upward so they can follow a launched enemy. This works for up to 6 moves per airtime (reset on touching ground or clinging to a wall/ceiling), so it can't be used to hover forever. Movement moves that set their own velocity (Flight, Stomp, Rolling Boulder, Dash, Bash) are not affected.

---

## 7. Enemies (prototype)

| Enemy | Role | Notes |
|---|---|---|
| **Grunt** | Melee walker | Patrols, chases, telegraphed swing |
| **Spitter** | Ranged | Keeps distance, fires projectiles that can be bashed or parried |
| **Brute** | Heavy | Large, high poise (resists light knockback), slow big swing |
| **Training Dummy** | Test target | Infinite HP, shows damage/DPS |

All enemies use colour-flash on hit, i-frame blink, telegraph flash before attacking, and a death "pop" (freeze frame, burst, shrink).

---

## 8. Game Feel

| Effect | Usage |
|---|---|
| **Hitstop / freeze frames** | Scaled by damage; long on heavy hits (Slam, crush, parry) |
| **Screen shake** | Trauma-based, decays; Golem steps, impacts, explosions |
| **Hit flash** | Target flashes white for 1–2 frames |
| **Sprite blink** | During invulnerability frames |
| **Squash & stretch** | Jump, land, attack windups, hits |
| **Slow motion** | Froggy Bash aiming, parry |
| **Particles** | Square bursts: hit sparks, dust, explosions, death pops |
| **Damage numbers** | Floating, size scales with damage |
| **Telegraphs** | Enemies flash orange before attacking |

---

## 9. World Objects

- **Breakable blocks:** broken by Headspike, Slam, Boulder and explosions.
- **Mist gates:** solid unless Doppler is in Mist Form.
- **Movable crates:** grapple, bash, throw and explosion targets; damage enemies when thrown.
- **NPCs:** the four people; interacting builds "knowing".

---

## 10. Prototype Scope (this milestone)

- Greybox only: coloured squares for terrain, enemies, Doppler and its forms.
- All five forms with full movesets.
- Three enemy types + training dummy.
- A **test zone** with platforms, walls, breakables, mist gate, crates, the four NPCs (interact 3× to learn a form) and an enemy spawner.
- **Debug HUD:** form, state, velocity, cooldowns, combo, enemies, FPS, time scale. Hotkeys:

| Key | Debug action |
|---|---|
| F1 | Toggle HUD |
| F2 | Unlock all forms |
| F4 | Spawn enemy (cycles type) |
| F5 | Toggle auto-spawn |
| F6 | Kill all enemies |
| F7 | God mode |
| F8 | Slow-mo 0.25× |
| F9 | Draw attack hitboxes |
| F10 | Reset player |

**Out of scope:** art, audio, story content, real levels, menus, saving.

---

## 11. Future

- Relationship arcs and dialogue for each person.
- Levels built around multi-form traversal.
- Bosses that test specific form combinations.
- Doppler's own identity arc: does it gain moves of its own by the end?
- Style ranking for combos.

---

## 12. Art Direction & Character Rig

**Look:** Doppler is pure shadow, an inky black/charcoal silhouette with scratchy dry-brush hatching. A **thin, messy, hand-drawn white outline** wobbles off the edge with gaps and a second sketchy re-trace. The **eyes glow**: a hot white core plus a soft additive halo, the only light on the body. The reference drawing is `art/spine/doppler/source/reference_head.png`.

**Spine rig** (`art/spine/doppler/`, Spine 4.3):

| Item | Detail |
|---|---|
| Parts | head (with curled hair tufts), neck, torso, pelvis, upper arm, forearm, hand, thigh, shin, foot; procedural eye core, eye glow, closed eye |
| Source art | one generated parts sheet (`source/parts_sheet.png`, ElevenLabs gpt-image-2) cut and styled by `tools/spine/build_parts.py` |
| Skeleton | 21 bones, 20 slots; back-side limbs reuse the front art tinted darker; eye glows use additive blending |
| Constraints | two-bone IK on both legs (foot targets), knees bend forward |
| Animations | `idle` (breathing, eye pulse, blink), `walk`, `jump`, `fall`, `land` |
| Runtime files | `export/doppler.json`, `doppler.atlas`, `doppler.png` |
| Previews | `preview/*.gif` |

Rebuild a character with `tools/spine/build.sh <doppler|golem>` (or `all`). Open `art/spine/doppler/doppler.spine` in the Spine editor to tweak. Edits made in the editor are overwritten by the next script build, so either change the scripts or stop using the script for that asset.

**Known limits:** the hair tufts are baked into the head image, so they don't sway on their own. Godot integration (spine-godot runtime vs Godot 4.8 beta) is still to do.

### Golem rig (`art/spine/golem/`, v2)

| Item | Detail |
|---|---|
| Look | Hand-drawn fairy-tale storybook style: chunky painted grey-brown boulders, lush moss, grass tufts and tiny wildflowers growing on the top surfaces; yellow glowing eyes; same messy white outline as Doppler |
| Body plan | Blocky head sunk low into the chest (no neck) with a hinged jaw, two huge mossy boulder shoulder pads, chest + belly + small pelvis, long segmented arms that bow outward with giant fists planted on the ground, short thin splayed legs; about 1.4× Doppler's height and 5× his width (root scale 1.5) |
| Parts | head, jaw, chest, belly, pelvis, shoulder, upper arm, forearm, fist, thigh, shin, foot, ball, dust (no outline, with flying leaves) |
| Skeleton | 27 bones, 24 slots; leg IK; arms hang from the shoulder pads; hidden `ball` slot and four `dust` puffs for the transform |
| Animations | `idle` (breathing, jaw grumble), `walk` (heavy waddle, fists swing), `slam` (fists overhead, smash), `uppercut` (left over from the old secondary; a `throw` animation for the new Throw move is still to do), `roar` (jaw gape), `to_ball` (crouch and hug the knees, dust burst, swap to the ball), `ball_roll` (loop), `from_ball` |
| History | v1 (plain dark stone, boulder torso) takes are kept in `source/takes/v1/` |

### Birdie rig (`art/spine/birdie/`)

| Item | Detail |
|---|---|
| Look | Same fairy-tale storybook style as the Golem: a small, slightly hunched bird-folk with dusty powder-blue feathers, cream chest, drooping crest, sad half-lidded eyes and a faded mustard knitted scarf; messy white outline |
| Body plan | Round body, head, tail fan, trailing scarf end, wings (upper wing + fingered wing tip) in place of arms, thin bird legs whose joint bends backwards; about 0.7× Doppler's height (root scale 0.85) |
| Parts | head, body, tail, scarf, upper wing, wing tip, thigh, shin, foot, plus projectile sprites `feather` (Shot) and `bomb` (Grenade seed pod) |
| Skeleton | 19 bones, 15 slots; leg IK (backward-bending); a `held` slot on the near wing tip shows the bomb / feather until release |
| Animations | `idle` (melancholy droop), `walk` (quick steps, head bob), `jump`, `double_jump` (wing beat), `fall`, `land`, `shot` (feather flick), `throw` (overhand seed-bomb lob), `flight` (pitched forward, wing beats, scarf streaming), `dash` |

### X rig (`art/spine/x/`)

| Item | Detail |
|---|---|
| Look | Same storybook style: a lean, wiry brick-red imp brawler with a scowling sharp-toothed grin, glowing ember eyes, a crown of swept-back black horn spikes, bandaged fists, ragged charcoal trousers, clawed feet and a tattered maroon cape; messy white outline |
| Body plan | Head, torso, waist, arms, legs with forward-bending IK; the cape hangs from the back of the neck; about Doppler's height |
| Parts | head, torso, pelvis (trimmed to the waist so the trouser legs swing freely), cape, upper arm, forearm, fist, thigh, shin, foot, plus effect sprites `mist` (crimson cloud with glowing eyes) and `flame` (fire ring) |
| Skeleton | 21 bones, 18 slots; leg IK; `aura` slot (flame ring behind the body) and `mist` slot |
| Animations | `idle` (restless bounce, fists up), `walk`, `jump`, `fall`, `float` (cape flares like a glider), `land`, `strike` (lunging punch), `stomp` (hop + drive down), `headspike` (springs up horns-first), `rage` (power-up: fire ring flares, body flushes red, cape blazes up), `to_mist` / `mist_loop` / `from_mist` (body fades into the mist cloud and back) |
