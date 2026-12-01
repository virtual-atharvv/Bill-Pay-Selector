import 'package:material_ui/material_ui.dart';

import '../core/palette.dart';
import '../engine/game_engine.dart';
import '../services/prefs.dart';

/// Top bar (48 dp inside SafeArea): hamburger menu left, 3 glass chips + orange
/// round-counter pill on the right (§3.1, §3.5).
class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    required this.engine,
    required this.prefs,
    required this.menuKey,
    required this.controlsKey,
    required this.onOpenSettings,
    required this.onSkinsTap,
  });

  final GameEngine engine;
  final PrefsService prefs;
  final GlobalKey menuKey;
  final GlobalKey controlsKey;
  final VoidCallback onOpenSettings;
  final VoidCallback onSkinsTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            SizedBox(
              key: menuKey,
              width: 48,
              height: 48,
              child: IconButton(
                onPressed: onOpenSettings,
                icon: const Icon(
                  Icons.menu_rounded,
                  size: 24,
                  color: Palette.text,
                ),
                tooltip: 'Settings',
              ),
            ),
            const Spacer(),
            ListenableBuilder(
              listenable: Listenable.merge([engine, prefs]),
              builder: (context, _) {
                return Row(
                  key: controlsKey,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _GlassChip(
                      icon: prefs.sound
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      active: prefs.sound,
                      tooltip: 'Sound',
                      onTap: () => prefs.setSound(!prefs.sound),
                    ),
                    const SizedBox(width: 8),
                    _GlassChip(
                      icon: prefs.haptics
                          ? Icons.vibration_rounded
                          : Icons.smartphone_rounded,
                      active: prefs.haptics,
                      tooltip: 'Haptics',
                      onTap: () => prefs.setHaptics(!prefs.haptics),
                    ),
                    const SizedBox(width: 8),
                    _GlassChip(
                      icon: Icons.lock_outline_rounded,
                      active: false,
                      tooltip: 'Skins (v1.1)',
                      onTap: onSkinsTap,
                    ),
                    const SizedBox(width: 10),
                    Container(
                      height: 28,
                      constraints: const BoxConstraints(minWidth: 36),
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Palette.orangePill,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '${engine.round}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF140B29),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({
    required this.icon,
    required this.active,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = active
        ? const Color(0xFFA45CFF)
        : Palette.text.withValues(alpha: 0.45);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Palette.glass,
              border: Border.all(
                color: active
                    ? const Color(0x66A45CFF)
                    : Palette.glassBorder,
              ),
            ),
            child: Icon(icon, size: 17, color: accent),
          ),
        ),
      ),
    );
  }
}
