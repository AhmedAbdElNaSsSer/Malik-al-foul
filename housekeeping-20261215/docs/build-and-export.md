# Build, Export and Install (Android Debug APK)

## Preset

`export_presets.cfg` defines preset `Android`:

- `export_path="build/malik-el-foul-debug.apk"`
- package `com.malikelfoul.game`, name «ملك الفول», version 0.1.0 (code 1)
- `arm64-v8a` only, signed, immersive mode, `internet` permission

`build/`, `*.apk`, `*.idsig`, keystores and `export_credentials.cfg` are gitignored.

## Requirements

Godot 4.8 with matching Android export templates, JDK 17 and the Android SDK configured in the editor settings. See [android-live-sync.md](android-live-sync.md) for editor deploy and live sync (that guide contains local paths and is bilingual).

## Export from the command line

```text
godot --headless --path . --export-debug Android build/malik-el-foul-debug.apk
```

Success ends with exit code 0 and produces the APK (aligned and signed with the debug keystore).

## Install on a device

```text
adb devices
adb install -r build/malik-el-foul-debug.apk
adb shell monkey -p com.malikelfoul.game 1
```

`-r` keeps app data (the save). The device must be connected with USB debugging enabled.

## Size

Check the APK size after each export; only ship assets that are actually used.
