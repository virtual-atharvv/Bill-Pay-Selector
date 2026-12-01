#!/usr/bin/env bash
set -euo pipefail

FLUTTER_BIN="${FLUTTER_BIN:-$(command -v flutter || echo /home/elliot/flutter/bin/flutter)}"
"$FLUTTER_BIN" analyze
"$FLUTTER_BIN" test
