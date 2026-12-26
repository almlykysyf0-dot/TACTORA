# TACTORA architecture

## Control flow

    Windows touchpad collection 0x0D / 0x05
      -> WM_INPUT in the Win32 host
      -> HID descriptor decoder and multi-report assembler
      -> native gesture state machine
      -> tactora/edge MethodChannel event
      -> Riverpod controller and active profile
      -> native action
      -> worker thread for COM, WinRT and monitor calls
      -> main-thread result and readback. Windows owns indicators

A local mutex prevents duplicate processes within the interactive session. The first window owns the tray icon and raw input registration. A second foreground launch asks it to show. Closing hides it when the tray is available. Quit removes the tray icon, unregisters input and hotkeys and joins the worker. Device arrival, removal and resume messages trigger a rescan without duplicating registrations.

## Source map

| Area | Source | Responsibility |
|---|---|---|
| Presentation | lib/main.dart, lib/presentation | RTL and LTR, themes, pages, CustomPainter surface, transforms, motion and contact trail |
| Application | lib/application/control.dart | Riverpod, capability snapshots, foreground rules, channel dispatch and profile generation IDs |
| Domain | lib/domain/model.dart | Bounded preferences, profiles, motion bindings, tap conflict rules, transfer filtering |
| Storage | lib/infrastructure/store.dart | Local or portable JSON, replacement and previous version backup |
| Runner | windows/runner/main.cpp, flutter_window.cpp | Lifetime, DPI-aware window and Flutter engine |
| Compatibility | windows/runner/native/touchpad.h, device_info.h | HID registration, descriptor, frame assembly, driver service and version |
| Recognition | windows/runner/core/gesture.h | Standalone C++17 recognizer independent of Flutter |
| Dispatch | windows/runner/native/runtime.h | Channel conversion, generation checks, bounded queue, tray and lifecycle |
| System | windows/runner/native/controls.cpp, shell.h | Audio, WMI, DDC/CI, LampArray, GSMTC, app targets, hotkeys and sign-in |
| Media | windows/runner/native/mpc.h | Foreground-only MPC-HC native seek routing |
| Release | installer/TACTORA.iss, tools/release.ps1 | Per-user deployment, hashes, isolated build fallback and optional signing |
| QA | test and tools | Unit, widget, HID, system integration and packaging checks |

## Recognition and updates

The first usable descriptor supplies logical X/Y limits for each link collection. A zero device handle is accepted only when a single pad was enumerated. Tip and confidence bits gate active coordinates. Reports are grouped by contact count. Unsafe contacts, unexpected finger changes, report gaps or more than two contacts block recognition until lift. A center start stays ineligible. No pointer position is used by the recognizer.

Zones 0–3 are left, right, top and bottom. Zones 4–7 are the corners in row order. Zone 8 is the center. Motion IDs 0–10 follow the ordered motions list. A persistent slot is 11 times the zone plus the motion. One sequence locks the starting zone and axis. Matching opposite action IDs allow a change of direction after 3.2% reverse travel. Assigned corners own the entire overlap. Other corners use dominant movement and a configured tie priority. Swipe recognition uses distance, time, speed, cooldown and fixed repeat intervals. Level controls repeat near the last 4.5% after 180 ms of dwell, at a default interval of 105 ms with valid contact reports. Endpoint readback suppresses repeat until reversal or a new contact. Seeking and zoom require movement.

Configuration changes replace the native settings and reset recognition. Older generation events are ignored. Slider saves are debounced by 180 ms. The native queue holds up to five pending control requests. Slow providers may delay subsequent operations. The main thread processes window messages independently. Raw traces reach Dart only during live testing, apart from recognized commands. Simulation stays in the UI. The visible widget tree is removed when the window is hidden and the controller remains active.

## RC 3 appearance and speed

The Flutter home screen captures its prior paint layer once per appearance change. A 420 ms circular clip reveals the new theme from the invoking control. The frame is discarded on completion, replacement or disposal. Reduced motion bypasses capture. Speed is stored separately from step size. The native engine scales repeat intervals and repeat travel while retaining the activation, reversal and dwell thresholds.

## Extension points

Add new motions to both enumerations and migrate slot keys with tests for older files. Add keyboard adapters only with documented capability, write and readback APIs. Remaining work includes native ARM64, explicit device selection, independent timeouts for slow adapters, expanded accessibility tests and signed update distribution. A future update channel needs user controls, authenticated releases and rollback tests.

## Native brightness feedback

The COM worker requests the Windows 11 shell brightness flyout only for internal brightness adjustments. The optional service is undocumented and may change between builds. The request is independent of WMI success reporting. No volume key, keyboard injection, overlay, driver or elevated process is used for this indicator. See the [community compatibility notes](https://gist.github.com/qwerty12/4b3f41eb61724cd9e8f2bb5cc15c33c2).
