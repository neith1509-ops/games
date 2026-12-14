# Changelog

## 1.2.0 development build

- Added an on-foot courier with a rigged CC0 model, baked idle/walk/run clips,
  sprinting, jumping and a crouch pose.
- Added stopped-truck exit, cab-door re-entry, a third-person camera,
  and keyboard, controller and touch mappings for on-foot play.
- Incremented the Android version code to 3. The app ID and career save schema are retained.

## 1.1.0 preview

- Added an optional Sri Lanka courier route with eight named stops, a dedicated truck and a route minimap.
- Added stop-before-reverse behavior to player brake input.
- Kept finished race cars visible while allowing other competitors to finish.
- Kept the existing career save format and Android package ID. The courier reward
  uses the current career balance. The active delivery does not persist after
  quitting or returning to Meridian.
- Incremented Android version code to 2. Installing over a previous Android build
  requires the same signing certificate. The locally produced debug build uses
  a temporary key.
