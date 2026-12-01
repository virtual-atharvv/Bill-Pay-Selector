import 'package:flutter/widgets.dart';

import '../core/palette.dart';
import '../engine/game_engine.dart';
import '../l10n/app_localizations.dart';

/// Bottom arena hint label (15 sp, α 0.85, hidden during hop suspense, §3.5).
class HintLabel extends StatelessWidget {
  const HintLabel(this.engine, {super.key});

  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return IgnorePointer(
      child: ListenableBuilder(
        listenable: engine,
        builder: (context, _) {
          final visible = engine.phase != Phase.hop;
          final text = switch (engine.phase) {
            Phase.idle => l10n.hintIdle,
            Phase.gather =>
              engine.fingers.length < engine.cfg.minPlayers
                  ? l10n.hintNeedOne
                  : l10n.hintHold(engine.fingers.length),
            Phase.hop => '',
            Phase.lock => l10n.hintLock,
          };
          return AnimatedOpacity(
            opacity: visible ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 160),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.2,
                  color: Palette.text,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
