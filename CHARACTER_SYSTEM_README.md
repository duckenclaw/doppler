# Character System & State Machine

## Overview
This system provides a flexible character switching mechanism with a node-based state machine for a 2D action platformer. Players can switch between 4 different characters, each with unique abilities and movement mechanics.

## Architecture

### State Machine (`src/player/state_machine/`)
- **StateMachine**: Main controller that manages state transitions
- **State**: Base class for all states
- **IdleState**: Character is on ground, not moving
- **MovingState**: Character is on ground, moving horizontally  
- **JumpingState**: Character is moving upward
- **FallingState**: Character is in air, moving downward

### Character System (`src/player/characters/`)
- **Character**: Base class defining movement properties and abilities
- **BasePlayer**: Medium speed, basic jump, no special abilities
- **RockGolem**: Slow, no jump, boulder roll ability
- **Kenku**: Fast, double jump, dash ability, jump/dash deal damage
- **Frog**: Jump-only movement, wall jumping, tongue grappling hook

## Controls

### Character Switching
- **1**: Base Player
- **2**: Rock Golem  
- **3**: Kenku
- **4**: Frog

### Movement
- **A/D or Arrow Keys**: Move left/right
- **Space**: Jump
- **Q**: Primary ability (character-specific)
- **F**: Secondary ability (character-specific)

## Character Abilities

### Base Player
- Standard platformer movement
- Single jump
- No special abilities

### Rock Golem  
- Slow movement speed
- Cannot jump
- **Primary Ability (Q)**: Boulder Roll - transforms into rolling boulder dealing damage

### Kenku
- Fast movement
- Double jump capability
- Jumping creates damage area
- **Primary Ability (Q)**: Forward dash dealing damage

### Frog
- Can only move while jumping/in air
- Wall jumping capability  
- **Primary Ability (Q)**: Tongue grappling hook for swinging

## Implementation Details

### State Management
Each state handles:
- Physics updates (gravity, movement)
- Input processing
- State transition conditions
- Character-specific mechanics

### Character Properties
Characters define their own:
- Movement speed and acceleration
- Jump mechanics and abilities
- Hitbox sizes
- Special ability implementations

### Integration
The `Player` class:
- Manages character instances
- Handles character switching
- Provides interface between state machine and characters
- Updates camera smoothing

## Usage

1. **Character Switching**: Press 1-4 to switch between characters
2. **Movement**: Each character has unique movement feel and capabilities
3. **Abilities**: Use Q/F to activate character-specific abilities
4. **State Transitions**: The state machine automatically handles transitions based on physics and input

## Extensibility

To add new characters:
1. Create new class extending `Character`
2. Override movement and ability methods
3. Add to `characters` array in `Player._ready()`
4. Add input mapping for character switch

To add new states:
1. Create new class extending `State`
2. Add as child node to StateMachine in player scene
3. Implement state logic and transitions

## Files Modified/Created

### New Files
- `src/player/state_machine/state.gd`
- `src/player/state_machine/state_machine.gd`
- `src/player/state_machine/idle_state.gd`
- `src/player/state_machine/moving_state.gd`
- `src/player/state_machine/jumping_state.gd`
- `src/player/state_machine/falling_state.gd`
- `src/player/characters/character.gd`
- `src/player/characters/base_player.gd`
- `src/player/characters/rock_golem.gd`
- `src/player/characters/kenku.gd`
- `src/player/characters/frog.gd`

### Modified Files
- `src/player/player.gd` - Refactored to use new system
- `src/player/player.tscn` - Added state machine nodes
- `project.godot` - Added input actions for character switching and abilities
