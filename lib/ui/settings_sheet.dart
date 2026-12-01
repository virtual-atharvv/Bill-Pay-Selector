import 'package:material_ui/material_ui.dart';

import '../core/palette.dart';
import '../engine/game_config.dart';
import '../l10n/app_localizations.dart';
import '../services/ads.dart';
import '../services/prefs.dart';

/// Modal settings sheet opened from the top-left `≡` button (§8).
class SettingsSheet extends StatelessWidget {
  const SettingsSheet({
    super.key,
    required this.prefs,
    this.ads,
    this.appVersion = '1.0.0',
  });

  final PrefsService prefs;
  final AdsService? ads;
  final String appVersion;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: ListenableBuilder(
        listenable: prefs,
        builder: (context, _) {
          return Container(
            decoration: const BoxDecoration(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              border: Border(
                top: BorderSide(color: Palette.glassBorder),
              ),
            ),
            child: Material(
              color: const Color(0xFF110A29),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              clipBehavior: Clip.antiAlias,
              child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Palette.glassBorder,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.settingsTitle,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFF3EEFF),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.gameModeLabel,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Palette.text,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _ModeCard(
                    title: l10n.modeHop,
                    description: l10n.modeHopDesc,
                    selected: prefs.mode == GameMode.hopAndLock,
                    onTap: () => prefs.setMode(GameMode.hopAndLock),
                  ),
                  const SizedBox(height: 8),
                  _ModeCard(
                    title: l10n.modeElim,
                    description: l10n.modeElimDesc,
                    selected: prefs.mode == GameMode.elimination,
                    onTap: () => prefs.setMode(GameMode.elimination),
                  ),
                  const SizedBox(height: 14),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      l10n.soundLabel,
                      style: const TextStyle(color: Color(0xFFF3EEFF)),
                    ),
                    activeThumbColor: const Color(0xFFA45CFF),
                    value: prefs.sound,
                    onChanged: prefs.setSound,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      l10n.hapticsLabel,
                      style: const TextStyle(color: Color(0xFFF3EEFF)),
                    ),
                    activeThumbColor: const Color(0xFFA45CFF),
                    value: prefs.haptics,
                    onChanged: prefs.setHaptics,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        l10n.languageLabel,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Color(0xFFF3EEFF),
                        ),
                      ),
                      const Spacer(),
                      SegmentedButton<String>(
                        segments: [
                          ButtonSegment(
                            value: 'hi',
                            label: Text(l10n.languageHinglish),
                          ),
                          ButtonSegment(
                            value: 'en',
                            label: Text(l10n.languageEnglish),
                          ),
                        ],
                        selected: {prefs.localeCode},
                        onSelectionChanged: (sel) {
                          if (sel.isNotEmpty) {
                            prefs.setLocaleCode(sel.first);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    l10n.howItWorksTitle,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Palette.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.howItWorksBody,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: Palette.text.withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => _showPrivacyDialog(context, l10n),
                        child: Text(l10n.privacyPolicyLabel),
                      ),
                      if (ads?.privacyOptionsRequired == true)
                        TextButton(
                          onPressed: () => ads!.showPrivacyOptionsForm(),
                          child: Text(l10n.privacyOptionsLabel),
                        ),
                      const Spacer(),
                      Text(
                        l10n.versionLabel(appVersion),
                        style: TextStyle(
                          fontSize: 12,
                          color: Palette.text.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ),
          );
        },
      ),
    );
  }

  void _showPrivacyDialog(BuildContext context, AppLocalizations l10n) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF150D33),
        title: Text(
          l10n.privacyPolicyLabel,
          style: const TextStyle(color: Color(0xFFF3EEFF)),
        ),
        content: const Text(
          'Bill Pay Selector runs 100% offline with no accounts, analytics, '
          'or real-money payments. Settings and today\'s round count stay on '
          'your device. Google Mobile Ads SDK may process Advertising ID and '
          'ad diagnostics according to your consent choice.',
          style: TextStyle(color: Palette.text, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0x28A45CFF)
              : Palette.glass,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? const Color(0xFFA45CFF)
                : Palette.glassBorder,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: selected ? const Color(0xFFA45CFF) : Palette.text,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFF3EEFF),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Palette.text.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
