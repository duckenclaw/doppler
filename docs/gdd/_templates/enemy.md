---
id: 
name: "<% tp.file.title %>"
type: enemy
tags: [gdd/enemy]
role: 
color: "#FFFFFF"
size: [22, 22]
neutral: false            # true: ignores Doppler until hit
stats:
  max_health: 
  poise: 1.0
  move_speed: 
  chase_speed: 
  aggro_range: 260
attack:
  kind: melee
  damage: 
  range: 
  windup: 
  recovery: 
  cooldown: 
  attack_frequency: 1.0
  attack_randomness: 0
  knockback: [0, 0]
  super_armor: false
movement:
  can_jump: false
moves:                    # 1 to 4; what Doppler gets by copying it
  primary: 
disguise:
  group: 
  duration: 0             # bosses only
  cooldown: 30
data: src/enemies/<id>.tres
status: idea
updated: "<% tp.date.now("YYYY-MM-DD") %>"
---

# <% tp.file.title %>

One line: its role in a fight.

## Behaviour
- **Patrol:** 
- **Chase:** 
- **Attack:** 

## As a disguise
- 

## Notes
- 

Shared enemy rules (AI states, feedback): see [Enemies overview](README.md).
