#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
check() {
  flutter pub get
  flutter analyze --no-fatal-infos
  flutter test
}

build() {
  flutter build apk --release --dart-define="RADIO_WORKER_URL=${RADIO_WORKER_URL:-}"
}

case "${1:-all}" in
  test) check ;;
  build) build ;;
  all) check; build ;;
  *) exit 2 ;;
esac
