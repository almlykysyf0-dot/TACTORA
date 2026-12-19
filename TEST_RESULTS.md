# Test results • TACTORA 0.9.0+1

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

The optional control_test.cpp, media_test.cpp and osd_test.cpp link against windows/runner/native/controls.cpp, ole32, oleaut32, wbemuuid, dxva2, windowsapp and user32. The first is read-only until --roundtrip is supplied. It may change real settings. Build the media test with output name TactoraMediaCheck.exe and pass a silent WAV in an otherwise idle media environment. The OSD test expects a disposable portable instance with hotkeys enabled and a PID argument. tools/roundtrip.dart is an alternate test target requiring qa.flag beside its executable. Never package that QA target. tools/smoke.ps1 takes -Exe and optional -Seconds. tools/installer_test.ps1 takes -Setup and -Scratch on an isolated Windows test account and temporarily changes the test user's Run entry.

## Pending manual acceptance

Repeat the hardware matrix in HARDWARE_COMPATIBILITY.md. Also verify a real sign-in and sleep/hibernate cycle, unchanged native cursor and click behavior under gesture load, actual hotkeys, foreground app rules, each shell action, DDC/CI, keyboard levels, mute and endpoint changes, supported VLC and browser sessions, track skipping, speed changes, native screen-reader and high-contrast behavior, multi-monitor scaling, overnight stability, signed deployment, rollback and cross-version upgrades. Windows 10, ARM64 and clean systems without development tools were not available.
