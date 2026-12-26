# Changelog

## 0.9.4+5 — RC 5

- Show measured brightness with a percentage sign in a compact overlay. Keep the native volume indicator and remove the undocumented brightness service call.

## 0.9.3+4 — RC 4

- Request the native Windows 11 panel brightness indicator on adjustment only.
- Align publisher notices in the installer, About and LICENSE.

## 0.9.2+3 — RC 3

- Reveal the theme from the active button, with immediate switching for reduced motion.
- Bundle IBM Plex Sans Arabic in three weights and its OFL license.
- Set separate volume and display brightness speeds for both directions, preserving 1× by default.

## 0.9.1+2 — RC 2

- Reverse paired controls in the same swipe. Hold an endpoint to continue level changes.
- Use 1–25 point steps for screen brightness and volume. Removed sensitivity, timing and custom flyout controls from the interface.
- Route seek commands directly to foreground MPC-HC and retain Windows media sessions for other players. Refresh visible controls when a player starts.
- Recheck LampArray access on demand, show Dynamic Lighting settings and describe ASUS Fn fallback.
- Preserve installation identity, existing profile schema and local settings.

## 0.9.0+1 — 2026-12-19

First Windows x64 release candidate.

- Added native descriptor-based touchpad input and a standalone recognition engine with eight configurable zones and eleven motion slots per zone.
- Added seven initial profiles, local settings and backup, foreground rules and filtered profile transfer.
- Added Core Audio, WMI, optional monitor control, LampArray discovery, GSMTC, application actions and optional global shortcuts.
- Added Arabic and English views, light and dark themes, an interactive perspective touchpad, separate simulation, live diagnostics and a tray menu.
- Added optional sign-in launch, a focus-preserving overlay, single-instance handling and per-user installation.
- Fixed an initial HID diagnostic offset, device-registration loop, boolean WMI return handling, delayed media timeline updates, installer re-entry and missing switch semantics.

Remaining release gates include a validated physical swipe sequence, multi-device and OS qualification, long-duration stability testing, a commercial license decision and Authenticode signing. No update channel or default audio-output switching is provided.
