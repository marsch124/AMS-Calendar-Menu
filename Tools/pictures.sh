#!/bin/bash
# Photographs every screen of a built test copy with invented events, by day and by night.
#   Tools/pictures.sh <folder for the pictures>
# Build the test copy first (own bundle id, no sandbox):
#   xcodebuild build -project AMSCalendarMenu.xcodeproj -scheme AMSCalendarMenu -derivedDataPath build-look \
#     PRODUCT_BUNDLE_IDENTIFIER=com.schabbauer.AMSCalendarMenu.lookcheck CODE_SIGN_IDENTITY=- CODE_SIGN_ENTITLEMENTS="" CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM=""
set -e
cd "$(dirname "$0")/.."
OUT="${1:?folder for the pictures}"; mkdir -p "$OUT"
BIN="build-look/Build/Products/Debug/AMS Calendar Menu.app/Contents/MacOS/AMS Calendar Menu"
WINID="${TMPDIR:-/tmp}/amscalendarmenu-winid"; swiftc -O Tools/winid.swift -o "$WINID" 2>/dev/null
shot() {   # shot <file name> <screen> [more arguments]
  local name="$1"; shift; local screen="$1"; shift
  "$BIN" --show "$screen" "$@" >/dev/null 2>&1 & local pid=$!
  local id=""; for _ in 1 2 3 4 5 6 7 8 9 10; do sleep 0.5; id=$("$WINID" $pid); [ -n "$id" ] && break; done
  sleep 0.8
  if [ -n "$id" ]; then screencapture -x -o -l"$id" "$OUT/$name.png" && echo "ok $name"; else echo "NO WINDOW $name"; fi
  kill $pid 2>/dev/null; wait $pid 2>/dev/null || true
}
for mode in day night; do
  extra=(--day); [ "$mode" = night ] && extra=(--night)
  shot "guide-panel-$mode" panel --numbers "${extra[@]}"
  shot "panel-$mode" panel "${extra[@]}"
  shot "guide-add-$mode" add "${extra[@]}"
  shot "guide-details-$mode" details "${extra[@]}"
  shot "guide-change-$mode" change "${extra[@]}"
  shot "guide-mail-$mode" mail "${extra[@]}"
  shot "guide-text-$mode" text "${extra[@]}"
  shot "delete-$mode" delete "${extra[@]}"
  shot "guide-bar-$mode" bar "${extra[@]}"
  shot "guide-settings-$mode" settings "${extra[@]}"
  shot "guide-reminders-$mode" reminders "${extra[@]}"
  shot "refused-$mode" refused "${extra[@]}"
  shot "howitworks-$mode" guide "${extra[@]}"
  shot "whatsnew-$mode" whatsnew "${extra[@]}"
  shot "signs-$mode" guide --signs "${extra[@]}"
done
