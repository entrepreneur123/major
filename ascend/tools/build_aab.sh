#!/usr/bin/env bash
# build_aab.sh <project_dir> <out.aab>
#
# The file GOOGLE PLAY takes: a signed release bundle (AAB). build_android.sh makes the APK that is put on a phone by
# hand; the store takes no APK for a new app. A bundle needs Godot's Gradle build, so this one is slower (minutes) and
# fetches Android libraries from the net.
#   1. copies the project to a temporary folder (the preset here stays the quick APK one, no android/ folder appears)
#   2. switches the copy's preset to Gradle + AAB, takes the test shop out of it (the feature "testshop": pretended ads and
#      purchases, for what is tried by hand) and unpacks Godot's Android source template into it
#   3. godot --headless --install-android-build-template --export-release "Android" out.aab
#   4. checks the signature and that it may use the internet, prints what is in it, and says what the founder has not filled in
#      yet (src/meta/seller.gd)
#
# Needs, besides what build_android.sh needs:
#   GODOT_ANDROID_KEYSTORE_RELEASE_{PATH,USER,PASSWORD}   the upload key. NEVER commit it. Whoever loses it asks Google for
#                                                         a new upload key (Play App Signing keeps the real one)
#   android_source.zip of the SAME Godot version          in the export template folder (it is inside the official .tpz)
#   sdkmanager "platforms;android-36" "build-tools;36.1.0"
# Environment: GODOT, ANDROID_SDK_PATH, GODOT_BUILD_CONFIG_HOME, TIMEOUT (default 1800) as in build_android.sh.
# version/code in export_presets.cfg must go up with every upload.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GODOT="${GODOT:-godot}"
GODOT="$(command -v "$GODOT" 2>/dev/null || echo "$GODOT")"
TIMEOUT="${TIMEOUT:-1800}"
export ANDROID_SDK_PATH="${ANDROID_SDK_PATH:-${ANDROID_HOME:-/root/android-sdk}}"

die() { echo "[build_aab] ERROR: $*" >&2; exit 1; }
say() { echo "[build_aab] $*"; }

[ $# -eq 2 ] || die "usage: $0 <project_dir> <out.aab>"
[ -f "$1/project.godot" ] || die "no project.godot in $1"
PROJECT="$(cd "$1" && pwd)"
case "$2" in /*) OUT="$2" ;; *) OUT="$PWD/$2" ;; esac
case "$OUT" in *.aab) ;; *) die "output must end in .aab (got $OUT)" ;; esac
[ -x "$GODOT" ] || die "Godot binary not found/executable: $GODOT"
for v in PATH USER PASSWORD; do
	n="GODOT_ANDROID_KEYSTORE_RELEASE_$v"
	[ -n "${!n:-}" ] || die "$n is not set (the upload key)"
done
[ -f "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" ] || die "keystore not found: $GODOT_ANDROID_KEYSTORE_RELEASE_PATH"
VER="$("$GODOT" --version | head -n 1 | sed -E 's/^([0-9.]+\.[a-z]+[0-9]*).*/\1/')"
SOURCE="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$VER/android_source.zip"
[ -f "$SOURCE" ] || die "missing $SOURCE (take templates/android_source.zip out of Godot's export_templates.tpz)"
JARSIGNER="${JAVA_SDK_PATH:-${JAVA_HOME:-}}/bin/jarsigner"
[ -x "$JARSIGNER" ] || JARSIGNER="$(command -v jarsigner || true)"
[ -n "$JARSIGNER" ] || die "no jarsigner found: set JAVA_SDK_PATH or JAVA_HOME to a JDK"
[ -d "$ANDROID_SDK_PATH/platforms/android-36" ] || die "missing SDK package: sdkmanager \"platforms;android-36\" \"build-tools;36.1.0\""

mkdir -p "$(dirname "$OUT")"
LOG="$OUT.log"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cp -a "$PROJECT" "$WORK/p"
CFG="$WORK/p/export_presets.cfg"
sed -i 's|^gradle_build/use_gradle_build=false|gradle_build/use_gradle_build=true|; s|^gradle_build/export_format=0|gradle_build/export_format=1|; s|^custom_features=.*|custom_features=""|' "$CFG"
grep -q '^gradle_build/use_gradle_build=true' "$CFG" && grep -q '^gradle_build/export_format=1' "$CFG" || die "could not switch the preset to a bundle"
! grep -q testshop "$CFG" || die "the store's build must not hold the test shop"

export XDG_CONFIG_HOME="${GODOT_BUILD_CONFIG_HOME:-$HOME/.cache/godot-build/config}"
mkdir -p "$XDG_CONFIG_HOME"
GODOT="$GODOT" QUIET=1 "$HERE/setup_godot_android.sh" || die "setup_godot_android.sh failed"

say "building (log: $LOG)"
rm -f "$OUT"
rc=0
timeout "$TIMEOUT" "$GODOT" --headless --path "$WORK/p" --import > "$LOG" 2>&1 || rc=$?
[ "$rc" -eq 0 ] || die "import exited with code $rc"
timeout "$TIMEOUT" "$GODOT" --headless --path "$WORK/p" --install-android-build-template --export-release "Android" "$WORK/out.aab" >> "$LOG" 2>&1 || rc=$?
if sed -e 's/\x1b\[[0-9;]*[A-Za-z]//g' "$LOG" | grep -n -E 'SCRIPT ERROR|ERROR:|Parse Error|BUILD FAILED|Cannot export project' >&2; then
	die "errors during the build (a library server that answers 429 is busy: run it again)"
fi
[ "$rc" -eq 0 ] || die "export exited with code $rc"
[ -s "$WORK/out.aab" ] || die "no bundle was written"
SIGNED="$("$JARSIGNER" -verify "$WORK/out.aab" 2>/dev/null || true)"
case "$SIGNED" in *"jar verified"*) ;; *) die "the bundle is not signed" ;; esac
# (the bundle's manifest is a protocol buffer: its words stand in it as they are)
[ "$(unzip -p "$WORK/out.aab" base/manifest/AndroidManifest.xml | grep -a -c 'android\.permission\.INTERNET')" -gt 0 ] \
	|| die "the bundle may not use the internet: no account, no cloud save, no ranking (permissions/internet in export_presets.cfg)"
mv "$WORK/out.aab" "$OUT"
say "OK: $OUT"
echo "    size:      $(stat -c %s "$OUT") bytes"
echo "    version:   $(grep -m1 '^config/version=' "$PROJECT/project.godot" | cut -d'"' -f2) (code $(grep -m1 '^version/code=' "$PROJECT/export_presets.cfg" | cut -d= -f2))"
echo "    native:    $(unzip -Z1 "$OUT" | grep -oE 'base/lib/[^/]+' | sort -u | tr '\n' ' ')"
echo "    signed:    jar verified"
if grep -qE '^const (MAIL|POLICY) := ""' "$PROJECT/src/meta/seller.gd"; then
	say "BEFORE THE STORE GETS THIS: MAIL and POLICY in src/meta/seller.gd are empty. 앱 정보 shows \"[이메일]\" and \"[공개된 웹 주소]\","
	say "and Google Play wants the privacy policy to be reached from inside the app."
fi
