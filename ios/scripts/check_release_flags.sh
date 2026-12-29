#!/bin/sh
# Refuses a Release archive (Xcode's Product › Archive, `flutter build ipa`)
# built with debug flags (#647). Flutter writes the last `flutter build` or
# `flutter run`'s entry point and --dart-define values into
# Flutter/Generated.xcconfig, and an Xcode archive builds with whatever is
# there: after a phone test build with PLAN_INSPECTOR=true, or one of
# tool/'s harnesses as the entry point, an archive would ship the Plan
# inspector, the export test or the harness to TestFlight.
#
# Fix: run `flutter build ipa` (or `flutter build ios --release` with no
# --dart-define and no -t), then archive again.

[ "$ACTION" = "install" ] || exit 0
[ "$CONFIGURATION" = "Release" ] || exit 0

case "${FLUTTER_TARGET:-lib/main.dart}" in
  *lib/main.dart) ;;
  *)
    echo "error: this archive's entry point is ${FLUTTER_TARGET}, not lib/main.dart: run flutter build ipa, then archive again."
    exit 1
    ;;
esac

for define in $(echo "${DART_DEFINES:-}" | tr ',' ' '); do
  value=$(echo "$define" | base64 --decode 2>/dev/null)
  case "$value" in
    PLAN_INSPECTOR=*)
      echo "error: this archive was built with --dart-define=${value} (the Plan inspector and export test): run flutter build ipa, then archive again."
      exit 1
      ;;
    ANALYTICS_DEV=*)
      echo "error: this archive was built with --dart-define=${value} (its analytics would be tagged as dev): run flutter build ipa, then archive again."
      exit 1
      ;;
  esac
done
exit 0
