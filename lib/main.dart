import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'application/control.dart';
import 'infrastructure/store.dart';
import 'presentation/home.dart';
import 'presentation/pad.dart';

void main(List<String> args) {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'IBM Plex Sans Arabic',
    ], await rootBundle.loadString('licenses/IBMPlexSansArabic.txt'));
  });
  runApp(
    ProviderScope(
      overrides: [
        controlProvider.overrideWith(
          (ref) => Control(Store.local())
            ..visible = !args.contains('--background')
            ..start(),
        ),
      ],
      child: const Tactora(),
    ),
  );
}

class Tactora extends ConsumerWidget {
  const Tactora({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (dark, ar, moving, visible) = ref.watch(
      controlProvider.select((c) => (c.s.dark, c.s.ar, c.animate, c.visible)),
    );
    if (!visible) return const SizedBox.shrink();
    final primary = dark ? cyan : const Color(0xff006c70);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: dark ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: primary,
          onPrimary: dark ? ink : Colors.white,
          surface: dark ? const Color(0xff141e2f) : Colors.white,
          onSurface: dark ? snow : ink,
          onSurfaceVariant: dark ? muted : const Color(0xff50647b),
        );
    return MaterialApp(
      title: 'TACTORA',
      debugShowCheckedModeBanner: false,
      locale: Locale(ar ? 'ar' : 'en'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      themeAnimationDuration: Duration.zero,
      theme: ThemeData(
        colorScheme: scheme,
        scaffoldBackgroundColor: dark ? ink : const Color(0xffeef3f9),
        fontFamily: 'Plex',
        fontFamilyFallback: const ['Segoe UI'],
        useMaterial3: true,
        visualDensity: VisualDensity.standard,
        tooltipTheme: const TooltipThemeData(
          waitDuration: Duration(milliseconds: 370),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      builder: (context, child) => TickerMode(
        enabled: visible,
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations:
                !moving || MediaQuery.disableAnimationsOf(context),
          ),
          child: child!,
        ),
      ),
      home: const Home(),
    );
  }
}
