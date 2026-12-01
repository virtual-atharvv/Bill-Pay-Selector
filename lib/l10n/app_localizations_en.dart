// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get hintIdle =>
      'Everyone, rest a finger on the screen · 2 to 10 players';

  @override
  String get hintNeedOne => 'One more finger needed';

  @override
  String hintHold(int n) {
    return 'Hold steady · $n players';
  }

  @override
  String get hintLock => 'This circle pays · lift your fingers';

  @override
  String get toastCancel => 'Round cancelled · don\'t lift mid-round';

  @override
  String get toastFull => 'Maximum 10 fingers';

  @override
  String get modeHop => 'Hop & lock';

  @override
  String get modeElim => 'Elimination';

  @override
  String get modeHopDesc =>
      'The glow hops, one circle swells, that person pays';

  @override
  String get modeElimDesc =>
      'Each round one circle is out; the last one left pays';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get gameModeLabel => 'Game mode';

  @override
  String get soundLabel => 'Sound';

  @override
  String get hapticsLabel => 'Haptics';

  @override
  String get languageLabel => 'Language';

  @override
  String get languageHinglish => 'Hinglish';

  @override
  String get languageEnglish => 'English';

  @override
  String get howItWorksTitle => 'How it works';

  @override
  String get howItWorksBody =>
      '1. Everyone rests one finger on the table screen (2–10 players).\n2. Hold steady for 2 seconds while the neon rings speed up.\n3. Note: lifting early or triggering a 3-finger screenshot gesture cancels the round.';

  @override
  String get privacyPolicyLabel => 'Privacy Policy';

  @override
  String get privacyOptionsLabel => 'Ad Privacy Options';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get skinsComingSoon => 'Skins arriving in v1.1';
}
