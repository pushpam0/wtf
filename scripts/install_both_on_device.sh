#!/bin/bash
set -euo pipefail

# Install BOTH apps (Guru + Trainer) on a single Android device and launch them.
# Requirements:
# - Token server running locally on http://localhost:4000
# - USB debugging enabled on the device, and host authorized
# - Flutter + Android SDK installed on host
#
# Usage:
#   bash scripts/install_both_on_device.sh

ROOT_DIR="$(cd "$(dirname "$0")"/.. && pwd)"
GURU_DIR="$ROOT_DIR/guru_app"
TRAINER_DIR="$ROOT_DIR/trainer_app"
PKG_GURU="com.example.guru_app"
PKG_TRAINER="com.example.trainer_app"

say() { echo -e "\033[1;34m[setup]\033[0m $*"; }
err() { echo -e "\033[1;31m[error]\033[0m $*" 1>&2; }

say "Checking token server health (expect {\"ok\":true})"
curl -s http://localhost:4000/health || true

say "Checking ADB devices"
adb devices -l || true
DEVID=$(adb devices | awk '/\tdevice$/{print $1; exit}')
if [[ -z "${DEVID:-}" ]]; then
  err "No Android device detected. Plug the phone, enable USB debugging, approve the RSA fingerprint, then rerun."
  exit 1
fi
say "Using device: $DEVID"

say "Routing device 127.0.0.1:4000 -> host localhost:4000 via adb reverse"
adb -s "$DEVID" reverse --remove-all || true
adb -s "$DEVID" reverse tcp:4000 tcp:4000

say "Building Guru debug APK (this can take a few minutes the first time)"
pushd "$GURU_DIR" >/dev/null
flutter pub get
flutter build apk --debug
popd >/dev/null

say "Building Trainer debug APK (this can take a few minutes the first time)"
pushd "$TRAINER_DIR" >/dev/null
# Ensure NDK version is explicitly set (already configured in build.gradle.kts)
flutter pub get
flutter build apk --debug
popd >/dev/null

GURU_APK="$GURU_DIR/build/app/outputs/flutter-apk/app-debug.apk"
TRAINER_APK="$TRAINER_DIR/build/app/outputs/flutter-apk/app-debug.apk"

if [[ ! -f "$GURU_APK" ]]; then err "Guru APK not found: $GURU_APK"; exit 1; fi
if [[ ! -f "$TRAINER_APK" ]]; then err "Trainer APK not found: $TRAINER_APK"; exit 1; fi

say "Installing Guru APK on device $DEVID"
adb -s "$DEVID" install -r "$GURU_APK" >/dev/null

say "Installing Trainer APK on device $DEVID"
adb -s "$DEVID" install -r "$TRAINER_APK" >/dev/null

say "Launching both apps on device"
adb -s "$DEVID" shell monkey -p "$PKG_GURU" -c android.intent.category.LAUNCHER 1 >/dev/null || true
adb -s "$DEVID" shell monkey -p "$PKG_TRAINER" -c android.intent.category.LAUNCHER 1 >/dev/null || true

cat <<NEXT

✅ Both apps installed and launched on your Motorola ($DEVID)

On the phone:
1) Open Trainer → Home → Requests (keep it open)
2) Open Guru → Home → Schedule Call → pick a FUTURE 30‑min slot → add optional note → Request Call
3) Watch your token_server terminal; expect a line like: [WS] call_request …
4) Switch to Trainer (Requests) → the pending item should appear
   • Approve → token_server logs [WS] call_status … and both chats show: "Call approved for {date} {time}."
   • Decline → chat shows: "Call request declined. Reason: {text}."
5) Chat sanity: send a message both ways; each appears once.

If Requests doesn't update:
- Toggle Trainer (close/open) to re-subscribe, and run:
  adb -s $DEVID reverse --remove-all && adb -s $DEVID reverse tcp:4000 tcp:4000
- Try scheduling again from Guru.
NEXT
