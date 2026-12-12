# Technical Architecture

The project uses Godot 4.4, GDScript, scene-based UI, CharacterBody2D units,
procedural pixel-art rendering, and an autoload manager architecture.

## Autoloads

- `GameState`: progression, economy, match state, settings
- `PokemonDatabase`: species, stats, evolutions, costs
- `SaveSystem`: versioned local JSON persistence

## Major modules

- `scripts/ui`: menus and selection
- `scripts/player`: direct player movement
- `scripts/gameplay`: world, bases, units, combat, AI
- `scripts/pokemon`: data
- `scripts/save_system`: persistence
- `data/configuration`: balancing values

## Android

The project exports a landscape mobile build with nearest-neighbor textures,
compatibility rendering, touch controls, and offline local resources.
