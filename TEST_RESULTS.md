# Test results • TACTORA 0.9.4+5

## RC 5

tools/brightness_overlay_test.cpp read the internal panel brightness without changing it. On Windows at 120 DPI the 240×59 window appeared, preserved foreground focus, had tool-window and no-activate styles, and hid automatically. A negative reading was rejected. An offscreen Arabic 100% sample fit the label. Physical swipes, external monitors and a full reinstall were not tested in this pass.

## RC 4 historical checks

- Flutter analysis reported no issues. Ten tests passed.
- A focused shell probe on Windows 11 build 26200 displayed the native sun icon and slider in the bottom-center flyout. The shell interface is undocumented and future availability is uncertain.
- A separate test linked against the updated native controls changed internal panel brightness from 40 to 42 and back to 40. The default audio level was unchanged. The probe did not require changing Dynamic Lighting or installing a driver.
- These checks cover the shell and native adapter. Physical finger input, external displays, Windows 10 and installation over a live copy were not retested in this update. Historical checks are listed below.

## RC 3 historical checks


- Flutter analysis completed without findings. All ten tests passed, including defaults for older settings, invalid speed rejection, independent speed persistence, bilingual theme transitions, repeated taps during a reveal and reduced motion. Widget tests use a mocked channel.
- The native engine passed 58 assertions. Slow and fast motion and endpoint repeat were compared using timestamped synthetic touch data. The 1.5 million frame loop measured 28,082 μs in one run.
- The standard Windows command could not locate a registered Visual Studio toolchain. The Ninja fallback completed a Flutter Release AOT build. The executable reports 0.9.2+3 and Inno Setup reports 0.9.2.3. Both are unsigned.
- All three bundled font weights and the license matched the downloaded Google Fonts objects. Inspected the Arabic widget rendering.
- A separately linked runner with isolated window and mutex names and the new portable AOT payload started hidden, rejected a second instance and exited normally. No live installation was replaced.
- The new speeds have not been timed on a physical touchpad. No new installer round trip, keyboard hardware or media qualification was performed for this update.

## RC 2 historical checks

| Area | Observed result |
|---|---|
| Analysis and tests | Flutter analysis clean. Nine tests passed including stored level increments, media refresh when a player opens after launch, hidden polling suspension and bilingual pages. These use mocks for platform calls. |
| Gesture engine | 47 C++ assertions passed. New cases cover reversal in both directions, jitter, top and bottom dwell, limit feedback, late replies, dissimilar actions, loss of contact, extra fingers and movement-only seeking. |
| Native controls | Core Audio with shell volume event 62 → 64 → 62. Internal WMI panel 47 → 49 → 47. No TACTORA OSD remains. Windows can choose whether a flyout appears. |
| MPC-HC 2.7.3 x64 | tools/mpc_test.cpp with a newly launched 45 s silent WAV read 1 → 7 → 2 seconds from the player after forward and backward commands of 5 s during ongoing playback. Foreground command path tested separately from physical swiping. |
| Windows Media Player | 45 s silent WAV. A short read interval initially missed delayed timeline updates. With 7.2 s between checks, native session estimates moved from 2.67 to 21.86 to 19.05 s after +12 and −10 s. A second, paused session was present. |
| Keyboard | Unavailable with the default configuration. A temporary foreground probe with Dynamic Lighting enabled reported a connected and available LampArray and returned 5%, 100%, 5%. Physical change was unconfirmed. The setting was restored to off. A separate ASUS Aura probe did not cause a visible change and is excluded. |
| Physical swipes | The updated diagnostic received zero packets during one 65 s observation. No end-to-end physical pass claimed. User feedback about the earlier build is separate from RC 2 qualification. |
| Build | The standard Flutter Windows command could not discover Visual Studio. The documented Ninja path built the Flutter Release AOT bundle with MSVC 19.44 and SDK 26100. Inno compiled setup version 0.9.1.2. Both EXEs reported NotSigned. |
| Isolated startup | Re-linked a QA runner with a separate mutex and window class against the RC 2 objects and extracted AOT files, paused with an empty profile. Hidden launch remained hidden. A second launch and normal shutdown both exited with code 0. This did not replace the installed build. |
| Packaging scope | No reinstall, uninstall or replacement of the existing live user instance for this update. The prior installer checks below are historical. The release is unsigned. |

Build tools/mpc_test.cpp with /std:c++17 /DNOMINMAX /DUNICODE /EHsc. Run it with the PID of a disposable foreground MPC-HC instance playing a 45 s silence.wav. Link user32 and advapi32. The utility reads only the time control of the selected fixture. For the Windows Media Player test link tools/windows_player_test.cpp as for the control test, run it with that fixture open and leave playback running. Neither program is included in the runtime.

## RC 1 historical results

**Decision on 2026-12-19** — An installable unsigned x64 release candidate is available. Physical gesture qualification and commercial deployment approval remain open. The strongest evidence is from running the packaged application, native APIs and controlled hardware tests on a single ASUS laptop. All numbers below are local observations.

## Executed tests

