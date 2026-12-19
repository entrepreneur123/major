#!/usr/bin/env bash
# Build the Jigsaw Joy Android app (debug APK, release APK, release AAB) from web/.
#
#   tools/build_android.sh            # full build + verification
#   SKIP_LINT=1 tools/build_android.sh
#
# web/ is the single source of truth: Gradle's :app:syncWebAssets task mirrors it into the APK's
# assets/www/ (generated under android/app/build/, never committed).
# Outputs: dist/JigsawJoy-debug.apk, dist/JigsawJoy-release.apk, dist/JigsawJoy-release.aab
#
# Release signing: android/keystore.properties (gitignored) or JIGSAWJOY_KEYSTORE_FILE /
# JIGSAWJOY_KEYSTORE_PASSWORD / JIGSAWJOY_KEY_ALIAS / JIGSAWJOY_KEY_PASSWORD. Without either, the
# release build is debug-signed (installable, NOT uploadable to Play) and this script says so.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ANDROID_DIR="$ROOT/android"
WEB_DIR="$ROOT/web"
DIST="$ROOT/dist"

die() { echo "build_android: ERROR: $*" >&2; exit 1; }
step() { echo; echo "==> $*"; }

# --- Android SDK -------------------------------------------------------------------------------
if [[ -z "${ANDROID_HOME:-}" ]]; then
  for c in "${ANDROID_SDK_ROOT:-}" /opt/android-sdk "$HOME/android-sdk" "$HOME/Android/Sdk"; do
    if [[ -n "$c" && -d "$c/platforms" ]]; then export ANDROID_HOME="$c"; break; fi
  done
fi
[[ -n "${ANDROID_HOME:-}" && -d "$ANDROID_HOME" ]] || die "Android SDK not found. Set ANDROID_HOME (see android/README.md)."
BUILD_TOOLS="$(ls -d "$ANDROID_HOME"/build-tools/*/ 2>/dev/null | sort -V | tail -1)"
[[ -n "$BUILD_TOOLS" ]] || die "No build-tools in $ANDROID_HOME (sdkmanager \"build-tools;37.0.0\")."
BUILD_TOOLS="${BUILD_TOOLS%/}"

# --- Web game ----------------------------------------------------------------------------------
[[ -f "$WEB_DIR/index.html" ]] || die "$WEB_DIR/index.html not found: the web game must exist before packaging."

# --- Gradle ------------------------------------------------------------------------------------
TASKS=(clean :app:assembleDebug :app:assembleRelease :app:bundleRelease)
[[ "${SKIP_LINT:-0}" == "1" ]] || TASKS+=(:app:lintRelease)

step "Gradle: ${TASKS[*]}"
( cd "$ANDROID_DIR" && ./gradlew --no-daemon --stacktrace "${TASKS[@]}" )

# --- Collect outputs ---------------------------------------------------------------------------
OUT="$ANDROID_DIR/app/build/outputs"
DEBUG_APK="$OUT/apk/debug/app-debug.apk"
RELEASE_APK="$OUT/apk/release/app-release.apk"
RELEASE_AAB="$OUT/bundle/release/app-release.aab"
for f in "$DEBUG_APK" "$RELEASE_APK" "$RELEASE_AAB"; do
  [[ -s "$f" ]] || die "expected build output missing: $f"
done

mkdir -p "$DIST"
cp -f "$DEBUG_APK" "$DIST/JigsawJoy-debug.apk"
cp -f "$RELEASE_APK" "$DIST/JigsawJoy-release.apk"
cp -f "$RELEASE_AAB" "$DIST/JigsawJoy-release.aab"
if [[ -f "$OUT/mapping/release/mapping.txt" ]]; then
  cp -f "$OUT/mapping/release/mapping.txt" "$DIST/JigsawJoy-release-mapping.txt"
fi

# --- Verify ------------------------------------------------------------------------------------
step "Verify: signatures"
SIGINFO="$("$BUILD_TOOLS/apksigner" verify --print-certs -v "$DIST/JigsawJoy-release.apk")" \
  || die "release APK signature verification failed"
echo "$SIGINFO" | grep -E '^(Verifies|Verified using v[23] scheme|Number of signers)|certificate (DN|SHA-256 digest):|key size'
"$BUILD_TOOLS/apksigner" verify "$DIST/JigsawJoy-debug.apk" || die "debug APK signature verification failed"
echo "debug APK: signature verified"
if echo "$SIGINFO" | grep -q 'CN=Android Debug'; then
  echo "WARNING: release APK is DEBUG-signed (no release keystore configured). Fine for testing, not for Play."
fi
jarsigner -verify "$DIST/JigsawJoy-release.aab" >/dev/null 2>&1 \
  && echo "AAB: jar signature verified" \
  || die "AAB signature verification failed"

step "Verify: manifest (release APK)"
BADGING="$("$BUILD_TOOLS/aapt2" dump badging "$DIST/JigsawJoy-release.apk")"
echo "$BADGING" | grep -E "^(package:|minSdkVersion|sdkVersion|targetSdkVersion|uses-permission|application-label:)"
PERMS="$(echo "$BADGING" | grep -E "^uses-permission:" | sed -E "s/.*name='([^']+)'.*/\1/" | sort -u)"
# The compat lib adds a signature-protected, app-private receiver permission; only VIBRATE is a real ask.
UNEXPECTED="$(echo "$PERMS" | grep -vE '^(android\.permission\.VIBRATE|com\.jigsawjoy\.puzzle\.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION)$' || true)"
[[ -z "$UNEXPECTED" ]] || die "unexpected permissions in release APK: $UNEXPECTED"

step "Verify: bundled web game"
# (listings are captured first: `unzip | grep -q` would SIGPIPE unzip and trip pipefail)
for apk in "$DIST/JigsawJoy-debug.apk" "$DIST/JigsawJoy-release.apk"; do
  LIST="$(unzip -Z1 "$apk")"
  grep -qx 'assets/www/index.html' <<<"$LIST" || die "assets/www/index.html missing in $apk"
done
AAB_LIST="$(unzip -Z1 "$DIST/JigsawJoy-release.aab")"
grep -qx 'base/assets/www/index.html' <<<"$AAB_LIST" || die "assets/www/index.html missing in AAB"
WEB_FILES="$(cd "$WEB_DIR" && find . -type f ! -name '.*' ! -name '*.md' ! -name 'Thumbs.db' ! -path '*/node_modules/*' | wc -l)"
APK_FILES="$(grep -c '^assets/www/.*[^/]$' <<<"$LIST" || true)"
echo "assets/www/index.html present in debug APK, release APK and AAB"
echo "web/ files: $WEB_FILES   assets/www/ files in release APK: $APK_FILES"
[[ "$WEB_FILES" -eq "$APK_FILES" ]] || die "web/ and assets/www/ differ in file count"

step "Done"
ls -l "$DIST"/JigsawJoy-*
