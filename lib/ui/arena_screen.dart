import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../core/clock.dart';
import '../core/palette.dart';
import '../engine/events.dart';
import '../engine/game_config.dart';
import '../engine/game_engine.dart';
import '../l10n/app_localizations.dart';
import '../render/arena_painter.dart';
import '../render/effects_layer.dart';
import '../services/ads.dart';
import '../services/audio.dart';
import '../services/prefs.dart';
import '../services/sensory.dart';
import 'banner_slot.dart';
import 'hint_label.dart';
import 'settings_sheet.dart';
import 'top_bar.dart';

/// Main full-bleed multi-touch party arena (§3.1, §6.5).
class ArenaScreen extends StatefulWidget {
  const ArenaScreen({
    super.key,
    required this.prefs,
    this.clock,
    this.engine,
    this.sensory,
    this.ads,
    this.config = const GameConfig(),
    this.showBannerDebugBorder = false,
  });

  final PrefsService prefs;
  final AppClock? clock;
  final GameEngine? engine;
  final Sensory? sensory;
  final AdsService? ads;
  final GameConfig config;
  final bool showBannerDebugBorder;

  @override
  State<ArenaScreen> createState() => _ArenaScreenState();
}

class _ArenaScreenState extends State<ArenaScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _gestureChannel = MethodChannel('billpay/gestures');

  late final AppClock _clock = widget.clock ?? StopwatchClock();
  late final bool _ownsEngine = widget.engine == null;
  late final GameEngine _engine =
      widget.engine ??
      GameEngine(
        cfg: widget.config.copyWith(mode: widget.prefs.mode),
        initialRound: widget.prefs.roundsToday,
      );
  late final bool _ownsSensory = widget.sensory == null;
  late final Sensory _sensory =
      widget.sensory ??
      Sensory(
        audio: SoLoudAudioBackend(),
        haptics: PlatformHapticBackend(),
        soundEnabled: widget.prefs.sound,
        hapticsEnabled: widget.prefs.haptics,
      );
  late final EffectsLayer _fx = EffectsLayer(
    enabled: _engine.cfg.enableFinaleFx,
  );
  late final ValueNotifier<double> _renderClock = ValueNotifier<double>(
    _clock.nowMs(),
  );
  late final Ticker _ticker;
  late final StreamSubscription<EngineEvent> _sub;

  final GlobalKey _menuKey = GlobalKey();
  final GlobalKey _controlsKey = GlobalKey();
  final GlobalKey _bannerKey = GlobalKey();

  String? _toastMessage;
  double _toastUntilMs = -1;
  Size? _lastExclusionSize;
  int? _lastBannerWidthDp;

  double get _now => _clock.nowMs();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.prefs.addListener(_syncPrefs);
    _syncPrefs();

    if (_ownsSensory) {
      _sensory.audio.init();
    }
    _enableWakelock();

    _ticker = createTicker((_) {
      final ms = _now;
      _renderClock.value = ms;
      _engine.tick(ms);
      _sensory.updateHoldProgress(
        _engine.holdProgress,
        active: _engine.phase == Phase.gather && _engine.holdProgress > 0,
      );
      if (_toastMessage != null && ms >= _toastUntilMs) {
        setState(() {
          _toastMessage = null;
        });
      }
    })..start();

    _sub = _engine.events.listen(_onEngineEvent);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _updateGestureExclusion();
      _maybeInitAds();
    });
  }

  void _syncPrefs() {
    _engine.setMode(widget.prefs.mode);
    _sensory.setSoundEnabled(widget.prefs.sound);
    _sensory.setHapticsEnabled(widget.prefs.haptics);
  }

  void _onEngineEvent(EngineEvent e) {
    final now = _now;
    switch (e) {
      case Locked(:final winnerId):
        final f = _engine.fingers[winnerId];
        if (f != null) {
          _fx.burst(f.pos, now);
        }
        widget.prefs.recordCompletedRound();
      case Eliminated(:final id):
        final f = _engine.fingers[id];
        if (f != null) {
          _fx.puff(f.pos, Palette.finger[f.colorIndex], now);
        }
      case RoundCancelled():
        if (mounted) {
          _showToast(AppLocalizations.of(context)?.toastCancel ?? '');
        }
      case Rejected():
        if (mounted) {
          _showToast(AppLocalizations.of(context)?.toastFull ?? '');
        }
      case RoundReset():
        _fx.clear();
        widget.ads?.maybeShowInterstitial(phase: _engine.phase);
      default:
        break;
    }
    _sensory.handle(e);
  }

  void _showToast(String message) {
    if (message.isEmpty) return;
    setState(() {
      _toastMessage = message;
      _toastUntilMs = _now + 1800;
    });
  }

  void _enableWakelock() {
    try {
      WakelockPlus.enable();
    } catch (_) {}
  }

  void _disableWakelock() {
    try {
      WakelockPlus.disable();
    } catch (_) {}
  }

  void _updateGestureExclusion() {
    if (!mounted) return;
    final size = MediaQuery.sizeOf(context);
    if (_lastExclusionSize == size) return;
    _lastExclusionSize = size;
    try {
      _gestureChannel.invokeMethod<void>('exclude');
    } catch (_) {}
  }

  void _maybeInitAds() {
    final ads = widget.ads;
    if (ads == null || !mounted) return;
    final widthDp = MediaQuery.sizeOf(context).width.truncate();
    if (_lastBannerWidthDp == widthDp) return;
    _lastBannerWidthDp = widthDp;
    ads.initialize(bannerWidthDp: widthDp);
  }

  Rect? _rectOf(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx == null) return null;
    final ro = ctx.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize) return null;
    final topLeft = ro.localToGlobal(Offset.zero);
    return topLeft & ro.size;
  }

  bool _inDeadZone(Offset globalPosition) {
    final menuRect = _rectOf(_menuKey);
    if (menuRect != null && menuRect.inflate(8.0).contains(globalPosition)) {
      return true;
    }
    final controlsRect = _rectOf(_controlsKey);
    if (controlsRect != null &&
        controlsRect.inflate(8.0).contains(globalPosition)) {
      return true;
    }
    final bannerRect = _rectOf(_bannerKey);
    if (bannerRect != null) {
      final guarded = Rect.fromLTRB(
        bannerRect.left,
        bannerRect.top - 16.0,
        bannerRect.right,
        bannerRect.bottom,
      );
      if (guarded.contains(globalPosition)) return true;
    }
    return false;
  }

  void _down(PointerDownEvent e) {
    if (e.kind != PointerDeviceKind.touch && !kDebugMode) return;
    if (_inDeadZone(e.position)) return;
    _engine.pointerDown(
      e.pointer,
      e.localPosition,
      _now,
      radiusMajor: e.radiusMajor,
    );
  }

  void _up(PointerEvent e) => _engine.pointerUp(e.pointer, _now);

  Future<void> _openSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SettingsSheet(prefs: widget.prefs, ads: widget.ads),
    );
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateGestureExclusion();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _engine.hardReset(_now); // R7
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.prefs.removeListener(_syncPrefs);
    _sub.cancel();
    _ticker.dispose();
    _renderClock.dispose();
    _disableWakelock();
    if (_ownsSensory) {
      _sensory.audio.dispose();
    }
    if (_ownsEngine) {
      _engine.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: _engine,
      builder: (context, child) {
        return PopScope(
          canPop: _engine.phase == Phase.idle,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              _engine.hardReset(_now);
            }
          },
          child: child!,
        );
      },
      child: Scaffold(
        backgroundColor: Palette.bgBottom,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.0, -0.7),
              radius: 1.2,
              colors: [Palette.bgTop, Palette.bgBottom],
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _down,
                  onPointerMove: (e) =>
                      _engine.pointerMove(e.pointer, e.localPosition),
                  onPointerUp: _up,
                  onPointerCancel: _up,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: ArenaPainter(
                        engine: _engine,
                        fx: _fx,
                        clock: _renderClock,
                      ),
                      size: Size.infinite,
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: TopBar(
                    engine: _engine,
                    prefs: widget.prefs,
                    menuKey: _menuKey,
                    controlsKey: _controlsKey,
                    onOpenSettings: _openSettings,
                    onSkinsTap: () => _showToast(l10n.skinsComingSoon),
                  ),
                ),
              ),
              if (_toastMessage != null)
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 138),
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC160D33),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Palette.glassBorder),
                        ),
                        child: Text(
                          _toastMessage!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFFF3EEFF),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 96),
                  child: HintLabel(_engine),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  top: false,
                  child: BannerSlot(
                    key: _bannerKey,
                    ads: widget.ads,
                    showDebugBorder: widget.showBannerDebugBorder,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
