# Dependency inventory

The lockfile pins the following direct, transitive and test packages. Flutter includes the runtime notice collection under data/flutter_assets/NOTICES.Z and displays it in About. Source packages include copies of the license files under licenses/.

| Package | Version | License text |
|---|---|---|
| async | 2.13.1 | [BSD 3-Clause](licenses/async.txt) |
| boolean_selector | 2.1.2 | [BSD 3-Clause](licenses/boolean_selector.txt) |
| characters | 1.4.1 | [BSD 3-Clause](licenses/characters.txt) |
| clock | 1.1.3 | [Apache 2.0](licenses/clock.txt) |
| collection | 1.19.1 | [BSD 3-Clause](licenses/collection.txt) |
| crypto | 3.0.8 | [BSD 3-Clause](licenses/crypto.txt) |
| cupertino_ui | 1.1.8 | [BSD 3-Clause](licenses/cupertino_ui.txt) |
| fake_async | 1.3.3 | [Apache 2.0](licenses/fake_async.txt) |
| fixnum | 1.1.1 | [BSD 3-Clause](licenses/fixnum.txt) |
| flutter | Flutter 3.50.2 | [BSD 3-Clause](licenses/flutter.txt) |
| flutter_lints | 6.0.0 | [BSD 3-Clause](licenses/flutter_lints.txt) |
| flutter_localizations | Flutter 3.50.2 | [BSD 3-Clause](licenses/flutter_localizations.txt) |
| flutter_riverpod | 3.5.0 | [MIT](licenses/flutter_riverpod.txt) |
| flutter_test | Flutter 3.50.2 | [BSD 3-Clause](licenses/flutter_test.txt) |
| intl | 0.20.3 | [BSD 3-Clause](licenses/intl.txt) |
| leak_tracker | 11.0.2 | [BSD 3-Clause](licenses/leak_tracker.txt) |
| leak_tracker_flutter_testing | 3.0.10 | [BSD 3-Clause](licenses/leak_tracker_flutter_testing.txt) |
| leak_tracker_testing | 3.0.2 | [BSD 3-Clause](licenses/leak_tracker_testing.txt) |
| lints | 6.1.0 | [BSD 3-Clause](licenses/lints.txt) |
| listen | 1.0.1 | [BSD 3-Clause](licenses/listen.txt) |
| matcher | 0.12.20 | [BSD 3-Clause](licenses/matcher.txt) |
| material_color_utilities | 0.13.0 | [Apache 2.0](licenses/material_color_utilities.txt) |
| material_ui | 1.14.0 | [BSD 3-Clause](licenses/material_ui.txt) |
| meta | 1.19.0 | [BSD 3-Clause](licenses/meta.txt) |
| path | 1.9.1 | [BSD 3-Clause](licenses/path.txt) |
| riverpod | 3.5.0 | [MIT](licenses/riverpod.txt) |
| sky_engine | Flutter 3.50.2 | [Flutter engine and bundled notices](licenses/sky_engine.txt) |
| source_span | 1.10.2 | [BSD 3-Clause](licenses/source_span.txt) |
| stack_trace | 1.12.2 | [BSD 3-Clause](licenses/stack_trace.txt) |
| state_notifier | 1.0.0 | [MIT](licenses/state_notifier.txt) |
| stream_channel | 2.1.4 | [BSD 3-Clause](licenses/stream_channel.txt) |
| string_scanner | 1.4.1 | [BSD 3-Clause](licenses/string_scanner.txt) |
| term_glyph | 1.2.2 | [BSD 3-Clause](licenses/term_glyph.txt) |
| test_api | 0.7.14 | [BSD 3-Clause](licenses/test_api.txt) |
| uuid | 4.7.0 | [MIT](licenses/uuid.txt) |
| vector_math | 2.4.3 | [BSD 3-Clause](licenses/vector_math.txt) |
| vm_service | 15.4.0 | [BSD 3-Clause](licenses/vm_service.txt) |

## Windows and tooling

Flutter 3.50.2 stable with Dart 3.14.2. The Windows x64 runner is derived from the Flutter desktop template. Flutter engine 243fd89367 and ICU are covered by the [engine notices](licenses/sky_engine.txt). Material Icons are distributed with Flutter. IBM Plex Sans Arabic Regular, SemiBold and Bold are bundled unchanged from [Google Fonts](https://github.com/google/fonts/tree/main/ofl/ibmplexsansarabic) under the [SIL Open Font License 1.1](licenses/IBMPlexSansArabic.txt). Segoe UI is a system fallback. No system font files are copied.

The app-local Microsoft Visual C++ 14.44 runtime DLLs are Microsoft redistributables. See the [Visual Studio 2022 redistribution list](https://learn.microsoft.com/visualstudio/releases/2022/redistribution) and the applicable Microsoft license. Microsoft Windows SDK 10.0.26100, MSVC 19.44, CMake 3.31.6 and Ninja 1.13.2 are build tools. No compiler, SDK or developer environment is included.

Inno Setup 6.7.3 generates the installer and uninstaller. Its [license](https://jrsoftware.org/files/is/license.txt) applies to those components. Review commercial licensing and Microsoft redistribution rights before commercial distribution. Python and Pillow are optional to regenerate the original brand assets.
