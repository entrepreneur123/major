#!/usr/bin/env bash
# Build the MAISON NOTE Android app (debug APK, release APK, release AAB) from maison-note/web/.
#
#   tools/build_android.sh            # full build + verification
#   SKIP_LINT=1 tools/build_android.sh
#   EDITION=licensed tools/build_android.sh   # only pictures anybody may use, no sample ads (tools/public.mjs); own app id, dist/licensed/
#   GRADLE_ARGS=--max-workers=1 tools/build_android.sh   # first build where Maven Central answers 429: one download at a time
#
# maison-note/web/ is the single source of truth: Gradle's :app:syncWebAssets task mirrors it into the APK's
# assets/www/ (generated under android/app/build/, never committed).
# Outputs: dist/MaisonNote-debug.apk, dist/MaisonNote-release.apk, dist/MaisonNote-release.aab
#
# Release signing: android/keystore.properties (gitignored) or MAISONNOTE_KEYSTORE_FILE /
# MAISONNOTE_KEYSTORE_PASSWORD / MAISONNOTE_KEY_ALIAS / MAISONNOTE_KEY_PASSWORD. Without either, the
# release build is debug-signed (installable, NOT uploadable to Play) and this script says so.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ANDROID_DIR="$ROOT/android"
WEB_DIR="$ROOT/web"
DIST="$ROOT/dist"
[[ "${EDITION:-}" == licensed ]] && DIST="$ROOT/dist/licensed"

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

# --- Edition -----------------------------------------------------------------------------------
EDITION_ARGS=()
if [[ "${EDITION:-}" == licensed ]]; then
  COPY="$(mktemp -d)"; trap 'rm -rf "$COPY"' EXIT
  node "$ROOT/tools/public.mjs" "$COPY" || die "the licensed copy of web/ could not be made"
  WEB_DIR="$COPY/web"; EDITION_ARGS=(-Pmaison.edition=licensed "-Pmaison.webDir=$WEB_DIR")
fi

# --- Web app -----------------------------------------------------------------------------------
[[ -f "$WEB_DIR/index.html" ]] || die "$WEB_DIR/index.html not found: the web app must exist before packaging."
# Sample ads and sample reviews may only go out in a prototype.
if grep -q "^export const DEMO = true;" "$WEB_DIR/js/data.js" && ! grep -q 'versionName = ".*-proto"' "$ANDROID_DIR/app/build.gradle.kts"; then
  die "web/js/data.js has DEMO = true, but versionName is not a -proto version: set DEMO = false for a store release."
fi
# Preview pictures from the brands' sites: whether a store release may show them is the owner's decision (docs/legal_notes.md).
if grep -q "^export const OFFICIAL = true;" "$WEB_DIR/js/data.js" && ! grep -q 'versionName = ".*-proto"' "$ANDROID_DIR/app/build.gradle.kts" && [[ "${ALLOW_OFFICIAL:-0}" != "1" ]]; then
  die "web/js/data.js has OFFICIAL = true: decide on the brands' preview pictures first (docs/legal_notes.md), then set it to false or build with ALLOW_OFFICIAL=1."
fi

# --- Gradle ------------------------------------------------------------------------------------
TASKS=(clean :app:assembleDebug :app:assembleRelease :app:bundleRelease)
[[ "${SKIP_LINT:-0}" == "1" ]] || TASKS+=(:app:lintRelease)

step "Gradle: ${TASKS[*]}"
( cd "$ANDROID_DIR" && ./gradlew --no-daemon --stacktrace ${GRADLE_ARGS:-} ${EDITION_ARGS[@]+"${EDITION_ARGS[@]}"} "${TASKS[@]}" )

# --- Collect outputs ---------------------------------------------------------------------------
OUT="$ANDROID_DIR/app/build/outputs"
DEBUG_APK="$OUT/apk/debug/app-debug.apk"
RELEASE_APK="$OUT/apk/release/app-release.apk"
RELEASE_AAB="$OUT/bundle/release/app-release.aab"
for f in "$DEBUG_APK" "$RELEASE_APK" "$RELEASE_AAB"; do
  [[ -s "$f" ]] || die "expected build output missing: $f"
