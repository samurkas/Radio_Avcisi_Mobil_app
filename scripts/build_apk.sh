#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release --dart-define="RADIO_WORKER_URL=${RADIO_WORKER_URL:-}"
