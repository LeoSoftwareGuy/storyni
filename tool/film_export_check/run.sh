#!/usr/bin/env bash
# The films' export check (#617): exports every template's sample film in
# the iOS Simulator with the real encoder, then checks the videos' pixels.
#
#   tool/film_export_check/run.sh [simulator-udid] [template+template…]
#
# Prints PASS / FAIL per frame and leaves the MP4s and PNGs in
# build/film_export_check/. Run by hand, never in CI (it takes minutes).
set -euo pipefail

repo="$(cd "$(dirname "$0")/../.." && pwd)"
sim="${1:-$(xcrun simctl list devices available | grep -m1 -E 'iPhone .*\(' | grep -oE '[0-9A-F-]{36}')}"
only="${2:-}"
out="$repo/build/film_export_check"
log="$out/run.log"
mkdir -p "$out"
rm -f "$out"/*.mp4 "$out"/*.png

xcrun simctl boot "$sim" 2>/dev/null || true
cd "$repo"
# Debug: the Simulator runs no release or profile builds.
flutter run -d "$sim" -t tool/film_export_check/main.dart \
  --dart-define=REPO="$repo" --dart-define=ONLY="$only" >"$log" 2>&1 &
runner=$!
trap 'kill $runner 2>/dev/null || true' EXIT

until grep -q "FILMCHECK done" "$log"; do
  if ! kill -0 "$runner" 2>/dev/null; then
    echo "flutter run stopped; see $log" >&2
    exit 1
  fi
  sleep 5
done
grep "FILMCHECK" "$log" | sed 's/^flutter: //'

videos=()
while read -r path; do
  cp "$path" "$out/"
  videos+=("$out/$(basename "$path")")
done < <(sed -n 's/^flutter: FILMCHECK [a-z_]* ok //p' "$log")
status=0
if grep -q "FILMCHECK .* failed" "$log"; then
  echo "FAIL: a film didn't export (above)"
  status=1
fi
if [ ${#videos[@]} -eq 0 ]; then
  echo "FAIL: no film exported"
  status=1
else
  swift "$repo/tool/film_export_check/check_frames.swift" "${videos[@]}" || status=1
fi
exit $status
