# Game Design Document

## Premise

The Poke Master is an offline, top-down mobile strategy/RPG. The player explores
with an initial creature, occupies bases, builds facilities, recruits creatures,
develops evolution cycles, and competes against an active 50-participant match.

## Current playable loop

New Game → creature selection → map exploration → base occupation → Gym/Health
Care construction → recruitment → automatic combat → Gold progression → save.

## Match rules

The match population is 50. The implementation distinguishes 1 player, 10
spawned enemy/neutral AI units in the vertical slice, recruited allied units,
and additional combat units through data-driven unit setup.

## Systems

- Type and stat combat
- Independent level/evolution state
- Four-purchase evolution cycles
- Passive and enemy-reward Gold
- Recruited AI exploration and combat
- Enemy AI and team combat
- Fog-of-war presentation
- Local versioned JSON saving
