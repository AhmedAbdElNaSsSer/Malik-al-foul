# Android One-Click Deploy and Editor Sync

This guide explains how to deploy the game once to an Android phone from the Godot editor over USB, then push scene and script edits to the running game without rebuilding.

## Requirements

1. **Godot 4.x Android export templates**: in the Godot editor, open **Editor -> Manage Export Templates -> Download and Install** for the exact Godot version in use.
2. **JDK 17** (for example Eclipse Temurin OpenJDK 17). Set its folder in **Editor -> Editor Settings -> Export -> Android -> Java SDK Path**.
3. **Android SDK** with `platform-tools` (`adb`) and `build-tools`. Set its folder in **Editor -> Editor Settings -> Export -> Android -> Android SDK Path**.
4. **USB debugging** on the Android phone:
   - Open **Settings -> About phone -> Software information** and tap **Build number** 7 times to unlock Developer options.
   - Open **Settings -> Developer options** and enable **USB debugging**.
   - Connect the phone to the computer with a USB cable and tap **Allow** on the USB debugging prompt.

## Step 1: Deploy once to the phone

1. Open `project.godot` in the repository root with Godot 4.
2. Check that the pre-configured **Android** preset (`com.malikelfoul.game`, `arm64-v8a`, defined in `export_presets.cfg`) is runnable in **Project -> Export**. A manual export is not needed.
3. In the top-right toolbar of the Godot editor, click **Remote Deploy** (the Android icon) and pick the connected phone.
4. Godot builds the debug APK once, installs it on the phone over USB, and launches the game automatically.

## Step 2: Enable editor sync (no rebuild needed)

1. In the Godot editor top menu, open **Debug** and turn **on**:
   - **Synchronize Scene Changes**
   - **Synchronize Script Changes**
2. In the same **Debug** menu, keep these options **off** for clean visuals and stable performance:
   - **Visible Collision Shapes**
   - **Visible Navigation**
3. Keep the game open on the phone. After editing a `.tscn` scene or a `.gd` script, press **Ctrl+S**; Godot pushes the change to the running game on the phone.

> Note: deploy again with **Remote Deploy** only after closing the app on the phone, editing `project.godot`, or adding new files or assets.

See [build-and-export.md](build-and-export.md) for command-line APK export.
