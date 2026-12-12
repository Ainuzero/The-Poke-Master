# The-Poke-Master

**The Poke Master** is an original, offline Pokémon fan game built with Godot 4 for
landscape Android devices. This repository contains the source, data, automated
Android build workflow, and documentation.

## Features in this build

- GBA-inspired, procedurally rendered pixel-art presentation
- Main menu, continue flow, and starting-creature selection
- Touch joystick and interaction/action controls
- Tile-based exploration with collision and camera following
- Occupiable bases, Gym construction, recruitment, and passive Gold
- Independent recruited and enemy AI units
- Automatic combat with types, levels, evolution, and rewards
- Synergy bonuses, Health Care registration, and revival
- Fog-of-war, 50-participant match configuration, save/load, and settings

## Run with Godot

1. Install Godot 4.4 or newer.
2. Open `project.godot`.
3. Run the `MainMenu` scene.

## Android build

Push to `main` or run the Android workflow manually. GitHub Actions installs
Godot and the Android export templates, validates the project, exports
`The-Poke-Master.apk`, and uploads it as an artifact.

The workflow and export configuration are in `.github/workflows/android-build.yml`
and `export_presets.cfg`.

## Offline and asset policy

Gameplay, saves, sprites, UI, and data are bundled locally. No internet service
is required. The project uses original placeholder pixel art and no extracted
Pokémon assets, music, maps, or proprietary files.
