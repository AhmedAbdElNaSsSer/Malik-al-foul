---
name: android-export-install
description: Exports the Malik al-foul Android debug APK from the command line, installs it on a connected Android device with adb, and uses editor Remote Deploy with scene and script sync. Use when asked to build, export, install, or deploy the game on an Android device.
---

# Android Export, Install and Editor Deploy

Read: `docs/build-and-export.md` and `docs/android-live-sync.md`.

Preset: `export_presets.cfg`, preset `Android`, output `build/malik-el-foul-debug.apk`, package `com.malikelfoul.game`, `arm64-v8a`. `build/`, APKs, keystores and `export_credentials.cfg` are gitignored and never committed.

This skill describes the procedure only. Export or install only when the task asks for it.

## Requirements

- Godot 4.8 with matching Android export templates.
- JDK 17 and the Android SDK (with `platform-tools` / `adb` and `build-tools`) set in **Editor -> Editor Settings -> Export -> Android**.
- For a device: USB debugging enabled on the device, connected by USB and authorized.

## Command-line export

1. Run the load check and all suites headless first (see the `run-tests` skill).
2. Export: `godot --headless --path . --export-debug Android build/malik-el-foul-debug.apk`. Expect exit code 0.
3. Check that the APK exists and note its size; report a noticeable size increase.

## Install on a device

1. `adb devices` must list the device as `device`. If none is listed, stop and report; do not install.
2. `adb install -r build/malik-el-foul-debug.apk` (`-r` keeps the app data, including the save).
3. Launch: `adb shell monkey -p com.malikelfoul.game 1`.

## Editor Remote Deploy and sync

1. Open `project.godot` in the Godot editor and check that the `Android` preset is runnable in **Project -> Export**.
2. Click **Remote Deploy** in the top-right toolbar and pick the connected device. Godot builds, installs and launches the debug build.
3. In **Debug**, turn on **Synchronize Scene Changes** and **Synchronize Script Changes**; keep **Visible Collision Shapes** and **Visible Navigation** off.
4. With the game running on the device, saving a `.tscn` or `.gd` file pushes the change to it.
5. Deploy again only after the app was closed on the device, `project.godot` changed, or new files or assets were added.

## Rules

- Do not uninstall the app or clear its data unless explicitly asked.
- Testing the game code uses the headless suites, not a device.
