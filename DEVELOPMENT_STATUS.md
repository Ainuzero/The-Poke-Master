# Development Status

Status definitions: NOT STARTED, IN PROGRESS, IMPLEMENTED, TESTED, VERIFIED.
TESTED/VERIFIED only refer to behavior exercised successfully.

## Phase 1 - Project Foundation

Status: TESTED

- Godot 4 project, Android export preset, and GitHub Actions workflows exist.
- Godot 4.4.1 headless import, the project test script, and main/menu/gameplay
  scene startup smoke tests passed in this session.
- A local Android export was attempted but is blocked because the Android SDK
  is unavailable: Editor Settings has no valid `platform-tools` or `build-tools`
  directories, so no APK was produced.
- GitHub Actions project validation and Android APK build passed on commit
  `9e26415`. The workflow signed and verified the debug APK and uploaded the
  `The-Poke-Master-Android` artifact (run `49060962846`).

## Phase 2 - Visual Prototype

Status: TESTED

- Main menu, starting selection, top-down map, touch joystick, camera, and
  original player/creature sprites are present. The world now uses TileMapLayer
  terrain with river/prop collision and reusable base/NPC scenes.
- The live map combines original art with the documented CC0 Puny World and Puny
  Characters packs. Player and NPCs use eight-direction walking animations.
- Main menu, selection, gameplay scenes, and a headless integration test for
  movement, river collision, base discovery, and occupation pass on Godot 4.4.1.
  Android rendering and physical-device behavior are not verified.

## Phase 3 - Core Gameplay

Status: IN PROGRESS

- Base occupation, Gold income, Gym construction/recruitment, combat units, and
  touchscreen actions are implemented. NPC dialogue, contextual base
  interaction, discovery, and occupation confirmation are also implemented.
- Base and building state is now saved/restored. Full placement rules,
  comprehensive building interactions, and enemy base capture remain.
- Core balance values are now loaded from the project JSON configuration.

## Phase 4 - Pokémon Progression

Status: IN PROGRESS

- Starter species data and player four-purchase price cycles are implemented;
  the fourth paid purchase now performs the evolution/reset.
- Recruited Pokémon now have independent saved progression and collection
  upgrades. Price cycles, evolution lookup, and maximum-stage behavior pass the
  Godot test script.

## Phase 5/6 - AI, Combat, and Strategy

Status: IN PROGRESS

- Units explore and automatically fight; type effectiveness, rewards, Health
  Care registration/revival, and data-driven type synergies are implemented.
- Advanced pathfinding, war response, battle skills/statuses, complete synergy
  effects, and terrain-aware vision remain.

## Phase 7 - Match System

Status: IN PROGRESS

- The match population limit is configured as 50.
- The current world does not yet spawn or simulate 50 coordinated participants;
  full opposing-trainer strategy and performance testing remain.

## Phase 8 - UI/UX

Status: IN PROGRESS

- Main menu, starter selection, HUD, build/recruitment, status, Health Care, and
  pause flows use a shared pixel-art theme and responsive anchored layouts.
- A Team Collection interface and music/SFX volume settings are present;
  settings persist locally. Safe-area/device testing, inventory, and remaining
  requested screens are incomplete.
- Android now uses normal landscape orientation. Touch controls are enlarged,
  camera zoom-in/out is available from UI and mouse wheel, and world objects
  sort by their ground position above terrain/path layers. Gym and Health Care
  can be reopened from owned-outpost management.

## Audio and UI Assets

Status: TESTED

- Kenney CC0 Pixel UI, RPG UI Expansion, UI Audio, and RPG Audio assets are
  documented in `ASSET_LICENSES.md`; Press Start 2P is bundled under OFL 1.1.
- UI/interaction/footstep sound effects and adjustable Music/SFX buses are
  integrated. Background music is not bundled because the suggested chiptune
  packs still require manual download.

## Phase 9/10 - Optimization and Release

Status: NOT STARTED

- No Android-device performance/compatibility test or verified APK build has
  been completed for this iteration.
- Android export preset diagnosis, release signing, tagging, and final release
  packaging remain.