done

mkdir -p "$DIST"
cp -f "$DEBUG_APK" "$DIST/MaisonNote-debug.apk"
cp -f "$RELEASE_APK" "$DIST/MaisonNote-release.apk"
cp -f "$RELEASE_AAB" "$DIST/MaisonNote-release.aab"
if [[ -f "$OUT/mapping/release/mapping.txt" ]]; then
  cp -f "$OUT/mapping/release/mapping.txt" "$DIST/MaisonNote-release-mapping.txt"
fi

# --- Verify ------------------------------------------------------------------------------------
step "Verify: signatures"
SIGINFO="$("$BUILD_TOOLS/apksigner" verify --print-certs -v "$DIST/MaisonNote-release.apk")" \
  || die "release APK signature verification failed"
echo "$SIGINFO" | grep -E '^(Verifies|Verified using v[23] scheme|Number of signers)|certificate (DN|SHA-256 digest):|key size'
"$BUILD_TOOLS/apksigner" verify "$DIST/MaisonNote-debug.apk" || die "debug APK signature verification failed"
echo "debug APK: signature verified"
if echo "$SIGINFO" | grep -q 'CN=Android Debug'; then
  echo "WARNING: release APK is DEBUG-signed (no release keystore configured). Fine for testing, not for Play."
fi
jarsigner -verify "$DIST/MaisonNote-release.aab" >/dev/null 2>&1 \
  && echo "AAB: jar signature verified" \
  || die "AAB signature verification failed"

step "Verify: manifest (release APK)"
BADGING="$("$BUILD_TOOLS/aapt2" dump badging "$DIST/MaisonNote-release.apk")"
echo "$BADGING" | grep -E "^(package:|minSdkVersion|sdkVersion|targetSdkVersion|uses-permission|application-label:)"
PERMS="$(echo "$BADGING" | grep -E "^uses-permission:" | sed -E "s/.*name='([^']+)'.*/\1/" | sort -u)"
# The compat lib adds a signature-protected, app-private receiver permission; VIBRATE and INTERNET (pictures only) are the real asks.
UNEXPECTED="$(echo "$PERMS" | grep -vE '^(android\.permission\.VIBRATE|android\.permission\.INTERNET|com\.maisonnote\.app(\.licensed)?\.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION)$' || true)"
[[ -z "$UNEXPECTED" ]] || die "unexpected permissions in release APK: $UNEXPECTED"

step "Verify: bundled web app"
# (listings are captured first: `unzip | grep -q` would SIGPIPE unzip and trip pipefail)
for apk in "$DIST/MaisonNote-debug.apk" "$DIST/MaisonNote-release.apk"; do
  LIST="$(unzip -Z1 "$apk")"
  grep -qx 'assets/www/index.html' <<<"$LIST" || die "assets/www/index.html missing in $apk"
done
AAB_LIST="$(unzip -Z1 "$DIST/MaisonNote-release.aab")"
grep -qx 'base/assets/www/index.html' <<<"$AAB_LIST" || die "assets/www/index.html missing in AAB"
WEB_FILES="$(cd "$WEB_DIR" && find . -type f ! -name '.*' ! -name '*.md' ! -name 'Thumbs.db' ! -path '*/node_modules/*' | wc -l)"
APK_FILES="$(grep -c '^assets/www/.*[^/]$' <<<"$LIST" || true)"
echo "assets/www/index.html present in debug APK, release APK and AAB"
echo "web/ files: $WEB_FILES   assets/www/ files in release APK: $APK_FILES"
[[ "$WEB_FILES" -eq "$APK_FILES" ]] || die "web/ and assets/www/ differ in file count"

step "Done"
ls -l "$DIST"/MaisonNote-*
