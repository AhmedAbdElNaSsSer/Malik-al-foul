---
name: export-and-install-apk
description: Exports the Malik al-foul Android debug APK with Godot and installs it on a connected Android device with adb. Use when asked to build, export, or install the game on a phone.
---

# Export and Install the Debug APK

Read: `docs/build-and-export.md`. Preset: `export_presets.cfg` (`Android`, output `build/malik-el-foul-debug.apk`, package `com.malikelfoul.game`).

## Steps

1. Run the load check and the relevant suites first (`run-tests` skill).
2. Export: `godot --headless --path . --export-debug Android build/malik-el-foul-debug.apk` (`godot` = Godot 4.8 console executable). Expect exit code 0.
3. Check the APK exists and note its size; report a noticeable size increase.
4. Before installing, confirm the phone is connected: `adb devices` must list it as `device`. If no device is listed, stop and report; do not install.
5. Install: `adb install -r build/malik-el-foul-debug.apk` (`-r` keeps the save).
6. Launch: `adb shell monkey -p com.malikelfoul.game 1`, then optionally `adb exec-out screencap -p > screen.png` to verify it opened.

## Rules

- Never commit `build/`, APKs or keystores (gitignored).
- Do not uninstall the app or clear its data unless explicitly asked.
