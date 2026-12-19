# TACTORA — Edge Control

**Every Edge. More Control.** Windows x64, 0.9.0+1, unsigned release candidate. Hardware qualification remains open. The included Windows runner uses Flutter release AOT, native C++ and an in-process platform channel. No web server, browser runtime, kernel extension or administrator service is required.

## Use

1. Compare the downloaded file against SHA256SUMS.txt with Get-FileHash. A checksum alone cannot authenticate an unsigned publisher. Keep Windows security protections enabled.
2. Run TACTORA_Setup_x64.exe for a per-user installation. Choose the destination, optional desktop shortcut and optional launch at sign-in. Alternatively extract the entire portable ZIP to a writable local directory. Keep portable.flag, data and the DLLs alongside TACTORA.exe. A second launch opens the existing instance.
3. Under Devices, rescan and inspect the driver, logical range, contact and background indicators. In Live test select Device and start a single finger inside the outer 10% of the pad. The real input page can perform actions. Pause the engine to inspect contacts alone. The separate simulation tab previews a mouse drag without dispatching an action.
4. Right edge up/down controls volume. Left controls display brightness. Top right/left adjusts an available LampArray keyboard. Bottom right/left seeks by five seconds per step when the current session supports it. Hold the direction to accumulate steps as you move. Double tap to mute is optional. The center is ignored by the action engine. Pointer movement and system gestures can coexist with a recognized gesture.
5. After a background swipe, return to Devices to confirm reception. If contact input remains unconfirmed, optional Ctrl+Alt+F7/F8 controls volume down/up and Ctrl+Alt+F9/F10 controls brightness down/up. Unavailable hardware stays unavailable with hotkeys.
6. Closing the window hides it. Left-click the tray icon to reopen, right-click for pause or quit. Quit before reinstalling. Interactive uninstall offers to retain or remove preferences. Disable portable startup before deleting its folder.

## Configure

Select one of eight zones and one of eleven motions. A corner with enabled assignments has priority. A single contact sequence locks to one direction. The edge width is 3–25%. Tap and double tap on one zone are mutually exclusive. Screen brightness defaults to WMI. Optional DDC/CI uses the first capable external display reported by Windows. Keyboard control requires an available LampArray. The app follows the active multimedia output. Default output switching is unavailable.

New profiles clone the active profile without its foreground link. Do Not Disturb starts empty. The optional app rule follows the foreground executable, reverting to the manual profile elsewhere. Import and export filter out paths, shell actions and shortcuts. Assign those again locally. Custom shortcuts require a specific installed EXE plus Ctrl, Alt or Shift and one ASCII letter or digit. One valid chord is Ctrl+Shift+K.

Settings and the previous valid backup live in %LOCALAPPDATA%\TACTORA or preferences for portable use. Reset affects profiles and preferences and preserves login startup. There is no update channel or telemetry.

## Build from source

The tested SDK was Flutter 3.50.2 stable with Dart 3.14.2. Use PowerShell 7 and an x64 Visual Studio developer environment with MSVC v143, the Desktop development with C++ workload, Windows SDK 10.0.26100 including C++/WinRT, CMake, Inno Setup 6.7.3 with Arabic language support, and Python 3 for packaging. Pillow is only needed to regenerate the committed icons. Pin dependencies with pubspec.lock. Use a short working path for Windows toolchains.

    flutter doctor -v
    flutter pub get --enforce-lockfile
    flutter analyze
    flutter test
    flutter build windows --release
    ./tools/release.ps1 -CrtDirectory "C:\path\to\x64\Microsoft.VC143.CRT" -Compiler "C:\path\to\ISCC.exe"

The release script creates dist with setup, portable, source and hashes. Supply the licensed x64 MSVC redistributable directory. Optional -SigningThumbprint selects an installed certificate for SignTool SHA-256 signatures and RFC 3161 timestamps, including Inno's uninstaller. Validate certificate custody, publisher metadata and timestamp service before enabling it. No key is bundled.

The test host had Flutter but no registered Visual Studio C++ installation. An alternative for an already configured local MSVC/SDK shell with Ninja on PATH is -Ninja. Flutter writes windows/flutter/ephemeral/generated_config.cmake before attempting IDE discovery on the tested version. If this file targets lib/main.dart, the fallback invokes the project CMake release graph, flutter_assemble and install. The Flutter tool backend runs the Windows x64 release assembly. No global Flutter configuration change is needed.

For native QA commands and evidence see TEST_RESULTS.md. For responsibilities and extension points see ARCHITECTURE.md. Licensing is described in LICENSE, DEPENDENCIES.md and licenses. The installer uses Inno Setup by Jordan Russell and Martijn Laan.

