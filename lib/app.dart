import 'package:material_ui/material_ui.dart';

import 'core/clock.dart';
import 'core/palette.dart';
import 'engine/game_config.dart';
import 'engine/game_engine.dart';
import 'l10n/app_localizations.dart';
import 'services/ads.dart';
import 'services/prefs.dart';
import 'services/sensory.dart';
import 'ui/arena_screen.dart';

/// Root MaterialApp wiring locale (Hinglish default / English) and dark theme.
class BillPayApp extends StatelessWidget {
  const BillPayApp({
    super.key,
    required this.prefs,
    this.ads,
    this.clock,
    this.engine,
    this.sensory,
    this.config = const GameConfig(),
  });

  final PrefsService prefs;
  final AdsService? ads;
  final AppClock? clock;
  final GameEngine? engine;
  final Sensory? sensory;
  final GameConfig config;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: prefs,
      builder: (context, _) {
        return MaterialApp(
          title: 'Bill Pay Selector',
          debugShowCheckedModeBanner: false,
          locale: Locale(prefs.localeCode),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: Palette.bgBottom,
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFA45CFF),
              secondary: Palette.orangePill,
              surface: Color(0xFF110A29),
            ),
            useMaterial3: true,
          ),
          home: ArenaScreen(
            prefs: prefs,
            ads: ads,
            clock: clock,
            engine: engine,
            sensory: sensory,
            config: config,
          ),
        );
      },
    );
  }
}
