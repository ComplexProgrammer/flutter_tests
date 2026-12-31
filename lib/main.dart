import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tests/core/app_state.dart';
import 'package:flutter_tests/core/l10n.dart';
import 'package:flutter_tests/core/reminders.dart';
import 'package:flutter_tests/core/theme.dart';
import 'package:flutter_tests/data/api.dart';
import 'package:flutter_tests/features/onboarding_screen.dart';
import 'package:flutter_tests/features/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final state = await AppState.load();
  Api.init(state.prefs);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Overpass',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  unawaited(Reminders.refresh());
  runApp(const SchoolTestsApp());
}

class SchoolTestsApp extends StatelessWidget {
  const SchoolTestsApp({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => MaterialApp(
        title: translate(state.lang, 'app_name'),
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: state.themeMode,
        locale: state.lang.locale,
        supportedLocales: AppLang.values.map((l) => l.locale).toSet(),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        scrollBehavior: const MaterialScrollBehavior().copyWith(
          dragDevices: PointerDeviceKind.values.toSet(),
        ),
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final system = mq.textScaler.scale(1);
          return MediaQuery(
            data: mq.copyWith(
              textScaler: TextScaler.linear(
                (system * state.textScale).clamp(0.8, 2.0),
              ),
            ),
            child: child!,
          );
        },
        home: state.onboardingSeen ? const Shell() : const OnboardingScreen(),
      ),
    );
  }
}
