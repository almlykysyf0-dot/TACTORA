# Performance report — Windows x64

RC 2 • The updated native engine ran 47 checks plus 1.5 million synthetic frames in a measured loop of 28,582 μs on one run. Gesture, device and live-test pages refresh media capabilities every two seconds while visible. No media polling timer remains active when hidden. New full-package idle measurements remain pending.

## RC 1 historical measurements

Measured on the ASUS FA507NVR with Windows 11 build 26200.9711. Release AOT, sign-in style hidden start, default preferences, automatic profile switching off, no continuous input. A PowerShell monitor sampled process memory and handles every five seconds after a three-second warm-up.

| Metric | Final installed copy | Final extracted portable ZIP |
|---|---:|---:|
| Process launch to first detected hidden window | 59 ms | 111 ms |
| Observation interval | 10.026 s | 80.156 s |
| CPU time accumulated | 62.5 ms | 500 ms |
| Average equivalent share of one logical core | 0.62% | 0.62% |
| Working set, start to end | 102.22 → 102.22 MiB | 103.05 → 102.95 MiB |
| Private memory, start to end | 113.94 → 113.94 MiB | 113.42 → 113.21 MiB |
| Process handle count, start to end | 685 → 685 | 685 → 670 |
| Exit status | 0 | 0 |

The window measurement includes polling overhead. It does not measure time to first visible frame or complete device readiness. CPU is process time divided by elapsed time, expressed as a percentage of one logical processor. Private memory and working set describe different accounting measures.

## Changes driven by measurements

An early implementation re-registered input on arrival notifications, causing repeated notifications and 57,687.5 ms of CPU over 40,089 ms. Reusing the registration reduced CPU time to 328.125 ms over 60,111 ms in a subsequent run. Removing the UI subtree on hidden startup reduced the observed working set from about 135 MiB to about 102–103 MiB. An additional 90-second run ended at 102.25 MiB, 670 handles and 421.875 ms CPU.

The final native release-mode microbenchmark processed 1,500,000 synthetic frames, including 500,000 accepted actions, in 26,051 microseconds. This isolates the C++ state machine. HID delivery, Flutter, Windows actions and display latency were excluded.

## Limits

No sustained growth appeared in the short idle sample. This does not exclude leaks under extended load. No multi-hour soak, dedicated heap profiler, energy measurement, battery comparison, actual login timing or full screen-reader overhead measurement was completed. Measure real HID latency, additional resident memory after opening the UI, slow WMI and DDC/CI behavior and automatic profile polling on target models before setting a production budget.