| Area | Result | Evidence and boundary |
|---|---|---|
| flutter doctor -v | Environment issue | Flutter 3.50.2 stable, Dart 3.14.2 and Windows desktop available. No registered Visual Studio desktop C++ workload |
| flutter analyze | Pass | No issues in final analysis |
| flutter test | Pass | Seven tests. Five domain and storage tests plus two bilingual widget workflows |
| flutter build windows --release | Failed IDE discovery | The command wrote the generated Flutter configuration, then reported no suitable Visual Studio toolchain |
| Alternative release build | Pass | Official Flutter Windows release backend via project CMake with Ninja, isolated MSVC 19.44 and SDK 10.0.26100. x64 GUI executable linked and installed with AOT data/app.so, Flutter engine, ICU, assets and app-local CRT |
| Domain | Pass | Seven presets, edge defaults, DND, reversal, all 88 assignments, single versus double tap conflict, recovery from corrupted JSON, filtering executable actions and oversized import rejection |
| Widgets and accessibility | Pass for exercised cases | Arabic and English with mock channel, seven pages at 1180×768 and 660×530, dark and light layouts, visibility transition, dashboard tap labels and simulation dispatch isolation |
| Native recognizer | Pass | 23 assertions. Speed and travel gates, repeat timing, cooldown, center rejection, corner priority, palm and contact changes, tap, double tap, hold, pinch, two-finger scroll and 1.5 million synthetic frames |
| Device discovery | Pass | Windows returned ASUS Precision Touchpad, service AsusPTPDrv 16.0.0.44, logical limits and 14-byte descriptor. Background registration succeeded |
| Physical swipe | Unconfirmed | Early Python probe counted 1,391 reports with zero valid positions because of an incorrect collection offset. Corrected C++ capture windows had zero packets. No physical edge-to-action pass was recorded |
| HID decoder | Pass with synthetic data | Built HID reports in memory using HidP and the physical ASUS descriptor. Decoded (0.960, 0.500) to (0.960, 0.250), recognized right-up, counted lift as zero and rejected low confidence |
| Native integration | Pass on this machine | A two-point increase and decrease returned volume 64 → 66 → 64 and WMI brightness 19 → 21 → 19. The WMI provider returned a Boolean and the adapter was corrected accordingly |
| Flutter release integration | Pass for tested paths | Separate marked QA build dispatched controlled gesture events through the Dart controller and real MethodChannel, read both settings through native adapters, reversed the changes, reloaded the saved selection and exited |
| Global media | Pass for tested session | A muted local Windows MediaPlayer with a 45-second silent WAV accepted forward 5 s and backward 3 s. With ongoing playback and 500 ms between reads the sequence was 1.84 → 7.35 → 4.85 seconds. Pause and resume were verified using the player's actual playback state. A stale timeline bug was corrected and retested |
| Keyboard lighting | Unavailable | No available LampArray keyboard. No brightness write was attempted |
| Final portable ZIP | Pass | Extracted, compared payload hashes with staging, launched hidden, checked duplicate launch, observed 80 seconds, exited with code 0 |
| Final portable OSD and actions | Pass | Enabled hotkeys in an isolated extracted copy and posted WM_HOTKEY to that application's own window. Audio and display changed and returned to their initial values. Overlay had tool-window and no-activate styles, focus stayed unchanged and it hid automatically. This tests the handler, not physical key presses |
| Final installer | Pass | Silent per-user install to a nondefault directory with spaces. Confirmed Start shortcut, Installed Apps registration and exact optional Run command. Reinstalled the same version and compared EXE hashes. Verified one hidden instance and normal exit |
| Uninstall | Pass in silent mode | Removed registration, Start shortcut, Run entry and test directory after the application exited. An earlier attempt while running was blocked by the application mutex. Interactive remove-settings prompt was not exercised |
| Performance | Measured | See PERFORMANCE_REPORT.md. No long-term stability certification |
| Digital signature | Absent | Get-AuthenticodeSignature returned NotSigned for the setup executable and TACTORA.exe |

## Repeatable checks

Use a Windows x64 developer shell from the source root. Run the native checks from a disposable build folder. The device test returns 77 when no usable descriptor exists.

    flutter analyze
    flutter test
    mkdir build\checks
    cd build\checks
    cl /EHsc /std:c++17 /O2 ..\..\tools\engine_test.cpp
    .\engine_test.exe
    cl /EHsc /std:c++17 /DUNICODE /DNOMINMAX ..\..\tools\hid_test.cpp user32.lib hid.lib
    .\hid_test.exe
    cl /EHsc /std:c++17 /DUNICODE /DNOMINMAX ..\..\tools\diagnose.cpp user32.lib hid.lib cfgmgr32.lib
    .\diagnose.exe 60

During the final command, move a finger along the physical edges in another application. A valid test needs positive contact and event counts. Zone IDs 0, 1, 2, 3 correspond to left, right, top, bottom. Motion IDs 0, 1, 2, 3 correspond to up, down, left, right. This diagnostic prints events without issuing system commands.

The optional control_test.cpp and media_test.cpp link against windows/runner/native/controls.cpp, ole32, oleaut32, wbemuuid, dxva2, windowsapp and user32. The first is read-only until --roundtrip is supplied. It may change real settings. Build the media test with output name TactoraMediaCheck.exe and pass a silent WAV in an otherwise idle media environment. The former overlay test was removed alongside the custom indicator in RC 2. tools/roundtrip.dart is an alternate test target requiring qa.flag beside its executable. Never package that QA target. tools/smoke.ps1 takes -Exe and optional -Seconds. tools/installer_test.ps1 takes -Setup and -Scratch on an isolated Windows test account and temporarily changes the test user's Run entry.

## Pending manual acceptance

Repeat the hardware matrix in HARDWARE_COMPATIBILITY.md. Also verify a real sign-in and sleep/hibernate cycle, unchanged native cursor and click behavior under gesture load, actual hotkeys, foreground app rules, each shell action, DDC/CI, keyboard levels, mute and endpoint changes, supported VLC and browser sessions, track skipping, speed changes, native screen-reader and high-contrast behavior, multi-monitor scaling, overnight stability, signed deployment, rollback and cross-version upgrades. Windows 10, ARM64 and clean systems without development tools were not available.
