import 'package:billpay/app.dart';
import 'package:billpay/core/clock.dart';
import 'package:billpay/core/rng.dart';
import 'package:billpay/engine/game_config.dart';
import 'package:billpay/engine/game_engine.dart';
import 'package:billpay/services/audio.dart';
import 'package:billpay/services/prefs.dart';
import 'package:billpay/services/sensory.dart';
import 'package:billpay/ui/banner_slot.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _NoopAudio implements AudioBackend {
  @override
  Future<void> init() async {}

  @override
  void playSfx(String name, {double volume = 1.0, double speed = 1.0}) {}

  @override
  void updateRiser(double progress, bool active) {}

  @override
  void stopRiser() {}

  @override
  Future<void> dispose() async {}
}

class _NoopHaptics implements HapticBackend {
  @override
  Future<void> lightTap(int durationMs) async {}

  @override
  Future<void> vibratePattern(List<int> pattern) async {}
}

Future<void> _pumpMs(
  WidgetTester tester,
  FakeClock clock,
  int totalMs, {
  int stepMs = 50,
}) async {
  var elapsed = 0;
  while (elapsed < totalMs) {
    final dt = (totalMs - elapsed).clamp(0, stepMs);
    clock.advance(dt.toDouble());
    await tester.pump(Duration(milliseconds: dt));
    elapsed += dt;
  }
}

