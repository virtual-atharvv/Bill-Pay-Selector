# Bill Pay Selector

A Flutter-based Android party game that randomly selects who pays the bill. Everyone places a finger on the screen, neon rings appear beneath their fingers, and a red-pink glow hops between the players before revealing the selected person.

> **Status:** Under development. See [`implementation.md`](implementation.md) for the detailed product and engineering specification.

## Download

Download the Android APK and install it on your device.

[Download Bill Pay Selector APK](http://www.mediafire.com/file/jf2wpqt3wmlp1rh/app-debug.apk)

> Note: This is a debug build. Android may display a warning when installing
> an APK from an external source. Only install it if you trust the source.

## Features

- **2–10 players:** Supports simultaneous multi-touch input.
- **Hop & Lock mode:** The glow hops between players before one circle swells to reveal the payer.
- **Elimination mode:** Players are eliminated one by one; the last remaining player pays.
- **Offline gameplay:** No account, sign-in, or internet connection required for the game itself.
- **Neon ring visuals:** Distinct colours, animated segmented rings, glow, and reveal effects.
- **Sound and haptics:** Optional sensory feedback.
- **English and Hindi/Hinglish strings:** Localized game text.
- **Android first:** Portrait-oriented native Flutter experience.

The app does not process real payments. Players settle the bill themselves.

## How to play

1. Open the game and choose a mode in Settings.
2. Each player places and holds one finger on the screen.
3. Once the player count and hold requirements are met, the reveal begins.
4. In **Hop & Lock**, the final highlighted circle identifies the payer.
5. In **Elimination**, circles are eliminated until the last remaining player is selected.
6. Lift all fingers after the reveal to reset for another round.

A round is cancelled if a player who is still participating lifts their finger during the reveal. In Elimination mode, players whose circles have already been eliminated may lift their fingers safely.

## Tech stack

- Flutter (stable channel) and Dart
- Custom painting for the animated arena
- A pure-Dart game engine separated from rendering
- `ChangeNotifier` and `ValueNotifier` for lightweight state and rendering updates
- Secure random selection for fair outcomes

Dependencies are managed through Flutter's package tooling. Refer to `implementation.md` for the planned package list and architecture.

## Getting started

### Prerequisites

Install and configure:

- Flutter on the stable channel
- Android SDK and Android toolchain
- An Android device or emulator

Check your setup:

```bash
flutter doctor -v
```

### Create or open the project

If you already have the project checkout, move into its root directory (the directory containing `pubspec.yaml`):

```bash
cd path/to/project
```

If you are starting from the implementation guide, create the Android Flutter scaffold using your chosen organization identifier:

```bash
flutter create --platforms android --org com.example billpay
cd billpay
```

Then implement the project according to [`implementation.md`](implementation.md). Do not assume that the complete game is present merely because the scaffold was created.

### Install dependencies and run

From the Flutter project root:

```bash
flutter pub get
flutter devices
flutter run -d <device-id>
```

Replace `<device-id>` with the device identifier printed by `flutter devices`. For a connected Android phone, enable Developer options and USB debugging, connect it by USB, and approve the debugging prompt.

For performance profiling:

```bash
flutter run --profile -d <device-id>
```

## Development checks

Run both checks before considering a task complete:

```bash
flutter analyze
flutter test
```

The game has fairness requirements: winner selection must be uniform and independent of touch position, colour, order, and pressure. The RNG and game-logic tests described in `implementation.md` are release blockers.

## Project structure

The planned structure is:

```text
lib/
├── main.dart
├── app.dart
├── core/        # Palette, easing, random-number generation
├── engine/      # Game rules, configuration, events, reveal strategies
├── render/      # Arena painter and visual effects
├── ui/          # Arena screen, top bar, settings, banner slot
├── services/    # Preferences, audio, haptics, ads
└── l10n/        # English and Hindi localization

assets/sfx/      # Sound effects
test/            # Unit and widget tests
integration_test/
```

This is the intended layout from the implementation guide; files may not all exist yet.

## Project documents

- [`implementation.md`](implementation.md) — Product requirements, visual specifications, architecture, game rules, testing, and release guidance.
- `Mind.md` — Progress ledger, decisions, verification notes, and the next actions. Create it from Appendix A of `implementation.md` if it does not exist.

When working on the project, read `Mind.md` first and follow the session protocol in `implementation.md`. Keep progress and verification notes up to date.

## Fairness and privacy

- The selected payer is chosen using secure random selection.
- Selection must not depend on finger position, colour, touch order, or pressure.
- The game is designed to work offline without accounts or sign-in.
- Do not commit signing keys, `key.properties`, or production advertising IDs to version control.

## Contributing

Contributions are welcome. Before making changes:

1. Read `Mind.md` and the relevant sections of `implementation.md`.
2. Work on the current implementation phase rather than skipping ahead.
3. Run `flutter analyze` and `flutter test`.
4. Record implementation progress and any deviations from the specification.
5. Keep secrets and signing credentials out of commits.

## License

No license has been specified yet. Until a license is added to this repository, all rights are reserved by the copyright holder.
