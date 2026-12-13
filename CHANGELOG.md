# Changelog

## [Unreleased]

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
- Fixed GitHub Actions to produce a debug APK with the generated debug signing
  key instead of attempting release signing without a release key.
