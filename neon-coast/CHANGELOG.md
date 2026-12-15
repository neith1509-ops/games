# Changelog

## Unreleased
- Removed NEITH and MIA, the previous car models and the previous main menu.
- Added provisional player and vehicle placeholders and a new left-column menu shell.
- GUT submodule now points to our fork.

## 1.2.0 development build

- Locked on-foot facing to the camera heading, added mobile auto-run without stick input, preserved crouched locomotion, restored the standing capsule before jumping, and redirected airborne movement from punch aiming.
- Added dedicated trunk collision to city trees while keeping foliage non-physical.
- Configured character FBX imports to discard embedded texture payloads because the character system applies the separately maintained external skin and outfit textures.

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
