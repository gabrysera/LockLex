#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
out="$root/android/build/ci-emulator"
mkdir -p "$out"
collect() {
  set +e
  adb logcat -d -v threadtime > "$out/logcat.txt"
  adb shell dumpsys wallpaper > "$out/wallpaper-service.txt"
  for day in 0 1 2; do
    adb exec-out run-as org.locklex.app cat "files/wallpaper-day-$day.png" > "$out/wallpaper-day-$day.png" 2>/dev/null || rm -f "$out/wallpaper-day-$day.png"
  done
  adb shell am start -n org.locklex.app/.MainActivity >/dev/null
  sleep 2
  adb exec-out screencap -p > "$out/app-screen.png"
  # Best-effort system screen evidence. A PIN is not configured in CI.
  adb shell input keyevent KEYCODE_SLEEP
  sleep 1
  adb shell input keyevent KEYCODE_WAKEUP
  sleep 2
  adb exec-out screencap -p > "$out/after-wake-screen.png"
  return 0
}
trap collect EXIT
adb shell getprop ro.build.version.sdk > "$out/api-level.txt"
adb logcat -c
cd "$root/android"
if ! gradle --no-daemon :app:connectedDebugAndroidTest; then
  echo "Wallpaper/application diagnostics:"
  adb logcat -d -v threadtime -s LockLex WallpaperManager WallpaperManagerService AndroidRuntime || true
  exit 1
fi