void main() {
  testWidgets('4-finger round reaches lock and resets when all lift (§12.2)', (
    tester,
  ) async {
    final clock = FakeClock();
    final prefs = PrefsService.inMemory();
    final engine = GameEngine(rng: SeededRng(42));
    final sensory = Sensory(audio: _NoopAudio(), haptics: _NoopHaptics());

    await tester.pumpWidget(
      BillPayApp(
        prefs: prefs,
        clock: clock,
        engine: engine,
        sensory: sensory,
      ),
    );
    await tester.pump();

    // Default tone is Hinglish (§3.5).
    expect(find.textContaining('Sab apni ungli'), findsOneWidget);

    final g1 = await tester.startGesture(const Offset(100, 250), pointer: 1);
    final g2 = await tester.startGesture(const Offset(260, 250), pointer: 2);
    final g3 = await tester.startGesture(const Offset(100, 420), pointer: 3);
    final g4 = await tester.startGesture(const Offset(260, 420), pointer: 4);
    await tester.pump();

    expect(engine.phase, Phase.gather);
    expect(engine.fingers.length, 4);

    // Advance 2.1s for hold -> should enter hop.
    await _pumpMs(tester, clock, 2100);
    expect(engine.phase, Phase.hop);

    // Advance 6.0s -> should reach lock.
    await _pumpMs(tester, clock, 6000);
    expect(engine.phase, Phase.lock);
    expect(engine.round, 1);

    // Lift all 4 fingers -> resets to idle.
    await g1.up();
    await g2.up();
    await g3.up();
    await g4.up();
    await tester.pump();

    expect(engine.phase, Phase.idle);
    expect(engine.fingers, isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
    engine.dispose();
  });

  testWidgets('dead zones ignore touches on banner slot and top bar (§12.2)', (
    tester,
  ) async {
    final clock = FakeClock();
    final prefs = PrefsService.inMemory();
    final engine = GameEngine(rng: SeededRng(1));
    final sensory = Sensory(audio: _NoopAudio(), haptics: _NoopHaptics());

    await tester.pumpWidget(
      BillPayApp(
        prefs: prefs,
        clock: clock,
        engine: engine,
        sensory: sensory,
      ),
    );
    await tester.pump();

    final bannerBox = tester.getRect(find.byType(BannerSlot));
    // Touch inside banner slot + 10dp above it (within 16dp guard)
    final gBanner = await tester.startGesture(
      Offset(bannerBox.center.dx, bannerBox.top - 8),
      pointer: 10,
    );
    await tester.pump();
    expect(engine.fingers, isEmpty);
    await gBanner.up();

    // Touch near top-left menu icon
    final gMenu = await tester.startGesture(const Offset(24, 24), pointer: 11);
    await tester.pump();
    expect(engine.fingers, isEmpty);
    await gMenu.up();

    await tester.pumpWidget(const SizedBox.shrink());
    engine.dispose();
  });

  testWidgets('app pause mid-hop hard resets engine (§12.2)', (tester) async {
    final clock = FakeClock();
    final prefs = PrefsService.inMemory();
    final engine = GameEngine(rng: SeededRng(5));
    final sensory = Sensory(audio: _NoopAudio(), haptics: _NoopHaptics());

    await tester.pumpWidget(
      BillPayApp(
        prefs: prefs,
        clock: clock,
        engine: engine,
        sensory: sensory,
      ),
    );
    await tester.pump();

    final g1 = await tester.startGesture(const Offset(120, 300), pointer: 1);
    final g2 = await tester.startGesture(const Offset(240, 300), pointer: 2);
    await _pumpMs(tester, clock, 2100);
    expect(engine.phase, Phase.hop);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(engine.phase, Phase.idle);
    expect(engine.fingers, isEmpty);

    await g1.up();
    await g2.up();
    await tester.pumpWidget(const SizedBox.shrink());
    engine.dispose();
  });

  testWidgets('settings sheet toggles mode and language (V-21)', (
    tester,
  ) async {
    final clock = FakeClock();
    final prefs = PrefsService.inMemory();
    final engine = GameEngine(rng: SeededRng(3));
    final sensory = Sensory(audio: _NoopAudio(), haptics: _NoopHaptics());

    await tester.pumpWidget(
      BillPayApp(
        prefs: prefs,
        clock: clock,
        engine: engine,
        sensory: sensory,
      ),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Elimination'));
    await tester.pump();
    expect(prefs.mode, GameMode.elimination);
    expect(engine.mode, GameMode.elimination);

    await tester.tap(find.text('English'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(prefs.localeCode, 'en');

    // Close sheet and confirm English hint copy renders.
    Navigator.of(tester.element(find.text('Settings'))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Everyone, rest a finger'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    engine.dispose();
  });

  testWidgets('mid-hop lift cancels with toast, 11th finger shows full toast', (
    tester,
  ) async {
    final clock = FakeClock();
    final prefs = PrefsService.inMemory();
    final engine = GameEngine(rng: SeededRng(8));
    final sensory = Sensory(audio: _NoopAudio(), haptics: _NoopHaptics());

    await tester.pumpWidget(
      BillPayApp(
        prefs: prefs,
        clock: clock,
        engine: engine,
        sensory: sensory,
      ),
    );
    await tester.pump();

    // Place 10 fingers
    final gestures = <TestGesture>[];
    for (var i = 0; i < 10; i++) {
      gestures.add(
        await tester.startGesture(
          Offset(40.0 + (i % 5) * 60, 220.0 + (i ~/ 5) * 140),
          pointer: i + 1,
        ),
      );
    }
    await tester.pump();
    expect(engine.fingers.length, 10);

    // 11th finger rejected with Hinglish toast
    final g11 = await tester.startGesture(const Offset(180, 480), pointer: 11);
    await tester.pump();
    expect(engine.fingers.length, 10);
    expect(find.text('Maximum 10 ungliyan'), findsOneWidget);
    await g11.up();

    // Advance into hop, then lift 1 finger -> cancels with toast
    await _pumpMs(tester, clock, 2100);
    expect(engine.phase, Phase.hop);
    await gestures.first.up();
    await tester.pump();
    expect(engine.phase, Phase.gather);
    expect(find.textContaining('Round cancel'), findsOneWidget);

    for (final g in gestures.skip(1)) {
      await g.up();
    }
    await tester.pumpWidget(const SizedBox.shrink());
    engine.dispose();
  });

  testWidgets('Elimination mode widget round reaches lock and back cancels round', (
    tester,
  ) async {
    final clock = FakeClock();
    final prefs = PrefsService.inMemory();
    await prefs.setMode(GameMode.elimination);
    final engine = GameEngine(
      cfg: const GameConfig(mode: GameMode.elimination),
      rng: SeededRng(17),
    );
    final sensory = Sensory(audio: _NoopAudio(), haptics: _NoopHaptics());

    await tester.pumpWidget(
      BillPayApp(
        prefs: prefs,
        clock: clock,
        engine: engine,
        sensory: sensory,
      ),
    );
    await tester.pump();

    final g1 = await tester.startGesture(const Offset(100, 260), pointer: 1);
    final g2 = await tester.startGesture(const Offset(260, 260), pointer: 2);
    final g3 = await tester.startGesture(const Offset(180, 420), pointer: 3);
    await tester.pump();

    // Back press during active gather cancels round instead of exiting.
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(engine.phase, Phase.idle);

    await g1.up();
    await g2.up();
    await g3.up();

    // Play a full 3-finger elimination round to lock.
    final f1 = await tester.startGesture(const Offset(100, 260), pointer: 21);
    final f2 = await tester.startGesture(const Offset(260, 260), pointer: 22);
    final f3 = await tester.startGesture(const Offset(180, 420), pointer: 23);
    await _pumpMs(tester, clock, 2100);
    expect(engine.phase, Phase.hop);
    await _pumpMs(tester, clock, 8000);
    expect(engine.phase, Phase.lock);
    expect(engine.eliminated.length, 2);

    await f1.up();
    await f2.up();
    await f3.up();
    await tester.pump();
    expect(engine.phase, Phase.idle);

    await tester.pumpWidget(const SizedBox.shrink());
    engine.dispose();
  });
}
