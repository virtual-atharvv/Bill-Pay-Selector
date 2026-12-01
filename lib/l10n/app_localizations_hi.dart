// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get hintIdle => 'Sab apni ungli screen par rakho · 2 se 10 log';

  @override
  String get hintNeedOne => 'Ek aur ungli chahiye';

  @override
  String hintHold(int n) {
    return 'Pakde raho · $n players';
  }

  @override
  String get hintLock => 'Is circle ko bill bharna hai · ungliyan hatao';

  @override
  String get toastCancel => 'Round cancel · beech mein ungli mat uthao';

  @override
  String get toastFull => 'Maximum 10 ungliyan';

  @override
  String get modeHop => 'Hop & lock';

  @override
  String get modeElim => 'Elimination';

  @override
  String get modeHopDesc =>
      'Glow ghoomta hai, ek circle phoolta hai, wahi bharta hai';

  @override
  String get modeElimDesc =>
      'Har round ek circle bahar, aakhri bacha circle bill bharega';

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
  String get howItWorksTitle => 'Kaise khelte hain';

  @override
  String get howItWorksBody =>
      '1. Sab apni ek ungli screen par rakho (2–10 log).\n2. 2 second pakde raho jab tak rings tez ghoomne lagen.\n3. Dhyan: beech mein ungli uthana ya 3-finger screenshot gesture round cancel kar dega.';

  @override
  String get privacyPolicyLabel => 'Privacy Policy';

  @override
  String get privacyOptionsLabel => 'Ad Privacy Options';

  @override
  String versionLabel(String version) {
    return 'Version $version';
  }

  @override
  String get skinsComingSoon => 'Skins v1.1 mein aayenge';
}
