# The-Poke-Master

**The Poke Master** is an original, offline Pokémon fan game built with Godot 4 for
landscape Android devices. This repository contains the source, data, automated
Android build workflow, and documentation.

## Implemented systems

- Main menu, continue flow, and starting-creature selection
- Large touch joystick/action buttons, camera following with zoom controls, and a
  bounded landscape top-down map with Y-sorted characters/buildings
- Original six-creature sprites and base-camp art, with CC0 Puny World terrain
  and Puny character sprites used for the player, base visitors, and scenery;
  placeholder creatures are not extracted Pokémon art
- Base occupation, persistent base/building state, passive Gold, Gym recruitment,
  combat, type advantages, and data-driven team attack synergies
- NPC conversations and patrols, discoverable outposts, contextual interaction,
  river/obstacle collision, responsive landscape HUD/dialogs, and reusable Gym
  and Health Care management/recruitment menus
- Independent four-purchase progression/evolution for the player and recruited
  team, with a Team Collection screen
- Central balance configuration for economy, movement, vision, match limits, and
  revival/reward values
- Local saves, autosave, Health Care registration/revival, and persistent
  explored fog-of-war
- Kenney CC0 pixel UI and selected UI/RPG sound effects, plus adjustable audio
  buses/settings; background music has not yet been added

This repository is an active playable prototype, not yet a complete release.
Background music, richer AI/war response, the complete 50-participant
simulation, several requested menus/building types, and physical
Android-device testing remain incomplete.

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
synergy data; the CI also runs world integration tests. Android export requires
the Godot Android templates and SDK. The latest CI run passed validation,
exported and verified a debug APK, and uploaded it as the
`The-Poke-Master-Android` workflow artifact.

## Offline and asset policy

Gameplay, saves, sprites, UI, and data are bundled locally. No internet service
is required. Original artwork is combined with the CC0 Puny World and Puny
Characters assets documented in `ASSET_LICENSES.md`. No official Pokémon
characters, music, or extracted ROM assets are included. Additional music packs
that require manual download, further animation sets, and original Pokémon-like
creature animations remain future work. See `ASSET_LICENSES.md` for bundled
third-party licenses.
