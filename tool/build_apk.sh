#!/usr/bin/env bash
set -euo pipefail

FLUTTER_BIN="${FLUTTER_BIN:-$(command -v flutter || echo /home/elliot/flutter/bin/flutter)}"

rm -rf build/app/outputs/flutter-apk build/app/outputs/apk
"$FLUTTER_BIN" build apk --release
ls -lh build/app/outputs/flutter-apk/app-release.apk
