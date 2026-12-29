#!/bin/sh
# Uploads this archive's debug symbols to PostHog (#670), which turn a native
# crash's addresses into function names. Setup: docs/analytics.md, Crash
# reports. Only for an archive, or any Release build with
# POSTHOG_UPLOAD_SYMBOLS=1. It never fails the build: the symbols are also in
# the archive, and can be uploaded from there later.

[ "$CONFIGURATION" = "Release" ] || exit 0
[ "$ACTION" = "install" ] || [ "${POSTHOG_UPLOAD_SYMBOLS:-}" = "1" ] || exit 0

for packages in \
  "$SRCROOT/../build/ios/SourcePackages" \
  "${BUILD_DIR%/Build/*}/SourcePackages"; do
  script="$packages/checkouts/posthog-ios/build-tools/upload-symbols.sh"
  [ -f "$script" ] || continue
  /bin/bash "$script" ||
    echo "warning: crash symbols were not uploaded to PostHog, so this build's native crashes won't be readable. See docs/analytics.md."
  exit 0
done
echo "warning: PostHog's symbol upload script was not found, so this build's native crashes won't be readable. See docs/analytics.md."
exit 0
