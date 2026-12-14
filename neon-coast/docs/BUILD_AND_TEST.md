# Build and verification

The repository default branch was `claude/3d-car-game-android-mroklb` at
`ebb4cd5d4d59bbabb6c5a3e7d8cf900828552626`. Godot 4.4.1 and Android build-tools
34.0.0 match the repository's existing Actions workflow. Local Android export
uses OpenJDK 21, Android SDK platform 34 and a temporary debug key. The workflow
uses Java 17 and may use its existing persistent signing configuration.

The baseline and prototype use the same verification entry point.

```sh
python neon-coast/tools/verify.py --godot /path/to/godot-4.4.1
```

It imports the project and runs 60 Hz headless tests. Prototype additions cover
brake-to-reverse, courier entry and truck floor contact, road grip and ground
under 99 sampled points, start-of-route truck acceleration, delivery ordering,
single reward, and returning to Meridian. The main suite places the truck at
each delivery gate to isolate the reward logic. A separate end-to-end simulation
drives the truck through all 14 outbound and inbound targets using the same
accelerator, brake and steering actions as normal play. It completed the
delivery, returned to Colombo and detected zero below-ground frames.
Godot reported an ObjectDB exit warning on the baseline and prototype.

Export from the repository root after installing the matching templates and
configuring the JDK, Android SDK and debug keystore.

```sh
mkdir -p neon-coast/build
godot --headless --path neon-coast --export-release 'Windows Desktop' build/NeonCoast.exe
godot --headless --path neon-coast --export-debug Android build/NeonCoast.apk
"$ANDROID_HOME/build-tools/34.0.0/apksigner" verify --verbose neon-coast/build/NeonCoast.apk
```

The Windows executable is unsigned. Debug APK updates require matching signing
keys. No Windows or Android device execution, graphical inspection, thermal
testing or frame-rate measurements were performed.

The 1.2.0 suite also checks stationary exit, floor contact, model and clip
selection, walking/sprinting, jump, crouch, distant-entry rejection and
restoration of truck controls. These tests exercise input actions headlessly.
Dedicated cab entry, cab exit and jump clips are still pending.
