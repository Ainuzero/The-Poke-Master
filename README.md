# The-Poke-Master

**The Poke Master** is an original, offline Pokémon fan game built with Godot 4 for
landscape Android devices. This repository contains the source, data, automated
Android build workflow, and documentation.

## Implemented systems

- Main menu, continue flow, and starting-creature selection
- Touch joystick and action controls, camera following, and a bounded top-down map
- Original pixel-art player and six-creature sprites, environment tiles, and
  base-camp art; placeholder creatures are project artwork, not extracted art
- Base occupation, persistent base/building state, passive Gold, Gym recruitment,
  combat, type advantages, and data-driven team attack synergies
- Independent four-purchase progression/evolution for the player and recruited
  team, with a Team Collection screen
- Central balance configuration for economy, movement, vision, match limits, and
  revival/reward values
- Local saves, autosave, Health Care registration/revival, and persistent
  explored fog-of-war

This repository is an active playable prototype, not yet a complete release.
Audio, full animation sets, richer AI/war response, the complete 50-participant
simulation, several requested menus/building types, and physical Android-device
testing remain incomplete.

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

The automated test script checks progression pricing, evolution limits, and
synergy data. Android export requires the configured Godot Android templates
and SDK; an APK is not considered delivered until the workflow produces and
verifies the artifact.

## Offline and asset policy

Gameplay, saves, sprites, UI, and data are bundled locally. No internet service
is required. The project uses original placeholder pixel art and no extracted
Pokémon assets, music, maps, or proprietary files.
