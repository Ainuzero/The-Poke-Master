# Changelog

## [Unreleased]

- Integrated CC0 Puny World terrain, Puny character sprites for the player and
  base visitors, including full 32x32 sprite frames and eight-direction player
  walking; documented asset sources and licenses.
- Added original pixel-art player and creature sprite assets.
- Added original grass, road, water, tree, and base-camp pixel-art assets to the
  live world renderer.
- Fixed progression purchases to charge the configured price and apply evolution
  at the fourth purchase in each cycle.
- Persisted base ownership, buildings, and explored fog-of-war; added periodic
  and mobile-background saves.
- Added data-driven team synergy bonuses to allied combat and exposed active
  synergies in the status panel.
- Loaded progression, economy, revival, movement, vision, and reward tuning from
  the central balance configuration.
- Prevented duplicate base buildings, made Health Care require construction,
  applied Gym species sets by Gym, and fixed the Continue button's save-state.
- Expanded automated checks for progression cycles and synergy definitions.
- Changed GitHub Actions to export an unsigned debug APK, then sign and verify
  it with the generated CI debug keystore.
- Replaced the procedural world presentation with layered TileMap terrain,
  collision-aware water/props, reusable outposts, patrolling NPCs, and contextual
  discovery/occupation interactions.
- Added responsive themed menus and panels, pause/settings flows, persistent
  audio volume controls, CC0 UI/audio effects, and the OFL Press Start 2P font.
- Added headless integration coverage for player movement, river collision,
  outpost discovery, and occupation; enabled it in both CI workflows.
- Corrected Android launch orientation, enlarged touch controls, added camera
  zoom, separated terrain and object draw order, and made built facilities
  accessible again from outpost management.
